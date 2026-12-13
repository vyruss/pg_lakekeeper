//! Lakekeeper's catalog state and REST router, over the engine in this backend.
//! The background workers serve the router over HTTP; the in-session call
//! answers one request with it.

use std::sync::Arc;

use lakekeeper::{
    AuthZBackend, CONFIG,
    api::{
        ApiContext,
        management::v1::server::{APACHE_LICENSE_STATUS, DEFAULT_BUILD_INFO},
        router::{RouterArgs, new_full_router},
    },
    axum::Router,
    limes::{Authenticator, AuthenticatorEnum},
    service::{
        CatalogStore, EndpointStatisticsTrackerTx, ServerAuthentication, State,
        admission::AdmissionGates,
        authn::{BuiltInAuthenticators, get_default_authenticator_from_config},
        authz::{AllowAllAuthorizer, ConfiguredInstanceAdmins},
        contract_verification::ContractVerifiers,
        endpoint_statistics::EndpointStatisticsMessage,
        events::EventDispatcher,
        health::{HealthExt, ServiceHealthProvider},
        tasks::TaskQueueRegistry,
    },
};
use lakekeeper_storage_postgres::{CatalogState, PostgresBackend, SecretsState};

pub type Store = PostgresBackend;

/// Upstream settings this extension fixes, set in the environment before upstream
/// first reads its configuration. Every cache is off: each backend would hold its
/// own copy and upstream evicts a cached entry only in the process that changed
/// it. Change recording is off with them, since nothing here reads the log.
const SETTINGS: [(&str, &str); 11] = [
    ("LAKEKEEPER__CACHE__STC__ENABLED", "false"),
    ("LAKEKEEPER__CACHE__WAREHOUSE__ENABLED", "false"),
    ("LAKEKEEPER__CACHE__NAMESPACE__ENABLED", "false"),
    ("LAKEKEEPER__CACHE__SECRETS__ENABLED", "false"),
    ("LAKEKEEPER__CACHE__ROLE__ENABLED", "false"),
    ("LAKEKEEPER__CACHE__USER_ASSIGNMENTS__ENABLED", "false"),
    ("LAKEKEEPER__CACHE__ROLE_MEMBERS__ENABLED", "false"),
    ("LAKEKEEPER__CACHE__ROLE_ANCESTORS__ENABLED", "false"),
    ("LAKEKEEPER__CACHE__USER__ENABLED", "false"),
    ("LAKEKEEPER__CACHE__INVALIDATION__ENABLED", "false"),
    ("LAKEKEEPER__CACHE__INVALIDATION__RECORDING_ENABLED", "false"),
];

/// Sets [`SETTINGS`].
///
/// # Safety
/// Must run before the process starts a second thread.
pub unsafe fn configure() {
    for (name, value) in SETTINGS {
        // SAFETY: the caller guarantees no other thread reads the environment.
        unsafe { std::env::set_var(name, value) };
    }
}

/// Refuses a configuration that has a cache or change recording turned on, which
/// a setting upstream adds after this extension's version would do.
pub fn check_configuration() -> Result<(), String> {
    let config = serde_json::to_value(&*CONFIG).map_err(|e| e.to_string())?;
    let mut on = Vec::new();
    if let Some(cache) = config.get("cache").and_then(|c| c.as_object()) {
        for (name, value) in cache {
            for flag in ["enabled", "recording_enabled"] {
                if name != "invalidation" && flag == "recording_enabled" {
                    continue;
                }
                if value.get(flag).and_then(serde_json::Value::as_bool) == Some(true) {
                    on.push(format!("cache.{name}.{flag}"));
                }
            }
        }
    }
    if on.is_empty() { Ok(()) } else { Err(format!("Lakekeeper settings must be off here: {}", on.join(", "))) }
}

/// The settings Lakekeeper's SQL runs with: those sqlx sets on its connections,
/// which the binary format of text values depends on, `IntervalStyle`, which
/// Lakekeeper's triggers depend on, and a `search_path` that resolves to the
/// schema its tables are in. A notice from Lakekeeper's statements is not sent to
/// the client; Lakekeeper's own server only logs it.
pub fn settings(schema: &str) -> [(&'static str, String); 7] {
    [
        ("client_min_messages", "warning".into()),
        ("client_encoding", "UTF8".into()),
        ("DateStyle", "ISO, MDY".into()),
        ("TimeZone", "UTC".into()),
        ("IntervalStyle", "postgres".into()),
        ("extra_float_digits", "2".into()),
        ("search_path", format!("\"{}\", public, pg_temp", schema.replace('"', "\"\""))),
    ]
}

/// The catalog and secrets state over the engine.
pub fn state() -> (CatalogState, SecretsState) {
    let pool = pgdb::PgPool::new();
    (CatalogState::from_pools(pool.clone(), pool.clone()), SecretsState::from_pools(pool.clone(), pool))
}

/// What serving the router needs besides the router itself.
pub struct Api {
    pub router: Router,
    /// The services whose health the router reports, for whoever runs their checks.
    pub health_checks: Vec<Arc<dyn HealthExt + Send + Sync>>,
    /// The receiving end of the endpoint statistics channel. Nothing records the
    /// statistics; whoever holds this drains it so that requests never wait on it.
    pub statistics: tokio::sync::mpsc::Receiver<EndpointStatisticsMessage>,
}

/// Upstream's router over its PostgreSQL backend, as upstream's server assembles
/// it, with the authorizer that allows every request it authenticates.
///
/// # Errors
/// If the catalog's server information cannot be read or the router not built.
pub async fn api(catalog: CatalogState, secrets: SecretsState) -> Result<Api, String> {
    match get_default_authenticator_from_config().await.map_err(|e| e.to_string())? {
        None => build::<AuthenticatorEnum>(catalog, secrets, None).await,
        Some(BuiltInAuthenticators::Single(authenticator)) => build(catalog, secrets, Some(authenticator)).await,
        Some(BuiltInAuthenticators::Chain(authenticator)) => build(catalog, secrets, Some(authenticator)).await,
    }
}

async fn build<N: Authenticator + 'static>(
    catalog: CatalogState,
    secrets: SecretsState,
    authenticator: Option<N>,
) -> Result<Api, String> {
    if CONFIG.authz_backend != AuthZBackend::AllowAll {
        return Err("pg_lakekeeper serves with the allow-all authorizer only; unset LAKEKEEPER__AUTHZ_BACKEND".into());
    }
    let server_id = Store::get_server_info(catalog.clone()).await.map_err(|e| e.to_string())?.server_id();
    let authorizer = AllowAllAuthorizer { server_id };

    let queues = TaskQueueRegistry::new();
    queues
        .register_built_in_queues::<Store, _, _>(
            catalog.clone(),
            secrets.clone(),
            authorizer.clone(),
            CONFIG.task_poll_interval,
        )
        .await;

    let state = ApiContext {
        v1_state: State::<_, Store, _> {
            authz: authorizer.clone(),
            catalog: catalog.clone(),
            secrets: secrets.clone(),
            contract_verifiers: ContractVerifiers::default(),
            events: EventDispatcher::new(vec![]),
            registered_task_queues: queues.registered_task_queues(),
            license_status: &APACHE_LICENSE_STATUS,
            build_info: &DEFAULT_BUILD_INFO,
            authentication: ServerAuthentication::of(authenticator.as_ref()),
        },
    };
    let health_checks: Vec<(&'static str, Arc<dyn HealthExt + Send + Sync>)> =
        vec![("catalog", Arc::new(catalog)), ("secrets", Arc::new(secrets)), ("auth", Arc::new(authorizer))];
    let health = ServiceHealthProvider::new(health_checks.clone(), CONFIG.health_check_frequency_seconds);
    let (tx, statistics) = tokio::sync::mpsc::channel(1000);
    let router = new_full_router::<Store, _, _, _>(RouterArgs {
        authenticator,
        state,
        service_health_provider: health,
        cors_origins: CONFIG.allow_origin.as_deref(),
        metrics_layer: None,
        endpoint_statistics_tracker_tx: EndpointStatisticsTrackerTx::new(tx),
        instance_admin_membership: Arc::new(ConfiguredInstanceAdmins::from_config()),
        admission_gates: AdmissionGates::default(),
        management_api_extensions: Vec::new(),
    })
    .await
    .map_err(|e| e.to_string())?;
    Ok(Api { router, health_checks: health_checks.into_iter().map(|(_, check)| check).collect(), statistics })
}
