#!/bin/sh
# Tests the native part with Lakekeeper's OpenFGA authorizer, on a server that
# preloads the library: migrate() writes the authorization model, and both the
# HTTP workers and request() authorize each user by the token it presents.
# Invoked by ci/openfga-test.sh; not meant to be run on a developer machine.
set -eu

export PGUSER=postgres
api=http://127.0.0.1:8181
q() { psql -v ON_ERROR_STOP=1 -X -At -d postgres "$@"; }
fail() { echo "FAIL: $*" >&2; exit 1; }
expect() { [ "$2" = "$3" ] || fail "$1: expected '$3', got '$2'"; }
# The HTTP status of a request as the user whose token is $1.
as() {
    token=$1
    shift
    curl -s -o /dev/null -w '%{http_code}' -H "authorization: Bearer $token" -H 'content-type: application/json' "$@"
}

echo '--- migrate() writes the authorization model ---'
q -c 'CREATE EXTENSION pg_lakekeeper'
q -c 'SELECT pglakekeeper.migrate()' >/dev/null

echo '--- the HTTP workers serve every address with a login and the OpenFGA authorizer ---'
waited=0
until [ "$(curl -s -o /dev/null -w '%{http_code}' "$api/health" || true)" = 200 ]; do
    waited=$((waited + 1))
    [ "$waited" -lt 30 ] || fail 'the HTTP workers did not answer /health within 30s'
    sleep 1
done
expect 'a request without a token' "$(curl -s -o /dev/null -w '%{http_code}' "$api/management/v1/whoami")" 401

echo '--- the user who bootstraps is an admin, another user is not ---'
expect 'bootstrap' "$(as "$TOKEN_ALICE" -X POST -d '{"accept-terms-of-use": true}' "$api/management/v1/bootstrap")" 204
expect 'a role created by the admin' "$(as "$TOKEN_ALICE" -X POST -d '{"name": "analysts"}' "$api/management/v1/role")" 201
expect 'a role created by another user' "$(as "$TOKEN_BOB" -X POST -d '{"name": "bobs"}' "$api/management/v1/role")" 403

echo '--- request() authorizes the token the caller passes ---'
in_session() {
    q -c "SELECT status FROM pglakekeeper.request('POST', '/management/v1/role', '{\"name\": \"$2\"}',
        jsonb_build_object('authorization', 'Bearer $1'))"
}
expect 'request() as another user' "$(in_session "$TOKEN_BOB" in_session_bob 2>&1 | grep '^ERROR')" \
    'ERROR:  the catalog refused the request: HTTP 403'
expect 'request() as the admin' "$(in_session "$TOKEN_ALICE" in_session_alice)" 201

echo 'openfga tests passed'
