-- Tables, views and generic tables.

SELECT pgl_test.inlined('SELECT * FROM pglakekeeper.tabular WHERE warehouse_id = gen_random_uuid()');

SELECT w.warehouse_name, t.full_name, t.typ, t.is_live, t.protected,
       t.deleted_at IS NOT NULL AS soft_deleted,
       t.metadata_location IS NOT NULL AS has_metadata_pointer
FROM pglakekeeper.tabular t
JOIN pglakekeeper.warehouse w USING (warehouse_id)
ORDER BY w.warehouse_name, t.full_name;

SELECT pgl_test.ok(
    (SELECT location FROM pglakekeeper.tabular WHERE full_name = 'sales.eu.orders')
        LIKE 's3://warehouse/hard/%',
    'location joins the protocol to the stored path');

SELECT pgl_test.ok(
    (SELECT metadata_location FROM pglakekeeper.tabular WHERE full_name = 'sales.eu.orders')
        = (SELECT body->>'metadata-location' FROM pgl_test.api WHERE name = 'load_table_orders'),
    'the metadata pointer matches the one the catalog serves');

SELECT pgl_test.ok(
    NOT EXISTS (SELECT 1 FROM pglakekeeper.tabular WHERE name = 'ORDERS')
    AND EXISTS (SELECT 1 FROM pglakekeeper.tabular WHERE name ILIKE 'ORDERS'),
    'name equality is case-sensitive and ILIKE is available');

SELECT pgl_test.ok(
    (SELECT array_agg(t.name ORDER BY t.name)
     FROM pglakekeeper.tabular t
     WHERE t.namespace_name = ARRAY['sales', 'eu'] AND t.typ = 'table' AND t.is_live)
        = (SELECT array_agg(i->>'name' ORDER BY i->>'name')
           FROM pgl_test.api a, jsonb_array_elements(a.body->'identifiers') i
           WHERE a.name = 'table_list'),
    'the live tables in sales.eu match the table list endpoint');

SELECT pgl_test.ok(
    (SELECT array_agg(t.name ORDER BY t.name)
     FROM pglakekeeper.tabular t
     WHERE t.namespace_name = ARRAY['sales', 'eu'] AND t.typ = 'view' AND t.is_live)
        = (SELECT array_agg(i->>'name' ORDER BY i->>'name')
           FROM pgl_test.api a, jsonb_array_elements(a.body->'identifiers') i
           WHERE a.name = 'view_list'),
    'the live views in sales.eu match the view list endpoint');
