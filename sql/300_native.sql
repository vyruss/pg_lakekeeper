-- The native part of the extension: a REST request answered inside the caller's
-- transaction, and Lakekeeper's migrations. Not part of the standalone script.

CREATE TYPE @extschema@.response AS (
    status  integer,
    headers jsonb,
    body    jsonb
);

COMMENT ON TYPE @extschema@.response IS
    'The answer to a catalog request: HTTP status, response headers and the JSON body, if any.';

CREATE FUNCTION @extschema@.request(
    method  text,
    path    text,
    body    jsonb   DEFAULT NULL,
    headers jsonb   DEFAULT NULL,
    latest  boolean DEFAULT false
)
RETURNS @extschema@.response
LANGUAGE c VOLATILE
AS 'MODULE_PATHNAME', 'pglakekeeper_request';

COMMENT ON FUNCTION @extschema@.request(text, text, jsonb, jsonb, boolean) IS
    'Answers one Lakekeeper REST request inside the calling transaction.';

CREATE FUNCTION @extschema@.migrate(force_idempotent_hooks boolean DEFAULT false)
RETURNS void
LANGUAGE c VOLATILE
AS 'MODULE_PATHNAME', 'pglakekeeper_migrate';

COMMENT ON FUNCTION @extschema@.migrate(boolean) IS
    'Applies Lakekeeper''s migrations to the bound schema inside the calling transaction.';

REVOKE ALL ON FUNCTION @extschema@.request(text, text, jsonb, jsonb, boolean) FROM PUBLIC;
REVOKE ALL ON FUNCTION @extschema@.migrate(boolean) FROM PUBLIC;
