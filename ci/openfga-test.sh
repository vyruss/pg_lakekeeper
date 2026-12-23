#!/bin/sh
# Tests the native part with Lakekeeper's OpenFGA authorizer against one
# PostgreSQL major: OpenFGA, and an OpenID Connect provider that serves a key
# this script generates, on one network with the server, then
# ci/openfga-inside.sh with tokens for two users signed with that key.
set -eu

pg=${1:-18}
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
. "$root/ci/build-cache.sh"
image=pg-lakekeeper-test:$pg
container=pg-lakekeeper-openfga-$pg
openfga=pg-lakekeeper-openfga-server-$pg
idp=pg-lakekeeper-openfga-idp-$pg
network=pg-lakekeeper-openfga-$pg
work=

cleanup() {
    docker rm -fv "$container" "$openfga" "$idp" >/dev/null 2>&1 || true
    docker network rm "$network" >/dev/null 2>&1 || true
    [ -z "$work" ] || rm -rf "$work"
}
cleanup
work=$(mktemp -d)
trap cleanup EXIT
# A signal exits, so the EXIT trap cleans up once and the script does not resume.
trap 'exit 130' INT
trap 'exit 143' TERM

b64url() { base64 | tr -d '=\n' | tr '/+' '_-'; }
issuer=http://idp:8080
openssl genrsa -out "$work/key.pem" 2048 2>/dev/null
modulus=$(openssl rsa -in "$work/key.pem" -noout -modulus | sed 's/^Modulus=//' | xxd -r -p | b64url)
mkdir -p "$work/www/.well-known"
printf '{"issuer":"%s","jwks_uri":"%s/jwks.json","authorization_endpoint":"%s/auth","token_endpoint":"%s/token","response_types_supported":["code"],"subject_types_supported":["public"],"id_token_signing_alg_values_supported":["RS256"]}' \
    "$issuer" "$issuer" "$issuer" "$issuer" > "$work/www/.well-known/openid-configuration"
printf '{"keys":[{"kty":"RSA","use":"sig","alg":"RS256","kid":"test","n":"%s","e":"AQAB"}]}' "$modulus" > "$work/www/jwks.json"
chmod -R a+rX "$work/www"

# A token for user $1, valid for an hour.
token() {
    now=$(date +%s)
    header=$(printf '{"alg":"RS256","typ":"JWT","kid":"test"}' | b64url)
    claims=$(printf '{"iss":"%s","aud":"lakekeeper","sub":"%s","name":"%s","email":"%s@example.com","iat":%d,"exp":%d}' \
        "$issuer" "$1" "$1" "$1" "$now" $((now + 3600)) | b64url)
    signature=$(printf '%s.%s' "$header" "$claims" | openssl dgst -sha256 -sign "$work/key.pem" | b64url)
    printf '%s.%s.%s' "$header" "$claims" "$signature"
}

docker build -q -t "$image" --build-arg "PG_MAJOR=$pg" -f "$root/ci/Dockerfile.test" "$root/ci" >/dev/null
docker network create "$network" >/dev/null
docker run -d --name "$openfga" --network "$network" --network-alias openfga openfga/openfga:v1.14.2 run >/dev/null
docker run -d --name "$idp" --network "$network" --network-alias idp -v "$work/www:/www:ro" \
    busybox:1.37.0 httpd -f -p 8080 -h /www >/dev/null
# shellcheck disable=SC2086 # one option per word
docker run -d --name "$container" --network "$network" -e POSTGRES_PASSWORD=postgres \
    -e LAKEKEEPER__PG_ENCRYPTION_KEY=openfga-test-key-not-secret \
    -e LAKEKEEPER__AUTHZ_BACKEND=openfga -e LAKEKEEPER__OPENFGA__ENDPOINT=http://openfga:8081 \
    -e LAKEKEEPER__OPENID_PROVIDER_URI="$issuer" -e LAKEKEEPER__OPENID_AUDIENCE=lakekeeper \
    -e TOKEN_ALICE="$(token alice)" -e TOKEN_BOB="$(token bob)" -v "$root:/src:ro" \
    $build_cache "$image" \
    postgres -c pg_lakekeeper.listen_address=0.0.0.0:8181 >/dev/null

wait_ready() {
    waited=0
    # Over TCP: the entrypoint's temporary server listens only on the socket.
    until docker exec "$container" pg_isready -h 127.0.0.1 -U postgres -q 2>/dev/null; do
        waited=$((waited + 1))
        if [ "$waited" -ge 60 ]; then
            docker logs "$container" >&2
            echo "ci/openfga-test.sh: server did not start" >&2
            exit 1
        fi
        sleep 1
    done
}

wait_ready
docker exec "$container" sh -c 'cp -a /src /work && flock /target make -C /work && make -C /work install'
docker exec "$container" psql -U postgres -X -q -v ON_ERROR_STOP=1 \
    -c "ALTER SYSTEM SET shared_preload_libraries = 'pg_lakekeeper'"
docker restart "$container" >/dev/null
wait_ready
waited=0
until docker exec "$openfga" /usr/local/bin/grpc_health_probe -addr=:8081 >/dev/null 2>&1; do
    waited=$((waited + 1))
    [ "$waited" -lt 30 ] || { echo "ci/openfga-test.sh: OpenFGA did not start" >&2; exit 1; }
    sleep 1
done

status=0
docker exec "$container" /src/ci/openfga-inside.sh || status=$?
[ "$status" -eq 0 ] || docker logs "$container" 2>&1 | tail -40 >&2
exit "$status"
