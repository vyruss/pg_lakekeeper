#!/bin/sh
# Builds the library with Lakekeeper's tests compiled in, installs it and runs
# them. Invoked by ci/upstream-test.sh; not meant to be run on a developer machine.
set -eu

export PGUSER=postgres
cp -a /src /work
cd /work
make install-upstream-tests
test/upstream/run.sh
