//! `migrate`: applies Lakekeeper's migrations to the catalog of this database,
//! writes the authorization model to OpenFGA when that is the authorizer, then
//! runs its post-migration hooks, as upstream's `migrate` command does.
//!
//! Upstream applies every pending migration in one transaction, so the call runs
//! them inside the caller's transaction and the migration commits with it.

use lakekeeper::service::{PostMigrationHookOptions, run_post_migration_hooks};
use lakekeeper_storage_postgres::{CatalogState, PostgresBackend, migrations};
use pgrx::{pg_guard, pg_sys};

use crate::call::joined;

crate::v1!(pg_finfo_pglakekeeper_migrate);

/// The SQL function `migrate(force_idempotent_hooks)`.
#[pg_guard]
#[unsafe(no_mangle)]
pub unsafe extern "C-unwind" fn pglakekeeper_migrate(fcinfo: pg_sys::FunctionCallInfo) -> pg_sys::Datum {
    // SAFETY: PostgreSQL calls this with the argument the SQL declaration gives.
    let force = unsafe { pgrx::pg_getarg::<bool>(fcinfo, 0) }.unwrap_or(false);
    create_schema(&crate::lakekeeper_schema());
    joined(false, false, run(force), |_| None).unwrap_or_else(|e| pgrx::error!("the migration failed: {e}"));
    pg_sys::Datum::from(0)
}

/// Creates the schema of Lakekeeper's tables if it is missing. The check comes
/// first because `CREATE SCHEMA IF NOT EXISTS` needs the CREATE privilege on the
/// database even when the schema exists.
fn create_schema(schema: &str) {
    let exists = pgrx::Spi::get_one_with_args::<bool>(
        "SELECT EXISTS (SELECT FROM pg_catalog.pg_namespace WHERE nspname = $1)",
        &[schema.into()],
    );
    if !matches!(exists, Ok(Some(true))) {
        pgrx::Spi::run(&format!("CREATE SCHEMA IF NOT EXISTS {}", pgrx::spi::quote_identifier(schema)))
            .unwrap_or_else(|e| pgrx::error!("cannot create schema {schema}: {e}"));
    }
}

async fn run(force_idempotent_hooks: bool) -> Result<(), String> {
    let pool = sqlx::PgPool::new();
    let applied_before = migrations::applied_versions(&pool).await.map_err(|e| format!("{e:#}"))?;
    let server_id = migrations::migrate_core_only(&pool).await.map_err(|e| format!("{e:#}"))?;
    if lakekeeper_authz_openfga::CONFIG.is_openfga_enabled() {
        let client = lakekeeper_authz_openfga::new_client_from_default_config().await.map_err(|e| format!("{e:#}"))?;
        lakekeeper_authz_openfga::migrate(&client, None, server_id).await.map_err(|e| format!("{e:#}"))?;
    }
    let options = PostMigrationHookOptions {
        repair_namespace_path_casing: force_idempotent_hooks
            || !applied_before.contains(&migrations::NAMESPACE_PATH_CASING_REPAIR_AFTER),
        fail_on_idempotent_hook_error: force_idempotent_hooks,
    };
    run_post_migration_hooks::<PostgresBackend>(CatalogState::from_pools(pool.clone(), pool), Vec::new(), options)
        .await
        .map_err(|e| format!("{e:#}"))
}
