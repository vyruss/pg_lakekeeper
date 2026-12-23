//! Units of work in the engine's owned mode, for the background workers: one at
//! a time per process, each with its own transactions, rolled back when it is
//! dropped before it finishes.

use std::ffi::CString;

use pgrx::pg_sys;

use crate::engine;

/// Taken for each unit of work, so that one unit at a time runs on the backend.
pub static TURN: tokio::sync::Mutex<()> = tokio::sync::Mutex::const_new(());

/// Why a unit of work did not complete.
#[derive(Debug)]
pub enum UnitError {
    /// The named snapshot could not be imported.
    Snapshot(String),
    /// The unit's last transaction did not commit.
    Commit(String),
}

impl std::fmt::Display for UnitError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            Self::Snapshot(e) | Self::Commit(e) => f.write_str(e),
        }
    }
}

/// Runs `work` as one unit of the engine's owned mode, at `snapshot` if one is
/// named. If `work` is dropped before it finishes, the unit is rolled back.
pub async fn unit<T>(snapshot: Option<CString>, work: impl Future<Output = T>) -> Result<T, UnitError> {
    /// Rolls back a unit that did not finish, and reports the unit's table
    /// statistics, as a backend does when it goes idle, so that autovacuum sees its
    /// writes.
    struct End;
    impl Drop for End {
        fn drop(&mut self) {
            engine::abandon();
            // SAFETY: outside any transaction, which abandon() ended.
            unsafe {
                if !pg_sys::IsTransactionOrTransactionBlock() {
                    pg_sys::pgstat_report_stat(false);
                }
            }
        }
    }
    let _turn = TURN.lock().await;
    // A cancel that arrived while the worker was idle is ignored, as a backend
    // ignores one that arrives while it waits for a command.
    // SAFETY: a write of the flag the signal handler sets, on the worker's thread.
    unsafe { pg_sys::QueryCancelPending = 0 };
    let _end = End;
    engine::own(snapshot).map_err(|e| UnitError::Snapshot(e.message))?;
    let output = work.await;
    engine::finish_unit().map_err(|e| UnitError::Commit(e.message))?;
    Ok(output)
}
