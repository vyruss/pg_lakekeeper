#!/bin/sh
# Runs Lakekeeper's own database tests against the extension's engine. Expects
# the library from `make install-upstream-tests` and a running server whose
# max_worker_processes leaves room for the parallel runs.
#
# Each test runs in a database of its own, cloned from a template with
# Lakekeeper's migrations or from an empty one, as upstream's test attribute
# gives each test a fresh database. The tests listed in skip.txt still run, and
# their failures do not fail the run; each line names a test and why the engine
# cannot run it.
set -eu

here=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
jobs=${UPSTREAM_TEST_JOBS:-4}
out=${UPSTREAM_TEST_OUT:-$(mktemp -d)}
export PGUSER="${PGUSER:-postgres}"

psql_q() { psql -v ON_ERROR_STOP=1 -X -q "$@"; }

for db in pgl_empty pgl_migrated; do
    dropdb --if-exists "$db"
done
createdb pgl_empty
psql_q -d pgl_empty <<'SQL'
CREATE SCHEMA pgl_test;
CREATE FUNCTION pgl_test.list() RETURNS TABLE (path text, migrations text, ignored boolean)
    LANGUAGE c STRICT AS 'pg_lakekeeper', 'test_list_wrapper';
CREATE FUNCTION pgl_test.run(path text) RETURNS text
    LANGUAGE c STRICT AS 'pg_lakekeeper', 'test_run_wrapper';
SQL
createdb -T pgl_empty pgl_migrated
outcome=$(psql_q -d pgl_migrated -Atc "SELECT pgl_test.run('@migrations')")
if [ "$outcome" != ok ]; then
    echo "applying Lakekeeper's migrations failed: $outcome" >&2
    exit 1
fi

psql_q -d pgl_empty -AtF ' ' -c 'SELECT path, migrations, ignored FROM pgl_test.list()' > "$out/tests"
sed -e 's/[[:space:]]*#.*//' -e '/^$/d' "$here/skip.txt" | sort -u > "$out/skip"

# One line per test: its number, path, template and whether skip.txt lists it.
# A listed test still runs, and one that passes is reported, without failing the
# run: some of them pass by timing alone.
awk 'FILENAME == ARGV[1] { skip[$1] = 1; next }
     $3 == "t" { next }
     { template = ($2 == "none") ? "pgl_empty" : "pgl_migrated"
       print NR, $1, template, ($1 in skip) ? "skip" : "run" }' \
    "$out/skip" "$out/tests" > "$out/plan"

: > "$out/results"
: > "$out/failures"
export out
xargs -P "$jobs" -L 1 "$here/run-one.sh" < "$out/plan"

passed=$(grep -c '^pass run ' "$out/results" || true)
failed=$(grep -c '^fail run ' "$out/results" || true)
fixed=$(grep '^pass skip ' "$out/results" | cut -d' ' -f3 || true)
skipped=$(grep -c ' skip ' "$out/results" || true)
ignored=$(awk '$3 == "t"' "$out/tests" | wc -l)

cat "$out/failures"
printf 'upstream tests: %s passed, %s failed, %s skipped, %s ignored upstream\n' \
    "$passed" "$failed" "$skipped" "$ignored"
if [ -n "$fixed" ]; then
    echo 'listed in skip.txt, passed in this run:'
    printf '%s\n' "$fixed" | sed 's/^/  /'
fi
[ "$failed" -eq 0 ]
