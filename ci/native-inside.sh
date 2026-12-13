#!/bin/sh
# Tests the native part on a server that preloads the library: migrate(),
# request() inside the caller's transaction, and the HTTP workers.
# Invoked by ci/native-test.sh; not meant to be run on a developer machine.
set -eu

export PGUSER=postgres
api=http://127.0.0.1:8181
q() { psql -v ON_ERROR_STOP=1 -X -At -d postgres "$@"; }
fail() { echo "FAIL: $*" >&2; exit 1; }
expect() { [ "$2" = "$3" ] || fail "$1: expected '$3', got '$2'"; }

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

echo 'native tests passed'
