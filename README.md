# pg_lakekeeper

**Run the Lakekeeper Iceberg REST Catalog natively inside PostgreSQL.**

> [!NOTE]
> **Status: Phases 1 and 2 are implemented and unreleased.** The read-only SQL
> interface below works and is tested against a live Lakekeeper catalog. Phase 2
> runs Lakekeeper itself inside PostgreSQL: its REST API from background workers,
> and a SQL function that answers a catalog request inside the caller's
> transaction. Phase 2 builds Lakekeeper from a branch that adds the few hooks it
> needs, which are not yet part of an upstream release. There is no tagged release
> yet, so column names and function signatures can still change. Phase 3 is a
> proposal.
> If you want to shape them, now is the time: see [Getting involved](#getting-involved).

---

## What it is

`pg_lakekeeper` embeds the [Lakekeeper](https://github.com/lakekeeper/lakekeeper) Iceberg
REST Catalog into Postgres.

It is about the **catalog**: which tables exist, who may see them, what the current
metadata pointer is, who changed it, and when. It is not a query engine: it does not read
Iceberg data files, and it does not turn Postgres into an analytics database.

## Why

Lakekeeper's catalog is already a Postgres database: the rows are the source of truth,
reads are served from them, and the standalone service is a REST layer in front. For a
large share of deployments that instance is the only stateful component in the stack,
already running, already backed up, already monitored, already inside the compliance
boundary.

Running the catalog *as* a Postgres extension rather than *next to* Postgres buys three
things that a separate service cannot offer. The phase in which each one lands is marked:

**SQL-native introspection** (Phase 1). Catalog state becomes queryable with `SELECT`.
Auditors, BI tools, `psql`, and existing Postgres-based governance tooling all work
without a bespoke API client.

**Transactional catalog commits** (Phase 2). A catalog commit and the application's own
SQL writes can share a single transaction. Either both land or neither does. Today,
coordinating a metadata commit with operational state requires an outbox, a saga, or
accepting that the two can drift. This is a property of the SQL write path: commits
arriving over the REST API behave as they do with a standalone Lakekeeper.

**Fewer moving parts** (Phase 2). Once the catalog is embedded, there is no separate
service to deploy, monitor, or upgrade.

## What this is not

- Not a replacement for the standalone Lakekeeper server. The service remains the primary
  deployment mode and will keep getting features first.
- Not related to Lakekeeper's internal `ext_*` extension mechanism. Upstream reserves the
  `ext_*` table prefix for downstream components that store state in the catalog database;
  that is a different meaning of the word "extension" and this project is not one of them.
  We will keep the terminology distinct in docs.

## Install

The extension is built and tested against the Lakekeeper 0.15.3 release, and
`SELECT * FROM pglakekeeper.info` reports the exact upstream commit. It needs
PostgreSQL 15 or newer, because every view is a `security_invoker` view, and is
tested on 15, 16, 17 and 18.

`make` builds the SQL script and the shared library. The library is Lakekeeper's
own code, built with [pgrx](https://github.com/pgcentralfoundation/pgrx); the build
needs Rust 1.96 or newer, the PostgreSQL server development headers, `libclang`,
the ICU development headers, a C and C++ compiler, `cmake` and `perl`, which build
the OpenSSL, protobuf and Kafka libraries Lakekeeper links. Lakekeeper's source is
the `upstream` submodule. Build and install into the PostgreSQL instance that hosts
Lakekeeper's database (the `make install` step writes into PostgreSQL's extension and library
directories and needs permission to do so):

```sh
git submodule update --init
make
make install
psql -d lakekeeper -c 'CREATE EXTENSION pg_lakekeeper'
```

On managed PostgreSQL, where an extension cannot be installed, the same objects
come from a single script:

```sh
make standalone
psql -d lakekeeper -f pg_lakekeeper-standalone.sql
```

The extension finds Lakekeeper's tables by looking for its migration table, so a
`LAKEKEEPER__PG_SCHEMA` deployment installs the same way. Record the schema name
as a setting too, so that restoring into an empty database (where there is no
migration table to find yet) binds to the right schema:

```sql
ALTER DATABASE lakekeeper SET pg_lakekeeper.lakekeeper_schema = 'lakekeeper';
```

The extension's own views and functions go in the `pglakekeeper` schema, so
Lakekeeper's schema can have any other name, `lakekeeper` included. Installation
refuses a `pglakekeeper` schema that already holds other objects.

`SELECT * FROM pglakekeeper.check_schema()` reports what the installation is bound
to and whether the database still matches the upstream build the extension was
written against.

## Using it

Everything is a view or a function in the `pglakekeeper` schema. Reading a view
takes your own `SELECT` privilege on Lakekeeper's tables.

```sql
-- Live tables and views, with their namespace path.
SELECT w.warehouse_name, t.full_name, t.typ, t.location
FROM pglakekeeper.tabular t
JOIN pglakekeeper.warehouse w USING (warehouse_id)
WHERE t.is_live
ORDER BY 1, 2;

-- One table by name. Warehouse names are unique within a project, so the lookup
-- names the project too. Resolving the namespace first reaches the unique index on
-- (warehouse_id, namespace_id, name); full_name is for display and pattern search.
SELECT t.full_name, t.metadata_location
FROM pglakekeeper.namespace n
JOIN pglakekeeper.tabular t USING (warehouse_id, namespace_id)
WHERE n.warehouse_id = (SELECT warehouse_id FROM pglakekeeper.warehouse
                        WHERE project_id = '00000000-0000-0000-0000-000000000000'
                          AND warehouse_name = 'demo')
  AND n.namespace_name = ARRAY['sales', 'eu']
  AND t.name = 'orders';

-- What the current snapshot of a table holds.
SELECT t.full_name, s.total_records, s.total_data_files, s.total_files_size
FROM pglakekeeper.iceberg_table t
JOIN pglakekeeper.table_snapshot s
  ON s.warehouse_id = t.warehouse_id
 AND s.table_id = t.table_id
 AND s.snapshot_id = t.current_snapshot_id;

-- Columns carrying a tag, across every table in the catalog.
SELECT t.full_name, f.field_id, f.name AS column_name, g.tag_name, g.value
FROM pglakekeeper.tag g
JOIN pglakekeeper.iceberg_table t
  ON t.warehouse_id = g.warehouse_id
 AND t.table_id = g.tabular_id
JOIN pglakekeeper.field f
  ON f.warehouse_id = t.warehouse_id
 AND f.tabular_id = t.table_id
 AND f.schema_id = t.current_schema_id
 AND f.field_id = g.field_id
WHERE g.target_type = 'column';

-- The document the catalog would serve for one table.
SELECT jsonb_pretty(pglakekeeper.load_table(
    (SELECT warehouse_id FROM pglakekeeper.warehouse
      WHERE project_id = '00000000-0000-0000-0000-000000000000' AND warehouse_name = 'demo'),
    ARRAY['sales', 'eu'], 'orders'));
```

Names come back under the database default collation, so `LIKE` and `ILIKE` work
on them and equality is case-sensitive. `load_table()` and `load_view()` match
names the way the catalog does, ignoring case.

Full description of the objects and how they are put together:
[ARCHITECTURE.md](ARCHITECTURE.md).

## Running the catalog inside PostgreSQL

Phase 2 runs Lakekeeper in the database server. Load the library when the server
starts, so that the HTTP workers start with it and Lakekeeper's settings are fixed
before anything reads them:

```
shared_preload_libraries = 'pg_lakekeeper'
pg_lakekeeper.database = 'lakekeeper'
pg_lakekeeper.listen_address = '127.0.0.1:8181'
```

Lakekeeper's own configuration comes from the server's environment, through the
`LAKEKEEPER__*` variables a standalone Lakekeeper reads. Set at least
`LAKEKEEPER__PG_ENCRYPTION_KEY`, the key that encrypts the storage credentials
Lakekeeper stores. Some settings work differently inside PostgreSQL:

- The settings of Lakekeeper's database connections and pools have no effect.
  `LAKEKEEPER__PG_SCHEMA` must be unset, or name the schema the extension is bound
  to; a new installation chooses that schema with `pg_lakekeeper.lakekeeper_schema`
  before `CREATE EXTENSION`.
- Lakekeeper's caches are always off.
- The authorizer is Lakekeeper's allow-all authorizer, or OpenFGA with
  `LAKEKEEPER__AUTHZ_BACKEND=openfga` and the `LAKEKEEPER__OPENFGA__*` settings;
  `migrate()` then writes the authorization model to OpenFGA. Authentication is
  what Lakekeeper's configuration selects, such as OpenID Connect. Without it, the
  HTTP workers serve a loopback address only.
- Audit records, when Lakekeeper's configuration turns them on, go to the server
  log.
- Cloud events go to the NATS and Kafka destinations Lakekeeper's configuration
  names, for the requests the HTTP workers serve.

| Setting | Default | Meaning |
|---|---|---|
| `pg_lakekeeper.database` | `postgres` | the database whose catalog the HTTP and task workers serve, and the only one `request()` and `migrate()` run in |
| `pg_lakekeeper.listen_address` | `127.0.0.1:8181` | the address and port the HTTP workers listen on; one other than loopback needs authentication configured |
| `pg_lakekeeper.http_workers` | `4` | the most HTTP workers that serve; `0` starts none |
| `pg_lakekeeper.worker_role` | empty | the role the HTTP and task workers connect as; empty for the bootstrap superuser |
| `pg_lakekeeper.task_workers` | `on` | whether a background worker runs Lakekeeper's task queues |
| `pg_lakekeeper.worker_idle_exit` | `1min` | how long an HTTP worker beyond the first, or a task worker that an HTTP worker started, runs idle before it exits |

All six take effect at server start. Each running HTTP worker and the task worker
take one of the server's `max_worker_processes` slots. A server that receives no
request runs only the first HTTP worker; a busy one runs up to
`pg_lakekeeper.http_workers` HTTP workers and the task worker, by default five of
the eight slots that PostgreSQL provides, which leaves little room for parallel
query and the workers of other extensions, so raise `max_worker_processes` to
suit. A worker that finds no free slot is not started, and the running workers
serve on.

### Background tasks

With `pg_lakekeeper.task_workers` on, a background worker runs Lakekeeper's
background tasks: the expiry of soft-deleted tables, the purge of a
dropped table's files, and the cleanup of the task log. The first HTTP worker
creates the cleanup tasks from Lakekeeper's task schedules, and starts the task
worker when a task is due; the task worker exits once it ran no task for
`pg_lakekeeper.worker_idle_exit`. With `pg_lakekeeper.http_workers` at `0`, the task
worker runs while the server runs and creates the scheduled tasks itself. A
`LAKEKEEPER__TASK_*_WORKERS` setting of `0` turns its queue off. The tasks run as Lakekeeper runs them,
and their transactions take turns in the worker's one database session. No task runs while
`LAKEKEEPER__MAINTENANCE_MODE` makes Lakekeeper read-only. The maintenance-mode
switch of the management API covers only the process that answers it, as in
Lakekeeper: here, one HTTP worker.

The HTTP workers also record Lakekeeper's endpoint statistics for the requests they
serve.

Lakekeeper's idempotency key check starts a cleanup of expired idempotency records
with a probability of 1%. The task worker runs that cleanup in its own session,
never in the transaction of the request whose key check started it. With
`pg_lakekeeper.task_workers` off, expired idempotency records are not deleted.

### Migrating

`pglakekeeper.migrate()` applies Lakekeeper's migrations to the schema the
extension is bound to, creating the schema first if it does not exist. It runs
inside the calling transaction:

```sql
CREATE EXTENSION pg_lakekeeper;
SELECT pglakekeeper.migrate();
```

The HTTP workers wait until the extension is installed and the migrations are
complete, then start serving. After dropping the extension and creating it again for
another schema, restart the server.

### The REST API

The HTTP workers serve Lakekeeper's REST API, the Iceberg REST catalog and
Lakekeeper's management API, at `pg_lakekeeper.listen_address`, so Iceberg clients
connect as they would to a standalone Lakekeeper. The server binds the address
when it starts and the workers share it; each worker answers one request at a
time, and accepts a connection only while it answers none. The server starts one
HTTP worker. A worker that starts a request while every running worker is busy
starts another, up to `pg_lakekeeper.http_workers`, so each request, a health
check included, leaves one worker idle for the next until the limit is reached. A
worker beyond the first exits once it answered no request for
`pg_lakekeeper.worker_idle_exit`. The response to an HTTP/1 request ends its
connection, so that the client's next request goes to an idle worker; the requests
of one HTTP/2 connection are all answered by the worker that accepted it, one at a
time. If the address cannot be bound, for example because another server uses it,
the server logs a warning and starts no HTTP worker. It does the same for an
address other than loopback when Lakekeeper's configuration names no
authentication, so that the catalog is never open to the network without a login.

A `GET` or `HEAD` request may name a snapshot exported with `pg_export_snapshot()`
in the `Pg-Lakekeeper-Snapshot` header. The request is then answered at that
snapshot: it sees what was committed when the snapshot was exported, but not the
exporting transaction's own uncommitted changes. The exporting transaction must
still be open.

```sh
curl -H "Pg-Lakekeeper-Snapshot: 00000004-0000001A-1" \
    http://127.0.0.1:8181/catalog/v1/<prefix>/namespaces
```

### Requests inside a transaction

`pglakekeeper.request(method, path, body, headers, latest)` answers one REST
request inside the calling transaction and returns its status, response headers
and JSON body. A catalog change it makes commits or rolls back with the caller's
transaction, together with the caller's own writes:

```sql
BEGIN;
INSERT INTO app.events (kind) VALUES ('namespace created');
SELECT status, body
FROM pglakekeeper.request('POST', '/catalog/v1/<prefix>/namespaces',
                          '{"namespace": ["sales"]}');
COMMIT;
```

- The caller's settings are unchanged after the call.
- A `GET` or `HEAD` request reads at the snapshot of the calling statement, unless
  `latest` is set; then it reads the latest committed state. The statements of a
  request that writes run at the latest committed state. Under `REPEATABLE READ`,
  the statements Lakekeeper's triggers run take the caller's transaction snapshot,
  and can fail with a serialization error when another session changed the same
  rows since.
- A lookup that finds nothing returns its 404 response, and the transaction
  continues.
- A statement that fails aborts the calling transaction with that statement's
  error. For example, creating a namespace that already exists fails with
  SQLSTATE `23505`, where the REST API answers 409.
- A write that the catalog refuses, with an HTTP status of 400 or above, aborts the
  calling transaction too: the error names the status, and its detail is the
  response body. The caller's own writes therefore never commit without the catalog
  change.
- The request is authenticated and authorized as one over HTTP is: an
  `authorization` entry in `headers` carries the caller's token.
- The call writes its audit record when it returns, before the caller's
  transaction commits or rolls back. The record carries only the email that the
  token names. The call publishes no cloud event and counts toward no endpoint
  statistics, because its changes are not done until the caller commits.
- An extension can call `request()` while the transaction commits, from
  `XACT_EVENT_PRE_COMMIT`. No snapshot is active then, so the extension pushes one
  before the call.
- `request()` and `migrate()` are not granted to `PUBLIC`. They run as the calling
  role, which needs privileges on Lakekeeper's tables.

## Backup and restore

Nothing extra. `pg_dump` and `pg_restore` of the Lakekeeper database carry the
extension with it, and the restore needs no manual step. A deployment using a
named schema needs `pg_lakekeeper.lakekeeper_schema` in effect when the restoring
session connects. A setting at server or role level is. A database-level setting
on the source database is restored only by `pg_restore --create`, so a restore
into a database created beforehand needs the setting made on that database first:

```sql
ALTER DATABASE restored SET pg_lakekeeper.lakekeeper_schema = 'lakekeeper';
```

Upstream schema migrations are never blocked by this extension: upgrade
Lakekeeper as you normally would. After an upgrade,
`SELECT * FROM pglakekeeper.check_schema()` says whether the installed extension
still matches the database.

## Proposed scope

Three phases, ordered so that something useful ships early. **Phase boundaries are open
for discussion**: if you think this is the wrong split, open an issue.

### Phase 1: Read-only SQL catalog access (implemented)

A pure-SQL extension installed into the database that a standalone Lakekeeper service
already uses. The service keeps running unchanged and continues to handle all writes and
all REST traffic; the extension adds read-only views and functions over Lakekeeper's
existing schema, mirroring the catalog API's read endpoints: namespaces, tables, views,
warehouses, roles, and permissions, all queryable with `SELECT`.

- Pure SQL: no background worker and no network listener.
- Installs on any Postgres that already hosts a Lakekeeper database, including managed
  Postgres through the standalone script.
- Write paths are out of scope: writes go through Lakekeeper, standalone or embedded,
  and a pure-SQL write path could race Lakekeeper's own writes.
- Defines the SQL interface Phase 2 builds on.

This is a thin layer, and that is the point: it is small enough to finish and useful on
its own.

### Phase 2: Embedded Lakekeeper (implemented)

Lakekeeper itself compiled into the extension with
[pgrx](https://github.com/pgcentralfoundation/pgrx), with Lakekeeper's persistence
layer reaching the catalog tables through SPI instead of a network connection. SPI
executes inside the calling transaction, so a catalog request made through
`request()` shares the caller's transaction; this is where the transactional-commits
benefit lands. `request()` takes the same method, path and payload as the REST API,
so a client can switch one call site at a time from REST to SQL. The request
handling and the commit logic are upstream's Rust, reused, not rewritten in SQL. The
REST API is served from background workers, so Spark, Trino, PyIceberg, and the rest
of the Iceberg ecosystem connect exactly as they would to a standalone Lakekeeper.

This is the phase where the separate service becomes unnecessary: Lakekeeper's
REST API, its background tasks and its authorization all run inside PostgreSQL.
Lakekeeper's PostgreSQL backend builds unchanged: the extension's build puts its
own implementation of the part of sqlx's API that backend uses, over SPI, in place
of sqlx. Until upstream releases the few hooks the extension calls, the `upstream`
submodule tracks a branch that adds them.

### Phase 3: Beyond core Lakekeeper

Capabilities that only make sense with the catalog inside the database, and that are not
part of core Lakekeeper yet. For example:

- Queued commits: order and apply competing metadata commits server-side instead of
  failing them back to clients for retry.
- Multi-node commit ordering for active-active Postgres setups, using a bakery-style
  ticketing algorithm; any node accepts commits, no node is the catalog primary.
- Catalog reads and commit conflict detection built on Postgres MVCC rather than
  optimistic retries at the API layer: one REPEATABLE READ transaction sees the whole
  catalog at a single point in time, and a multi-table commit is N pointer updates in
  one transaction.

Whatever proves generally useful here is a candidate to contribute upstream.

## Constraints and open questions

Known problems, several unresolved. Outside expertise on any of them is welcome.

**Managed Postgres stops at Phase 1.** Phase 1 is pure SQL and installs anywhere. Phases
2 and 3 need a Postgres that can load a custom Rust extension, which today means
self-managed.

**Background worker containment.** A misbehaving background worker affects the whole
cluster, not just the catalog. Each HTTP worker is a background worker of its own. A
panic in a request handler becomes a 500 response; a panic in a worker's main loop
becomes a PostgreSQL error that ends the worker, which the postmaster restarts if
it is one the postmaster started, and which is otherwise started again when it is
needed; a panic in a task a worker spawns, such as its health checks, ends only that task. In
`request()`, a panic becomes a PostgreSQL error in the calling transaction. A crash,
such as a segmentation fault, still restarts the whole cluster, as it would in any
extension.

**Postgres is not an HTTP server.** Hosting a tokio runtime and an axum listener inside
the postmaster's process tree is an unusual shape. Doable, and others have done similar
things, but it will surprise Postgres DBAs and needs careful documentation.

**Lockstep with upstream.** The extension builds against Lakekeeper's persistence layer,
which is not a stable public API, so we track upstream releases in lockstep. Two rules
keep that cheap: the views are the stable interface, versioned with upstream's
migrations, and the embedded build needs no change to Lakekeeper's PostgreSQL backend:
the extension's build puts its own implementation of the part of sqlx's API the backend
uses in place of sqlx. Upstream's own tests then run against it unchanged.

**Toolchain.** Upstream Lakekeeper targets a recent Rust MSRV, and `pgrx` has
historically lagged on new toolchain support. Lakekeeper 0.15.3 and pgrx 0.19.5
build together on Rust 1.98.1, the toolchain CI uses.

**Version skew.** Extension version, upstream Lakekeeper version, and Postgres major
version form a three-dimensional support matrix. We should decide early how narrow to
keep it.

## Getting involved

This project needs people who know Postgres extension internals, `pgrx`, or the Iceberg
REST specification, and people who have operated a catalog in production and can say
which of the above tradeoffs actually matter.

- Start with the issues tagged [`good first issue`](../../labels/good%20first%20issue).
- Design discussion happens in [Discussions](../../discussions) and in the
  [Lakekeeper community channels](https://github.com/lakekeeper/lakekeeper#community).
- For anything larger than a bugfix, open an issue before a PR so we can agree on the
  approach first.

Disagreement with the scope above is useful input, not an obstacle. If you think Phase 2
is a bad idea, say so in an issue; that is a cheaper way to find out than building it.

## License and contributions

Licensed under the [Apache License, Version 2.0](LICENSE), matching upstream Lakekeeper.

Contributions require signing the same Contributor License Agreement used by upstream
Lakekeeper. Signing is handled by [CLA assistant](https://github.com/cla-assistant/cla-assistant):
when you open your first pull request, a bot will comment with a link, and you sign in the
PR itself. It takes about a minute and is a one-time step covering all Lakekeeper
repositories.

If you are contributing on behalf of an employer, make sure you have authority to do so;
some organizations require a corporate CLA instead.

## Related projects

- [Lakekeeper](https://github.com/lakekeeper/lakekeeper) — the Iceberg REST Catalog this
  extension embeds
- [Apache Iceberg](https://iceberg.apache.org/) — the table format and REST specification
- [pgrx](https://github.com/pgcentralfoundation/pgrx) — the Rust framework Phase 2 is
  built with
