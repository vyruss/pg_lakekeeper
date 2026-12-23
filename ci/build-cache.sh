# Sourced by the CI scripts that build, with $root set: the options of `docker run`
# for the cargo registry, which every checkout shares, and a build directory of this
# checkout's own, so that a second run rebuilds only what changed.
# shellcheck shell=sh disable=SC2034,SC2154
build_cache="-v pg-lakekeeper-cargo:/cargo-home -e CARGO_HOME=/cargo-home
    -v pg-lakekeeper-target-$(printf %s "$root" | cksum | cut -d' ' -f1):/target -e CARGO_TARGET_DIR=/target"
