#!/bin/sh
# Runs one of Lakekeeper's tests for run.sh: in a database cloned from
# <template>, appending "<pass|fail> <run|skip> <path>" to $out/results and the
# outcome of a failed run to $out/failures.
set -u
: "${out:?run.sh exports out, its output directory}"

n=$1 path=$2 template=$3 mode=$4
db=pgl_t$n
dropdb --if-exists "$db" 2>/dev/null || true
if ! outcome=$(createdb -T "$template" "$db" 2>&1); then
    outcome="createdb failed: $outcome"
elif ! outcome=$(timeout 330 psql -v ON_ERROR_STOP=1 -X -q -d "$db" -Atc "SELECT pgl_test.run('$path')" 2>&1); then
    outcome="psql failed: $outcome"
fi
dropdb --if-exists "$db" 2>/dev/null || true
if [ "$outcome" = ok ]; then result=pass; else result=fail; fi
printf '%s %s %s\n' "$result" "$mode" "$path" >> "$out/results"
if [ "$result" = fail ] && [ "$mode" = run ]; then
    printf '=== %s\n%s\n' "$path" "$outcome" >> "$out/failures"
fi
