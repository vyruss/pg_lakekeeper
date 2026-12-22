//! `request`: one REST request answered inside the caller's transaction.
//!
//! The request runs through Lakekeeper's own router and handlers, and every
//! statement they issue runs through SPI in the caller's backend and transaction,
//! in the engine's joined mode. The caller's settings are left as they were: the
//! settings Lakekeeper's SQL needs are set for the length of the call only.

use std::{
    ffi::{CString, c_int},
    sync::{Mutex, OnceLock},
    time::Duration,
};

use lakekeeper::{
    axum::{
        Router,
        body::{Body, to_bytes},
        http::{HeaderName, HeaderValue, Method, Request},
    },
    service::endpoint_statistics::EndpointStatisticsMessage,
    tower::ServiceExt as _,
};
use pgrx::{JsonB, IntoDatum, pg_guard, pg_sys};

use crate::{
    catalog::{self, Serving},
    engine,
};

/// How long the runtime runs before the backend checks for a cancel or a timeout.
const SLICE: Duration = Duration::from_millis(100);

/// The router, built on the first call of the backend, with the receiver of its
/// statistics channel.
static API: OnceLock<(Router, Mutex<Option<tokio::sync::mpsc::Receiver<EndpointStatisticsMessage>>>)> =
    OnceLock::new();

/// The runtime every call of the backend runs on. The router keeps clients, such
/// as OpenFGA's, whose connections belong to the runtime they were made on.
static RUNTIME: OnceLock<tokio::runtime::Runtime> = OnceLock::new();

crate::v1!(pg_finfo_pglakekeeper_request);

/// The SQL function `request(method, path, body, headers, latest)`.
///
/// It may be called from a thread other than the backend's main thread, provided
/// no other thread runs PostgreSQL code in the backend while it runs.
#[pg_guard(unsafe_entry_thread)]
#[unsafe(no_mangle)]
pub unsafe extern "C-unwind" fn pglakekeeper_request(fcinfo: pg_sys::FunctionCallInfo) -> pg_sys::Datum {
    // SAFETY: PostgreSQL calls this with the arguments the SQL declaration gives.
    let (method, path, body, headers, latest) = unsafe {
        (
            pgrx::pg_getarg::<String>(fcinfo, 0),
            pgrx::pg_getarg::<String>(fcinfo, 1),
            pgrx::pg_getarg::<JsonB>(fcinfo, 2),
            pgrx::pg_getarg::<JsonB>(fcinfo, 3),
            pgrx::pg_getarg::<bool>(fcinfo, 4).unwrap_or(false),
        )
    };
    let (Some(method), Some(path)) = (method, path) else {
        pgrx::error!("method and path must not be null");
    };
    let (status, response_headers, response_body) = request(&method, &path, body, headers, latest);
    // SAFETY: as above; the result type is the composite the declaration names.
    unsafe { composite(fcinfo, status, response_headers, response_body) }
}

fn request(
    method: &str,
    path: &str,
    body: Option<JsonB>,
    headers: Option<JsonB>,
    latest: bool,
) -> (i32, serde_json::Value, Option<serde_json::Value>) {
    let method = Method::from_bytes(method.to_ascii_uppercase().as_bytes())
        .unwrap_or_else(|_| pgrx::error!("invalid HTTP method: {method}"));
    let reads = method == Method::GET || method == Method::HEAD;
    let request = build_request(&method, path, body, headers);
    let result = joined(
        reads && !latest,
        latest,
        async move {
            let router = router().await?;
            let response = router.oneshot(request).await.map_err(|e| e.to_string())?;
            let status = response.status().as_u16();
            let headers = response
                .headers()
                .iter()
                .map(|(k, v)| (k.as_str().to_owned(), serde_json::Value::String(v.to_str().unwrap_or_default().to_owned())))
                .collect::<serde_json::Map<_, _>>();
            let bytes = to_bytes(response.into_body(), usize::MAX).await.map_err(|e| e.to_string())?;
            let body: Option<serde_json::Value> = (!bytes.is_empty()).then(|| {
                serde_json::from_slice(&bytes)
                    .unwrap_or_else(|_| serde_json::Value::String(String::from_utf8_lossy(&bytes).into_owned()))
            });
            Ok::<_, String>((status, headers, body))
        },
        |result| {
            result.as_ref().ok().map(|(status, _, body)| {
                format!("HTTP {status}: {}", body.as_ref().map(serde_json::Value::to_string).unwrap_or_default())
            })
        },
    );
    let (status, headers, body) = result.unwrap_or_else(|e| pgrx::error!("the catalog request failed: {e}"));
    // A refused write raises, as a statement that fails does, so that the caller's own
    // writes never commit without it.
    if !reads && status >= 400 {
        pgrx::ereport!(
            ERROR,
            pgrx::PgSqlErrorCode::ERRCODE_TRANSACTION_ROLLBACK,
            format!("the catalog refused the request: HTTP {status}"),
            body.unwrap_or_default().to_string()
        );
    }
    (i32::from(status), serde_json::Value::Object(headers), body)
}

/// Runs `work` inside the caller's transaction, in the engine's joined mode and
/// with Lakekeeper's settings, and leaves the caller's settings as they were.
///
/// Raises the error a statement raised, with all its fields, so that the
/// caller's transaction aborts as it would had the caller run the statement.
/// Raises a transaction rollback error, detailed by `detail`, when the work left
/// the transaction in a state its own code had rolled back.
pub fn joined<T>(
    reads_at_statement_snapshot: bool,
    latest: bool,
    work: impl Future<Output = T>,
    detail: impl FnOnce(&T) -> Option<String>,
) -> T {
    check_session();
    crate::log_to_server();
    let schema = crate::lakekeeper_schema();
    // SAFETY: GUC calls on the backend's active thread, inside its transaction.
    let nest = unsafe { pg_sys::NewGUCNestLevel() };
    pin_settings(&schema);
    engine::join(reads_at_statement_snapshot, latest);
    let output = drive(runtime(), with_spawned(work));
    drain_statistics();
    let outcome = engine::leave();
    if let Some(edata) = outcome.caught {
        // SAFETY: the copy of the error a statement raised; re-raising it aborts the
        // caller's transaction, which is the only way out after a caught error.
        unsafe { pg_sys::ReThrowError(edata) };
    }
    if let Some(reason) = outcome.doomed {
        let detail = detail(&output).unwrap_or_default();
        pgrx::ereport!(
            ERROR,
            pgrx::PgSqlErrorCode::ERRCODE_TRANSACTION_ROLLBACK,
            format!("the catalog call cannot be part of this transaction: {reason}"),
            detail
        );
    }
    if outcome.wrote {
        fire_deferred_triggers(&schema);
    }
    // SAFETY: rolls back every setting changed since the nest level began.
    unsafe { pg_sys::AtEOXact_GUC(false, nest) };
    output
}

/// Refuses a session the catalog cannot run in.
fn check_session() {
    // SAFETY: plain reads of backend state.
    let (encoding, role) = unsafe { (pg_sys::GetDatabaseEncoding(), pg_sys::SessionReplicationRole) };
    if encoding != pg_sys::pg_enc::PG_UTF8 as c_int {
        pgrx::error!("the catalog needs a database with UTF8 encoding");
    }
    if role != pg_sys::SESSION_REPLICATION_ROLE_ORIGIN as c_int {
        pgrx::error!("the catalog cannot be changed while session_replication_role is not origin");
    }
    if let Err(e) = catalog::check_configuration() {
        pgrx::error!("{e}; load pg_lakekeeper through shared_preload_libraries");
    }
}

/// Sets Lakekeeper's settings for the current GUC nest level.
fn pin_settings(schema: &str) {
    for (name, value) in catalog::settings(schema) {
        let (Ok(name), Ok(value)) = (CString::new(name), CString::new(value)) else {
            pgrx::error!("the setting {name} contains a NUL byte");
        };
        // SAFETY: setting a GUC for the current nest level.
        unsafe {
            pg_sys::set_config_option(
                name.as_ptr(),
                value.as_ptr(),
                pg_sys::GucContext::PGC_USERSET,
                pg_sys::GucSource::PGC_S_SESSION,
                pg_sys::GucAction::GUC_ACTION_SAVE,
                true,
                0,
                false,
            );
        }
    }
}

fn build_request(method: &Method, path: &str, body: Option<JsonB>, headers: Option<JsonB>) -> Request<Body> {
    let mut request = Request::builder().method(method.clone()).uri(path);
    if let Some(JsonB(serde_json::Value::Object(headers))) = headers {
        for (name, value) in headers {
            let Some(value) = value.as_str() else {
                pgrx::error!("header {name} must be a string");
            };
            let name = HeaderName::from_bytes(name.as_bytes()).unwrap_or_else(|_| pgrx::error!("invalid header name: {name}"));
            let value = HeaderValue::from_str(value).unwrap_or_else(|_| pgrx::error!("invalid value for header {name}"));
            request = request.header(name, value);
        }
    }
    let has_host = request.headers_ref().is_some_and(|h| h.contains_key("host"));
    if !has_host {
        request = request.header("host", crate::host());
    }
    let body = match body {
        Some(JsonB(value)) => {
            request = request.header("content-type", "application/json");
            Body::from(value.to_string())
        }
        None => Body::empty(),
    };
    request.body(body).unwrap_or_else(|e| pgrx::error!("invalid request: {e}"))
}

async fn router() -> Result<Router, String> {
    if let Some((router, _)) = API.get() {
        return Ok(router.clone());
    }
    let (catalog, secrets) = catalog::state();
    let api = catalog::api(catalog, secrets, Serving::InSession).await?;
    let router = api.router.clone();
    let _ = API.set((api.router, Mutex::new(api.statistics)));
    Ok(router)
}

fn runtime() -> &'static tokio::runtime::Runtime {
    if let Some(runtime) = RUNTIME.get() {
        return runtime;
    }
    let runtime = crate::runtime().unwrap_or_else(|e| pgrx::error!("cannot start the runtime: {e}"));
    RUNTIME.get_or_init(|| runtime)
}

/// Runs `work`, then the tasks it spawned, such as the dispatch of its audit records: on the
/// single-threaded runtime a spawned task runs only while a call drives it. Each `yield_now`
/// lets the scheduler run every ready task, so the drain ends at the first pass that leaves
/// no fewer tasks alive.
async fn with_spawned<T>(work: impl Future<Output = T>) -> T {
    let output = work.await;
    let metrics = tokio::runtime::Handle::current().metrics();
    loop {
        let alive = metrics.num_alive_tasks();
        tokio::task::yield_now().await;
        if metrics.num_alive_tasks() >= alive {
            return output;
        }
    }
}

/// Drops the endpoint statistics of the calls, which nothing records in session.
fn drain_statistics() {
    if let Some((_, receiver)) = API.get() {
        let mut receiver = receiver.lock().unwrap_or_else(std::sync::PoisonError::into_inner);
        while receiver.as_mut().is_some_and(|r| r.try_recv().is_ok()) {}
    }
}

/// Runs `future` to completion, checking for a cancel or a timeout between slices.
fn drive<T>(runtime: &tokio::runtime::Runtime, future: impl Future<Output = T>) -> T {
    let mut future = std::pin::pin!(future);
    loop {
        if let Ok(done) = runtime.block_on(async { tokio::time::timeout(SLICE, &mut future).await }) {
            return done;
        }
        // SAFETY: a read of the flag the signal handlers set.
        if unsafe { pg_sys::InterruptPending } != 0 {
            // An interrupt that raises ends the call, so the engine leaves it first;
            // one that does not, such as a client connection check, lets it go on.
            pgrx::PgTryBuilder::new(|| {
                pgrx::check_for_interrupts!();
            })
                .catch_others(|cause| {
                    engine::leave();
                    cause.rethrow()
                })
                .execute();
        }
    }
}

/// Fires the pending events of the constraint triggers Lakekeeper defines on the
/// catalog's tables now, under the call's settings, rather than at the caller's
/// commit. The internal triggers of a deferrable foreign key or unique constraint
/// are left to the caller's commit.
fn fire_deferred_triggers(schema: &str) {
    let names = pgrx::Spi::connect(|client| -> Result<Vec<String>, pgrx::spi::Error> {
        client
            .select(
                "SELECT format('%I.%I', n.nspname, t.tgname)
                   FROM pg_catalog.pg_trigger t
                   JOIN pg_catalog.pg_class c ON c.oid = t.tgrelid
                   JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
                  WHERE t.tgdeferrable AND t.tginitdeferred AND NOT t.tgisinternal AND n.nspname = $1",
                None,
                &[schema.into()],
            )?
            .map(|row| row.get::<String>(1).map(Option::unwrap_or_default))
            .collect::<Result<_, _>>()
    })
    .unwrap_or_else(|e| pgrx::error!("cannot list the catalog's deferred triggers: {e}"));
    if names.is_empty() {
        return;
    }
    let list = names.join(", ");
    pgrx::Spi::run(&format!("SET CONSTRAINTS {list} IMMEDIATE"))
        .and_then(|()| pgrx::Spi::run(&format!("SET CONSTRAINTS {list} DEFERRED")))
        .unwrap_or_else(|e| pgrx::error!("cannot fire the catalog's deferred triggers: {e}"));
}

/// The `response` composite: status, headers and body.
unsafe fn composite(
    fcinfo: pg_sys::FunctionCallInfo,
    status: i32,
    headers: serde_json::Value,
    body: Option<serde_json::Value>,
) -> pg_sys::Datum {
    // SAFETY: the function is declared to return a composite type.
    unsafe {
        let mut tupdesc: pg_sys::TupleDesc = std::ptr::null_mut();
        if pg_sys::get_call_result_type(fcinfo, std::ptr::null_mut(), &mut tupdesc)
            != pg_sys::TypeFuncClass::TYPEFUNC_COMPOSITE
        {
            pgrx::error!("request must return a composite type");
        }
        let tupdesc = pg_sys::BlessTupleDesc(tupdesc);
        let body = body.map(JsonB).and_then(IntoDatum::into_datum);
        let mut nulls = [false, false, body.is_none()];
        let mut values = [
            pg_sys::Datum::from(status),
            JsonB(headers).into_datum().unwrap_or_else(|| pgrx::error!("cannot convert the response headers")),
            body.unwrap_or(pg_sys::Datum::from(0)),
        ];
        let tuple = pg_sys::heap_form_tuple(tupdesc, values.as_mut_ptr(), nulls.as_mut_ptr());
        pg_sys::HeapTupleHeaderGetDatum((*tuple).t_data)
    }
}
