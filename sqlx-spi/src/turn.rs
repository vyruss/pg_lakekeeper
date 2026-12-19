//! One tokio task at a time runs the process's transactions, and its statements
//! outside a transaction, so that the transactions of concurrent tasks never
//! overlap in the backend's one session. A task that holds the turn takes it again
//! at once, so overlapping transactions of one task run as they would without it.

use std::{
    pin::pin,
    sync::{Mutex, PoisonError},
};

use tokio::{sync::Notify, task};

/// The task holding the turn, and how many of its takes are still held.
static HOLDER: Mutex<Option<(Option<task::Id>, usize)>> = Mutex::new(None);
static FREED: Notify = Notify::const_new();

/// A take of the turn, given back when dropped.
#[derive(Debug)]
pub(crate) struct Turn(());

/// Takes the turn, waiting while another task holds it.
pub(crate) async fn take() -> Turn {
    let me = task::try_id();
    loop {
        let mut freed = pin!(FREED.notified());
        freed.as_mut().enable();
        {
            let mut holder = HOLDER.lock().unwrap_or_else(PoisonError::into_inner);
            match &mut *holder {
                None => {
                    *holder = Some((me, 1));
                    return Turn(());
                }
                Some((task, takes)) if *task == me => {
                    *takes += 1;
                    return Turn(());
                }
                Some(_) => {}
            }
        }
        freed.await;
    }
}

impl Drop for Turn {
    fn drop(&mut self) {
        let mut holder = HOLDER.lock().unwrap_or_else(PoisonError::into_inner);
        if let Some((_, takes)) = &mut *holder {
            *takes -= 1;
            if *takes == 0 {
                *holder = None;
                FREED.notify_waiters();
            }
        }
    }
}
