//! The task worker: a background worker that runs Lakekeeper's task queues, one
//! task at a time, in the engine's owned mode. The first HTTP worker materializes
//! Lakekeeper's task schedules and starts the task worker when a task is due, and
//! the task worker exits once it ran no task for `pg_lakekeeper.worker_idle_exit`.
//! On a server with no HTTP worker, the postmaster starts and restarts the task
//! worker, which then materializes the schedules itself.

use std::{
    sync::{
        Arc,
        atomic::{AtomicBool, Ordering},
    },
    time::Duration,
};

use lakekeeper::{
    CONFIG, CancellationToken,
    service::{
        CatalogTaskOps,
        authz::Authorizer,
        maintenance_mode::MAINTENANCE,
        tasks::{
            TaskConfig, TaskQueueDemandRequest, TaskQueueRegistry,
            tabular_expiration_queue::SoftDeletionQueueConfig,
            tabular_purge_queue::PurgeQueueConfig,
            task_log_cleanup_queue::TaskLogCleanupConfig,
            task_schedule::{materialize_due_task_schedules, materializer_period},
        },
    },
};
use lakekeeper_storage_postgres::{CatalogState, SecretsState};
use pgrx::{
    PgAtomic,
    bgworkers::{BackgroundWorker, BackgroundWorkerBuilder, BgWorkerStartTime, SignalWakeFlags},
    pg_guard, pg_sys,
};

use crate::{
    catalog::{self, Authorizers, Store},
    engine,
    unit::unit,
    worker,
};

/// The settings that give the numbers of workers of the built-in queues.
const SOFT_DELETION_WORKERS: &str = "TASK_SOFT_DELETION_WORKERS";
const PURGE_WORKERS: &str = "TASK_TABULAR_PURGE_WORKERS";
const LOG_CLEANUP_WORKERS: &str = "TASK_LOG_CLEANUP_WORKERS";

/// The prefixes of Lakekeeper's settings, the one that takes precedence first.
const PREFIXES: [&str; 2] = ["LAKEKEEPER__", "ICEBERG_REST__"];

/// How long a task worker that the postmaster starts waits after it stopped
/// before it is restarted.
const RESTART: Duration = Duration::from_secs(5);

/// Whether a task worker runs.
// SAFETY: no other shared memory is named so.
pub static RUNNING: PgAtomic<AtomicBool> = unsafe { PgAtomic::new(c"pg_lakekeeper task worker") };

/// Registers a task worker that the postmaster starts and restarts, for a server
/// with no HTTP worker to start one.
pub fn register() {
    builder(false).load();
}

/// A task worker: one that the postmaster starts and restarts, or one started on
/// demand, which exits once idle.
fn builder(on_demand: bool) -> BackgroundWorkerBuilder {
    BackgroundWorkerBuilder::new("pg_lakekeeper task worker")
        .set_type("pg_lakekeeper task worker")
        .set_library("pg_lakekeeper")
        .set_function("pglakekeeper_task_main")
        .enable_spi_access()
        .set_start_time(BgWorkerStartTime::RecoveryFinished)
        .set_restart_time((!on_demand).then_some(RESTART))
        .set_argument(Some(pg_sys::Datum::from(usize::from(on_demand))))
}

/// Whether the operator gave the queue of `setting` no workers, read as Lakekeeper
/// reads it.
fn given_none(setting: &str) -> bool {
    PREFIXES
        .iter()
        .find_map(|prefix| std::env::var(format!("{prefix}{setting}")).ok())
        .is_some_and(|workers| workers.trim().parse::<u64>() == Ok(0))
}

#[pg_guard]
#[unsafe(no_mangle)]
pub extern "C-unwind" fn pglakekeeper_task_main(arg: pg_sys::Datum) {
    let on_demand = arg.value() != 0;
    // A task worker started while another runs exits at once. The first HTTP
    // worker starts one only when none runs, but one it started before it was
    // restarted can still run.
    if RUNNING.get().swap(true, Ordering::SeqCst) {
        // SAFETY: the worker has done nothing to undo.
        unsafe { pg_sys::proc_exit(0) };
        return;
    }
    // SAFETY: registers a callback that runs when this process exits.
    unsafe { pg_sys::on_shmem_exit(Some(stopped), pg_sys::Datum::from(0)) };
    // Lakekeeper reads its configuration once per process, after this: one worker
    // for each queue the operator gave workers, since the process runs one task at
    // a time.
    for setting in [SOFT_DELETION_WORKERS, PURGE_WORKERS, LOG_CLEANUP_WORKERS] {
        if !given_none(setting) {
            // SAFETY: the worker has started no other thread yet.
            unsafe { std::env::set_var(format!("{}{setting}", PREFIXES[0]), "1") };
        }
    }
    BackgroundWorker::attach_signal_handlers(SignalWakeFlags::SIGHUP | SignalWakeFlags::SIGTERM);
    let (database, role) = (crate::setting(&crate::DATABASE), crate::setting(&crate::WORKER_ROLE));
    BackgroundWorker::connect_worker_to_spi(database.as_deref(), role.as_deref());
    crate::log_to_server();
    if worker::wait_for_catalog().is_some() {
        let runtime = crate::runtime().unwrap_or_else(|e| pgrx::error!("cannot start the runtime: {e}"));
        engine::own(None).unwrap_or_else(|e| pgrx::error!("{}", e.message));
        let stop = CancellationToken::new();
        let result = runtime.block_on(async {
            tokio::spawn(worker::watch(stop.clone()));
            let stopped = async {
                stop.cancelled().await;
                tokio::time::sleep(worker::STOP_WAIT).await;
            };
            tokio::select! {
                result = run(on_demand, stop.clone()) => result,
                () = stopped => {
                    lakekeeper::tracing::warn!("the task worker stopped before its running task finished");
                    Ok(())
                }
            }
        });
        if let Err(e) = result {
            pgrx::error!("the task worker stopped: {e}");
        }
    }
    // SAFETY: exits as a backend does on SIGTERM, so that a task worker that the
    // postmaster starts is restarted unless the server is shutting down.
    unsafe { pg_sys::proc_exit(i32::from(!on_demand)) };
}

/// Marks the task worker as stopped when its process exits, however it exits.
#[pg_guard]
unsafe extern "C-unwind" fn stopped(_code: i32, _arg: pg_sys::Datum) {
    RUNNING.get().store(false, Ordering::SeqCst);
}

/// Runs the queues until `stop` is cancelled, as upstream's server runs them:
/// nothing while Lakekeeper is in read-only maintenance mode.
async fn run(on_demand: bool, stop: CancellationToken) -> Result<(), String> {
    let (catalog, secrets) = catalog::state();
    if CONFIG.maintenance_mode.is_read_only() {
        stop.cancelled().await;
        return Ok(());
    }
    let server_id = <Store as lakekeeper::service::CatalogStore>::get_server_info(catalog.clone())
        .await
        .map_err(|e| e.to_string())?
        .server_id();
    match catalog::authorizer(server_id).await? {
        Authorizers::AllowAll(authorizer) => run_queues(catalog, secrets, authorizer, on_demand, stop).await,
        Authorizers::OpenFga(authorizer) => run_queues(catalog, secrets, *authorizer, on_demand, stop).await,
    }
    Ok(())
}

/// Runs the queues upstream registers, with one worker for each queue the
/// operator gave workers, one task at a time, until `stop` is cancelled. A task
/// worker started on demand cancels `stop` once it ran no task for
/// `pg_lakekeeper.worker_idle_exit`; one that the postmaster starts materializes
/// the task schedules in turn with its tasks.
async fn run_queues<A: Authorizer>(
    catalog: CatalogState,
    secrets: SecretsState,
    authorizer: A,
    on_demand: bool,
    stop: CancellationToken,
) {
    let queues = TaskQueueRegistry::new();
    queues.register_built_in_queues::<Store, _, _>(catalog.clone(), secrets, authorizer, CONFIG.task_poll_interval).await;
    let turn: Arc<tokio::sync::Mutex<()>> = Arc::default();
    let runner = queues.task_queues_runner(stop.clone()).await.one_task_at_a_time(Arc::clone(&turn));
    if on_demand {
        let idle = runner.drain_when_idle(crate::worker_idle_exit());
        tokio::join!(runner.run_queue_workers(true), async {
            idle.await;
            stop.cancel();
        });
    } else {
        let (catalog, turn) = (&catalog, &turn);
        tokio::join!(
            runner.run_queue_workers(true),
            every_period(stop.clone(), move || async move {
                let _turn = turn.lock().await;
                materialize(catalog).await;
            })
        );
    }
}

/// Run by the first HTTP worker until `stop` is cancelled: each pass materializes
/// the due task schedules and, when no task worker runs and a queue it would run
/// has a task due, starts one. Each pass is a unit of work.
pub async fn start_when_due(stop: CancellationToken) {
    let catalog = &catalog::state().0;
    every_period(stop, move || async move {
        let pass = unit(None, async {
            materialize(catalog).await;
            if RUNNING.get().load(Ordering::SeqCst) { Ok(false) } else { due(catalog).await }
        });
        match pass.await.map_err(|e| e.to_string()).and_then(|due| due) {
            Ok(true) => {
                if builder(true).load_dynamic().is_err() {
                    lakekeeper::tracing::warn!("cannot start the task worker: every max_worker_processes slot is in use");
                }
            }
            Ok(false) => {}
            Err(e) => lakekeeper::tracing::warn!("cannot count the tasks that are due: {e}"),
        }
    })
    .await;
}

/// Runs `pass` once each period of upstream's task schedule materializer, except
/// while this process is in read-only maintenance mode, until `stop` is cancelled.
async fn every_period<F: Future<Output = ()>>(stop: CancellationToken, mut pass: impl FnMut() -> F) {
    let period = materializer_period(CONFIG.task_poll_interval);
    loop {
        if !MAINTENANCE.is_read_only() {
            pass().await;
        }
        tokio::select! {
            () = stop.cancelled() => return,
            () = tokio::time::sleep(period) => {}
        }
    }
}

/// Materializes the due task schedules, and logs a failure as upstream's
/// materializer does.
async fn materialize(catalog: &CatalogState) {
    if let Err(e) = materialize_due_task_schedules::<Store>(catalog.clone()).await {
        lakekeeper::tracing::error!("Failed to materialize task schedules: {e}");
    }
}

/// Whether a queue the task worker would run has a task due, or one whose
/// heartbeat expired.
async fn due(catalog: &CatalogState) -> Result<bool, String> {
    Ok(queue_due::<SoftDeletionQueueConfig>(catalog, SOFT_DELETION_WORKERS).await?
        || queue_due::<PurgeQueueConfig>(catalog, PURGE_WORKERS).await?
        || queue_due::<TaskLogCleanupConfig>(catalog, LOG_CLEANUP_WORKERS).await?)
}

/// Whether the queue of `Q`, unless the operator gave it no workers through
/// `workers`, has a task due, or one whose heartbeat expired.
async fn queue_due<Q: TaskConfig>(catalog: &CatalogState, workers: &str) -> Result<bool, String> {
    if given_none(workers) {
        return Ok(false);
    }
    let legacy_queue_names = Q::legacy_queue_names();
    let request = TaskQueueDemandRequest::builder()
        .queue_name(Q::queue_name())
        .legacy_queue_names(&legacy_queue_names)
        .default_max_time_since_last_heartbeat(Q::max_time_since_last_heartbeat())
        .build();
    let demand = Store::task_queue_demand(request, catalog.clone()).await.map_err(|e| e.to_string())?;
    Ok(demand.due + demand.heartbeat_expired > 0)
}
