//! The part of sqlx's API that Lakekeeper's PostgreSQL catalog uses, over an [`Engine`]
//! that pg_lakekeeper installs. This workspace's `[patch.crates-io]` puts this crate in
//! place of sqlx, so Lakekeeper's crates build unchanged and sqlx is not compiled.

mod builder;
mod codec;
mod connect;
mod engine;
pub mod error;
mod handles;
pub mod migrate;
mod query;
mod row;
mod turn;
mod ty_match;
pub mod types;

pub use builder::QueryBuilder;
pub use codec::{Decode, Encode, IsNull, Type};
pub use connect::ConnectOptions;
pub use engine::{Column, DbError, Engine, Output, Param, TxId, install};
pub use error::{Error, Result};
pub use handles::{
    Acquire, Connection, Executor, PgConnection, PgPool, Postgres, Transaction, pool,
};
pub use query::{
    AssertSqlSafe, Map, PgArguments, Query, QueryAs, QueryScalar, RawSql, SqlSafeStr, SqlStr,
    query, query_as, query_scalar, raw_sql,
};
pub use row::{ColumnIndex, FromRow, Row};
pub use sqlx_spi_macros::{FromRow, Type, migrate, test};

/// The PostgreSQL-specific names of the interface.
pub mod postgres {
    pub use super::{
        codec::{PgHasArrayType, oid},
        connect::{PgConnectOptions, PgPoolOptions, PgSslMode},
        engine::PgSeverity,
        error::PgDatabaseError,
        handles::{PgConnection, PgPool, Postgres},
        query::{PgArguments, PgQueryResult},
        row::PgRow,
    };

    /// Value types specific to PostgreSQL.
    pub mod types {
        pub use super::super::types::PgInterval;
    }
}

/// The tests of a crate written with `#[sqlx::test]`, for the embedding program to run.
pub mod testing {
    use std::{future::Future, pin::Pin};

    use super::PgPool;

    /// The migrations a test starts from.
    #[derive(Debug, Clone, Copy, PartialEq, Eq)]
    pub enum Migrations {
        /// The migrations of the crate that declares the test.
        Default,
        /// None: the test starts from an empty database.
        None,
        /// The migrations in a directory of the crate that declares the test.
        Path(&'static str),
    }

    /// A test declared with `#[sqlx::test]`.
    pub struct Test {
        /// `module_path!()::name`, the name `cargo test` reports.
        pub path: &'static str,
        pub migrations: Migrations,
        /// Whether the test is marked `#[ignore]`.
        pub ignored: bool,
        pub run: fn(PgPool) -> Pin<Box<dyn Future<Output = ()>>>,
    }

    inventory::collect!(Test);

    /// Every test declared in the crates of this build.
    pub fn tests() -> impl Iterator<Item = &'static Test> {
        inventory::iter::<Test>()
    }
}

/// Items the macros' expansions name. Not part of the interface.
#[doc(hidden)]
pub mod __private {
    pub use inventory;
    pub use sqlx_spi_macros::expand_query;

    pub use super::{
        codec::UnexpectedNullError,
        engine::installed,
        query::{query_scalar_with, query_with},
    };

    pub mod ty_match {
        pub use super::super::ty_match::*;
    }

    /// What a test returns: nothing, or a `Result` that must be `Ok`.
    pub trait TestOutcome {
        fn check(self);
    }

    impl TestOutcome for () {
        fn check(self) {}
    }

    impl<E: std::fmt::Debug> TestOutcome for Result<(), E> {
        fn check(self) {
            if let Err(e) = self {
                panic!("test returned an error: {e:?}");
            }
        }
    }
}

/// A statement whose rows become values of an anonymous record type, checked
/// against its `.sqlx` descriptor.
#[macro_export]
macro_rules! query (
    ($query:expr) => ({
        $crate::__private::expand_query!(source = $query)
    });
    ($query:expr, $($args:tt)*) => ({
        $crate::__private::expand_query!(source = $query, args = [$($args)*])
    })
);

/// A statement whose rows become values of `$out_struct`, checked against its
/// `.sqlx` descriptor.
#[macro_export]
macro_rules! query_as (
    ($out_struct:path, $query:expr) => ({
        $crate::__private::expand_query!(record = $out_struct, source = $query)
    });
    ($out_struct:path, $query:expr, $($args:tt)*) => ({
        $crate::__private::expand_query!(record = $out_struct, source = $query, args = [$($args)*])
    })
);

/// A statement whose rows each hold one value, checked against its `.sqlx`
/// descriptor.
#[macro_export]
macro_rules! query_scalar (
    ($query:expr) => (
        $crate::__private::expand_query!(scalar = _, source = $query)
    );
    ($query:expr, $($args:tt)*) => (
        $crate::__private::expand_query!(scalar = _, source = $query, args = [$($args)*])
    )
);
