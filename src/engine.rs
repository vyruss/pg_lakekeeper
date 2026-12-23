//! Runs the catalog's statements in the calling backend, through SPI.
//!
//! Lakekeeper's PostgreSQL backend, built over `sqlx-spi`, hands every
//! statement to the engine installed here. Values cross in PostgreSQL's binary
//! format and are turned into datums by each type's receive and send functions.
//!
//! The engine works in one of two modes, set by whoever runs Lakekeeper's code:
//!
//! - **Joined**, for a call inside a caller's transaction. The engine never ends
//!   that transaction. A logical transaction that rolls back after writing, or a
//!   statement that fails, makes the call fail, and the call re-raises the
//!   original error so that the caller's transaction aborts. After a failed
//!   statement the engine makes no PostgreSQL call until the error is re-raised.
//! - **Owned**, for a background worker. The engine starts and ends the backend's
//!   transactions: the backend's transaction commits when no open logical
//!   transaction has run a statement, a statement outside any logical
//!   transaction runs in a transaction of its own, and a savepoint is a
//!   subtransaction. Logical transactions may overlap while at most one of them
//!   has written.

use std::{
    collections::{HashMap, VecDeque},
    ffi::{CStr, CString, c_char, c_int},
    panic::AssertUnwindSafe,
    sync::{LazyLock, Mutex, MutexGuard},
};

use sqlx::{Column, DbError, Engine, Output, Param, TxId, postgres::PgSeverity};
use pgrx::{PgTryBuilder, pg_sys, pg_sys::panic::CaughtError};

/// The engine every Lakekeeper statement of this process runs on.
pub static ENGINE: SpiEngine = SpiEngine;

/// The most prepared statements kept per backend, as sqlx keeps per connection.
const PLAN_CACHE_SIZE: usize = 100;

pub struct SpiEngine;

/// How the backend's transaction is used; see the module documentation.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Mode {
    Joined {
        /// Reads run at the caller's statement snapshot, as for a GET or HEAD
        /// request that did not ask for the latest committed state.
        reads_at_statement_snapshot: bool,
        /// Every statement runs at the latest committed state.
        latest: bool,
    },
    Owned,
}

/// A logical transaction or savepoint opened by Lakekeeper's code.
#[derive(Debug, Default)]
struct Logical {
    parent: Option<u64>,
    /// Opened read-only, or a savepoint of one.
    read_only: bool,
    /// Has run a statement, or opened a savepoint. Until then it holds nothing in
    /// the backend, as a client's `BEGIN` holds nothing before its first query.
    ran: bool,
    wrote: bool,
    failed: bool,
    /// Owned mode: failed because a statement of its own failed, so that its
    /// commit is a rollback, as PostgreSQL's `COMMIT` of a failed block is.
    own_error: bool,
    /// In owned mode, the subtransaction a savepoint opened.
    subxact: Option<Subxact>,
}

/// A subtransaction the engine opened, with the memory context and resource
/// owner to return to when it ends.
#[derive(Debug, Clone, Copy)]
struct Subxact {
    id: pg_sys::SubTransactionId,
    context: SendPtr<pg_sys::MemoryContextData>,
    owner: SendPtr<pg_sys::ResourceOwnerData>,
}

impl Subxact {
    /// Opens a subtransaction of the current transaction.
    ///
    /// # Safety
    /// Inside a transaction, outside any SPI connection.
    unsafe fn begin() -> Self {
        // SAFETY: as the caller guarantees.
        unsafe {
            let (context, owner) = (pg_sys::CurrentMemoryContext, pg_sys::CurrentResourceOwner);
            pg_sys::BeginInternalSubTransaction(std::ptr::null());
            pg_sys::CurrentMemoryContext = context;
            Self { id: pg_sys::GetCurrentSubTransactionId(), context: SendPtr(context), owner: SendPtr(owner) }
        }
    }

    /// Whether this is the innermost open subtransaction, the only one that can end.
    fn is_current(&self) -> bool {
        // SAFETY: a read of the backend's transaction state.
        unsafe { pg_sys::GetCurrentSubTransactionId() == self.id }
    }

    /// Releases or rolls back the subtransaction, which must be the current one.
    ///
    /// # Safety
    /// As for [`Self::begin`], and [`Self::is_current`] holds.
    unsafe fn end(self, commit: bool) {
        // SAFETY: as the caller guarantees.
        unsafe {
            if commit {
                pg_sys::ReleaseCurrentSubTransaction();
            } else {
                pg_sys::RollbackAndReleaseCurrentSubTransaction();
            }
            pg_sys::CurrentMemoryContext = self.context.0;
            pg_sys::CurrentResourceOwner = self.owner.0;
        }
    }
}

/// A pointer kept between calls. The engine runs on one thread at a time, the
/// one that drives the backend, and so do the pointers it keeps.
#[derive(Debug, Clone, Copy)]
struct SendPtr<T>(*mut T);

// SAFETY: see `SendPtr`; the pointers are only dereferenced by the backend's
// active thread, under the state lock.
unsafe impl<T> Send for SendPtr<T> {}

#[derive(Default)]
struct State {
    mode: Option<Mode>,
    next_tx: u64,
    open: HashMap<u64, Logical>,
    /// Owned mode: a backend transaction is open.
    backend_open: bool,
    /// Owned mode: the snapshot each backend transaction imports.
    snapshot: Option<CString>,
    /// Joined mode: the error a statement raised, kept for the re-raise.
    caught: Option<SendPtr<pg_sys::ErrorData>>,
    /// Joined mode: why the call cannot let the caller's transaction continue.
    doomed: Option<String>,
    /// Joined mode: some statement of the call wrote.
    wrote: bool,
    /// Owned mode: a logical transaction that wrote has committed, and its work
    /// waits in the backend transaction for the others to end.
    committed_pending: bool,
    /// Owned mode: such work was rolled back with the backend transaction.
    lost: bool,
    plans: PlanCache,
}

static STATE: LazyLock<Mutex<State>> = LazyLock::new(Mutex::default);

fn state() -> MutexGuard<'static, State> {
    STATE.lock().unwrap_or_else(std::sync::PoisonError::into_inner)
}

/// What a joined call leaves behind; see [`leave`].
pub struct Outcome {
    /// The error a statement raised, to be re-raised with all its fields.
    pub caught: Option<*mut pg_sys::ErrorData>,
    /// Why the caller's transaction cannot continue, when no statement failed.
    pub doomed: Option<String>,
    /// Whether any statement of the call wrote.
    pub wrote: bool,
}

/// Starts a joined call.
pub fn join(reads_at_statement_snapshot: bool, latest: bool) {
    let mut s = state();
    s.mode = Some(Mode::Joined { reads_at_statement_snapshot, latest });
    s.open.clear();
    s.caught = None;
    s.doomed = None;
    s.wrote = false;
}

/// Ends a joined call, and reports how it went.
pub fn leave() -> Outcome {
    let mut s = state();
    s.mode = None;
    let left_open = s.open.drain().any(|(_, l)| l.wrote);
    if left_open && s.doomed.is_none() {
        s.doomed = Some("a catalog transaction that wrote was left open".into());
    }
    Outcome { caught: s.caught.take().map(|p| p.0), doomed: s.doomed.take(), wrote: s.wrote }
}

/// Starts a unit of work in owned mode: a worker's request, a migration run or a
/// test. `snapshot` is imported into each backend transaction the unit starts;
/// the first is started here, so that a snapshot that cannot be imported is
/// refused before the unit runs.
///
/// # Errors
/// If `snapshot` cannot be imported.
pub fn own(snapshot: Option<CString>) -> Result<(), Box<DbError>> {
    let mut s = state();
    s.mode = Some(Mode::Owned);
    s.open.clear();
    s.committed_pending = false;
    s.lost = false;
    let named = snapshot.is_some();
    s.snapshot = snapshot;
    if named { start_backend(&mut s) } else { Ok(()) }
}

/// Takes the report that the work of a logical transaction whose commit succeeded
/// was rolled back with the backend transaction, for a process whose work is not
/// divided into units.
pub fn take_lost() -> bool {
    std::mem::take(&mut state().lost)
}

/// Ends a unit of work in owned mode that did not finish, rolling back what it
/// left open.
pub fn abandon() {
    let mut s = state();
    s.open.clear();
    s.snapshot = None;
    if s.backend_open {
        abort_backend(&mut s);
    }
}

/// Ends a unit of work in owned mode: commits what is left open, or rolls it back
/// when a logical transaction that wrote is still open.
///
/// # Errors
/// If the commit fails, or if the work of a logical transaction whose commit
/// succeeded was rolled back with the backend transaction it shared.
pub fn finish_unit() -> Result<(), Box<DbError>> {
    let mut s = state();
    // A subtransaction still open would keep the commit from reaching the
    // transaction, so that also rolls back.
    let unfinished_write = s.open.values().any(|l| l.wrote || l.subxact.is_some());
    s.open.clear();
    s.snapshot = None;
    if s.backend_open {
        if unfinished_write {
            abort_backend(&mut s);
        } else {
            commit_backend(&mut s)?;
        }
    }
    if std::mem::take(&mut s.lost) {
        return Err(synthesized(
            "40003",
            "a committed catalog transaction was rolled back with another one that failed in the same session",
        ));
    }
    Ok(())
}

/// The text of a statement, which PostgreSQL takes NUL-terminated.
fn statement_text(sql: &str) -> Result<CString, Box<DbError>> {
    CString::new(sql).map_err(|_| synthesized("22021", "the statement text contains a NUL byte"))
}

fn synthesized(code: &str, message: &str) -> Box<DbError> {
    Box::new(DbError::new(code, message))
}

fn in_failed_transaction() -> Box<DbError> {
    synthesized(
        "25P02",
        "current transaction is aborted, commands ignored until end of transaction block",
    )
}

/// Copies the error on PostgreSQL's error stack into a [`DbError`].
///
/// # Safety
/// Must run inside a catch handler, with the error still on the stack.
unsafe fn copy_error() -> (Box<DbError>, *mut pg_sys::ErrorData) {
    // SAFETY: the caller guarantees an error is on the stack and that the current
    // memory context is not `ErrorContext`, which pgrx restores before the handler.
    let edata = unsafe { pg_sys::CopyErrorData() };
    // SAFETY: the copy just made, which nothing else holds yet.
    let e = unsafe { &*edata };
    let text = |p: *mut c_char| {
        // SAFETY: the fields of a copied `ErrorData` are NUL-terminated or null.
        (!p.is_null()).then(|| unsafe { CStr::from_ptr(p) }.to_string_lossy().into_owned())
    };
    let code = (0..5)
        .map(|i| char::from(b'0' + ((e.sqlerrcode >> (6 * i)) & 0x3f) as u8))
        .collect::<String>();
    let severity = if e.elevel >= pg_sys::PANIC as c_int {
        PgSeverity::Panic
    } else if e.elevel >= pg_sys::FATAL as c_int {
        PgSeverity::Fatal
    } else {
        PgSeverity::Error
    };
    let error = DbError {
        severity,
        code,
        message: text(e.message).unwrap_or_default(),
        detail: text(e.detail),
        hint: text(e.hint),
        schema: text(e.schema_name),
        table: text(e.table_name),
        column: text(e.column_name),
        constraint: text(e.constraint_name),
    };
    (Box::new(error), edata)
}

/// Runs `f`, which calls PostgreSQL, catching an ERROR it raises. On an error,
/// `recover` runs inside the catch handler, as PostgreSQL requires, with the
/// error still on the stack and a copy of it to free. A `recover` that takes the
/// state lock must not be passed by a caller that holds it.
///
/// Anything else that unwinds, such as a Rust panic, is not caught.
fn guarded<T>(f: impl FnOnce() -> T, recover: impl FnOnce(*mut pg_sys::ErrorData)) -> Result<T, Box<DbError>> {
    let mut recover = AssertUnwindSafe(Some(recover));
    PgTryBuilder::new(AssertUnwindSafe(|| Ok(f())))
        .catch_others(move |cause| {
            if !matches!(cause, CaughtError::PostgresError(_)) {
                cause.rethrow();
            }
            // SAFETY: inside the catch handler, with the error on the stack.
            let (error, edata) = unsafe { copy_error() };
            if let Some(recover) = recover.take() {
                recover(edata);
            }
            Err(error)
        })
        .execute()
}

/// A `recover` for [`guarded`] that frees the copy and fails every open logical
/// transaction.
fn fail_all_on_error(edata: *mut pg_sys::ErrorData) {
    // SAFETY: the copy `guarded` made, used by nothing else.
    unsafe { pg_sys::FreeErrorData(edata) };
    fail_all(&mut state());
}

// Owned mode: the backend transaction and its recovery.

fn start_backend(s: &mut State) -> Result<(), Box<DbError>> {
    if s.backend_open {
        return Ok(());
    }
    let snapshot = s.snapshot.clone();
    let started = guarded(
        // SAFETY: no transaction is open, and `snapshot` outlives the call.
        || unsafe {
            pg_sys::SetCurrentStatementStartTimestamp();
            pg_sys::StartTransactionCommand();
            if let Some(id) = &snapshot {
                pg_sys::XactIsoLevel = pg_sys::XACT_REPEATABLE_READ as c_int;
                pg_sys::ImportSnapshot(id.as_ptr());
            }
            pg_sys::PushActiveSnapshot(pg_sys::GetTransactionSnapshot());
        },
        // SAFETY: the copy `guarded` made, then the end of the transaction that failed to start.
        |edata| unsafe {
            pg_sys::FreeErrorData(edata);
            pg_sys::AbortOutOfAnyTransaction();
        },
    );
    s.backend_open = started.is_ok();
    started
}

fn commit_backend(s: &mut State) -> Result<(), Box<DbError>> {
    s.backend_open = false;
    let committed = guarded(
        // SAFETY: ends the transaction `start_backend` opened, with its snapshot on top.
        || unsafe {
            pg_sys::PopActiveSnapshot();
            pg_sys::CommitTransactionCommand();
        },
        // SAFETY: the copy `guarded` made, then the end of the transaction that failed to commit.
        |edata| unsafe {
            pg_sys::FreeErrorData(edata);
            pg_sys::AbortOutOfAnyTransaction();
        },
    );
    s.lost |= committed.is_err() && s.committed_pending;
    s.committed_pending = false;
    committed
}

fn abort_backend(s: &mut State) {
    s.backend_open = false;
    s.lost |= s.committed_pending;
    s.committed_pending = false;
    // SAFETY: aborting every open subtransaction and the transaction is how
    // PostgreSQL leaves a transaction it cannot finish.
    unsafe { pg_sys::AbortOutOfAnyTransaction() };
}

/// The innermost open owned savepoint that `tx` belongs to.
fn innermost_subxact(s: &State, tx: Option<u64>) -> Option<u64> {
    let mut at = tx;
    while let Some(id) = at {
        let l = s.open.get(&id)?;
        if l.subxact.is_some() {
            return Some(id);
        }
        at = l.parent;
    }
    None
}

/// After a statement of `tx` failed in owned mode: rolls back the innermost
/// savepoint it ran in, or the whole backend transaction.
fn recover_owned(s: &mut State, tx: Option<u64>) {
    let innermost = innermost_subxact(s, tx).and_then(|id| s.open.get_mut(&id));
    if let Some(l) = innermost
        && let Some(sub) = l.subxact.filter(Subxact::is_current)
    {
        l.failed = true;
        l.own_error = l.parent.is_none();
        l.subxact = None;
        // SAFETY: the failed statement ran inside this subtransaction, the current one.
        unsafe { sub.end(false) };
    } else {
        if let Some(root) = tx.map(|id| root(s, id))
            && let Some(l) = s.open.get_mut(&root)
        {
            l.own_error = true;
        }
        fail_all(s);
    }
}

/// The top-level logical transaction `id` belongs to.
fn root(s: &State, mut id: u64) -> u64 {
    while let Some(parent) = s.open.get(&id).and_then(|l| l.parent) {
        id = parent;
    }
    id
}

/// Marks `tx` and its parents as having run a statement.
fn mark_ran(s: &mut State, tx: Option<u64>) {
    let mut at = tx;
    while let Some(l) = at.and_then(|id| s.open.get_mut(&id)) {
        l.ran = true;
        at = l.parent;
    }
}

/// Rolls back the backend transaction, failing every open logical transaction.
fn fail_all(s: &mut State) {
    for l in s.open.values_mut() {
        l.failed = true;
        l.subxact = None;
    }
    abort_backend(s);
}

/// Owned mode: the top-level logical transaction of `id`, when its first statement
/// is about to run while the backend transaction holds work a logical transaction
/// committed. That transaction then runs in a subtransaction of its own, so that
/// its rollback or failure does not undo the committed work.
fn isolation_root(s: &State, id: u64) -> Option<u64> {
    let root = root(s, id);
    let l = s.open.get(&root)?;
    (!l.ran && l.subxact.is_none() && s.committed_pending).then_some(root)
}

/// `TopSubTransactionId` of PostgreSQL's `access/xact.h`: the ID of the
/// transaction itself when no subtransaction is open.
const TOP_SUBTRANSACTION: pg_sys::SubTransactionId = 1;

/// Owned mode: refuses a statement or savepoint of `tx` unless the subtransaction
/// `tx` runs in is the current one. Another logical transaction's subtransaction
/// opened after it would otherwise take its work, and undo it on rollback.
fn check_turn(s: &mut State, tx: u64) -> Result<(), Box<DbError>> {
    let expected = innermost_subxact(s, Some(tx))
        .and_then(|id| s.open.get(&id))
        .and_then(|l| l.subxact)
        .map_or(TOP_SUBTRANSACTION, |sub| sub.id);
    // SAFETY: a read of the backend's transaction state.
    if unsafe { pg_sys::GetCurrentSubTransactionId() } == expected {
        Ok(())
    } else {
        fail_all(s);
        Err(out_of_order())
    }
}

/// Opens the subtransaction [`isolation_root`] asked for.
fn isolate(root: Option<u64>) -> Result<(), Box<DbError>> {
    let Some(root) = root else { return Ok(()) };
    // SAFETY: inside the owned backend transaction, outside any SPI connection.
    let sub = guarded(|| unsafe { Subxact::begin() }, fail_all_on_error)?;
    if let Some(l) = state().open.get_mut(&root) {
        l.subxact = Some(sub);
    }
    Ok(())
}

/// Owned mode: commits the backend transaction once no open logical transaction
/// has run a statement, so that a transaction that ends does not end the ones
/// still holding work in it.
fn settle(s: &mut State) -> Result<(), Box<DbError>> {
    if s.backend_open && !s.open.values().any(|l| l.ran) { commit_backend(s) } else { Ok(()) }
}

/// Owned mode: [`settle`] after the commit of a top-level logical transaction,
/// noting committed work that waits for the others to end.
fn settle_commit(s: &mut State, wrote: bool) -> Result<(), Box<DbError>> {
    settle(s)?;
    s.committed_pending |= wrote && s.backend_open;
    Ok(())
}

fn out_of_order() -> Box<DbError> {
    synthesized(
        "25001",
        "overlapping catalog transactions must run and end in the order their savepoints began",
    )
}

// Plans.

#[derive(Default)]
struct PlanCache {
    order: VecDeque<(String, Vec<u32>)>,
    plans: HashMap<(String, Vec<u32>), Plan>,
}

#[derive(Clone, Copy)]
struct Plan {
    ptr: SendPtr<pg_sys::_SPI_plan>,
    read_only: bool,
    /// One `INSERT`, `UPDATE`, `DELETE` or `MERGE`, or one `SELECT` that locks
    /// rows, with no data-modifying `WITH`: the rows it reports are the rows it
    /// wrote or locked.
    row_level: bool,
}

/// The queries of a prepared plan.
unsafe fn queries(plan: pg_sys::SPIPlanPtr) -> Vec<*mut pg_sys::Query> {
    // SAFETY: `plan` is a valid prepared plan; the lists are PostgreSQL's own.
    unsafe {
        list_ptrs(pg_sys::SPI_plan_get_plan_sources(plan))
            .into_iter()
            .flat_map(|source| list_ptrs((*source.cast::<pg_sys::CachedPlanSource>()).query_list))
            .map(|q| q.cast::<pg_sys::Query>())
            .collect()
    }
}

/// Classifies a prepared plan: whether every query only reads (a `SELECT` with
/// no row locks and no data-modifying `WITH`), and whether it is row-level, as
/// [`Plan::row_level`] says.
unsafe fn classify(plan: pg_sys::SPIPlanPtr) -> (bool, bool) {
    use pg_sys::CmdType::{CMD_DELETE, CMD_INSERT, CMD_MERGE, CMD_SELECT, CMD_UPDATE};
    // SAFETY: the queries of a valid prepared plan.
    let queries = unsafe { queries(plan) };
    // SAFETY: as above.
    let reads = |q: &*mut pg_sys::Query| unsafe {
        (**q).commandType == CMD_SELECT && (**q).rowMarks.is_null() && !(**q).hasModifyingCTE
    };
    let row_level = match queries[..] {
        // SAFETY: as above.
        [q] => unsafe {
            !(*q).hasModifyingCTE
                && (matches!((*q).commandType, CMD_INSERT | CMD_UPDATE | CMD_DELETE | CMD_MERGE)
                    || ((*q).commandType == CMD_SELECT && !(*q).rowMarks.is_null()))
        },
        _ => false,
    };
    (queries.iter().all(reads), row_level)
}

unsafe fn list_ptrs(list: *mut pg_sys::List) -> Vec<*mut std::ffi::c_void> {
    if list.is_null() {
        return Vec::new();
    }
    // SAFETY: a non-null `List` holds `length` cells.
    unsafe { (0..(*list).length as usize).map(|i| (*(*list).elements.add(i)).ptr_value).collect() }
}

/// The prepared plan for `sql` and `oids`, prepared and kept on first use.
unsafe fn plan(s: &mut State, src: &CStr, oids: &[u32]) -> Plan {
    let key = (src.to_string_lossy().into_owned(), oids.to_vec());
    if let Some(plan) = s.plans.plans.get(&key).copied() {
        return plan;
    }
    let mut argtypes: Vec<pg_sys::Oid> = oids.iter().map(|&o| pg_sys::Oid::from(o)).collect();
    // SAFETY: inside an SPI connection; SPI raises an ERROR rather than return null.
    let ptr = unsafe {
        let ptr = pg_sys::SPI_prepare(src.as_ptr(), argtypes.len() as c_int, argtypes.as_mut_ptr());
        pg_sys::SPI_keepplan(ptr);
        ptr
    };
    // SAFETY: a valid prepared plan.
    let (read_only, row_level) = unsafe { classify(ptr) };
    let plan = Plan { ptr: SendPtr(ptr), read_only, row_level };
    if s.plans.order.len() >= PLAN_CACHE_SIZE
        && let Some(evicted) = s.plans.order.pop_front()
        && let Some(old) = s.plans.plans.remove(&evicted)
    {
        // SAFETY: a kept plan no other statement holds.
        unsafe { pg_sys::SPI_freeplan(old.ptr.0) };
    }
    s.plans.order.push_back(key.clone());
    s.plans.plans.insert(key, plan);
    plan
}

// Values.

/// The datum a parameter's binary value receives as, through its type's receive
/// function.
unsafe fn receive(param: &Param) -> (pg_sys::Datum, c_char) {
    let Some(bytes) = &param.value else {
        return (pg_sys::Datum::from(0), b'n' as c_char);
    };
    // SAFETY: inside an SPI connection, on the backend's active thread.
    unsafe {
        let (mut func, mut ioparam) = (pg_sys::Oid::INVALID, pg_sys::Oid::INVALID);
        pg_sys::getTypeBinaryInputInfo(pg_sys::Oid::from(param.oid), &mut func, &mut ioparam);
        let mut finfo = pg_sys::FmgrInfo::default();
        pg_sys::fmgr_info(func, &mut finfo);
        let buf = pg_sys::makeStringInfo();
        pg_sys::appendBinaryStringInfo(buf, bytes.as_ptr().cast(), bytes.len() as c_int);
        let datum = pg_sys::ReceiveFunctionCall(&mut finfo, buf, ioparam, -1);
        // Raises an ERROR if the receive function left bytes unread.
        pg_sys::pq_getmsgend(buf);
        (datum, b' ' as c_char)
    }
}

/// The rows of `SPI_tuptable`, each value sent in binary format.
unsafe fn collect_rows() -> (Vec<Column>, Vec<Vec<Option<Vec<u8>>>>) {
    // SAFETY: called right after an SPI execution, inside its connection.
    unsafe {
        let table = pg_sys::SPI_tuptable;
        if table.is_null() {
            return (Vec::new(), Vec::new());
        }
        let tupdesc = (*table).tupdesc;
        let attributes = pgrx::PgTupleDesc::from_pg_unchecked(tupdesc);
        let natts = attributes.len();
        let mut columns = Vec::with_capacity(natts);
        let mut senders = Vec::with_capacity(natts);
        for attr in attributes.iter() {
            let oid = attr.atttypid;
            columns.push(Column {
                name: CStr::from_ptr(attr.attname.data.as_ptr()).to_string_lossy().into_owned(),
                oid: oid.to_u32(),
            });
            let (mut func, mut varlena) = (pg_sys::Oid::INVALID, false);
            pg_sys::getTypeBinaryOutputInfo(oid, &mut func, &mut varlena);
            let mut finfo = pg_sys::FmgrInfo::default();
            pg_sys::fmgr_info(func, &mut finfo);
            senders.push(finfo);
        }
        let processed = pg_sys::SPI_processed as usize;
        let mut rows = Vec::with_capacity(processed);
        for r in 0..processed {
            let tuple = *(*table).vals.add(r);
            let mut row = Vec::with_capacity(natts);
            for (i, finfo) in senders.iter_mut().enumerate() {
                let mut isnull = false;
                let datum = pg_sys::SPI_getbinval(tuple, tupdesc, (i + 1) as c_int, &mut isnull);
                row.push((!isnull).then(|| {
                    let bytes = pg_sys::SendFunctionCall(finfo, datum);
                    let len = pgrx::varsize_any_exhdr(bytes.cast());
                    std::slice::from_raw_parts(pgrx::vardata_any(bytes.cast()).cast::<u8>(), len).to_vec()
                }));
            }
            rows.push(row);
        }
        (columns, rows)
    }
}

// Statements.

/// `STATEMENT_TIMEOUT` of PostgreSQL's `TimeoutId`, the fourth reason in
/// `utils/timeout.h` in every supported major. pgrx does not bind that header.
const STATEMENT_TIMEOUT: c_int = 3;

unsafe extern "C-unwind" {
    fn enable_timeout_after(id: c_int, delay_ms: c_int);
    fn disable_timeout(id: c_int, keep_indicator: bool);
}

/// What a statement runs under: the mode, and whether its logical transaction is
/// read-only.
#[derive(Debug, Clone, Copy)]
struct Scope {
    mode: Mode,
    read_only: bool,
}

impl Scope {
    /// Makes the backend's transaction read-only for a statement of a read-only
    /// logical transaction, as `SET TRANSACTION READ ONLY` would, and in owned mode
    /// arms `statement_timeout`, as a backend does for each statement a client
    /// sends. The returned value undoes both when dropped, also when an error
    /// unwinds out of the statement.
    ///
    /// # Safety
    /// On the backend's active thread, inside a transaction.
    unsafe fn enter(self) -> Entered {
        // SAFETY: as the caller guarantees.
        unsafe {
            let read_only_was = pg_sys::XactReadOnly;
            if self.read_only {
                pg_sys::XactReadOnly = true;
            }
            let timeout = self.mode == Mode::Owned && pg_sys::StatementTimeout > 0;
            if timeout {
                enable_timeout_after(STATEMENT_TIMEOUT, pg_sys::StatementTimeout);
            }
            Entered { read_only_was, timeout }
        }
    }
}

/// See [`Scope::enter`].
struct Entered {
    read_only_was: bool,
    timeout: bool,
}

impl Drop for Entered {
    fn drop(&mut self) {
        // SAFETY: restores what `Scope::enter` changed, on the same thread.
        unsafe {
            pg_sys::XactReadOnly = self.read_only_was;
            if self.timeout {
                disable_timeout(STATEMENT_TIMEOUT, false);
            }
        }
    }
}

/// Which snapshot a statement runs at in joined mode.
fn joined_snapshot(mode: Mode, plan_read_only: bool) -> Option<pg_sys::Snapshot> {
    let Mode::Joined { reads_at_statement_snapshot, latest } = mode else {
        return None;
    };
    // SAFETY: plain reads of the backend's transaction state.
    let (xact_snapshot, active) = unsafe {
        (pg_sys::XactIsoLevel >= pg_sys::XACT_REPEATABLE_READ as c_int, pg_sys::ActiveSnapshotSet())
    };
    if reads_at_statement_snapshot && plan_read_only && active && !latest {
        None
    } else if latest || xact_snapshot || !active {
        // SAFETY: inside the caller's transaction.
        Some(unsafe { pg_sys::GetLatestSnapshot() })
    } else {
        None
    }
}

struct Run {
    output: Output,
    wrote: bool,
}

/// Whether the statement that ran since `before`, the command id and the top
/// transaction ID taken before it, may have written or locked a row. A statement
/// that uses its command id has; when the transaction had no transaction ID
/// before it, the statement has only if it assigned one, which a statement that
/// writes or locks no row, such as a `DELETE` that matched nothing, does not.
///
/// # Safety
/// On the backend's active thread, inside the transaction `before` was taken in.
unsafe fn wrote(before: (pg_sys::CommandId, pg_sys::TransactionId)) -> bool {
    // SAFETY: as the caller guarantees.
    unsafe {
        pg_sys::GetCurrentCommandId(false) != before.0
            && (before.1 != pg_sys::InvalidTransactionId
                || pg_sys::GetTopTransactionIdIfAny() != pg_sys::InvalidTransactionId)
    }
}

/// Runs one statement inside an SPI connection.
unsafe fn run_statement(s: &mut State, scope: Scope, sql: &CStr, params: &[Param]) -> Run {
    let mode = scope.mode;
    // SAFETY: on the backend's active thread, inside a transaction.
    unsafe {
        pg_sys::SPI_connect();
        // Before the plan: preparing a statement waits for locks on its tables.
        let entered = scope.enter();
        let oids: Vec<u32> = params.iter().map(|p| p.oid).collect();
        let plan = plan(s, sql, &oids);
        let (mut values, mut nulls): (Vec<_>, Vec<_>) =
            params.iter().map(|p| receive(p)).unzip();
        pg_sys::CommandCounterIncrement();
        let before = (pg_sys::GetCurrentCommandId(false), pg_sys::GetTopTransactionIdIfAny());
        let read_at_statement = matches!(mode, Mode::Joined { reads_at_statement_snapshot: true, latest: false })
            && plan.read_only
            && pg_sys::ActiveSnapshotSet();
        let (values, nulls) = (values.as_mut_ptr(), nulls.as_mut_ptr());
        match joined_snapshot(mode, plan.read_only) {
            Some(snapshot) => pg_sys::SPI_execute_snapshot(
                plan.ptr.0,
                values,
                nulls,
                snapshot,
                std::ptr::null_mut(),
                false,
                true,
                0,
            ),
            None => pg_sys::SPI_execute_plan(plan.ptr.0, values, nulls, read_at_statement, 0),
        };
        drop(entered);
        let rows_affected = pg_sys::SPI_processed;
        let (columns, rows) = collect_rows();
        let wrote = wrote(before) && !(plan.row_level && rows_affected == 0);
        pg_sys::SPI_finish();
        Run { output: Output { columns, rows, rows_affected }, wrote }
    }
}

/// Runs a string of statements inside an SPI connection. SPI gives each
/// statement the transaction's snapshot for it: a new one under READ COMMITTED,
/// the transaction's own under REPEATABLE READ.
unsafe fn run_script(scope: Scope, src: &CStr) -> Run {
    // SAFETY: on the backend's active thread, inside a transaction.
    unsafe {
        pg_sys::SPI_connect();
        pg_sys::CommandCounterIncrement();
        let before = (pg_sys::GetCurrentCommandId(false), pg_sys::GetTopTransactionIdIfAny());
        let entered = scope.enter();
        pg_sys::SPI_execute(src.as_ptr(), false, 0);
        drop(entered);
        let rows_affected = pg_sys::SPI_processed;
        let wrote = wrote(before);
        pg_sys::SPI_finish();
        Run { output: Output { rows_affected, ..Output::default() }, wrote }
    }
}

impl SpiEngine {
    /// Runs `work` for a statement of `tx`, with the transaction handling of the
    /// current mode around it.
    fn statement(
        &self,
        tx: Option<TxId>,
        work: impl FnOnce(&mut State, Scope) -> Run,
    ) -> Result<Output, Box<DbError>> {
        let mut s = state();
        let mode = s.mode.ok_or_else(|| synthesized("XX000", "the catalog engine is not in use"))?;
        let tx = tx.map(|t| t.0);
        if matches!(mode, Mode::Joined { .. }) && (s.caught.is_some() || s.doomed.is_some()) {
            return Err(in_failed_transaction());
        }
        if let Some(id) = tx
            && s.open.get(&id).is_none_or(|l| l.failed)
        {
            return Err(in_failed_transaction());
        }
        if mode == Mode::Owned {
            start_backend(&mut s)?;
            if let Some(id) = tx {
                check_turn(&mut s, id)?;
            }
        }
        let read_only = tx.and_then(|id| s.open.get(&id)).is_some_and(|l| l.read_only);
        // In owned mode, a statement outside any logical transaction runs in a
        // subtransaction while others are open, so that it cannot end theirs. It
        // may only read: a write of its own could not commit before theirs.
        let nested = mode == Mode::Owned && tx.is_none() && s.open.values().any(|l| l.ran);
        let root = tx.filter(|_| mode == Mode::Owned).and_then(|id| isolation_root(&s, id));
        mark_ran(&mut s, tx);
        drop(s);
        isolate(root)?;
        let sub = if nested {
            // SAFETY: inside the owned backend transaction, outside any SPI connection.
            Some(guarded(|| unsafe { Subxact::begin() }, fail_all_on_error)?)
        } else {
            None
        };
        let result = guarded(
            || work(&mut state(), Scope { mode, read_only }),
            |edata| match mode {
                Mode::Joined { .. } => {
                    // The copy lives until the call re-raises it.
                    // SAFETY: inside the catch handler, in the caller's transaction.
                    let kept = unsafe {
                        let old = pg_sys::CurrentMemoryContext;
                        pg_sys::CurrentMemoryContext = pg_sys::TopTransactionContext;
                        let kept = pg_sys::CopyErrorData();
                        pg_sys::CurrentMemoryContext = old;
                        pg_sys::FreeErrorData(edata);
                        kept
                    };
                    state().caught = Some(SendPtr(kept));
                }
                Mode::Owned => {
                    // SAFETY: the copy is no longer needed; recovery follows.
                    unsafe { pg_sys::FreeErrorData(edata) };
                    match sub {
                        // SAFETY: the statement ran in this subtransaction, the current one.
                        Some(sub) if sub.is_current() => unsafe { sub.end(false) },
                        Some(_) => fail_all(&mut state()),
                        None => recover_owned(&mut state(), tx),
                    }
                }
            },
        );
        let run = result?;
        if let Some(sub) = sub {
            let wrote = run.wrote;
            // SAFETY: the subtransaction the statement ran in, still the current one.
            guarded(|| unsafe { sub.end(!wrote) }, fail_all_on_error)?;
            if wrote {
                return Err(synthesized(
                    "25001",
                    "a statement outside a catalog transaction cannot write while catalog transactions are open",
                ));
            }
            return Ok(run.output);
        }
        let mut s = state();
        if run.wrote {
            self.record_write(&mut s, mode, tx)?;
        }
        if mode == Mode::Owned && tx.is_none() {
            commit_backend(&mut s)?;
        }
        Ok(run.output)
    }

    /// Marks `tx` and its parents as having written, refusing a second writer in
    /// owned mode, where every logical transaction shares one backend transaction.
    fn record_write(&self, s: &mut State, mode: Mode, tx: Option<u64>) -> Result<(), Box<DbError>> {
        if mode == Mode::Owned {
            let mine = tx.map(|id| root(s, id));
            let other_writer = s.open.iter().any(|(&id, l)| l.wrote && l.parent.is_none() && Some(id) != mine);
            if other_writer {
                fail_all(s);
                return Err(synthesized(
                    "25001",
                    "overlapping catalog transactions that write need a second session",
                ));
            }
        } else {
            s.wrote = true;
        }
        let mut at = tx;
        while let Some(l) = at.and_then(|id| s.open.get_mut(&id)) {
            l.wrote = true;
            at = l.parent;
        }
        Ok(())
    }
}

impl Engine for SpiEngine {
    fn begin(&self, read_only: bool) -> Result<TxId, Box<DbError>> {
        let mut s = state();
        let mode = s.mode.ok_or_else(|| synthesized("XX000", "the catalog engine is not in use"))?;
        if matches!(mode, Mode::Joined { .. }) && (s.caught.is_some() || s.doomed.is_some()) {
            return Err(in_failed_transaction());
        }
        if mode == Mode::Owned {
            start_backend(&mut s)?;
        }
        s.next_tx += 1;
        let id = s.next_tx;
        s.open.insert(id, Logical { parent: None, read_only, ..Logical::default() });
        Ok(TxId(id))
    }

    fn savepoint(&self, parent: TxId) -> Result<TxId, Box<DbError>> {
        let mut s = state();
        let mode = s.mode.ok_or_else(|| synthesized("XX000", "the catalog engine is not in use"))?;
        if s.open.get(&parent.0).is_none_or(|l| l.failed) {
            return Err(in_failed_transaction());
        }
        if mode == Mode::Owned {
            start_backend(&mut s)?;
            check_turn(&mut s, parent.0)?;
        }
        let root = if mode == Mode::Owned { isolation_root(&s, parent.0) } else { None };
        mark_ran(&mut s, Some(parent.0));
        drop(s);
        isolate(root)?;
        let subxact = if mode == Mode::Owned {
            // SAFETY: inside the owned backend transaction, outside any SPI connection.
            Some(guarded(
                || unsafe { Subxact::begin() },
                |edata| {
                    // SAFETY: the copy `guarded` made, used by nothing else.
                    unsafe { pg_sys::FreeErrorData(edata) };
                    recover_owned(&mut state(), Some(parent.0));
                },
            )?)
        } else {
            None
        };
        let mut s = state();
        let read_only = s.open.get(&parent.0).is_some_and(|l| l.read_only);
        s.next_tx += 1;
        let id = s.next_tx;
        s.open.insert(id, Logical { parent: Some(parent.0), read_only, subxact, ..Logical::default() });
        Ok(TxId(id))
    }

    fn commit(&self, tx: TxId) -> Result<(), Box<DbError>> {
        let mut s = state();
        let mode = s.mode.ok_or_else(|| synthesized("XX000", "the catalog engine is not in use"))?;
        let l = s.open.remove(&tx.0).ok_or_else(in_failed_transaction)?;
        if l.failed && l.parent.is_none() && l.own_error {
            return settle(&mut s);
        }
        if l.failed {
            return Err(synthesized("25P02", "the transaction was rolled back after an error"));
        }
        if let Some(parent) = l.parent
            && l.wrote
            && let Some(p) = s.open.get_mut(&parent)
        {
            p.wrote = true;
        }
        match (mode, l.subxact) {
            (Mode::Owned, Some(sub)) if sub.is_current() => {
                drop(s);
                // SAFETY: the transaction's or savepoint's subtransaction, the current one.
                guarded(|| unsafe { sub.end(true) }, fail_all_on_error)?;
                if l.parent.is_none() {
                    settle_commit(&mut state(), l.wrote)?;
                }
                Ok(())
            }
            (Mode::Owned, Some(_)) => {
                fail_all(&mut s);
                Err(out_of_order())
            }
            (Mode::Owned, None) => settle_commit(&mut s, l.wrote),
            (Mode::Joined { .. }, _) => Ok(()),
        }
    }

    fn rollback(&self, tx: TxId) -> Result<(), Box<DbError>> {
        let mut s = state();
        let mode = s.mode.ok_or_else(|| synthesized("XX000", "the catalog engine is not in use"))?;
        let Some(l) = s.open.remove(&tx.0) else { return Ok(()) };
        match (mode, l.subxact) {
            (Mode::Owned, Some(sub)) if sub.is_current() => {
                drop(s);
                // SAFETY: the transaction's or savepoint's subtransaction, the current one.
                guarded(|| unsafe { sub.end(false) }, fail_all_on_error)?;
                if l.parent.is_none() {
                    settle(&mut state())?;
                }
                Ok(())
            }
            (Mode::Owned, Some(_)) => {
                fail_all(&mut s);
                Err(out_of_order())
            }
            (Mode::Owned, None) if l.wrote && !l.failed => {
                fail_all(&mut s);
                Ok(())
            }
            (Mode::Owned, None) => settle(&mut s),
            (Mode::Joined { .. }, _) => {
                if l.wrote && s.doomed.is_none() {
                    s.doomed = Some("a catalog transaction rolled back after writing".into());
                }
                Ok(())
            }
        }
    }

    fn execute(&self, tx: Option<TxId>, sql: &str, params: &[Param]) -> Result<Output, Box<DbError>> {
        let sql = statement_text(sql)?;
        // SAFETY: `statement` runs this on the backend's active thread, inside a transaction.
        self.statement(tx, |s, scope| unsafe { run_statement(s, scope, &sql, params) })
    }

    fn execute_script(&self, tx: Option<TxId>, sql: &str) -> Result<u64, Box<DbError>> {
        let sql = statement_text(sql)?;
        // SAFETY: `statement` runs this on the backend's active thread, inside a transaction.
        Ok(self.statement(tx, |_, scope| unsafe { run_script(scope, &sql) })?.rows_affected)
    }

    fn type_oid(&self, name: &str) -> Result<u32, Box<DbError>> {
        // `to_regtype` reads the name as SQL reads a type name: qualified or not,
        // quoted or not, with `[]` for the array type.
        let output = self.execute(
            None,
            "SELECT pg_catalog.to_regtype($1)::pg_catalog.oid",
            &[Param { oid: pg_sys::TEXTOID.to_u32(), value: Some(name.as_bytes().to_vec()) }],
        )?;
        match output.rows.first().and_then(|row| row.first()).cloned().flatten() {
            Some(bytes) => bytes
                .try_into()
                .map(u32::from_be_bytes)
                .map_err(|_| synthesized("XX000", "the type lookup returned no OID")),
            None => Err(synthesized("42704", &format!("type \"{name}\" does not exist"))),
        }
    }
}
