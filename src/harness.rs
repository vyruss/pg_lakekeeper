//! Runs Lakekeeper's own database tests against the engine, in the test build of
//! the extension (feature `upstream-tests`). The tests are those upstream
//! declares with `#[sqlx::test]`, compiled into the PostgreSQL backend crate.
//!
//! `test_run(path)` runs one test in a background worker connected to the
//! calling session's database, in the engine's owned mode, as upstream runs it
//! against a database of its own. The worker returns the outcome through a
//! dynamic shared memory segment.

use std::{
    panic::{AssertUnwindSafe, catch_unwind},
    time::Duration,
};

use sqlx::migrate::Migrate as _;
use pgrx::{
    bgworkers::{BackgroundWorker, BackgroundWorkerBuilder, SignalWakeFlags},
    pg_guard, pg_sys,
};

use crate::engine;

/// The name `test_run` takes to apply upstream's migrations, for a template
/// database that the tests with the default migrations are created from.
const TEMPLATE: &str = "@migrations";

/// The longest a test may run.
const TIMEOUT: Duration = Duration::from_secs(300);

#[repr(C)]
struct Exchange {
    input_len: u32,
    input: [u8; 1024],
    output_len: u32,
    output: [u8; 16384],
}

fn write(buffer: &mut [u8], len: &mut u32, text: &str) {
    let n = text.len().min(buffer.len());
    buffer[..n].copy_from_slice(&text.as_bytes()[..n]);
    *len = n as u32;
}

fn read(buffer: &[u8], len: u32) -> String {
    String::from_utf8_lossy(&buffer[..len as usize]).into_owned()
}

#[pgrx::pg_extern]
fn test_list() -> pgrx::iter::TableIterator<'static, (pgrx::name!(path, String), pgrx::name!(migrations, String), pgrx::name!(ignored, bool))> {
    let mut tests: Vec<_> = sqlx::testing::tests()
        .map(|t| {
            let migrations = match t.migrations {
                sqlx::testing::Migrations::Default => "default".to_owned(),
                sqlx::testing::Migrations::None => "none".to_owned(),
                sqlx::testing::Migrations::Path(path) => path.to_owned(),
            };
            (t.path.to_owned(), migrations, t.ignored)
        })
        .collect();
    tests.sort();
    pgrx::iter::TableIterator::new(tests)
}

/// Runs the test `path`, or applies upstream's migrations when `path` is
/// [`TEMPLATE`], and returns `ok` or why it failed.
#[pgrx::pg_extern]
fn test_run(path: &str) -> String {
    let size = std::mem::size_of::<Exchange>();
    // SAFETY: a segment owned by the current resource owner, read before the
    // function returns.
    let (segment, exchange) = unsafe {
        let segment = pg_sys::dsm_create(size, 0);
        let exchange = &mut *pg_sys::dsm_segment_address(segment).cast::<Exchange>();
        (segment, exchange)
    };
    exchange.output_len = 0;
    write(&mut exchange.input, &mut exchange.input_len, path);
    // SAFETY: plain reads of backend state.
    let (database, user, pid, handle) = unsafe {
        (pg_sys::MyDatabaseId, pg_sys::GetUserId(), pg_sys::MyProcPid, pg_sys::dsm_segment_handle(segment))
    };
    let worker = BackgroundWorkerBuilder::new("pg_lakekeeper upstream test")
        .set_type("pg_lakekeeper upstream test")
        .set_library("pg_lakekeeper")
        .set_function("pglakekeeper_test_main")
        .enable_spi_access()
        .set_restart_time(None)
        .set_argument(Some(pg_sys::Datum::from(handle)))
        .set_extra(&format!("{} {}", database.to_u32(), user.to_u32()))
        .set_notify_pid(pid)
        .load_dynamic()
        .unwrap_or_else(|_| pgrx::error!("cannot start a background worker; raise max_worker_processes"));
    if let Err(status) = worker.wait_for_shutdown() {
        pgrx::error!("the test worker did not finish: {status:?}");
    }
    let outcome = read(&exchange.output, exchange.output_len);
    // SAFETY: the worker has exited; nothing else uses the segment.
    unsafe { pg_sys::dsm_detach(segment) };
    if outcome.is_empty() { "the test worker exited without an outcome".to_owned() } else { outcome }
}

#[pg_guard]
#[unsafe(no_mangle)]
pub extern "C-unwind" fn pglakekeeper_test_main(arg: pg_sys::Datum) {
    BackgroundWorker::attach_signal_handlers(SignalWakeFlags::SIGTERM);
    let ids: Vec<u32> = BackgroundWorker::get_extra().split(' ').filter_map(|s| s.parse().ok()).collect();
    let [database, user] = ids[..] else { pgrx::error!("malformed worker arguments") };
    BackgroundWorker::connect_worker_to_spi_by_oid(Some(pg_sys::Oid::from(database)), Some(pg_sys::Oid::from(user)));
    // SAFETY: the handle the launcher passed; it keeps the segment until we exit.
    let exchange = unsafe {
        let segment = pg_sys::dsm_attach(arg.value() as pg_sys::dsm_handle);
        if segment.is_null() {
            return;
        }
        &mut *pg_sys::dsm_segment_address(segment).cast::<Exchange>()
    };
    let path = read(&exchange.input, exchange.input_len);
    let outcome = run(&path);
    write(&mut exchange.output, &mut exchange.output_len, &outcome);
}

fn run(path: &str) -> String {
    BackgroundWorker::transaction(|| crate::worker::set_session("public"));
    let runtime = match crate::runtime() {
        Ok(runtime) => runtime,
        Err(e) => return format!("cannot start the runtime: {e}"),
    };
    if let Err(e) = engine::own(None) {
        return e.message;
    }
    let result = catch_unwind(AssertUnwindSafe(|| {
        runtime.block_on(async {
            let pool = sqlx::PgPool::new();
            if path == TEMPLATE {
                return migrate(&pool).await;
            }
            let Some(test) = sqlx::testing::tests().find(|t| t.path == path) else {
                return Err(format!("no test {path}"));
            };
            tokio::time::timeout(TIMEOUT, (test.run)(pool)).await.map_err(|_| format!("timed out after {TIMEOUT:?}"))
        })
    }));
    let outcome = match result {
        Ok(Ok(())) => engine::finish_unit().map(|()| "ok".to_owned()).unwrap_or_else(|e| e.message),
        Ok(Err(e)) => e,
        Err(panic) => panic
            .downcast_ref::<String>()
            .cloned()
            .or_else(|| panic.downcast_ref::<&str>().map(|s| (*s).to_owned()))
            .unwrap_or_else(|| "the test panicked".to_owned()),
    };
    engine::abandon();
    outcome
}

/// Applies upstream's migrations as its tests' migrator does: each in a
/// transaction of its own, recorded in `_sqlx_migrations`.
async fn migrate(pool: &sqlx::PgPool) -> Result<(), String> {
    let migrator = sqlx::migrate!("upstream/crates/lakekeeper-storage-postgres/migrations");
    let mut conn = pool.acquire().await.map_err(|e| e.to_string())?;
    conn.ensure_migrations_table("_sqlx_migrations").await.map_err(|e| e.to_string())?;
    for migration in migrator.iter().filter(|m| !m.migration_type.is_down_migration()) {
        conn.apply("_sqlx_migrations", migration).await.map_err(|e| e.to_string())?;
    }
    Ok(())
}

/// Two tokio tasks of one worker open transactions that write and stay open
/// across an await: the second waits for the first to end, as it would wait for
/// a lock in a second session, rather than overlap it in the worker's one session.
async fn transactions_of_two_tasks_take_turns(pool: sqlx::PgPool) {
    sqlx::raw_sql("CREATE TABLE pgl_turn (n int)").execute(&pool).await.unwrap();
    let write = |n: i32| {
        let pool = pool.clone();
        async move {
            let mut tx = pool.begin().await.unwrap();
            sqlx::query("INSERT INTO pgl_turn VALUES ($1)").bind(n).execute(&mut *tx).await.unwrap();
            tokio::task::yield_now().await;
            tx.commit().await.unwrap();
        }
    };
    let (first, second) = tokio::join!(tokio::spawn(write(1)), tokio::spawn(write(2)));
    first.unwrap();
    second.unwrap();
    let rows: i64 = sqlx::query_scalar("SELECT count(*) FROM pgl_turn").fetch_one(&pool).await.unwrap();
    assert_eq!(rows, 2);
}

sqlx::__private::inventory::submit! {
    sqlx::testing::Test {
        path: "pg_lakekeeper::harness::transactions_of_two_tasks_take_turns",
        migrations: sqlx::testing::Migrations::None,
        ignored: false,
        run: |pool| Box::pin(transactions_of_two_tasks_take_turns(pool)),
    }
}
