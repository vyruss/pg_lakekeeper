-- The Iceberg view metadata document and the load-view response.

SELECT pgl_test.ok(
    pgl_test.doc_eq(
        pglakekeeper.load_view(w.warehouse_id, ARRAY['sales', 'eu'], 'eu_orders')->'metadata',
        (SELECT body->'metadata' FROM pgl_test.api WHERE name = 'load_view_eu_orders'))
    AND pglakekeeper.load_view(w.warehouse_id, ARRAY['sales', 'eu'], 'eu_orders')->'metadata-location'
        = (SELECT body->'metadata-location' FROM pgl_test.api
           WHERE name = 'load_view_eu_orders'),
    'load_view matches the catalog response')
FROM pglakekeeper.warehouse w WHERE w.warehouse_name = 'wh_hard';

SELECT pgl_test.ok(
    pglakekeeper.load_view(w.warehouse_id, ARRAY['sales', 'eu'], 'orders') IS NULL,
    'a table is not returned as a view')
FROM pglakekeeper.warehouse w WHERE w.warehouse_name = 'wh_hard';

SELECT pgl_test.ok(
    pglakekeeper.load_view(w.warehouse_id, ARRAY['SALES', 'EU'], 'EU_ORDERS') IS NOT NULL,
    'the view name lookup is case-insensitive, as the catalog is')
FROM pglakekeeper.warehouse w WHERE w.warehouse_name = 'wh_hard';

SELECT pgl_test.ok(
    pgl_test.doc_eq(
        pglakekeeper.load_view(w.warehouse_id, ARRAY['sales', 'eu'], 'eu_orders_cat')->'metadata',
        (SELECT body->'metadata' FROM pgl_test.api WHERE name = 'load_view_eu_orders_cat'))
    AND (pglakekeeper.view_metadata(v.warehouse_id, v.view_id)->'versions'->0->>'default-catalog') = 'prod',
    'load_view matches the catalog response for a view with a default catalog')
FROM pglakekeeper.warehouse w
JOIN pglakekeeper.iceberg_view v ON v.warehouse_id = w.warehouse_id
WHERE w.warehouse_name = 'wh_hard' AND v.full_name = 'sales.eu.eu_orders_cat';
