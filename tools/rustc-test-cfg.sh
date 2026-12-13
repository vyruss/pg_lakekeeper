#!/bin/sh
# RUSTC_WRAPPER for the upstream-tests build. Compiles Lakekeeper's PostgreSQL
# store with cfg(test), so that its database tests are part of its library, and
# in one codegen unit, so that the linker keeps the registration of every test.
set -eu

rustc=$1
shift
prev=
for arg in "$@"; do
    if [ "$prev" = --crate-name ] && [ "$arg" = lakekeeper_storage_postgres ]; then
        exec "$rustc" "$@" --cfg test -C codegen-units=1
    fi
    prev=$arg
done
exec "$rustc" "$@"
