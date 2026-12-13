#!/bin/sh
# Tests the native part against one PostgreSQL major: builds and installs the
# library in a server container, restarts the server with the library preloaded,
# and runs ci/native-inside.sh with an S3 store on the same network.
set -eu

pg=${1:-18}
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
image=pg-lakekeeper-test:$pg
container=pg-lakekeeper-native-$pg
store=pg-lakekeeper-native-minio-$pg
network=pg-lakekeeper-native-$pg
minio=quay.io/minio/minio:RELEASE.2025-07-23T15-54-02Z

cleanup() {
    docker rm -fv "$container" "$store" >/dev/null 2>&1 || true
    docker network rm "$network" >/dev/null 2>&1 || true
}
cleanup
trap cleanup EXIT
# A signal exits, so the EXIT trap cleans up once and the script does not resume.
trap 'exit 130' INT
trap 'exit 143' TERM

docker build -q -t "$image" --build-arg "PG_MAJOR=$pg" -f "$root/ci/Dockerfile.test" "$root/ci" >/dev/null
docker network create "$network" >/dev/null
docker run -d --name "$store" --network "$network" --network-alias minio \
    -e MINIO_ROOT_USER=minio-root-user -e MINIO_ROOT_PASSWORD=minio-root-password "$minio" server /data >/dev/null
docker run -d --name "$container" --network "$network" -e POSTGRES_PASSWORD=postgres \
    -e LAKEKEEPER__PG_ENCRYPTION_KEY=native-test-key-not-secret -v "$root:/src:ro" \
    -v pg-lakekeeper-cargo:/cargo-home -v pg-lakekeeper-target:/target \
    -e CARGO_HOME=/cargo-home -e CARGO_TARGET_DIR=/target "$image" >/dev/null

wait_ready() {
    waited=0
    # Over TCP: the entrypoint's temporary server listens only on the socket.
    until docker exec "$container" pg_isready -h 127.0.0.1 -U postgres -q 2>/dev/null; do
        waited=$((waited + 1))
        if [ "$waited" -ge 60 ]; then
            docker logs "$container" >&2
            echo "ci/native-test.sh: server did not start" >&2
            exit 1
        fi
        sleep 1
    done
}

wait_ready
docker exec "$container" sh -c 'cp -a /src /work && make -C /work && make -C /work install'
docker exec "$container" psql -U postgres -X -q -v ON_ERROR_STOP=1 \
    -c "ALTER SYSTEM SET shared_preload_libraries = 'pg_lakekeeper'"
docker restart "$container" >/dev/null
wait_ready
docker run --rm --network "$network" --entrypoint sh "$minio" -c \
    'mc alias set s3 http://minio:9000 minio-root-user minio-root-password >/dev/null && mc mb -q s3/warehouse'

status=0
docker exec "$container" /src/ci/native-inside.sh || status=$?
[ "$status" -eq 0 ] || docker logs "$container" 2>&1 | tail -40 >&2
exit "$status"
