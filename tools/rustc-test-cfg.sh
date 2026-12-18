#!/bin/sh
# RUSTC_WRAPPER for the upstream-tests build. Compiles Lakekeeper's PostgreSQL
# store with cfg(test), so that its database tests are part of its library, and
# in one codegen unit, so that the linker keeps the registration of every test.
#
# The tests use crates the store does not depend on. sqlx-spi depends on them
# under its upstream-tests feature, so cargo builds them before the store: this
# wrapper writes the paths cargo gives sqlx-spi for them to a file in the output
# directory, and gives them to the store's compile.
set -eu

rustc=$1
shift
crate='' out='' externs=''
prev=
for arg in "$@"; do
    case $prev in
        --crate-name) crate=$arg ;;
        --out-dir) out=$arg ;;
        --extern)
            case $arg in
                axum_prometheus=*|pretty_assertions=*|similar=*|tracing_subscriber=*|tracing_test=*)
                    externs="$externs --extern $arg" ;;
            esac ;;
    esac
    prev=$arg
done
case $crate in
    sqlx) printf '%s\n' "$externs" > "$out/upstream-test-externs" ;;
    lakekeeper_storage_postgres)
        # shellcheck disable=SC2046 # one argument per word
        exec "$rustc" "$@" --cfg test -C codegen-units=1 $(cat "$out/upstream-test-externs") ;;
esac
exec "$rustc" "$@"
