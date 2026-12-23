#!/bin/sh
# Tests the native part on a server that preloads the library: migrate(),
# request() inside the caller's transaction, and the HTTP and task workers. After
# that run, `without-http-workers` tests a server that runs no HTTP worker, and
# `without-login` one that listens on every address with no authentication.
# Invoked by ci/native-test.sh; not meant to be run on a developer machine.
set -eu

export PGUSER=postgres
api=http://127.0.0.1:8181
q() { psql -v ON_ERROR_STOP=1 -X -At -d postgres "$@"; }
fail() { echo "FAIL: $*" >&2; exit 1; }
expect() { [ "$2" = "$3" ] || fail "$1: expected '$3', got '$2'"; }
# Runs a command until it prints `want`, for at most `secs` seconds.
wait_for() {
    what=$1 secs=$2 want=$3
    shift 3
    tries=0
    until got=$("$@") && [ "$got" = "$want" ]; do
        tries=$((tries + 1))
        [ "$tries" -lt $((secs * 2)) ] || fail "$what: expected '$want' within ${secs}s, got '$got'"
        sleep 0.5
    done
}
# The number of HTTP workers and of task workers running.
http_workers() { q -c "SELECT count(*) FROM pg_catalog.pg_stat_activity WHERE backend_type = 'pg_lakekeeper http worker'"; }
task_workers() { q -c "SELECT count(*) FROM pg_catalog.pg_stat_activity WHERE backend_type = 'pg_lakekeeper task worker'"; }
# Stores a task schedule that is due, under the key `$1`, and prints its id.
due_schedule() {
    q -q -c "INSERT INTO task_schedule (schedule_id, project_id, queue_name, schedule_key, interval_seconds, anchor, payload, next_run_at)
        SELECT task_schedule_id(project_id, NULL, 'task_log_cleanup', '$1'), project_id, 'task_log_cleanup', '$1', 60,
            now() - interval '1 hour', '{}', now() - interval '1 hour'
        FROM project LIMIT 1 RETURNING schedule_id"
}
# Adds 50 idempotency records of warehouse `wh` that expired a day ago.
age_records() {
    q -c "INSERT INTO idempotency_record (idempotency_key, warehouse_id, operation, http_status, created_at)
        SELECT gen_random_uuid(), warehouse_id, 'createNamespace', 200, now() - interval '1 day'
        FROM warehouse, generate_series(1, 50) WHERE warehouse_name = 'wh'" >/dev/null
}
expired_records="SELECT count(*) FROM idempotency_record WHERE created_at < now() - interval '1 hour'"
expired() { q -c "$expired_records"; }
# A query that creates the namespaces `$1`1 to `$1``$2` with request(), each with an
# idempotency key, and prints how many were created. An idempotency key check asks
# for a cleanup with a probability of 1%, so 1500 of them miss with a probability
# below 1e-6.
keyed_requests() {
    echo "SELECT count(*) FROM generate_series(1, $2) g, LATERAL pglakekeeper.request('POST', '$ns',
        jsonb_build_object('namespace', jsonb_build_array('$1' || g)),
        jsonb_build_object('Idempotency-Key', gen_random_uuid()::text)) WHERE status = 200"
}
# The number of objects in the warehouse bucket under a prefix.
objects() {
    listing=$(curl -sf --aws-sigv4 'aws:amz:local-01:s3' --user minio-root-user:minio-root-password \
        "http://minio:9000/warehouse?list-type=2&prefix=$1") || fail "cannot list the objects under $1"
    printf '%s' "$listing" | grep -o '<Key>' | wc -l | tr -d ' '
}

table='{"name": "t1", "schema": {"type": "struct", "schema-id": 0, "fields": [{"id": 1, "name": "id", "required": true, "type": "long"}]}}'

if [ "${1:-}" = without-login ]; then
    echo '--- with no authentication configured, no HTTP worker serves the network ---'
    wait_for 'task workers' 30 1 task_workers
    expect 'HTTP workers' "$(http_workers)" 0
    expect 'a connection' "$(curl -s -o /dev/null -w '%{http_code}' "$api/health" || true)" 000
    echo 'native tests without a login passed'
    exit 0
fi

if [ "${1:-}" = without-http-workers ]; then
    echo '--- with no HTTP worker, the task worker runs while the server runs ---'
    wait_for 'task workers' 30 1 task_workers
    expect 'HTTP workers' "$(http_workers)" 0
    prefix=$(q -c "SELECT body->'defaults'->>'prefix' FROM pglakekeeper.request('GET', '/catalog/v1/config?warehouse=wh')")
    tables=/catalog/v1/$prefix/namespaces/kept/tables
    table3=$(printf '%s' "$table" | sed 's/"t1"/"t3"/')
    location=$(q -c "SELECT body->>'metadata-location' FROM pglakekeeper.request('POST', '$tables', '$table3')" \
        | sed -n 's|^s3://warehouse/\(.*\)/metadata/.*|\1|p')
    [ -n "$location" ] || fail 'the table was not created'
    [ "$(objects "$location/")" -gt 0 ] || fail 'the table wrote no files'
    expect 'drop with purge' "$(q -c "SELECT status FROM pglakekeeper.request('DELETE', '$tables/t3?purgeRequested=true')")" 204
    wait_for 'files of the purged table' 60 0 objects "$location/"
    # Longer than pg_lakekeeper.worker_idle_exit, which the test server sets to 2s.
    sleep 3
    expect 'task workers once idle' "$(task_workers)" 1
    wait_for 'the task of a due schedule' 30 1 q -c "SELECT count(*) FROM task WHERE entity_id = '$(due_schedule by-the-task-worker)'"
    echo '--- with no HTTP worker, the task worker runs the cleanup an idempotency key check asks for ---'
    ns=/catalog/v1/$prefix/namespaces
    age_records
    expect 'keyed requests' "$(q -c "$(keyed_requests keyed_t 1500)")" 1500
    wait_for 'expired idempotency records' 30 0 expired
    echo '--- a task worker told to stop exits, and the postmaster starts another ---'
    worker_pid() { q -c "SELECT coalesce(max(pid), 0) FROM pg_catalog.pg_stat_activity WHERE backend_type = 'pg_lakekeeper task worker'"; }
    stopped=$(worker_pid)
    q -c "SELECT pg_terminate_backend($stopped, 10000)" >/dev/null
    expect 'the task worker is gone' "$(q -c "SELECT count(*) FROM pg_catalog.pg_stat_activity WHERE pid = $stopped")" 0
    wait_for 'another task worker' 30 1 task_workers
    echo 'native tests without HTTP workers passed'
    exit 0
fi

echo '--- migrate() runs in the caller'"'"'s transaction ---'
q -c 'CREATE EXTENSION pg_lakekeeper'
q -c 'BEGIN' -c 'SELECT pglakekeeper.migrate()' -c 'ROLLBACK' >/dev/null
expect 'a rolled-back migration leaves no tables' "$(q -c "SELECT to_regclass('_sqlx_migrations') IS NULL")" t
q -c 'SELECT pglakekeeper.migrate()' >/dev/null
expect 'the migrations match the pin' \
    "$(q -c "SELECT status FROM pglakekeeper.check_schema() WHERE check_name = 'migration_digest'")" ok

echo '--- the HTTP workers serve once the catalog is migrated ---'
waited=0
until [ "$(curl -s -o /dev/null -w '%{http_code}' "$api/health" || true)" = 200 ]; do
    waited=$((waited + 1))
    [ "$waited" -lt 30 ] || fail 'the HTTP workers did not answer /health within 30s'
    sleep 1
done

echo '--- request() leaves the caller'"'"'s settings as they were ---'
# In one transaction: at a commit, PostgreSQL would undo a setting the call left.
expect 'settings after a request' "$(q -c 'BEGIN' -c "SET DateStyle = 'SQL, DMY'" -c 'SET search_path = pg_catalog' \
    -c "SELECT status FROM pglakekeeper.request('POST', '/management/v1/bootstrap', '{\"accept-terms-of-use\": true}')" \
    -c 'SHOW DateStyle' -c 'SHOW search_path' -c 'SHOW client_min_messages' -c 'COMMIT' | tr '\n' ' ')" \
    'BEGIN SET SET 204 SQL, DMY pg_catalog notice COMMIT '

echo '--- request() and migrate() refuse a database the workers do not serve ---'
createdb elsewhere
q -d elsewhere -c 'CREATE EXTENSION pg_lakekeeper'
for call in "request('GET', '/management/v1/info')" 'migrate()'; do
    refused=$(q -d elsewhere -c "SELECT pglakekeeper.$call" 2>&1 || true)
    expect "$call elsewhere" "$(printf '%s\n' "$refused" | grep '^ERROR')" \
        'ERROR:  pg_lakekeeper.database is "postgres", and this database is "elsewhere"'
done

echo '--- a warehouse created inside a transaction ---'
expect 'warehouse creation' "$(q -c "SELECT status FROM pglakekeeper.request('POST', '/management/v1/warehouse', '{
    \"warehouse-name\": \"wh\",
    \"storage-profile\": {\"type\": \"s3\", \"bucket\": \"warehouse\", \"region\": \"local-01\",
        \"endpoint\": \"http://minio:9000\", \"path-style-access\": true, \"flavor\": \"s3-compat\", \"sts-enabled\": false},
    \"storage-credential\": {\"type\": \"s3\", \"credential-type\": \"access-key\",
        \"aws-access-key-id\": \"minio-root-user\", \"aws-secret-access-key\": \"minio-root-password\"}}')")" 201
prefix=$(q -c "SELECT body->'defaults'->>'prefix' FROM pglakekeeper.request('GET', '/catalog/v1/config?warehouse=wh')")
ns=/catalog/v1/$prefix/namespaces

echo '--- a catalog write commits and rolls back with the caller ---'
q -c 'BEGIN' -c "SELECT pglakekeeper.request('POST', '$ns', '{\"namespace\": [\"gone\"]}')" -c 'ROLLBACK' >/dev/null
expect 'namespace after ROLLBACK' "$(q -c "SELECT status FROM pglakekeeper.request('GET', '$ns/gone')")" 404
q -c 'BEGIN' -c "SELECT pglakekeeper.request('POST', '$ns', '{\"namespace\": [\"kept\"]}')" -c 'COMMIT' >/dev/null
expect 'namespace over HTTP after COMMIT' "$(curl -s "$api$ns")" '{"namespaces":[["kept"]]}'

echo '--- a lookup that finds nothing answers, and the transaction continues ---'
expect 'missing namespace' "$(q -c 'BEGIN' -c "SELECT status FROM pglakekeeper.request('GET', '$ns/missing')" \
    -c 'SELECT 1' -c 'COMMIT' | tr '\n' ' ')" 'BEGIN 404 1 COMMIT '

echo '--- a statement that fails aborts the caller'"'"'s transaction with its error ---'
state=$(psql -X -At -d postgres -v VERBOSITY=sqlstate \
    -c "SELECT pglakekeeper.request('POST', '$ns', '{\"namespace\": [\"kept\"]}')" 2>&1 || true)
expect 'creating an existing namespace' "$state" 'ERROR:  23505'

echo '--- a read sees the caller'"'"'s snapshot, or the latest state when asked ---'
mkdir -p /tmp/native
rm -f /tmp/native/in /tmp/native/out
mkfifo /tmp/native/in
psql -X -At -d postgres < /tmp/native/in > /tmp/native/out 2>&1 &
reader=$!
exec 3> /tmp/native/in
echo "BEGIN ISOLATION LEVEL REPEATABLE READ; SELECT pg_export_snapshot();" >&3
waited=0
until snapshot=$(sed -n 2p /tmp/native/out) && [ -n "$snapshot" ]; do
    waited=$((waited + 1))
    [ "$waited" -lt 50 ] || fail 'the exporting session did not answer'
    sleep 0.1
done
q -c "SELECT pglakekeeper.request('POST', '$ns', '{\"namespace\": [\"later\"]}')" >/dev/null
expect 'HTTP read at the snapshot' "$(curl -s -H "Pg-Lakekeeper-Snapshot: $snapshot" "$api$ns")" '{"namespaces":[["kept"]]}'
expect 'HTTP read without it' "$(curl -s "$api$ns")" '{"namespaces":[["kept"],["later"]]}'
expect 'a write with the header' "$(curl -s -o /dev/null -w '%{http_code}' -X POST \
    -H "Pg-Lakekeeper-Snapshot: $snapshot" -H 'content-type: application/json' -d '{"namespace": ["x"]}' "$api$ns")" 400
expect 'an unknown snapshot' "$(curl -s -o /dev/null -w '%{http_code}' -H 'Pg-Lakekeeper-Snapshot: 00000003-00000BAD-1' "$api$ns")" 400
echo "SELECT body FROM pglakekeeper.request('GET', '$ns');" >&3
echo "SELECT body FROM pglakekeeper.request('GET', '$ns', latest => true);" >&3
echo 'COMMIT;' >&3
exec 3>&-
wait "$reader"
expect 'in-session reads in the exporting transaction' "$(sed -n '3,4p' /tmp/native/out | tr '\n' ' ')" \
    '{"namespaces": [["kept"]]} {"namespaces": [["kept"], ["later"]]} '

echo '--- a table commit and the caller'"'"'s rows commit together, after another session'"'"'s commit ---'
# The constraint has the name of Lakekeeper's one deferred trigger, and is not deferrable.
q -c 'CREATE TABLE app (snapshot bigint CONSTRAINT update_counts CHECK (snapshot <> 0))' \
    -c "CREATE FUNCTION at_commit(text) RETURNS void LANGUAGE c STRICT AS 'at_commit'" >/dev/null
q -c "SELECT pglakekeeper.request('POST', '$ns', '{\"namespace\": [\"app\"]}')" >/dev/null
commits=$ns/app/tables/commits
location=$(q -c "SELECT body->'metadata'->>'location' FROM pglakekeeper.request('POST', '$ns/app/tables',
    '$(printf '%s' "$table" | sed 's/"t1"/"commits"/')')")
[ -n "$location" ] || fail 'the table was not created'
# The commit that appends snapshot `$1` to the table while its current snapshot is `$2`.
append() {
    parent=''
    [ "$2" = null ] || parent="\"parent-snapshot-id\": $2,"
    echo "{\"requirements\": [{\"type\": \"assert-ref-snapshot-id\", \"ref\": \"main\", \"snapshot-id\": $2}], \"updates\": [
        {\"action\": \"add-snapshot\", \"snapshot\": {\"snapshot-id\": $1, $parent \"sequence-number\": $1,
            \"timestamp-ms\": $(date +%s%3N), \"manifest-list\": \"$location/metadata/snap-$1.avro\",
            \"summary\": {\"operation\": \"append\"}, \"schema-id\": 0}},
        {\"action\": \"set-snapshot-ref\", \"ref-name\": \"main\", \"type\": \"branch\", \"snapshot-id\": $1}]}"
}
commit() { echo "SELECT status FROM pglakekeeper.request('POST', '$commits', '$(append "$1" "$2")')"; }
# The table's current snapshot, and the snapshots the application table has.
committed() {
    echo "$(q -c "SELECT body->'metadata'->>'current-snapshot-id' FROM pglakekeeper.request('GET', '$commits')")" \
        "$(q -c "SELECT string_agg(snapshot::text, ',' ORDER BY snapshot) FROM app")"
}
append 1 null > /tmp/native/append
expect 'a commit over HTTP' "$(curl -s -o /dev/null -w '%{http_code}' -X POST -H 'content-type: application/json' \
    -d @/tmp/native/append "$api$commits")" 200
q -c 'BEGIN' -c 'INSERT INTO app VALUES (2)' -c "$(commit 2 1)" -c 'ROLLBACK' >/dev/null
expect 'after ROLLBACK' "$(committed)" '1 '
head=1
rows=''
for level in 'READ COMMITTED' 'REPEATABLE READ'; do
    for how in statement callback; do
        theirs=$((head + 1)) ours=$((head + 2))
        append "$theirs" "$head" > /tmp/native/append
        sql=$(commit "$ours" "$theirs")
        [ "$how" = statement ] || sql="SELECT at_commit(\$sql\$$sql\$sql\$)"
        {
            echo "BEGIN ISOLATION LEVEL $level;"
            echo "INSERT INTO app VALUES ($ours);"
            echo "\\! curl -s -o /dev/null -X POST -H 'content-type: application/json' -d @/tmp/native/append $api$commits"
            echo "$sql;"
            echo 'COMMIT;'
        } > /tmp/native/session
        q -f /tmp/native/session >/dev/null
        head=$ours rows=${rows:+$rows,}$ours
        expect "a commit in a $how at $level" "$(committed)" "$head $rows"
    done
done

echo '--- a write the catalog refuses aborts the caller'"'"'s transaction ---'
# The commit names a current snapshot that the table no longer has.
refused=$(q -c 'BEGIN' -c 'INSERT INTO app VALUES (100)' -c "$(commit 100 1)" -c 'COMMIT' 2>&1 || true)
expect 'the error' "$(printf '%s\n' "$refused" | grep '^ERROR')" 'ERROR:  the catalog refused the request: HTTP 409'
expect 'after the refused commit' "$(committed)" "$head $rows"

echo '--- a catalog write leaves the application'"'"'s deferred triggers to the commit ---'
# request() fires this one alone.
expect 'the deferred triggers of the catalog' "$(q -c "SELECT string_agg(c.relname || '.' || t.tgname, ' ')
    FROM pg_catalog.pg_trigger t JOIN pg_catalog.pg_class c ON c.oid = t.tgrelid
    WHERE t.tginitdeferred AND NOT t.tgisinternal")" tabular.update_counts
q -c "CREATE FUNCTION app_check() RETURNS trigger LANGUAGE plpgsql AS \$\$ BEGIN
        IF EXISTS (SELECT FROM app WHERE snapshot < 0) THEN RAISE 'app has a negative snapshot'; END IF;
        RETURN NULL;
    END \$\$" \
    -c 'CREATE CONSTRAINT TRIGGER app_check AFTER INSERT ON app DEFERRABLE INITIALLY DEFERRED
        FOR EACH ROW EXECUTE FUNCTION app_check()' >/dev/null
expect 'a row repaired after a catalog write' "$(q -c 'BEGIN' -c 'INSERT INTO app VALUES (-1)' \
    -c "SELECT status FROM pglakekeeper.request('POST', '$ns', '{\"namespace\": [\"repaired\"]}')" \
    -c 'DELETE FROM app WHERE snapshot < 0' -c 'COMMIT' 2>&1 | tr '\n' ' ')" 'BEGIN INSERT 0 1 200 DELETE 1 COMMIT '

echo '--- no task worker runs while no task is due ---'
expect 'task workers' "$(task_workers)" 0

echo '--- a due schedule becomes a task, and a queue given no workers starts no task worker ---'
# ICEBERG_REST__TASK_LOG_CLEANUP_WORKERS=0 gives the queue of this schedule no workers.
wait_for 'the task of a due schedule' 30 1 q -c "SELECT count(*) FROM task WHERE entity_id = '$(due_schedule by-the-http-worker)'"
# Two periods of the pass that would start a task worker.
sleep 2
expect 'task workers for a queue given no workers' "$(task_workers)" 0

echo '--- the threads a worker starts run none of its signal handlers ---'
# SIGHUP, SIGINT, SIGUSR1, SIGALRM and SIGTERM: bits 0, 1, 9, 13 and 14 of the mask.
signals=$((0x6203))
threads=0
for pid in $(q -c "SELECT pid FROM pg_catalog.pg_stat_activity WHERE backend_type LIKE 'pg_lakekeeper%'"); do
    for task in /proc/"$pid"/task/*; do
        [ "${task##*/}" != "$pid" ] || continue
        blocked=$(sed -n 's/^SigBlk:[[:space:]]*//p' "$task/status")
        [ $((0x${blocked#????????} & signals)) -eq "$signals" ] ||
            fail "thread $(cat "$task/comm") of worker $pid does not block the server's signals: $blocked"
        threads=$((threads + 1))
    done
done
[ "$threads" -gt 0 ] || fail 'no worker started a thread to check'

echo '--- a table dropped with purge loses its files ---'
expect 'namespace over HTTP' "$(curl -s -o /dev/null -w '%{http_code}' -X POST -H 'content-type: application/json' \
    -d '{"namespace": ["over_http"]}' "$api$ns")" 200
location=$(curl -s -X POST -H 'content-type: application/json' -d "$table" "$api$ns/over_http/tables" \
    | sed -n 's|.*"metadata-location":"s3://warehouse/\([^"]*\)/metadata/.*|\1|p')
[ -n "$location" ] || fail 'the table was not created'
[ "$(objects "$location/")" -gt 0 ] || fail 'the table wrote no files'
expect 'drop with purge' "$(curl -s -o /dev/null -w '%{http_code}' -X DELETE "$api$ns/over_http/tables/t1?purgeRequested=true")" 204
wait_for 'files of the purged table' 60 0 objects "$location/"

echo '--- the task worker exits once no task ran for pg_lakekeeper.worker_idle_exit ---'
wait_for 'task workers after the purge' 30 0 task_workers

echo '--- a soft-deleted table expires ---'
expect 'soft-delete warehouse' "$(curl -s -o /dev/null -w '%{http_code}' -X POST -H 'content-type: application/json' -d '{
    "warehouse-name": "soft",
    "delete-profile": {"type": "soft", "expiration-seconds": 2},
    "storage-profile": {"type": "s3", "bucket": "soft", "region": "local-01",
        "endpoint": "http://minio:9000", "path-style-access": true, "flavor": "s3-compat", "sts-enabled": false},
    "storage-credential": {"type": "s3", "credential-type": "access-key",
        "aws-access-key-id": "minio-root-user", "aws-secret-access-key": "minio-root-password"}}' \
    "$api/management/v1/warehouse")" 201
soft=/catalog/v1/$(q -c "SELECT body->'defaults'->>'prefix' FROM pglakekeeper.request('GET', '/catalog/v1/config?warehouse=soft')")/namespaces
curl -s -o /dev/null -X POST -H 'content-type: application/json' -d '{"namespace": ["s"]}' "$api$soft"
table2=$(printf '%s' "$table" | sed 's/"t1"/"t2"/')
curl -s -o /dev/null -X POST -H 'content-type: application/json' -d "$table2" "$api$soft/s/tables"
expect 'soft drop' "$(curl -s -o /dev/null -w '%{http_code}' -X DELETE "$api$soft/s/tables/t2")" 204
expect 'the dropped table is kept as deleted' "$(q -c "SELECT count(*) FROM tabular WHERE name = 't2' AND deleted_at IS NOT NULL")" 1
wait_for 'the soft-deleted table' 60 0 q -c "SELECT count(*) FROM tabular WHERE name = 't2'"

echo '--- statement_timeout ends a wait for a lock while a statement is prepared ---'
q -c "ALTER SYSTEM SET statement_timeout = '1s'" -c 'SELECT pg_reload_conf()' >/dev/null
# An HTTP worker rereads the settings within 100 ms.
sleep 1
q -c 'SET statement_timeout = 0' -c 'BEGIN' -c 'LOCK TABLE role IN ACCESS EXCLUSIVE MODE' -c 'SELECT pg_sleep(30)' >/dev/null 2>&1 &
locker=$!
role_lock="pg_catalog.pg_locks WHERE relation = 'role'::regclass AND mode = 'AccessExclusiveLock' AND granted"
wait_for 'the lock' 10 1 q -c "SELECT count(*) FROM $role_lock"
# No request before this one reads the table, so no worker has the statement prepared.
expect 'a request that needs the locked table' \
    "$(curl -s --max-time 8 -o /dev/null -w '%{http_code}' "$api/management/v1/role" || true)" 503
q -c "SELECT pg_terminate_backend(pid) FROM $role_lock" -c 'ALTER SYSTEM RESET statement_timeout' -c 'SELECT pg_reload_conf()' >/dev/null
wait "$locker" || true
sleep 1

echo '--- HTTP workers start while every one is busy, up to pg_lakekeeper.http_workers ---'
wait_for 'HTTP workers while idle' 30 1 http_workers
# Sends five listings of namespaces while a session holds a lock that each waits for.
send_listings() {
    rm -f /tmp/native/lock /tmp/native/locked
    mkfifo /tmp/native/lock
    psql -X -q -At -d postgres < /tmp/native/lock > /tmp/native/locked 2>&1 &
    locker=$!
    exec 4> /tmp/native/lock
    echo 'BEGIN; LOCK TABLE namespace IN ACCESS EXCLUSIVE MODE; SELECT 1;' >&4
    wait_for 'the lock' 10 1 sed -n 1p /tmp/native/locked
    listings=''
    for i in 1 2 3 4 5; do
        curl -s --max-time 60 -o /dev/null -w '%{http_code}' "$api$ns" > "/tmp/native/listing$i" &
        listings="$listings $!"
    done
}
# Releases the lock, after which every listing is answered.
answer_listings() {
    echo 'COMMIT;' >&4
    exec 4>&-
    wait "$locker"
    for pid in $listings; do wait "$pid"; done
    for i in 1 2 3 4 5; do
        expect "listing $i after the lock" "$(cat "/tmp/native/listing$i")" 200
    done
}
send_listings
wait_for 'HTTP workers while every one waits' 30 4 http_workers
# Time for the fifth listing to start a fifth worker, if the limit did not hold.
sleep 2
expect 'HTTP workers at the limit' "$(http_workers)" 4
answer_listings
# The first worker starts again 5 seconds after it exits.
q -c "SELECT pg_terminate_backend(pid, 5000) FROM pg_catalog.pg_stat_activity
    WHERE backend_type = 'pg_lakekeeper http worker' ORDER BY backend_start LIMIT 1" >/dev/null
send_listings
sleep 7
expect 'HTTP workers at the limit after the first restarted' "$(http_workers)" 4
answer_listings
wait_for 'HTTP workers once idle again' 30 1 http_workers

echo '--- a client that would reuse its connection opens one per request ---'
expect 'connections of two requests in one curl' \
    "$(curl -s -o /dev/null -o /dev/null -w '%{num_connects}' "$api/health" "$api/health")" 11

echo '--- endpoint statistics are recorded ---'
wait_for 'endpoint statistics' 30 t q -c 'SELECT count(*) > 0 FROM endpoint_statistics'

echo '--- a cleanup an idempotency key check in a transaction asks for runs in the task worker, outside it ---'
age_records
# At REPEATABLE READ the transaction sees the records it did not delete itself.
expect 'expired records seen by the transaction before and after its keyed requests' \
    "$(q -q -c 'BEGIN ISOLATION LEVEL REPEATABLE READ' -c "$expired_records" -c "$(keyed_requests keyed_s 1500)" \
        -c "$expired_records" -c 'COMMIT' | tr '\n' ' ')" \
    '50 1500 50 '
wait_for 'expired idempotency records after the transaction' 30 0 expired

echo '--- a cleanup an idempotency key check over HTTP asks for runs in the task worker ---'
age_records
sent=0
while [ "$(expired)" != 0 ] && [ "$sent" -lt 3000 ]; do
    for _ in $(seq 100); do
        sent=$((sent + 1))
        curl -s -o /dev/null -X POST -H 'content-type: application/json' \
            -H "Idempotency-Key: $(cat /proc/sys/kernel/random/uuid)" -d "{\"namespace\": [\"keyed_h$sent\"]}" "$api$ns"
    done
done
wait_for 'expired idempotency records after keyed requests over HTTP' 30 0 expired

echo 'native tests passed'
