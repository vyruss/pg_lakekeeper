//! The HTTP workers: background workers that serve Lakekeeper's REST API on one
//! address. The postmaster binds it and the workers accept on the one socket, and
//! each answers one request at a time, in the engine's owned mode.

use std::{
    ffi::CString,
    os::fd::{BorrowedFd, RawFd},
    sync::{
        Arc,
        atomic::{AtomicI32, Ordering},
    },
    time::Duration,
};

use lakekeeper::{
    CancellationToken,
    api::{ErrorModel, IcebergErrorResponse, router::serve},
    axum::{
        extract::Request,
        http::{Method, StatusCode},
        middleware::{self, Next},
        response::{IntoResponse, Response},
    },
    service::health::HealthExt,
};
use pgrx::{
    bgworkers::{BackgroundWorker, BackgroundWorkerBuilder, BgWorkerStartTime, SignalWakeFlags},
    pg_guard, pg_sys,
};

use crate::{
    catalog::{self, Serving},
    engine,
    unit::{TURN, UnitError, unit},
};

/// `Pg-Lakekeeper-Snapshot`, the header that names a snapshot exported with
/// `pg_export_snapshot()`. A GET or HEAD request that has it is answered at that
/// snapshot.
pub const SNAPSHOT_HEADER: &str = "pg-lakekeeper-snapshot";

/// How often a worker checks for a signal and for the postmaster's death.
const POLL: Duration = Duration::from_millis(100);

/// How long a worker waits between checks for the extension and the catalog.
const WAIT: Duration = Duration::from_secs(5);

/// How long a worker that is told to stop waits for its background tasks to
/// finish, as long as upstream's server waits for its services.
pub(crate) const STOP_WAIT: Duration = Duration::from_secs(20);

/// The socket the HTTP workers accept connections on, bound by the postmaster and
/// inherited by every worker it starts, or -1.
static LISTENER: AtomicI32 = AtomicI32::new(-1);

/// Binds `pg_lakekeeper.listen_address` and registers `count` HTTP workers to serve
/// on it. The address is bound once, here in the postmaster, so that the workers
/// share one socket and a second server that asks for the same address fails to
/// bind it. A failure is logged and no worker is registered.
pub fn register(count: i32) {
    if count == 0 {
        return;
    }
    let address = crate::listen_address();
    let listener = match std::net::TcpListener::bind(&address) {
        Ok(listener) => listener,
        Err(e) => {
            pgrx::warning!("pg_lakekeeper cannot listen on {address}, so no HTTP worker starts: {e}");
            return;
        }
    };
    LISTENER.store(std::os::fd::IntoRawFd::into_raw_fd(listener), Ordering::Relaxed);
    for i in 0..count {
        BackgroundWorkerBuilder::new(&format!("pg_lakekeeper http worker {i}"))
            .set_type("pg_lakekeeper http worker")
            .set_library("pg_lakekeeper")
            .set_function("pglakekeeper_http_main")
            .enable_spi_access()
            .set_start_time(BgWorkerStartTime::RecoveryFinished)
            .set_restart_time(Some(WAIT))
            .load();
    }
}

#[pg_guard]
#[unsafe(no_mangle)]
pub extern "C-unwind" fn pglakekeeper_http_main(_arg: pg_sys::Datum) {
    BackgroundWorker::attach_signal_handlers(SignalWakeFlags::SIGHUP | SignalWakeFlags::SIGTERM);
    let (database, role) = (crate::setting(&crate::DATABASE), crate::setting(&crate::WORKER_ROLE));
    BackgroundWorker::connect_worker_to_spi(database.as_deref(), role.as_deref());
    crate::log_to_server();
    let Some(schema) = wait_for_catalog() else {
        // SAFETY: exits as a backend does on SIGTERM, so that the worker is
        // restarted unless the server is shutting down.
        unsafe { pg_sys::proc_exit(1) };
        return;
    };
    let runtime = crate::runtime().unwrap_or_else(|e| pgrx::error!("cannot start the runtime: {e}"));
    let api = runtime
        .block_on(unit(None, async {
            let (catalog, secrets) = catalog::state();
            catalog::api(catalog, secrets, Serving::Workers).await
        }))
        .map_err(|e| e.to_string())
        .and_then(|api| api)
        .unwrap_or_else(|e| pgrx::error!("cannot build the catalog's router: {e}"));
    let router = api.router.layer(middleware::from_fn(one_at_a_time));
    let listener = inherited_listener().unwrap_or_else(|e| pgrx::error!("cannot use the listening socket: {e}"));
    pgrx::log!("pg_lakekeeper serves the catalog in schema {schema} on {}", crate::listen_address());

    let stop = CancellationToken::new();
    let result = runtime.block_on(async {
        let listener = tokio::net::TcpListener::from_std(listener)?;
        let background: Vec<_> = api.background.into_iter().map(tokio::spawn).collect();
        tokio::spawn(check_health(api.health_checks, stop.clone()));
        tokio::spawn(watch(stop.clone()));
        let served = serve(listener, router, stop).await;
        api.finish.await;
        let finished = async {
            for task in background {
                let _ = task.await;
            }
        };
        if tokio::time::timeout(STOP_WAIT, finished).await.is_err() {
            lakekeeper::tracing::warn!(
                "the HTTP worker stopped before it wrote its endpoint statistics and published its cloud events"
            );
        }
        served
    });
    if let Err(e) = result {
        pgrx::error!("the HTTP server stopped: {e}");
    }
    // SAFETY: exits as a backend does on SIGTERM, so that the worker is restarted
    // unless the server is shutting down.
    unsafe { pg_sys::proc_exit(1) };
}

/// Waits until this database has the extension and Lakekeeper's migrations, sets
/// the session's settings, and returns the schema of Lakekeeper's tables. Returns
/// `None` if the worker is told to stop first.
pub(crate) fn wait_for_catalog() -> Option<String> {
    let mut logged = false;
    loop {
        let schema = BackgroundWorker::transaction(|| {
            let installed = pgrx::Spi::get_one::<bool>(
                "SELECT EXISTS (SELECT FROM pg_catalog.pg_extension WHERE extname = 'pg_lakekeeper')",
            );
            matches!(installed, Ok(Some(true))).then(crate::lakekeeper_schema)
        });
        if let Some(schema) = schema {
            BackgroundWorker::transaction(|| set_session(&schema));
            let runtime = crate::runtime().unwrap_or_else(|e| pgrx::error!("cannot start the runtime: {e}"));
            let state = runtime
                .block_on(unit(None, async {
                    lakekeeper_storage_postgres::migrations::check_migration_status(&pgdb::PgPool::new()).await
                }))
                .map_err(|e| e.to_string())
                .and_then(|state| state.map_err(|e| e.to_string()));
            use lakekeeper_storage_postgres::migrations::MigrationState;
            match state {
                Ok(MigrationState::Complete) => return Some(schema),
                Ok(MigrationState::Ahead) => {
                    pgrx::error!("the catalog in schema {schema} was migrated by a newer Lakekeeper")
                }
                Ok(other) if !logged => {
                    pgrx::log!("pg_lakekeeper waits for Lakekeeper's migrations in schema {schema}: {other:?}");
                    logged = true;
                }
                Err(e) => pgrx::warning!("cannot read the catalog's migration state: {e}"),
                Ok(_) => {}
            }
        } else if !logged {
            pgrx::log!("pg_lakekeeper waits for CREATE EXTENSION pg_lakekeeper");
            logged = true;
        }
        if !BackgroundWorker::wait_latch(Some(WAIT)) {
            return None;
        }
        if BackgroundWorker::sighup_received() {
            // SAFETY: rereads the configuration files, as a backend does on SIGHUP.
            unsafe { pg_sys::ProcessConfigFile(pg_sys::GucContext::PGC_SIGHUP) };
        }
    }
}

/// Sets Lakekeeper's settings for the rest of the worker's session.
pub(crate) fn set_session(schema: &str) {
    for (name, value) in catalog::settings(schema) {
        pgrx::Spi::get_one_with_args::<String>("SELECT pg_catalog.set_config($1, $2, false)", &[name.into(), value.into()])
            .unwrap_or_else(|e| pgrx::error!("cannot set {name}: {e}"));
    }
}

/// This worker's handle on the socket the postmaster bound.
fn inherited_listener() -> std::io::Result<std::net::TcpListener> {
    let fd: RawFd = LISTENER.load(Ordering::Relaxed);
    if fd < 0 {
        return Err(std::io::Error::other("the postmaster bound no socket"));
    }
    // SAFETY: the postmaster opened `fd` before starting this worker, and keeps it
    // open; the worker uses a duplicate of its own.
    let listener = std::net::TcpListener::from(unsafe { BorrowedFd::borrow_raw(fd) }.try_clone_to_owned()?);
    listener.set_nonblocking(true)?;
    Ok(listener)
}

/// The middleware that runs each request as a unit of work.
async fn one_at_a_time(request: Request, next: Next) -> Response {
    let snapshot = match request.headers().get(SNAPSHOT_HEADER) {
        None => None,
        Some(_) if request.method() != Method::GET && request.method() != Method::HEAD => {
            return error(StatusCode::BAD_REQUEST, "the Pg-Lakekeeper-Snapshot header is allowed on GET and HEAD only".into());
        }
        Some(value) => match value.to_str().ok().and_then(|v| CString::new(v).ok()) {
            Some(id) => Some(id),
            None => return error(StatusCode::BAD_REQUEST, "the Pg-Lakekeeper-Snapshot header is not a snapshot identifier".into()),
        },
    };
    match unit(snapshot, next.run(request)).await {
        Ok(response) => response,
        Err(UnitError::Snapshot(e)) => error(StatusCode::BAD_REQUEST, e),
        Err(UnitError::Commit(e)) => error(StatusCode::INTERNAL_SERVER_ERROR, e),
    }
}

fn error(status: StatusCode, message: String) -> Response {
    let kind = if status == StatusCode::BAD_REQUEST { "BadRequest" } else { "InternalServerError" };
    IcebergErrorResponse::from(ErrorModel::new(message, kind, status.as_u16(), None)).into_response()
}

/// Runs the health checks the router reports, and Lakekeeper's cleanup of expired
/// idempotency records, each as a unit of work, at the frequency Lakekeeper's
/// health checks are configured with.
async fn check_health(checks: Vec<Arc<dyn HealthExt + Send + Sync>>, stop: CancellationToken) {
    let every = Duration::from_secs(lakekeeper::CONFIG.health_check_frequency_seconds);
    loop {
        for check in &checks {
            if let Err(e) = unit(None, check.update_health()).await {
                lakekeeper::tracing::warn!("health check failed: {e}");
            }
        }
        // A run deletes one batch, so another follows while the last deleted any.
        loop {
            let cleanup = lakekeeper_storage_postgres::cleanup_expired_idempotency_records(pgdb::PgPool::new());
            match unit(None, cleanup).await {
                Ok(0) => break,
                Ok(_) => {}
                Err(e) => {
                    lakekeeper::tracing::warn!("the cleanup of idempotency records failed: {e}");
                    break;
                }
            }
        }
        tokio::select! {
            () = stop.cancelled() => return,
            () = tokio::time::sleep(every) => {}
        }
    }
}

/// Cancels `stop` on SIGTERM or when the postmaster dies. While no unit of work
/// runs and no transaction is open, it does what a backend does while it waits
/// for a command: rereads the configuration files after SIGHUP, absorbs
/// procsignal barriers, drops a cancel request, reports table statistics, and
/// warns of committed work a task worker lost.
pub(crate) async fn watch(stop: CancellationToken) {
    let mut reload = false;
    loop {
        tokio::time::sleep(POLL).await;
        // SAFETY: a check of the postmaster's pipe.
        if BackgroundWorker::sigterm_received() || !unsafe { pg_sys::PostmasterIsAliveInternal() } {
            stop.cancel();
            return;
        }
        reload |= BackgroundWorker::sighup_received();
        let Ok(_turn) = TURN.try_lock() else { continue };
        // SAFETY: a read of the backend's transaction state.
        if unsafe { pg_sys::IsTransactionOrTransactionBlock() } {
            continue;
        }
        // Work lost outside a unit of work, which would report it: a task worker's.
        if engine::take_lost() {
            pgrx::warning!(
                "a committed catalog transaction was rolled back with another one that failed in the same session"
            );
        }
        // SAFETY: outside any unit of work and transaction, on the backend's thread.
        unsafe {
            if reload {
                pg_sys::ProcessConfigFile(pg_sys::GucContext::PGC_SIGHUP);
            }
            if pg_sys::ProcSignalBarrierPending != 0 {
                pg_sys::ProcessProcSignalBarrier();
            }
            pg_sys::QueryCancelPending = 0;
            pg_sys::pgstat_report_stat(false);
        }
        reload = false;
    }
}
