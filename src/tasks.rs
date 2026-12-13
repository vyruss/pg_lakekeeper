//! The task workers: background workers that run Lakekeeper's task queues and its
//! task schedule materializer, one in each process. A queue's worker runs one task
//! at a time, so a process runs one task at a time, in the engine's owned mode.

use std::time::Duration;

use lakekeeper::{
    CONFIG, CancellationToken,
    service::{authz::Authorizer, tasks::TaskQueueRegistry, tasks::task_schedule::task_schedule_materializer},
};
use lakekeeper_storage_postgres::{CatalogState, SecretsState};
use pgrx::{
    bgworkers::{BackgroundWorker, BackgroundWorkerBuilder, BgWorkerStartTime, SignalWakeFlags},
    pg_guard, pg_sys,
};

use crate::{
    catalog::{self, Authorizers, Store},
    engine, worker,
};

/// The jobs, one per worker: each built-in queue, by the setting that gives its
/// number of workers, and the materializer of task schedules.
const JOBS: [(&str, Option<&str>); 4] = [
    ("soft deletion", Some("TASK_SOFT_DELETION_WORKERS")),
    ("tabular purge", Some("TASK_TABULAR_PURGE_WORKERS")),
    ("task log cleanup", Some("TASK_LOG_CLEANUP_WORKERS")),
    ("task schedules", None),
];

/// The prefixes of Lakekeeper's settings, the one that takes precedence first.
const PREFIXES: [&str; 2] = ["LAKEKEEPER__", "ICEBERG_REST__"];

/// How long a task worker waits after it stopped before it is restarted.
const RESTART: Duration = Duration::from_secs(5);

/// Registers one task worker for each of [`JOBS`] but a queue the operator gave no
/// workers.
pub fn register() {
    for (job, (name, setting)) in JOBS.iter().enumerate() {
        if setting.is_some_and(given_none) {
            continue;
        }
        BackgroundWorkerBuilder::new(&format!("pg_lakekeeper task worker: {name}"))
            .set_type("pg_lakekeeper task worker")
            .set_library("pg_lakekeeper")
            .set_function("pglakekeeper_task_main")
            .enable_spi_access()
            .set_start_time(BgWorkerStartTime::RecoveryFinished)
            .set_restart_time(Some(RESTART))
            .set_argument(Some(pg_sys::Datum::from(job)))
            .load();
    }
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
    let job = arg.value();
    // Lakekeeper reads its configuration once per process, after this: the
    // process runs one worker of its own queue and none of the others.
    for (other, (_, setting)) in JOBS.iter().enumerate() {
        let Some(setting) = setting else { continue };
        let workers = if other == job { "1" } else { "0" };
        // SAFETY: the worker has started no other thread yet.
        unsafe { std::env::set_var(format!("{}{setting}", PREFIXES[0]), workers) };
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
                result = run(job, stop.clone()) => result,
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
    // SAFETY: exits as a backend does on SIGTERM, so that the worker is restarted
    // unless the server is shutting down.
    unsafe { pg_sys::proc_exit(1) };
}

/// Runs `job` until `stop` is cancelled, as upstream's server runs it: nothing
/// while Lakekeeper is in read-only maintenance mode.
async fn run(job: usize, stop: CancellationToken) -> Result<(), String> {
    let (catalog, secrets) = catalog::state();
    if CONFIG.maintenance_mode.is_read_only() {
        stop.cancelled().await;
    } else if JOBS[job].1.is_none() {
        task_schedule_materializer::<Store>(catalog, CONFIG.task_poll_interval, stop).await;
    } else {
        let server_id = <Store as lakekeeper::service::CatalogStore>::get_server_info(catalog.clone())
            .await
            .map_err(|e| e.to_string())?
            .server_id();
        match catalog::authorizer(server_id).await? {
            Authorizers::AllowAll(authorizer) => run_queue(catalog, secrets, authorizer, stop).await,
            Authorizers::OpenFga(authorizer) => run_queue(catalog, secrets, *authorizer, stop).await,
        }
    }
    Ok(())
}

/// Runs the queues upstream registers, with the numbers of workers this process
/// set for them, until `stop` is cancelled.
async fn run_queue<A: Authorizer>(catalog: CatalogState, secrets: SecretsState, authorizer: A, stop: CancellationToken) {
    let queues = TaskQueueRegistry::new();
    queues.register_built_in_queues::<Store, _, _>(catalog, secrets, authorizer, CONFIG.task_poll_interval).await;
    queues.task_queues_runner(stop).await.run_queue_workers(true).await;
}
