# Architecture

`pg_lakekeeper` is a PostgreSQL extension that runs the
[Lakekeeper](https://github.com/lakekeeper/lakekeeper) Iceberg REST Catalog inside
PostgreSQL. It has two parts:

- SQL objects that give read-only access to the catalog state by reading
  Lakekeeper's tables directly. They install into any database that holds those
  tables, including one a standalone Lakekeeper writes to, and come as a single
  script where an extension cannot be installed.
- A shared library built from Lakekeeper's own Rust code. It serves Lakekeeper's
  REST API from background workers and answers a REST request inside the calling
  SQL transaction. Lakekeeper's statements run through SPI in the backend that
  serves the request.

The sections up to [Version pinning](#version-pinning) describe the SQL objects.
[The native part](#the-native-part) describes the library.

## Objects

The extension creates two objects per published relation, in its own schema
(`pglakekeeper`):

- a function named with a leading underscore (`_warehouse`, `_tabular`, `_field`),
  `LANGUAGE sql STABLE`, whose body is one `SELECT` over Lakekeeper's tables and
  whose `RETURNS TABLE` clause declares the published column names and types;
- a view over that function, `WITH (security_invoker = true)`, defined as
  `SELECT * FROM @extschema@._name()`.

Four objects describe the installation itself:

| Object | Holds |
|---|---|
| `_pin()` | the upstream commit, release version, migration count and migration digest this extension version was written against |
| `_lakekeeper_schema()` | the schema this installation is bound to |
| `_resolve_lakekeeper_schema()` | the schema resolution rule, evaluated at call time |
| `check_schema()` | one row per check: the binding, the presence of upstream migrations, and the migration digest against the pin |

`info` and `migration` are views over those and over Lakekeeper's migration table.

The document functions (`schema_json`, `table_metadata`, `load_table`,
`view_metadata`, `load_view`) are `LANGUAGE plpgsql STABLE` and return `jsonb`.

## Schema binding

Lakekeeper's tables live in the schema its `LAKEKEEPER__PG_SCHEMA` setting names,
or in `public` when it names none. Each function body names that schema literally,
resolved once during installation in this order:

1. the `pg_lakekeeper.lakekeeper_schema` setting, when it is set;
2. the single schema containing a `_sqlx_migrations` table;
3. `public`.

`_define(text)` takes a definition, replaces the `@lk@` marker with
`quote_ident()` of the resolved name, and executes it. Every definition that reads
Lakekeeper's tables is installed through it, so no installed body resolves a
relation through the caller's `search_path`. `_define` is dropped when
installation finishes.

`check_schema()` re-runs the resolution at query time and compares it against the
binding, so a database whose layout no longer matches its installed extension is
named by that check.

Because the binding is fixed at installation, a deployment that puts Lakekeeper in
a named schema sets `pg_lakekeeper.lakekeeper_schema` at server, database or role
level, and the setting has to be in effect when `pg_restore` opens its connection
to the target database. A server or role setting is. A database-level setting is
in effect only when `pg_restore --create` recreates the database with it, or when
it was made on the target database before the restore.

## Why the function layer exists

A view defined directly over Lakekeeper's tables records a dependency on each of
them. A function with a string body records none, and that gives three properties.

**The extension installs into a database that holds no Lakekeeper tables.**
`CREATE EXTENSION` runs with `check_function_bodies` off, so a body naming a table
that does not exist yet is stored without being parsed. A dump emits
`CREATE EXTENSION` before any table, so `pg_restore` of a database holding both
Lakekeeper's schema and this extension is one command with no manual step.

**Upstream migrations are never blocked.** No `pg_depend` row points from an
extension object to a Lakekeeper table, so an upstream
`ALTER TABLE ... ALTER COLUMN ... TYPE` does not have to drop anything here.
Upgrading Lakekeeper is upgrading Lakekeeper.

**Queries plan as though the views read the tables directly.** The planner inlines
a set-returning SQL function that is `LANGUAGE sql`, returns a set, and is not
`STRICT`, not `VOLATILE`, not `SECURITY DEFINER` and carries no `SET` clause.
Every `_name()` function meets those conditions, so a predicate on a view column
reaches the upstream index. `pgl_test.inlined()` asserts it for each view by
failing on a plan that contains a function scan over one of them.

Schema drift reports itself by name at query time: a renamed upstream column makes
the body fail to resolve, and a changed type fails against the `RETURNS TABLE`
declaration.

## What the interface covers

Catalog state, in relational form:

| Area | Views |
|---|---|
| Server and tenancy | `server`, `project`, `warehouse` |
| Naming | `namespace`, `tabular` |
| Iceberg tables | `iceberg_table`, `table_property`, `table_snapshot`, `table_ref`, `table_snapshot_log`, `table_metadata_log`, `table_partition_field`, `table_sort_field`, `table_statistics`, `partition_statistics`, `table_encryption_key` |
| Schemas | `tabular_schema`, `field` |
| Iceberg views | `iceberg_view`, `view_version`, `view_representation`, `view_property`, `view_version_log` |
| Other table formats | `generic_table`, `generic_table_property` |
| Identity | `users`, `role`, `role_assignment`, `role_membership` |
| Authorization | `grant` |
| Classification | `tag_definition`, `tag_allowed_value`, `tag` |
| Installation | `info`, `migration` |

`tabular` is the one relation covering tables, views and generic tables together,
because Lakekeeper stores all three in one table and names are unique across them
within a namespace. `iceberg_table`, `iceberg_view` and `generic_table` join it to
the per-kind detail.

Detail views are keyed by ids, not names: joining `table_property` to
`iceberg_table` on `(warehouse_id, table_id)` gives the name. Every join onto a
tabular or a namespace carries `warehouse_id`, because those ids are unique only
within a warehouse.

Key material is never read. `warehouse.storage_profile` is the profile document,
which holds bucket, endpoint and region settings, and
`warehouse.has_storage_credential` reports only whether a credential is stored.
`table_encryption_key` names the keys a table references and who wrapped them,
without the wrapped key itself.

`grant` rows are what the catalog stores. An authorizer that keeps its own grant
store enforces from there, and the allow-all authorizer records grants without
enforcing any of them.

## Derived columns

| Column | Derived from |
|---|---|
| `namespace.namespace_path` | `namespace_name` joined with dots |
| `namespace.parent_namespace_name` | `namespace_name` without its last element, null at depth 1 |
| `tabular.location` | `fs_protocol` and `fs_location` |
| `tabular.full_name` | upstream's `concat_namespace_name_tabular_name()` |
| `tabular.is_live` | `deleted_at IS NULL AND (metadata_location IS NOT NULL OR typ = 'generic-table')`, the predicate of upstream's partial index |
| `iceberg_table.current_snapshot_id` | the `main` row of `table_refs` |
| `iceberg_view.current_version_id` | `current_view_metadata_version` |
| `table_snapshot` counters | the standard keys of the snapshot `summary`, as `bigint` columns; `summary` keeps every key the writer set |
| `table_ref` retention columns | the ref's `retention` document |
| `table_partition_field`, `table_sort_field` | the stored spec documents, one row per field through a lateral join that keeps a row for an empty spec |
| `field.node_role` | the parent row's `type_kind`: a struct member is a `field`, a list member an `element`, a map's two members `key` and `value` |
| `field.type_name` | `iceberg_type_name(type_kind, type_params)`, which renders `decimal(12, 2)` and `fixed[16]` |
| `grant.resource_name` | the resource named by `resource_type` |
| `grant.tabular_type` | the joined tabular's kind, so a grant on a table, a view and a generic table are distinguishable |
| `tag.target_type` | which target id columns are set |

## JSON documents

Iceberg clients speak in documents, and the catalog assembles those documents from
the same rows the views expose. Five functions assemble them in SQL:

- `schema_json(warehouse_id, tabular_id, schema_id)` builds one Iceberg schema.
  Nested types recurse through two internal functions, `_field_members` and
  `_field_type`, which call each other.
- `table_metadata(warehouse_id, table_id)` builds the table metadata document.
  Keys that the catalog omits when empty are omitted here too. Format version 3
  adds `next-row-id` to the document and a row lineage range (`first-row-id` and
  `added-rows`) plus an optional `key-id` to each snapshot, all read from the
  columns that hold them. Two cases raise instead of returning a document that
  looks complete: a format version 1 table, whose document has a different shape,
  and a table carrying encryption keys, whose document includes wrapped key
  material that this extension does not read.
- `view_metadata(warehouse_id, view_id)` builds the view metadata document. A view
  document always carries `properties`, empty or not, where a table document omits
  the key when there are none; each follows what the catalog serves.
- `load_table(warehouse_id, namespace, name)` and
  `load_view(warehouse_id, namespace, name)` return the load response,
  `metadata-location` and `metadata`, for a table or view named the way the
  catalog API names it. They return null when no live table or view has that name.

The test suite compares these documents against responses captured from the
catalog's own REST API on the same data.

## Collation

Lakekeeper stores names under a non-deterministic ICU collation
(`case_insensitive`), which is how catalog name lookups ignore case. A
non-deterministic collation rejects `LIKE`.

The function boundary settles this: a column declared `text` in `RETURNS TABLE`
comes back under the database default collation whatever the underlying column
carries. In these views `LIKE` and `ILIKE` both work, and equality is
case-sensitive.

`load_table()` and `load_view()` resolve their arguments against the upstream
columns, so they match names the way the catalog matches them, case-insensitively
and through the unique indexes.

## Lookups

Upstream's unique index on tabulars is `(warehouse_id, namespace_id, name)`. A
point lookup by name therefore resolves the namespace first, through
`(warehouse_id, namespace_name)`, and joins `tabular` on `namespace_id`; the
planner then reaches the tabular row by index. Filtering `tabular` on
`namespace_name` directly scans the warehouse. `full_name` is computed per row and
has no equality index; it is for display and for `LIKE`.

## Security

Every view is `security_invoker`, so reading one checks the caller's privileges on
Lakekeeper's tables. Installation grants `USAGE` on the extension schema and
`SELECT` on its views to `PUBLIC`, which gives a role exactly the catalog rows it
could already read and nothing else. Those grants cover every relation in the
schema, so installation refuses a schema that already holds other objects.

`request()` and `migrate()` are revoked from `PUBLIC`. They run as the calling
role, which needs the privileges Lakekeeper's statements need on its tables, and
`migrate()` creates those tables. The HTTP workers run as
`pg_lakekeeper.worker_role`.

## Version pinning

The extension reads Lakekeeper's tables by name, so it is written against one
upstream schema. `_pin()` records the upstream commit, release version, migration
count and a digest over the applied migrations. Installation compares the digest
against the database and raises when they differ, naming both;
`SET pg_lakekeeper.allow_unsupported_schema = on` turns that into a warning. A
database with no `_sqlx_migrations` table, such as one mid-restore, gets a notice
and the installation proceeds.

`tools/repin.sh` regenerates `sql/005_pin.sql` by running the pinned upstream
image's migrations against an empty database and reading the result.

## The native part

### Lakekeeper without sqlx

Lakekeeper's crates take sqlx from crates.io. The `[patch.crates-io]` section of
`Cargo.toml` puts `sqlx-spi` in its place: a crate named `sqlx` that implements the
part of sqlx's API those crates use over an `Engine` trait the extension installs,
so Lakekeeper's code compiles unchanged and sqlx is not compiled. Its query macros,
in `sqlx-spi-macros`, read the descriptors sqlx keeps under `.sqlx/` and produce
the types sqlx's macros produce. Values cross the trait in PostgreSQL's binary
format, the format sqlx sends, so no setting such as `DateStyle` changes a value on
the way. sqlx's connection and pool setup is there for code the extension never
runs: its options keep no settings, and connecting fails, because the catalog runs
in the calling session and opens no connections.

The `upstream` submodule tracks a Lakekeeper branch with the four changes the
extension needs: a hook that the idempotency key check calls in place of spawning
its cleanup of expired idempotency records, a public drain for a task runner,
`serve` on any listener, and a public period for the task schedule materializer.

### The engine

`src/engine.rs` implements the `Engine` trait over SPI. A statement is prepared
with `SPI_prepare` on first use and kept, up to 100 plans per backend, the number
sqlx keeps per connection. Parameters go through each type's receive function and
results through its send function. A statement that raises an error is caught
with its full error data: SQLSTATE, message, detail, hint, and the schema, table,
column and constraint it names.

Lakekeeper's code opens logical transactions and savepoints, and the engine maps
them onto the backend's transaction in one of two modes.

**Joined**, for a request inside the caller's transaction. The engine never
begins, commits or rolls back the backend's transaction. A logical commit records
that the logical transaction ended, and the caller's commit makes the work
durable. A failed statement ends the call: the engine makes no further PostgreSQL
call, and the call re-raises the statement's error, which aborts the caller's
transaction as the statement would have had the caller run it. A logical
transaction that rolls back after writing also fails the call, because its writes
belong to the caller's transaction and cannot be undone apart from it.

**Owned**, for the background workers. The engine starts and ends the backend's
transactions. A statement outside any logical transaction runs in a transaction of
its own, a savepoint is a subtransaction, and the backend's transaction commits
when no open logical transaction has run a statement; one that has run none holds
nothing in the backend, as a client's `BEGIN` holds nothing before its first
query. Lakekeeper's code can hold logical transactions open at the same time, and
they share the one backend transaction, so at most one of them may write, and a
statement outside them may only read while they are open. A second writer gets
SQLSTATE `25001`. A failed statement rolls back the innermost savepoint it ran
in, or the backend's transaction; the commit of a logical transaction whose own
statement failed is then a rollback, as PostgreSQL's `COMMIT` of a failed
transaction block is. When the backend's transaction rolls back after a logical
transaction that wrote has committed into it, the unit of work fails with
SQLSTATE `40003` rather than report that work as done.

A statement of a read-only logical transaction runs with the backend's
transaction read-only, so PostgreSQL refuses a write in it with its own error.
Each statement is bound by `statement_timeout`, as a client's statement is.

A statement counts as a write when it uses its command ID and has inserted,
updated, deleted or locked a row: a statement that touches no row, such as a
`DELETE` that matches nothing, assigns no transaction ID and reports no rows, and
does not count.

### A request inside a transaction

`request(method, path, body, headers, latest)` builds an HTTP request, passes it
to Lakekeeper's router in the calling backend, and returns the response as a
`response` row: status, headers and the JSON body. Its statements run in joined
mode inside the calling transaction.

- The call runs at a new GUC nest level that sets the settings sqlx sets on
  Lakekeeper's connections (`client_encoding`, `DateStyle`, `TimeZone` and
  `extra_float_digits`), `IntervalStyle`, a `search_path` that starts with the
  schema of Lakekeeper's tables, and `client_min_messages = warning`, so that a
  notice from Lakekeeper's statements does not reach the caller. It rolls them
  back before it returns, so the caller's settings are unchanged.
- A `GET` or `HEAD` request that does not set `latest` reads at the snapshot of
  the calling statement, in read-only mode, and needs no transaction ID. Every
  other statement Lakekeeper's code runs, and every statement of a call that sets
  `latest`, runs at the latest committed state, so a write under
  `REPEATABLE READ` sees what it conflicts with. The statements of Lakekeeper's
  triggers, and of a migration script, take the transaction's snapshot as SPI
  gives it: under `REPEATABLE READ`, the caller's transaction snapshot.
- A lookup that finds nothing returns its 404 response, and the transaction
  continues.
- A response to any other method than `GET` and `HEAD` with a status of 400 or above
  is raised as an error, so that the caller's own writes never commit without the
  catalog change.
- The function can be called from `XACT_EVENT_PRE_COMMIT`, under a snapshot that the
  callback pushes, so that a catalog commit is the last work of a transaction.
- Lakekeeper's one deferred trigger, `update_counts`, fires before the call returns,
  under the call's settings, rather than at the caller's commit, and stays immediate
  for the rest of the transaction. So does an application's deferrable constraint of
  the same name in Lakekeeper's schema. The internal triggers of a deferrable foreign
  key that the caller's tables hold into the catalog still fire at the caller's commit.
- The function can be called from a thread other than the backend's main thread,
  provided no other thread runs PostgreSQL code in that backend meanwhile
  (`#[pg_guard(unsafe_entry_thread)]`).
- The call checks for a cancel request and a statement timeout every 100 ms
  while it waits, for example on the object store.

`request()` and `migrate()` refuse a database other than `pg_lakekeeper.database`,
because no task worker would run the tasks created there.

Each call runs a single-threaded tokio runtime on the calling thread, so every
statement reaches PostgreSQL from the thread that called in. A thread the runtime
starts for blocking work, such as name resolution, blocks every signal, because
PostgreSQL's signal handlers expect to run on the backend's own thread.

`migrate(force_idempotent_hooks)` applies Lakekeeper's migrations and runs its
post-migration hooks in the same way. Lakekeeper applies its pending migrations in
one transaction, so the migration commits or rolls back with the caller's
transaction. The authorization model that `migrate()` writes to OpenFGA, when
Lakekeeper's configuration selects that authorizer, stays written if the caller's
transaction rolls back. When the schema of Lakekeeper's tables does not exist,
`migrate()` creates it first.

### The HTTP workers

With the library in `shared_preload_libraries`, the postmaster binds
`pg_lakekeeper.listen_address` once at start, and starts the first HTTP worker,
a background worker connected to `pg_lakekeeper.database` as
`pg_lakekeeper.worker_role`, which accepts connections on that one socket. An
address that cannot be bound, for example because another server already serves
it, is logged, and no worker starts. The same holds for an address other than
loopback when Lakekeeper's configuration names no authentication, neither an OpenID
Connect provider nor Kubernetes.

The workers count, in shared memory, how many of them run and how many answer a
request. A worker that starts a request while every running worker is busy asks
for another as a dynamic background worker, up to `pg_lakekeeper.http_workers`, so
that the next request finds one idle. The first worker's place always counts, also
while the postmaster restarts it. Another worker counts itself when its process
starts, so one that the postmaster could not start is never counted; until the
worker asked for runs, no other is asked for, for at most 5 seconds, which also
limits the warning a worker logs when no `max_worker_processes` slot is free. Each
worker forked from the postmaster inherits the listening socket. A worker accepts
a connection only while it answers no request, so that the connection goes to a
worker that answers it at once; after it accepted one, it accepts the next only
once a request arrived, or after 100 milliseconds, so that a burst of connections
does not all go to the worker that accepts first. The response to an HTTP/1
request has `Connection: close`, because a connection kept open would send the
client's next request to the worker that accepted it, even while that worker is
busy and others are idle; HTTP/2 has no such header, so the requests of one HTTP/2
connection stay with its worker. A worker beyond the first exits once it accepted
no connection and answered no request for `pg_lakekeeper.worker_idle_exit`. Each
worker waits until
the extension is installed and Lakekeeper's migrations are complete, then serves
Lakekeeper's router with Lakekeeper's own HTTP server loop. Each worker answers one
request at a time in owned mode and runs Lakekeeper's health checks between
requests. A request that is dropped before it finishes, because its client went
away, has its transaction rolled back. After each request the worker reports its
table statistics, as a backend does when it goes idle, so that autovacuum sees its
writes; a cancel request that arrives between requests is ignored, as a backend
ignores one that arrives while it waits for a command.

A worker also runs the services upstream's server runs beside its router, each
call to the database as a unit of work in turn with the requests (`src/unit.rs`):

- the endpoint statistics tracker, which counts the worker's requests and, at
  `LAKEKEEPER__ENDPOINT_STAT_FLUSH_INTERVAL`, hands the counts to a task that writes
  them through Lakekeeper's PostgreSQL sink. The tracker does not wait for the
  write, because a request that sends it a call holds the turn until the call is
  received;
- the audit listener, whose records go to the server log through the worker's
  tracing subscriber, and which reads the emails and role sources it adds to a
  record from the catalog;
- the cloud event publisher, for the NATS, Kafka and tracing destinations
  Lakekeeper's configuration names. The worker creates the Kafka producer, which
  starts a thread to poll it, with every signal blocked, so that the thread runs
  none of PostgreSQL's signal handlers.

A `GET` or `HEAD` request with the `Pg-Lakekeeper-Snapshot` header is answered at
the snapshot it names, an identifier returned by `pg_export_snapshot()`: each
transaction the request starts is `REPEATABLE READ` and imports that snapshot. The
exporting transaction must still be open. The header on any other method, or a
snapshot that cannot be imported, gets a 400 response.

A worker exits on SIGTERM. The first is restarted after 5 seconds unless the
server is shutting down, as it is after an error; the others are started again
when they are needed. Before it exits, it tells the statistics
tracker and the cloud event publisher to finish, and waits at most 20 seconds for
them to write and publish what they hold, as upstream's server waits for its
services. It exits when the postmaster exits, and rereads the configuration files
on SIGHUP. `pg_cancel_backend()` cancels the statement a worker is running.

### The task worker

With `pg_lakekeeper.task_workers` on, one background worker runs Lakekeeper's task
queues with upstream's own code: the soft-deletion queue, which removes
soft-deleted tables once they expire; the purge queue, which deletes a dropped
table's files; and the task-log cleanup queue. A queue that
`LAKEKEEPER__TASK_*_WORKERS`, or its `ICEBERG_REST__` form, sets to zero is not run.
The queues' workers, as many as Lakekeeper's configuration gives each queue, run
as tokio tasks, as in Lakekeeper, and share the worker's one database session.
`sqlx-spi` therefore runs one task's transactions at a time: a transaction, or a
statement outside one, waits while another tokio task holds a transaction open,
and a task that holds one opens more without waiting. The engine's one-writer
rule then holds without units of work.

The first HTTP worker runs Lakekeeper's task schedule materializer, which creates
the queues' scheduled tasks, each pass a unit of work, at the materializer's
period. After each pass, when no task worker runs, it asks Lakekeeper how many
tasks of each queue the task worker runs are due or have a heartbeat that expired,
and if there are any, starts one as a dynamic background worker. The task worker
exits once it ran no task for `pg_lakekeeper.worker_idle_exit`. A task worker that
starts while another runs, which can happen after the first HTTP worker is
restarted, exits at once. On a server with no HTTP worker, because
`pg_lakekeeper.http_workers` is zero or the address is not served, the
postmaster starts the task worker and restarts it after 5 seconds. A running task
worker also runs the materializer, whose transactions take turns with the tasks'
in the same way.

Lakekeeper's idempotency key check starts a cleanup of expired idempotency records
with a probability of 1%, by spawning a tokio task. Spawned in the session that serves
the request, the cleanup's `DELETE` would run inside the caller's transaction for
`request()`, which runs a call's spawned tasks before it returns, and hold its row
locks until the caller ends. The extension therefore sets Lakekeeper's cleanup
hook, which sets a flag in shared memory in place of spawning the task. Each pass
of the task worker that finds the flag set clears it and runs the cleanup, which
deletes at most 1000 records, and the first HTTP worker starts a task worker for
the flag as for a due task. With `pg_lakekeeper.task_workers` off, no cleanup runs.

The task worker connects and waits as the HTTP workers do, and stops through
Lakekeeper's own drain: it picks no more tasks and lets the running ones finish, for
at most 20 seconds when it was told to stop. It runs nothing while
`LAKEKEEPER__MAINTENANCE_MODE` makes Lakekeeper read-only, and the first HTTP worker
then starts none. The maintenance-mode switch of the management API covers only
the process that answers it, as in Lakekeeper, so it reaches one HTTP worker and no
task worker.

### Configuration

When the library is preloaded, `_PG_init` sets the environment variables that
turn off every Lakekeeper cache and the recording of cache changes, before
anything reads Lakekeeper's configuration. Each backend would hold its own cache,
and Lakekeeper evicts a changed entry only in the process that changed it.
`request()` and `migrate()` refuse to run when the library was not preloaded,
because the caches would then be on.

The rest of Lakekeeper's configuration comes from the server process's
environment, the `LAKEKEEPER__*` variables a standalone Lakekeeper reads, such as
`LAKEKEEPER__PG_ENCRYPTION_KEY` and the OpenID Connect settings. The settings of
Lakekeeper's database connections have no effect, and `LAKEKEEPER__PG_SCHEMA`, which
Lakekeeper's migrations and migration check read, must be unset or name the bound
schema. The authorizer is Lakekeeper's allow-all authorizer, or its OpenFGA
authorizer when `LAKEKEEPER__AUTHZ_BACKEND` is `openfga`; another name is refused.
`migrate()` writes the authorization model to OpenFGA, as upstream's `migrate`
command does. Authentication is what Lakekeeper's configuration selects.

A call to `request()` runs the tasks it spawns, such as the dispatch of its audit
records, before it returns. Its audit listener reads nothing from the catalog,
because Lakekeeper's lookups are best-effort and a failed one inside the caller's
transaction would abort it, so its records carry only the email its token names.
It publishes no cloud events and records no endpoint statistics, because its
changes are not done until the caller commits. Its tracing subscriber sends
Lakekeeper's log, audit records included, to the server log. The calls of one
backend share a runtime: the router keeps clients, such as OpenFGA's, whose
connections belong to the runtime they were made on.

| Setting | Default | Meaning |
|---|---|---|
| `pg_lakekeeper.database` | `postgres` | the database whose catalog the HTTP and task workers serve, and the only one `request()` and `migrate()` run in |
| `pg_lakekeeper.listen_address` | `127.0.0.1:8181` | the address and port the HTTP workers listen on; one other than loopback needs authentication configured |
| `pg_lakekeeper.http_workers` | `4` | the most HTTP workers that serve; `0` starts none |
| `pg_lakekeeper.worker_role` | empty | the role the HTTP and task workers connect as; empty for the bootstrap superuser |
| `pg_lakekeeper.task_workers` | `on` | whether a background worker runs Lakekeeper's task queues |
| `pg_lakekeeper.worker_idle_exit` | `1min` | how long an HTTP worker beyond the first, or a task worker that an HTTP worker started, runs idle before it exits |

The six settings take effect at server start.

## Test architecture

```
tools/fixture/    docker-compose.yaml  upstream.env  populate.sh  generate.sh
test/fixture/     schema.sql  data.sql  api/*.json  UPSTREAM
test/             sql/  expected/  helper/pgl_test.sql
test/native/      at_commit.c
test/client/      test_request.py
test/upstream/    run.sh  run-one.sh  skip.txt
ci/               lint.sh  test.sh  inside.sh  load-db.sh
                  restore-test.sh  restore-inside.sh  canary.sh  check-parity.sh  all.sh
                  native-test.sh  native-inside.sh  openfga-test.sh  openfga-inside.sh
                  upstream-test.sh  upstream-inside.sh  build-cache.sh
```

`tools/fixture/generate.sh` brings up the pinned upstream image against PostgreSQL
and an S3 store, runs `populate.sh` to create catalog content through the REST API,
and dumps the result. The content is chosen to make every shape the views render
appear at least once: three warehouses including a deactivated and a protected
one, namespaces three deep, a table with nested struct, list and map fields and an
identifier field, a partition spec and a sort order, two snapshots with a branch
and a tag, both statistics kinds, an Iceberg view with two versions and two
dialects, a generic table, tags of all three value kinds on all six target kinds,
grants at every resource level, a soft-deleted table, a protected table, one table
per allowed format version, a format version 3 table whose snapshots carry a row
lineage range and an encryption key reference, a table with an encryption key
registered, a view with a default catalog, and a table with a history: two schemas
with a dropped and a renamed column and columns with defaults, two partition specs,
two sort orders, append, overwrite and delete snapshots, a removed snapshot, and
changed properties. `populate.sh` also captures the REST responses
the document functions are compared against, with vended storage credentials
removed.

The fixture is dumped on the oldest supported major so it loads on all of them,
and committed, so the suite needs only PostgreSQL and the repository.

`ci/test.sh <major>` builds a container image from `postgres:<major>` plus the
server development package and a Rust toolchain, starts it, and runs `ci/inside.sh` there, so a local
run and a CI run execute the same steps. `ci/build-cache.sh` names the build
volumes its containers mount, one target volume per checkout, and the scripts build
under a lock on it, so that no run installs a library another run is still building.
`ci/load-db.sh` builds the test database:
fixture, extension, helpers, and the captured REST responses in `pgl_test.api`.
Setting `LAKEKEEPER_SCHEMA` moves the fixture out of `public` first, which
exercises the binding against a named schema.

Tests are `pg_regress` scripts under `test/sql`, checked against `test/expected`.
The assertions rest on a few helpers. `pgl_test.ok(condition, message)` raises a
named error, which `pg_regress` records in the diff and then continues past, so
one run reports every failure. `pgl_test.inlined(query)` fails when the plan for a
query contains a function scan over one of the extension's functions.
`pgl_test.doc_eq(ours, theirs)` compares two documents key by key through
`pgl_test.section_eq`, which is exact except for the sections the catalog serves
from unordered collections; `pgl_test.id_key` names those sections (`schemas`,
`partition-specs`, `sort-orders`, `snapshots`, `statistics`,
`partition-statistics`, `versions`) with the key that identifies an element, and
`section_eq` sorts both sides by it before comparing. The order inside an element,
such as the fields of a schema or a spec, and the order of the three logs, are
compared as served.

The captured responses are the oracle twice over. The document functions are
compared against them whole. Each detail view is then compared against the matching
section of the same response through `pgl_test.table_parity` and
`pgl_test.view_parity`, for every table and view captured, because a view and a
document function read the same upstream rows through different expressions, and
only one of the two would otherwise be checked.

`test/sql/02_guard.sql` tampers inside a transaction and rolls back, so the
failure paths are exercised: a changed migration checksum, a binding that no
longer resolves, a renamed upstream column, and a changed upstream column type.

`test/sql/01_contract.sql` holds a snapshot of every column of every upstream
table, with its type, nullability and collation, plus every enum's labels. An
upstream change shows up as a diff that names it.

`ci/restore-test.sh` dumps a database holding Lakekeeper's schema, this extension
and the test helpers, restores it into an empty database with
`pg_restore --exit-on-error`, and runs the suite against the restored copy.

`ci/native-test.sh <major>` builds the library in a server container, restarts the
server with the library preloaded, and runs `ci/native-inside.sh` there, with an
S3 store, NATS and Kafka on the same network. It covers the migration in a
rolled-back and in a committed transaction, the HTTP workers, a request that
leaves the caller's settings unchanged, catalog writes that commit and roll back
with the caller, a 404 response that leaves the transaction usable, a failed
statement's SQLSTATE reaching the caller, reads at an exported snapshot over HTTP
and inside the exporting transaction, `request()` and `migrate()` refused in a
database the workers do not serve, table commits over HTTP and through
`request()`, in a statement and in a commit callback (`test/native/at_commit.c`),
at `READ COMMITTED` and `REPEATABLE READ`, on top of a commit another session made
since the transaction's snapshot, a refused table commit that aborts the caller's
transaction, an application's deferred trigger that fires at the commit and not
during a catalog write, an application's constraint named as Lakekeeper's deferred
trigger, no task worker while no task is due, a due task schedule
that becomes a task, no task worker for the queue that
`ICEBERG_REST__TASK_LOG_CLEANUP_WORKERS=0` gives no workers, the signal masks of
the threads the workers start, a task worker started to purge a dropped table's
files that exits once idle, a task worker started again to expire a soft-deleted
table, `statement_timeout` ending a wait for a lock, HTTP workers started while
every one waits on a lock, up to `pg_lakekeeper.http_workers` and no more, also
after the first one was terminated, that exit once idle, a connection per HTTP/1 request, endpoint statistics, and the
cleanup of expired idempotency records that idempotency key checks ask for, over
HTTP and from `request()` in a transaction that the cleanup leaves untouched; the
test server sets `pg_lakekeeper.worker_idle_exit` to 2 seconds. Afterwards it
checks, from the host, that the server log has audit records for requests over
HTTP and through `request()`, and that NATS and Kafka received cloud events for a
request over HTTP and none for a request through `request()`. Then it restarts the
server with `pg_lakekeeper.http_workers` at zero and checks that the task worker
runs while the server runs, purging the files of a table dropped through
`request()` and turning a due task schedule into a task, and that it exits when
told to stop and is started again. A last restart, with a
`pg_lakekeeper.listen_address` other than loopback and no authentication configured,
checks that no HTTP worker starts.

`ci/openfga-test.sh <major>` runs the server with Lakekeeper's OpenFGA authorizer,
an OpenFGA server, and an OpenID Connect provider that serves a key the script
generates, and runs `ci/openfga-inside.sh` with tokens for two users signed with
that key. It covers the authorization model `migrate()` writes, a request without
a token refused, the user who bootstraps the server allowed to create a role and
another user refused, over HTTP and through `request()`. Then an Iceberg client uses
the same server, logged in as the first user, with an S3 store. `ci/Dockerfile.client`
builds its image from Lakekeeper's own Python tests in the submodule, and the script
runs their PyIceberg suite, which creates, writes, reads and drops tables with remote
signing and with temporary credentials. `test/client/test_request.py` runs beside it:
PyIceberg writes data files, `request()` commits them in a transaction that also writes
an application's row, and PyIceberg reads the table over HTTP. After a rollback it finds
neither the data nor the row, and after a commit both.

`ci/upstream-test.sh <major>` runs the unit tests of `sqlx-spi`, which cover the
binary formats and the error classification, and Lakekeeper's own database tests
against the engine. `make upstream-tests` builds the library with the
`upstream-tests` feature and with `tools/rustc-test-cfg.sh` as the compiler wrapper, which compiles
`lakekeeper-storage-postgres` with `cfg(test)`, so its tests are part of the
library, and in one codegen unit, so that the linker keeps every test.
The tests use crates the store does not depend on: `sqlx-spi` depends on them
under its own `upstream-tests` feature, so cargo builds them before the store, and
the wrapper hands the store's compile the paths cargo gave `sqlx-spi`. Each test
declared with `#[sqlx::test]` registers itself, and `test/upstream/run.sh` runs each in a
database of its own, cloned from a template with Lakekeeper's migrations applied
or from an empty one, in a background worker in owned mode.
`test/upstream/skip.txt` lists the tests the engine cannot run, each with the
reason. They still run, and one that passes is reported so that it leaves the
list.

`ci/canary.sh` resolves upstream main's head commit, runs that build's migrations,
and compares the migration digest against the pin. `ci/check-parity.sh` requires
every workflow step to be one of these scripts.
