//! Lakekeeper's catalog state and REST router, over the engine in this backend.
//! The background workers serve the router over HTTP; the in-session call
//! answers one request with it.

use std::{collections::HashMap, pin::Pin, sync::Arc};

use lakekeeper::{
    AuthZBackend, CONFIG,
    api::{
        ApiContext, ErrorModel, IcebergErrorResponse,
        management::v1::server::{APACHE_LICENSE_STATUS, DEFAULT_BUILD_INFO},
        router::{RouterArgs, new_full_router},
    },
    async_trait::async_trait,
    axum::Router,
    limes::{Authenticator, AuthenticatorEnum},
    service::{
        ArcProjectId, ArcRoleIdent, CatalogBackendError, CatalogStore, EndpointStatisticsTrackerTx, RoleId,
        ServerAuthentication, State, UserId,
        admission::AdmissionGates,
        authn::{BuiltInAuthenticators, get_default_authenticator_from_config},
        authz::{AllowAllAuthorizer, Authorizer, ConfiguredInstanceAdmins},
        contract_verification::ContractVerifiers,
        endpoint_statistics::{
            EndpointIdentifier, EndpointStatisticsMessage, EndpointStatisticsSink, EndpointStatisticsTracker,
            FlushMode,
        },
        events::{
            CatalogStoreReader, CloudEventBackend, CloudEventsMessage, CloudEventsPublisher,
            CloudEventsPublisherBackgroundTask, EventCatalog, EventDispatcher, backends::audit::AuditEventListener,
            maybe_tracing_cloud_event_backend,
        },
        health::{HealthExt, ServiceHealthProvider},
        tasks::TaskQueueRegistry,
        user_cache::UserEmail,
    },
};
use lakekeeper_authz_openfga::OpenFGAAuthorizer;
use lakekeeper_storage_postgres::{CatalogState, PostgresBackend, PostgresStatisticsSink, SecretsState};

use crate::unit;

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

/// Whether Lakekeeper's configuration names a way to authenticate requests.
pub fn authenticates() -> bool {
    CONFIG.openid_provider_uri.is_some() || !CONFIG.openid_providers.is_empty() || CONFIG.enable_kubernetes_authentication
}

/// The catalog and secrets state over the engine.
pub fn state() -> (CatalogState, SecretsState) {
    let pool = sqlx::PgPool::new();
    (CatalogState::from_pools(pool.clone(), pool.clone()), SecretsState::from_pools(pool.clone(), pool))
}

/// A future an HTTP worker runs on its runtime.
pub type Background = Pin<Box<dyn Future<Output = ()> + Send>>;

/// Who serves the router.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Serving {
    /// The HTTP workers, each request a unit of work.
    Workers,
    /// `request()`, inside the caller's transaction.
    InSession,
}

/// What serving the router needs besides the router itself.
pub struct Api {
    pub router: Router,
    /// The services whose health the router reports, for whoever runs their checks.
    pub health_checks: Vec<Arc<dyn HealthExt + Send + Sync>>,
    /// The HTTP workers: the tasks that record endpoint statistics and publish
    /// cloud events, for the worker to run.
    pub background: Vec<Background>,
    /// What tells the background tasks to write what they hold and finish.
    pub finish: Background,
    /// In session: the receiving end of the endpoint statistics channel, which the
    /// call drains, so that requests never wait on it.
    pub statistics: Option<tokio::sync::mpsc::Receiver<EndpointStatisticsMessage>>,
}

/// The authorizer Lakekeeper's configuration selects.
pub enum Authorizers {
    AllowAll(AllowAllAuthorizer),
    OpenFga(Box<OpenFGAAuthorizer>),
}

/// The authorizer `LAKEKEEPER__AUTHZ_BACKEND` names, for the server of `catalog`:
/// allow-all, or OpenFGA.
///
/// # Errors
/// If the catalog's server information cannot be read, the setting names another
/// backend, or OpenFGA cannot be reached.
pub async fn authorizer(catalog: &CatalogState) -> Result<Authorizers, String> {
    let server_id = Store::get_server_info(catalog.clone()).await.map_err(|e| e.to_string())?.server_id();
    match &CONFIG.authz_backend {
        AuthZBackend::AllowAll => Ok(Authorizers::AllowAll(AllowAllAuthorizer { server_id })),
        AuthZBackend::External(_) if lakekeeper_authz_openfga::CONFIG.is_openfga_enabled() => Ok(Authorizers::OpenFga(
            Box::new(lakekeeper_authz_openfga::new_authorizer_from_default_config(server_id).await.map_err(|e| format!("{e:#}"))?),
        )),
        AuthZBackend::External(other) => Err(format!("unsupported authorizer backend `{other}`")),
    }
}

/// Upstream's router over its PostgreSQL backend, as upstream's server assembles
/// it, with the authorizer and authenticator Lakekeeper's configuration selects.
///
/// # Errors
/// If the catalog's server information cannot be read, a configured service
/// cannot be reached, or the router not built.
pub async fn api(catalog: CatalogState, secrets: SecretsState, serving: Serving) -> Result<Api, String> {
    match authorizer(&catalog).await? {
        Authorizers::AllowAll(authorizer) => with_authorizer(catalog, secrets, serving, authorizer).await,
        Authorizers::OpenFga(authorizer) => with_authorizer(catalog, secrets, serving, *authorizer).await,
    }
}

async fn with_authorizer<A: Authorizer>(
    catalog: CatalogState,
    secrets: SecretsState,
    serving: Serving,
    authorizer: A,
) -> Result<Api, String> {
    match get_default_authenticator_from_config().await.map_err(|e| e.to_string())? {
        None => build::<A, AuthenticatorEnum>(catalog, secrets, serving, authorizer, None).await,
        Some(BuiltInAuthenticators::Single(authenticator)) => {
            build(catalog, secrets, serving, authorizer, Some(authenticator)).await
        }
        Some(BuiltInAuthenticators::Chain(authenticator)) => {
            build(catalog, secrets, serving, authorizer, Some(authenticator)).await
        }
    }
}

async fn build<A: Authorizer, N: Authenticator + 'static>(
    catalog: CatalogState,
    secrets: SecretsState,
    serving: Serving,
    authorizer: A,
    authenticator: Option<N>,
) -> Result<Api, String> {
    let queues = TaskQueueRegistry::new();
    queues
        .register_built_in_queues::<Store, _, _>(
            catalog.clone(),
            secrets.clone(),
            authorizer.clone(),
            CONFIG.task_poll_interval,
        )
        .await;

    let mut background: Vec<Background> = Vec::new();
    let events = EventDispatcher::new(vec![]);
    // Audit records, which the listener writes only when Lakekeeper's
    // configuration turns them on. In session it reads nothing from the catalog:
    // Lakekeeper's lookups are best-effort, and a failed one would abort the
    // caller's transaction.
    let audit = match serving {
        Serving::Workers => AuditEventListener::with_catalog(Arc::new(InTurn(CatalogStoreReader::<Store>::new(
            catalog.clone(),
        )))),
        Serving::InSession => AuditEventListener::new(),
    };
    events.append(Arc::new(audit)).await;
    // Cloud events are published for the HTTP workers' requests only: the changes
    // of a call inside a transaction are not done until the caller commits.
    let mut published = None;
    if serving == Serving::Workers {
        let sinks = cloud_event_backends().await?;
        if !sinks.is_empty() {
            let (tx, source) = tokio::sync::mpsc::channel(1000);
            events.append(Arc::new(CloudEventsPublisher::new(tx.clone()))).await;
            published = Some(tx);
            background.push(Box::pin(async move {
                if let Err(e) = (CloudEventsPublisherBackgroundTask { source, sinks }).publish().await {
                    lakekeeper::tracing::error!("the cloud event publisher stopped: {e:#}");
                }
            }));
        }
    }

    let state = ApiContext {
        v1_state: State::<_, Store, _> {
            authz: authorizer.clone(),
            catalog: catalog.clone(),
            secrets: secrets.clone(),
            contract_verifiers: ContractVerifiers::default(),
            events,
            registered_task_queues: queues.registered_task_queues(),
            license_status: &APACHE_LICENSE_STATUS,
            build_info: &DEFAULT_BUILD_INFO,
            authentication: ServerAuthentication::of(authenticator.as_ref()),
        },
    };
    let health_checks: Vec<(&'static str, Arc<dyn HealthExt + Send + Sync>)> =
        vec![("catalog", Arc::new(catalog.clone())), ("secrets", Arc::new(secrets)), ("auth", Arc::new(authorizer))];
    let health = ServiceHealthProvider::new(health_checks.clone(), CONFIG.health_check_frequency_seconds);
    let (tx, rx) = tokio::sync::mpsc::channel(1000);
    let (statistics, finish): (_, Background) = match serving {
        Serving::Workers => {
            let pool = catalog.write_pool();
            let sink = PostgresStatisticsSink::new(pool.clone(), pool);
            let (flushes, flushed) = tokio::sync::mpsc::unbounded_channel();
            let handoff: Arc<dyn EndpointStatisticsSink> = Arc::new(Handoff { flushes, id: sink.sink_id() });
            let tracker =
                EndpointStatisticsTracker::new(rx, vec![handoff], CONFIG.endpoint_stat_flush_interval, FlushMode::Automatic);
            background.push(Box::pin(tracker.run()));
            background.push(Box::pin(write_statistics(flushed, sink)));
            let tracked = tx.clone();
            let finish = async move {
                // A task that has stopped already holds nothing.
                let _ = tracked.send(EndpointStatisticsMessage::Shutdown).await;
                if let Some(published) = published {
                    let _ = published.send(CloudEventsMessage::Shutdown).await;
                }
            };
            (None, Box::pin(finish))
        }
        Serving::InSession => (Some(rx), Box::pin(async {})),
    };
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
    Ok(Api {
        router,
        health_checks: health_checks.into_iter().map(|(_, check)| check).collect(),
        background,
        finish,
        statistics,
    })
}

/// The cloud event backends Lakekeeper's configuration names: NATS, Kafka and the
/// tracing log, as upstream's server builds them.
async fn cloud_event_backends() -> Result<Vec<Arc<dyn CloudEventBackend + Sync + Send>>, String> {
    let mut sinks: Vec<Arc<dyn CloudEventBackend + Sync + Send>> = Vec::new();
    if let Some(nats) = lakekeeper_events_nats::build_nats_publisher_from_config().await.map_err(|e| format!("{e:#}"))? {
        sinks.push(Arc::new(nats));
    }
    // The Kafka producer starts a thread that polls it.
    let kafka = crate::without_signals(lakekeeper_events_kafka::build_kafka_publisher_from_config);
    if let Some(kafka) = kafka.map_err(|e| format!("{e:#}"))? {
        sinks.push(Arc::new(kafka));
    }
    if let Some(tracing) = maybe_tracing_cloud_event_backend() {
        sinks.push(tracing);
    }
    Ok(sinks)
}

/// A service an HTTP worker's background task calls, whose statements run as a
/// unit of work in turn with the worker's requests.
#[derive(Debug)]
struct InTurn<T>(T);

/// The endpoint statistics of one flush.
type Statistics = HashMap<ArcProjectId, HashMap<EndpointIdentifier, i64>>;

/// The sink the tracker flushes to: it hands each flush to [`write_statistics`] and
/// returns, so that the tracker goes on receiving while the write waits for its
/// turn, since a request that sends the tracker a call holds the turn until it is
/// received.
#[derive(Debug)]
struct Handoff {
    flushes: tokio::sync::mpsc::UnboundedSender<Statistics>,
    id: &'static str,
}

#[async_trait]
impl EndpointStatisticsSink for Handoff {
    async fn consume_endpoint_statistics(&self, stats: Statistics) -> lakekeeper::api::Result<()> {
        self.flushes.send(stats).map_err(|_| {
            IcebergErrorResponse::from(ErrorModel::internal("the statistics writer stopped", "EndpointStatisticsLost", None))
        })
    }

    fn sink_id(&self) -> &'static str {
        self.id
    }
}

/// Writes each flush handed off to it as a unit of work, until the tracker stops.
async fn write_statistics(mut flushed: tokio::sync::mpsc::UnboundedReceiver<Statistics>, sink: PostgresStatisticsSink) {
    while let Some(stats) = flushed.recv().await {
        let failure = match unit::unit(None, sink.consume_endpoint_statistics(stats)).await {
            Ok(Ok(())) => continue,
            Ok(Err(e)) => e.error.to_string(),
            Err(e) => e.to_string(),
        };
        lakekeeper::tracing::error!("Failed to write endpoint statistics, they are lost: {failure}");
    }
}

#[async_trait]
impl EventCatalog for InTurn<CatalogStoreReader<Store>> {
    async fn user_emails<'a>(
        &self,
        user_ids: &[&'a UserId],
    ) -> Result<HashMap<&'a UserId, UserEmail>, CatalogBackendError> {
        unit::unit(None, self.0.user_emails(user_ids)).await.unwrap_or_else(|e| Err(unit_failed(&e)))
    }

    async fn role_sources(&self, role_ids: &[RoleId]) -> Result<HashMap<RoleId, ArcRoleIdent>, CatalogBackendError> {
        unit::unit(None, self.0.role_sources(role_ids)).await.unwrap_or_else(|e| Err(unit_failed(&e)))
    }
}

fn unit_failed(e: &unit::UnitError) -> CatalogBackendError {
    CatalogBackendError::new_unexpected(std::io::Error::other(e.to_string()))
}
