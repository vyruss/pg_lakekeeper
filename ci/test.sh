#!/bin/sh
# Runs the suite against one PostgreSQL major inside a container, so a local run
# and a CI run execute the same steps.
set -eu

pg=${1:-18}
inside=${2:-/src/ci/inside.sh}
# Any further arguments are settings for the server, such as `-c name=value`.
if [ "$#" -gt 2 ]; then shift 2; else set --; fi
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
image=pg-lakekeeper-test:$pg
container=pg-lakekeeper-test-$pg

docker build -q -t "$image" --build-arg "PG_MAJOR=$pg" -f "$root/ci/Dockerfile.test" "$root/ci" >/dev/null
docker rm -fv "$container" >/dev/null 2>&1 || true
# The cargo registry and build directory live in named volumes, so a second run
# rebuilds only what changed.
docker run -d --name "$container" -e POSTGRES_PASSWORD=postgres -v "$root:/src:ro" \
    -v pg-lakekeeper-cargo:/cargo-home -v pg-lakekeeper-target:/target \
    -e CARGO_HOME=/cargo-home -e CARGO_TARGET_DIR=/target "$image" postgres "$@" >/dev/null
trap 'docker rm -fv "$container" >/dev/null 2>&1 || true' EXIT
# A signal exits, so the EXIT trap cleans up once and the script does not resume.
trap 'exit 130' INT
trap 'exit 143' TERM

waited=0
# Over TCP: the entrypoint's temporary server listens only on the socket.
until docker exec "$container" pg_isready -h 127.0.0.1 -U postgres -q 2>/dev/null; do
    waited=$((waited + 1))
    if [ "$waited" -ge 60 ]; then
        docker logs "$container" >&2
        echo "ci/test.sh: server did not start" >&2
        exit 1
    fi
    sleep 1
done

status=0
docker exec -e "LAKEKEEPER_SCHEMA=${LAKEKEEPER_SCHEMA:-}" "$container" "$inside" || status=$?

# pg_regress writes its results inside the container; bring them back so a
# failing run can be read, and so expected files can be refreshed from them.
mkdir -p "$root/test/results"
docker cp "$container:/work/test/results/." "$root/test/results/" >/dev/null 2>&1 || true
docker cp "$container:/work/test/regression.diffs" "$root/test/" >/dev/null 2>&1 || true

exit "$status"
