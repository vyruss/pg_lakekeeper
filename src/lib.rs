//! The native part of pg_lakekeeper: Lakekeeper's catalog server, built over
//! `sqlx-spi`, the replacement of sqlx, so that its PostgreSQL backend runs every statement
//! through SPI in the backend that serves the request.
//!
//! - Background workers serve Lakekeeper's REST API over HTTP, and another runs
//!   its task queues.
//! - `request` answers one REST request inside the caller's transaction.
//! - `migrate` applies Lakekeeper's migrations inside the caller's transaction.

mod call;
mod catalog;
mod engine;
#[cfg(feature = "upstream-tests")]
mod harness;
mod migrate;
mod tasks;
mod unit;
mod worker;

use std::{ffi::CString, time::Duration};

use pgrx::{
    GucContext, GucFlags, GucRegistry, GucSetting,
    bgworkers::{BackgroundWorkerBuilder, BgWorkerStartTime},
    pg_guard, pg_sys,
};

pgrx::pg_module_magic!();

/// Declares that the C function named after `pg_finfo_` uses PostgreSQL's
/// version-1 calling convention.
#[macro_export]
#[doc(hidden)]
macro_rules! v1 {
    ($finfo:ident) => {
        #[unsafe(no_mangle)]
        #[doc(hidden)]
        pub extern "C" fn $finfo() -> &'static pgrx::pg_sys::Pg_finfo_record {
            static V1: pgrx::pg_sys::Pg_finfo_record = pgrx::pg_sys::Pg_finfo_record { api_version: 1 };
            &V1
        }
    };
}

/// The schema the extension's own objects are in, fixed by its control file.
const EXTENSION_SCHEMA: &str = "pglakekeeper";

static DATABASE: GucSetting<Option<CString>> = GucSetting::<Option<CString>>::new(Some(c"postgres"));
static LISTEN_ADDRESS: GucSetting<Option<CString>> = GucSetting::<Option<CString>>::new(Some(c"127.0.0.1:8181"));
static HTTP_WORKERS: GucSetting<i32> = GucSetting::<i32>::new(4);
static WORKER_ROLE: GucSetting<Option<CString>> = GucSetting::<Option<CString>>::new(None);
static TASK_WORKERS: GucSetting<bool> = GucSetting::<bool>::new(true);
static WORKER_IDLE_EXIT: GucSetting<i32> = GucSetting::<i32>::new(60);

#[pg_guard]
pub extern "C-unwind" fn _PG_init() {
    let _ = sqlx::install(&engine::ENGINE);
    // The settings below take effect at server start, so they exist only when the
    // library is preloaded; PostgreSQL refuses to define them later.
    // SAFETY: a read of a flag the postmaster sets while it loads libraries.
    if !unsafe { pg_sys::process_shared_preload_libraries_in_progress } {
        return;
    }
    // SAFETY: the postmaster has started no other thread.
    unsafe { catalog::configure() };
    GucRegistry::define_string_guc(
        c"pg_lakekeeper.database",
        c"The database the HTTP workers serve the catalog of.",
        c"",
        &DATABASE,
        GucContext::Postmaster,
        GucFlags::default(),
    );
    GucRegistry::define_string_guc(
        c"pg_lakekeeper.listen_address",
        c"The address and port the HTTP workers listen on.",
        c"",
        &LISTEN_ADDRESS,
        GucContext::Postmaster,
        GucFlags::default(),
    );
    GucRegistry::define_int_guc(
        c"pg_lakekeeper.http_workers",
        c"The most HTTP workers that serve the catalog; each answers one request at a time.",
        c"",
        &HTTP_WORKERS,
        0,
        128,
        GucContext::Postmaster,
        GucFlags::default(),
    );
    GucRegistry::define_string_guc(
        c"pg_lakekeeper.worker_role",
        c"The role the HTTP workers connect as; empty for the bootstrap superuser.",
        c"",
        &WORKER_ROLE,
        GucContext::Postmaster,
        GucFlags::default(),
    );
    GucRegistry::define_bool_guc(
        c"pg_lakekeeper.task_workers",
        c"Whether a background worker runs Lakekeeper's task queues and task schedules.",
        c"",
        &TASK_WORKERS,
        GucContext::Postmaster,
        GucFlags::default(),
    );
    GucRegistry::define_int_guc(
        c"pg_lakekeeper.worker_idle_exit",
        c"How long an HTTP worker beyond the first, or a task worker an HTTP worker started, runs idle before it exits.",
        c"",
        &WORKER_IDLE_EXIT,
        1,
        i32::MAX,
        GucContext::Postmaster,
        GucFlags::UNIT_S,
    );
    use crate::{
        tasks::{CLEANUP_WANTED, RUNNING as TASK_WORKER_RUNNING},
        worker::{ASKED as HTTP_WORKER_ASKED, BUSY as HTTP_WORKERS_BUSY, RUNNING as HTTP_WORKERS_RUNNING},
    };
    pgrx::pg_shmem_init!(HTTP_WORKERS_RUNNING);
    pgrx::pg_shmem_init!(HTTP_WORKERS_BUSY);
    pgrx::pg_shmem_init!(HTTP_WORKER_ASKED);
    pgrx::pg_shmem_init!(TASK_WORKER_RUNNING);
    pgrx::pg_shmem_init!(CLEANUP_WANTED);
    // An idempotency key check that draws a cleanup of expired idempotency records
    // leaves it to the task worker, so that it runs in no caller's transaction.
    lakekeeper_storage_postgres::set_cleanup_hook(tasks::want_cleanup);
    // With no HTTP worker to start the task worker, the postmaster starts it.
    if !worker::register(HTTP_WORKERS.get()) && TASK_WORKERS.get() {
        tasks::register();
    }
}

/// `pg_lakekeeper.worker_idle_exit`.
fn worker_idle_exit() -> Duration {
    Duration::from_secs(WORKER_IDLE_EXIT.get().unsigned_abs().into())
}

/// Ends the process as a backend ends, running its exit callbacks. pgrx declares
/// `proc_exit` as returning for some majors only.
#[allow(unreachable_code)]
fn exit(code: i32) -> ! {
    // SAFETY: on the process's main thread.
    unsafe { pg_sys::proc_exit(code) };
    unreachable!()
}

/// How long a worker that the postmaster starts waits after it stopped before it
/// is restarted.
const RESTART: Duration = Duration::from_secs(5);

/// A background worker of `kind`, whose process runs `pglakekeeper_<kind>_main`:
/// one that the postmaster starts and restarts, or one started on demand, whose
/// argument is then 1.
fn background_worker(kind: &str, on_demand: bool) -> BackgroundWorkerBuilder {
    let name = format!("pg_lakekeeper {kind} worker");
    BackgroundWorkerBuilder::new(&name)
        .set_type(&name)
        .set_library("pg_lakekeeper")
        .set_function(&format!("pglakekeeper_{kind}_main"))
        .enable_spi_access()
        .set_start_time(BgWorkerStartTime::RecoveryFinished)
        .set_restart_time((!on_demand).then_some(RESTART))
        .set_argument(Some(pg_sys::Datum::from(usize::from(on_demand))))
}

fn setting(value: &GucSetting<Option<CString>>) -> Option<String> {
    value.get().map(|v| v.to_string_lossy().into_owned()).filter(|v| !v.is_empty())
}

/// The address the HTTP workers listen on.
fn listen_address() -> String {
    setting(&LISTEN_ADDRESS).unwrap_or_default()
}

/// The host and port a client reaches the HTTP workers at: the listen address,
/// with `localhost` for an address that listens on every interface.
fn host() -> String {
    match listen_address().parse::<std::net::SocketAddr>() {
        Ok(address) if address.ip().is_unspecified() => format!("localhost:{}", address.port()),
        _ => listen_address(),
    }
}

/// The schema Lakekeeper's tables are in, as the extension recorded it when it
/// was installed.
fn lakekeeper_schema() -> String {
    pgrx::Spi::get_one::<String>(&format!("SELECT {EXTENSION_SCHEMA}._lakekeeper_schema()"))
        .ok()
        .flatten()
        .unwrap_or_else(|| pgrx::error!("pg_lakekeeper is not installed in this database"))
}

/// A runtime that runs every task on the calling thread, so that every statement
/// reaches PostgreSQL from the thread that called in. A thread it starts for
/// blocking work receives no signals: PostgreSQL's handlers expect to run on the
/// backend's own thread.
fn runtime() -> std::io::Result<tokio::runtime::Runtime> {
    tokio::runtime::Builder::new_current_thread()
        .enable_all()
        .on_thread_start(|| {
            block_signals();
        })
        .build()
}

/// Blocks every signal in the calling thread, and in the threads it starts from now
/// on, and returns the mask it had.
fn block_signals() -> libc::sigset_t {
    // SAFETY: changes only the signal mask of the calling thread.
    unsafe {
        let mut all = std::mem::zeroed::<libc::sigset_t>();
        let mut had = std::mem::zeroed::<libc::sigset_t>();
        libc::sigfillset(&mut all);
        libc::pthread_sigmask(libc::SIG_BLOCK, &all, &mut had);
        had
    }
}

/// Runs `start` with every signal blocked, so that a thread it starts runs none of
/// PostgreSQL's signal handlers, which expect the backend's own thread.
fn without_signals<T>(start: impl FnOnce() -> T) -> T {
    let had = block_signals();
    let started = start();
    // SAFETY: restores the calling thread's own mask.
    unsafe { libc::pthread_sigmask(libc::SIG_SETMASK, &had, std::ptr::null_mut()) };
    started
}

/// Sends Lakekeeper's log to the server log, filtered by `RUST_LOG` as upstream's
/// server is, at `info` by default.
fn log_to_server() {
    let filter = tracing_subscriber::EnvFilter::try_from_default_env()
        .unwrap_or_else(|_| tracing_subscriber::EnvFilter::new("info"));
    let _ = tracing_subscriber::fmt()
        .with_env_filter(filter)
        .with_ansi(false)
        .with_writer(std::io::stderr)
        .try_init();
}
