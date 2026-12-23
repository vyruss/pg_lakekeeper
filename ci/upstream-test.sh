#!/bin/sh
# Runs the unit tests of sqlx-spi, and Lakekeeper's own database tests against the
# extension's engine.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
exec "$root/ci/test.sh" "${1:-18}" /src/ci/upstream-inside.sh \
    -c max_worker_processes=32 -c max_locks_per_transaction=512
