//! sqlx's connection and pool setup. The catalog runs in the calling session and
//! opens no connections, so these keep no settings and `connect_with` fails.

use std::{future::Future, marker::PhantomData, pin::Pin, str::FromStr, sync::Arc, time::Duration};

use super::{
    error::{Error, Result},
    handles::{PgConnection, PgPool, Postgres},
};

fn no_connections() -> Error {
    Error::Configuration("the catalog runs in the calling session and opens no connections".into())
}

/// The TLS modes a connection can ask for.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum PgSslMode {
    Disable,
    Allow,
    Prefer,
    Require,
    VerifyCa,
    VerifyFull,
}

/// The settings of a connection.
#[derive(Debug, Clone, Default)]
pub struct PgConnectOptions;

impl PgConnectOptions {
    #[must_use]
    pub fn new() -> Self {
        Self
    }
    #[must_use]
    pub fn host(self, _: &str) -> Self {
        self
    }
    #[must_use]
    pub fn port(self, _: u16) -> Self {
        self
    }
    #[must_use]
    pub fn username(self, _: &str) -> Self {
        self
    }
    #[must_use]
    pub fn password(self, _: &str) -> Self {
        self
    }
    #[must_use]
    pub fn database(self, _: &str) -> Self {
        self
    }
    #[must_use]
    pub fn application_name(self, _: &str) -> Self {
        self
    }
    #[must_use]
    pub fn ssl_mode(self, _: PgSslMode) -> Self {
        self
    }
    #[must_use]
    pub fn ssl_root_cert(self, _: impl AsRef<std::path::Path>) -> Self {
        self
    }
    #[must_use]
    pub fn get_host(&self) -> &str {
        ""
    }
    #[must_use]
    pub fn get_port(&self) -> u16 {
        0
    }
    #[must_use]
    pub fn get_database(&self) -> Option<&str> {
        None
    }
    #[must_use]
    pub fn get_username(&self) -> &str {
        ""
    }
}

impl FromStr for PgConnectOptions {
    type Err = Error;

    fn from_str(_: &str) -> Result<Self> {
        Ok(Self)
    }
}

/// Settings every kind of connection has.
pub trait ConnectOptions {
    #[must_use]
    fn disable_statement_logging(self) -> Self;
}

impl ConnectOptions for PgConnectOptions {
    fn disable_statement_logging(self) -> Self {
        self
    }
}

/// What `after_connect` learns about the new connection.
#[derive(Debug)]
pub struct PoolConnectionMetadata;

/// The settings of a pool.
#[derive(Debug, Clone, Default)]
pub struct PoolOptions<DB>(PhantomData<DB>);

/// The settings of a pool of PostgreSQL connections.
pub type PgPoolOptions = PoolOptions<Postgres>;

impl PoolOptions<Postgres> {
    pub(crate) const NONE: Self = Self(PhantomData);

    #[must_use]
    pub fn new() -> Self {
        Self::NONE
    }
    #[must_use]
    pub fn max_connections(self, _: u32) -> Self {
        self
    }
    #[must_use]
    pub fn test_before_acquire(self, _: bool) -> Self {
        self
    }
    #[must_use]
    pub fn acquire_timeout(self, _: Duration) -> Self {
        self
    }
    #[must_use]
    pub fn max_lifetime(self, _: impl Into<Option<Duration>>) -> Self {
        self
    }
    #[must_use]
    pub fn after_connect<F>(self, _: F) -> Self
    where
        F: for<'c> Fn(
                &'c mut PgConnection,
                PoolConnectionMetadata,
            ) -> Pin<Box<dyn Future<Output = Result<()>> + Send + 'c>>
            + Send
            + Sync
            + 'static,
    {
        self
    }
    #[must_use]
    pub fn get_max_connections(&self) -> u32 {
        0
    }

    /// # Errors
    /// Always: the catalog opens no connections.
    pub async fn connect_with(self, _: PgConnectOptions) -> Result<PgPool> {
        Err(no_connections())
    }
}

impl PgPool {
    /// Connections open in the pool: none.
    #[must_use]
    pub fn size(&self) -> u32 {
        0
    }
    /// Idle connections in the pool: none.
    #[must_use]
    pub fn num_idle(&self) -> usize {
        0
    }
    #[must_use]
    pub fn options(&self) -> &PgPoolOptions {
        &PoolOptions::NONE
    }
    #[must_use]
    pub fn connect_options(&self) -> Arc<PgConnectOptions> {
        Arc::new(PgConnectOptions)
    }
}
