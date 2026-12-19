//! The task worker: a background worker that runs Lakekeeper's task queues in the
//! engine's owned mode, and the cleanups of expired idempotency records that
//! Lakekeeper's idempotency checks ask for. The first HTTP worker materializes
//! Lakekeeper's task schedules and starts the task worker when a task is due or a
//! cleanup was asked for, and the task worker exits once it ran no task for
//! `pg_lakekeeper.worker_idle_exit`.
//! On a server with no HTTP worker, the postmaster starts and restarts the task
//! worker, which then materializes the schedules itself.

use std::sync::atomic::{AtomicBool, Ordering};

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
    bgworkers::{BackgroundWorker, SignalWakeFlags},
    pg_guard, pg_sys,
};

use crate::{
    catalog::{self, Authorizers, Store},
    engine,
    unit::unit,
    worker,
};

/// Whether a task worker runs.
// SAFETY: no other shared memory is named so.
pub static RUNNING: PgAtomic<AtomicBool> = unsafe { PgAtomic::new(c"pg_lakekeeper task worker") };

/// Whether a check drew a cleanup of expired idempotency records that the task
/// worker has not started.
// SAFETY: no other shared memory is named so.
pub static CLEANUP_WANTED: PgAtomic<AtomicBool> = unsafe { PgAtomic::new(c"pg_lakekeeper idempotency cleanup") };

/// Lakekeeper's cleanup hook: asks the task worker for a cleanup of expired
/// idempotency records.
pub fn want_cleanup() {
    CLEANUP_WANTED.get().store(true, Ordering::SeqCst);
}

/// Registers a task worker that the postmaster starts and restarts, for a server
/// with no HTTP worker to start one.
pub fn register() {
    crate::background_worker("task", false).load();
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
    match catalog::authorizer(&catalog).await? {
        Authorizers::AllowAll(authorizer) => run_queues(catalog, secrets, authorizer, on_demand, stop).await,
        Authorizers::OpenFga(authorizer) => run_queues(catalog, secrets, *authorizer, on_demand, stop).await,
    }
    Ok(())
}

/// Runs the queues upstream registers, with the workers Lakekeeper's configuration
/// gives each, until `stop` is cancelled; their transactions take turns in the
/// process's session. A task worker started on demand cancels `stop` once it ran no
/// task for `pg_lakekeeper.worker_idle_exit`; one that the postmaster starts also
/// materializes the task schedules. Each also runs the cleanups of expired
/// idempotency records that checks ask for.
async fn run_queues<A: Authorizer>(
    catalog: CatalogState,
    secrets: SecretsState,
    authorizer: A,
    on_demand: bool,
    stop: CancellationToken,
) {
    let queues = TaskQueueRegistry::new();
    queues.register_built_in_queues::<Store, _, _>(catalog.clone(), secrets, authorizer, CONFIG.task_poll_interval).await;
    let runner = queues.task_queues_runner(stop.clone()).await;
    if on_demand {
        let idle = runner.drain_when_idle(crate::worker_idle_exit());
        tokio::join!(
            runner.run_queue_workers(true),
            async {
                idle.await;
                stop.cancel();
            },
            every_period(stop.clone(), clean_if_wanted)
        );
    } else {
        let catalog = &catalog;
        tokio::join!(
            runner.run_queue_workers(true),
            every_period(stop.clone(), move || async move {
                materialize(catalog).await;
                clean_if_wanted().await;
            })
        );
    }
}

/// Runs Lakekeeper's cleanup of expired idempotency records when a check asked
/// for one, in batches until one deletes none.
async fn clean_if_wanted() {
    if CLEANUP_WANTED.get().swap(false, Ordering::SeqCst) {
        while lakekeeper_storage_postgres::cleanup_expired_idempotency_records(sqlx::PgPool::new()).await > 0 {}
    }
}

/// Run by the first HTTP worker until `stop` is cancelled: each pass materializes
/// the due task schedules and, when no task worker runs and a queue it would run
/// has a task due or a check asked for a cleanup, starts one. Each pass is a unit
/// of work.
pub async fn start_when_due(stop: CancellationToken) {
    let catalog = &catalog::state().0;
    every_period(stop, move || async move {
        let pass = unit(None, async {
            materialize(catalog).await;
            if RUNNING.get().load(Ordering::SeqCst) {
                Ok(false)
            } else if CLEANUP_WANTED.get().load(Ordering::SeqCst) {
                Ok(true)
            } else {
                due(catalog).await
            }
        });
        match pass.await.map_err(|e| e.to_string()).and_then(|due| due) {
            Ok(true) => {
                if crate::background_worker("task", true).load_dynamic().is_err() {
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
    Ok(queue_due::<SoftDeletionQueueConfig>(catalog, CONFIG.task_soft_deletion_workers).await?
        || queue_due::<PurgeQueueConfig>(catalog, CONFIG.task_tabular_purge_workers).await?
        || queue_due::<TaskLogCleanupConfig>(catalog, CONFIG.task_log_cleanup_workers).await?)
}

/// Whether the queue of `Q`, unless Lakekeeper's configuration gives it no
/// `workers`, has a task due, or one whose heartbeat expired.
async fn queue_due<Q: TaskConfig>(catalog: &CatalogState, workers: usize) -> Result<bool, String> {
    if workers == 0 {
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
