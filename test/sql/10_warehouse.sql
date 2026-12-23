-- Server, project, warehouse and namespace.

SELECT pgl_test.inlined('SELECT * FROM pglakekeeper.server');
SELECT pgl_test.inlined('SELECT * FROM pglakekeeper.project');
SELECT pgl_test.inlined('SELECT * FROM pglakekeeper.warehouse');
SELECT pgl_test.inlined('SELECT * FROM pglakekeeper.namespace WHERE warehouse_id = gen_random_uuid()');

SELECT pgl_test.ok(
    (SELECT count(*) FROM pglakekeeper.server WHERE terms_accepted) = 1,
    'the server row records accepted terms');

SELECT pgl_test.ok(
    (SELECT count(*) FROM pglakekeeper.project) = 2,
    'both projects are visible');

-- The list endpoint returns active warehouses only; the view shows every row.
SELECT pgl_test.ok(
    (SELECT array_agg(warehouse_name ORDER BY warehouse_name)
     FROM pglakekeeper.warehouse WHERE status = 'active')
        = (SELECT array_agg(w->>'name' ORDER BY w->>'name')
           FROM pgl_test.api a, jsonb_array_elements(a.body->'warehouses') w
           WHERE a.name = 'warehouse_list'),
    'the active warehouses match the warehouse list endpoint');

SELECT warehouse_name, status, managed_by, protected, storage_type,
       has_storage_credential, tabular_delete_mode, tabular_expiration_seconds,
       allowed_format_versions, default_format_version
FROM pglakekeeper.warehouse
ORDER BY warehouse_name;

SELECT pgl_test.ok(
    NOT EXISTS (SELECT 1 FROM pglakekeeper.warehouse
                WHERE storage_profile ? 'aws-secret-access-key'
                   OR storage_profile ? 'storage-credential'),
    'the storage profile carries no credential material');

-- The whole namespace path, and the parent derived from it.
SELECT namespace_path, namespace_name, parent_namespace_name, depth, protected,
       namespace_properties
FROM pglakekeeper.namespace
ORDER BY namespace_path;

-- Names come back under the default collation, so pattern matching works and
-- equality is case-sensitive.
SELECT pgl_test.ok(
    (SELECT count(*) FROM pglakekeeper.namespace WHERE namespace_path LIKE 'sales%') = 3,
    'LIKE matches on namespace_path');

SELECT pgl_test.ok(
    (SELECT count(*) FROM pglakekeeper.warehouse WHERE warehouse_name = 'WH_HARD') = 0
    AND (SELECT count(*) FROM pglakekeeper.warehouse WHERE warehouse_name ILIKE 'WH_HARD') = 1,
    'name equality is case-sensitive and ILIKE is available');
