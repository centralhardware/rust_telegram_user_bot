//! Whether the admin-log scheduler should walk the dialog list again for the
//! chats the logged-in account administers: the update handlers flag it stale
//! when an update hints that our rights somewhere changed.

use std::sync::atomic::{AtomicBool, Ordering};

#[derive(Default)]
pub struct AdminChats {
    stale: AtomicBool,
}

impl AdminChats {
    /// Ask for a fresh discovery pass. Several calls before the scheduler's next
    /// tick collapse into one walk of the dialog list.
    pub fn mark_stale(&self) {
        self.stale.store(true, Ordering::Relaxed);
    }

    /// Whether a rediscovery was asked for since the last call, clearing the flag.
    pub fn take_stale(&self) -> bool {
        self.stale.swap(false, Ordering::Relaxed)
    }
}
