#!/bin/sh
# Tests the native part against one PostgreSQL major: builds and installs the
# library in a server container, restarts the server with the library preloaded,
# and runs ci/native-inside.sh with an S3 store, NATS and Kafka on the same
# network. Then checks the audit records in the server log and the cloud events
# NATS and Kafka received. Then restarts the server with no HTTP worker, and with
# no loopback address and no authentication, and runs the part of
# ci/native-inside.sh for each.
set -eu

pg=${1:-18}
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
. "$root/ci/build-cache.sh"
image=pg-lakekeeper-test:$pg
container=pg-lakekeeper-native-$pg
store=pg-lakekeeper-native-minio-$pg
nats=pg-lakekeeper-native-nats-$pg
subscriber=pg-lakekeeper-native-nats-sub-$pg
kafka=pg-lakekeeper-native-kafka-$pg
network=pg-lakekeeper-native-$pg
# Silo is a fork of MinIO with the same settings, API and mc client.
minio=pgsty/silo:RELEASE.2026-09-03T13-18-01Z

cleanup() {
    docker rm -fv "$container" "$store" "$nats" "$subscriber" "$kafka" >/dev/null 2>&1 || true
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
docker run -d --name "$nats" --network "$network" --network-alias nats nats:2.12.2 >/dev/null
docker run -d --name "$subscriber" --network "$network" natsio/nats-box:0.18.1 \
    nats sub -s nats://nats:4222 lakekeeper >/dev/null
docker run -d --name "$kafka" --network "$network" --network-alias kafka \
    -e KAFKA_NODE_ID=1 -e KAFKA_PROCESS_ROLES=broker,controller \
    -e KAFKA_LISTENERS=PLAINTEXT://:9092,CONTROLLER://:9093 -e KAFKA_ADVERTISED_LISTENERS=PLAINTEXT://kafka:9092 \
    -e KAFKA_CONTROLLER_LISTENER_NAMES=CONTROLLER -e KAFKA_CONTROLLER_QUORUM_VOTERS=1@localhost:9093 \
    -e KAFKA_LISTENER_SECURITY_PROTOCOL_MAP=CONTROLLER:PLAINTEXT,PLAINTEXT:PLAINTEXT \
    -e KAFKA_OFFSETS_TOPIC_REPLICATION_FACTOR=1 -e KAFKA_TRANSACTION_STATE_LOG_REPLICATION_FACTOR=1 \
    -e KAFKA_TRANSACTION_STATE_LOG_MIN_ISR=1 apache/kafka:4.1.1 >/dev/null
# Short intervals, so that tasks, statistics, the periodic cleanup and the exit of
# idle workers happen within seconds. The idle exit is a server option because
# ALTER SYSTEM before PostgreSQL 17 refuses a setting no loaded library defines.
# shellcheck disable=SC2086 # one option per word
docker run -d --name "$container" --network "$network" -e POSTGRES_PASSWORD=postgres \
    -e LAKEKEEPER__PG_ENCRYPTION_KEY=native-test-key-not-secret -v "$root:/src:ro" \
    -e LAKEKEEPER__TASK_POLL_INTERVAL=1s -e LAKEKEEPER__ENDPOINT_STAT_FLUSH_INTERVAL=1s \
    -e LAKEKEEPER__HEALTH_CHECK_FREQUENCY_SECONDS=1 -e ICEBERG_REST__TASK_LOG_CLEANUP_WORKERS=0 \
    -e LAKEKEEPER__NATS_ADDRESS=nats://nats:4222 -e LAKEKEEPER__NATS_TOPIC=lakekeeper \
    -e LAKEKEEPER__KAFKA_TOPIC=lakekeeper -e 'LAKEKEEPER__KAFKA_CONFIG={"bootstrap.servers"="kafka:9092"}' \
    $build_cache "$image" \
    postgres -c pg_lakekeeper.worker_idle_exit=2s >/dev/null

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
docker exec "$container" sh -c 'cp -a /src /work && flock /target make -C /work && make -C /work install'
docker exec "$container" sh -c 'gcc -shared -fPIC -I"$(pg_config --includedir-server)" /src/test/native/at_commit.c \
    -o "$(pg_config --pkglibdir)/at_commit.so"'
docker exec "$container" psql -U postgres -X -q -v ON_ERROR_STOP=1 \
    -c "ALTER SYSTEM SET shared_preload_libraries = 'pg_lakekeeper'"
docker restart "$container" >/dev/null
wait_ready
docker run --rm --network "$network" --entrypoint sh "$minio" -c \
    'mc alias set s3 http://minio:9000 minio-root-user minio-root-password >/dev/null && mc mb -q s3/warehouse s3/soft'

# Runs a part of ci/native-inside.sh.
inside() {
    status=0
    docker exec "$container" /src/ci/native-inside.sh "$@" || status=$?
    if [ "$status" -ne 0 ]; then
        docker logs "$container" 2>&1 | tail -40 >&2
        exit "$status"
    fi
}
# Restarts the server with the settings changed by the statements given.
restart_with() {
    for sql in "$@"; do docker exec "$container" psql -U postgres -X -q -v ON_ERROR_STOP=1 -c "$sql"; done
    docker restart "$container" >/dev/null
    wait_ready
}
inside

fail() { echo "FAIL: $*" >&2; exit 1; }
# The namespace over_http was created over HTTP and kept through request().
audit=$(docker logs "$container" 2>&1 | grep 'lakekeeper::audit' || true)
printf '%s\n' "$audit" | grep over_http >/dev/null || fail 'no audit record for a request over HTTP'
printf '%s\n' "$audit" | grep kept >/dev/null || fail 'no audit record for a request inside a transaction'
received=$(docker logs "$subscriber" 2>&1)
printf '%s\n' "$received" | grep over_http >/dev/null || fail 'NATS received no event for a request over HTTP'
! printf '%s\n' "$received" | grep kept >/dev/null || fail 'NATS received an event for a request inside a transaction'
consumed=$(docker exec "$kafka" /opt/kafka/bin/kafka-console-consumer.sh --bootstrap-server kafka:9092 \
    --topic lakekeeper --from-beginning --timeout-ms 10000 --property print.headers=true 2>/dev/null || true)
printf '%s\n' "$consumed" | grep over_http >/dev/null || fail 'Kafka received no event for a request over HTTP'
! printf '%s\n' "$consumed" | grep kept >/dev/null || fail 'Kafka received an event for a request inside a transaction'
echo 'audit records and cloud events checked'

restart_with 'ALTER SYSTEM SET pg_lakekeeper.http_workers = 0'
inside without-http-workers
restart_with 'ALTER SYSTEM RESET pg_lakekeeper.http_workers' "ALTER SYSTEM SET pg_lakekeeper.listen_address = '0.0.0.0:8181'"
inside without-login
