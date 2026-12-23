-- The Iceberg table metadata document and the load-table response.

-- The document the catalog serves, rebuilt from the rows it was stored in.
SELECT pgl_test.ok(
    pgl_test.doc_eq(
        pglakekeeper.load_table(t.warehouse_id, ARRAY['sales', 'eu'], 'orders')->'metadata',
        (SELECT body->'metadata' FROM pgl_test.api WHERE name = 'load_table_orders'))
    AND pglakekeeper.load_table(t.warehouse_id, ARRAY['sales', 'eu'], 'orders')->'metadata-location'
        = (SELECT body->'metadata-location' FROM pgl_test.api WHERE name = 'load_table_orders'),
    'load_table matches the catalog response for a table with snapshots')
FROM pglakekeeper.warehouse t WHERE t.warehouse_name = 'wh_hard';

SELECT pgl_test.ok(
    pgl_test.doc_eq(
        pglakekeeper.load_table(t.warehouse_id, ARRAY['logs'], 'events')->'metadata',
        (SELECT body->'metadata' FROM pgl_test.api WHERE name = 'load_table_events'))
    AND pglakekeeper.load_table(t.warehouse_id, ARRAY['logs'], 'events')->'metadata-location'
        = (SELECT body->'metadata-location' FROM pgl_test.api WHERE name = 'load_table_events'),
    'load_table matches the catalog response for a table with no snapshots')
FROM pglakekeeper.warehouse t WHERE t.warehouse_name = 'wh_hard';

SELECT pgl_test.ok(
    pgl_test.doc_eq(
        pglakekeeper.load_table(t.warehouse_id, ARRAY['sales', 'eu'], 'orders_v3')->'metadata',
        (SELECT body->'metadata' FROM pgl_test.api WHERE name = 'load_table_orders_v3'))
    AND pglakekeeper.load_table(t.warehouse_id, ARRAY['sales', 'eu'], 'orders_v3')->'metadata-location'
        = (SELECT body->'metadata-location' FROM pgl_test.api WHERE name = 'load_table_orders_v3'),
    'load_table matches the catalog response for a format version 3 table')
FROM pglakekeeper.warehouse t WHERE t.warehouse_name = 'wh_hard';

SELECT pgl_test.ok(
    pgl_test.doc_eq(
        pglakekeeper.load_table(t.warehouse_id, ARRAY['sales', 'eu'], 'evolved')->'metadata',
        (SELECT body->'metadata' FROM pgl_test.api WHERE name = 'load_table_evolved'))
    AND pglakekeeper.load_table(t.warehouse_id, ARRAY['sales', 'eu'], 'evolved')->'metadata-location'
        = (SELECT body->'metadata-location' FROM pgl_test.api WHERE name = 'load_table_evolved'),
    'load_table matches the catalog response for a table with a history')
FROM pglakekeeper.warehouse t WHERE t.warehouse_name = 'wh_hard';

-- The column defaults that history left behind.
SELECT f.schema_id, f.field_id, f.name, f.type_name, f.required,
       f.initial_default, f.write_default
FROM pglakekeeper.field f
JOIN pglakekeeper.iceberg_table t ON t.warehouse_id = f.warehouse_id AND t.table_id = f.tabular_id
WHERE t.full_name = 'sales.eu.evolved' AND f.parent_field_id IS NULL
  AND (f.schema_id = 1 OR f.name IN ('qty', 'legacy_note'))
ORDER BY f.schema_id, f.field_id;

-- Names resolve the way the catalog resolves them.
SELECT pgl_test.ok(
    pglakekeeper.load_table(t.warehouse_id, ARRAY['SALES', 'EU'], 'ORDERS') IS NOT NULL,
    'the table name lookup is case-insensitive, as the catalog is')
FROM pglakekeeper.warehouse t WHERE t.warehouse_name = 'wh_hard';

SELECT pgl_test.ok(
    pglakekeeper.load_table(t.warehouse_id, ARRAY['logs'], 'no_such_table') IS NULL,
    'an unknown name returns null')
FROM pglakekeeper.warehouse t WHERE t.warehouse_name = 'wh_hard';

SELECT pgl_test.ok(
    pglakekeeper.load_table(t.warehouse_id, ARRAY['logs'], 'delta_events') IS NULL,
    'a generic table is not returned as an Iceberg table')
FROM pglakekeeper.warehouse t WHERE t.warehouse_name = 'wh_hard';

-- A staged table has no metadata location yet, so it is not a live table.
BEGIN;
DO $$
DECLARE
    src text := (SELECT lakekeeper_schema FROM pglakekeeper.info);
BEGIN
    EXECUTE format('UPDATE %I.tabular SET metadata_location = NULL WHERE tabular_id = %L',
                   src, (SELECT table_id FROM pglakekeeper.iceberg_table
                         WHERE full_name = 'logs.events'));
END $$;

SELECT pgl_test.ok(
    pglakekeeper.load_table(t.warehouse_id, ARRAY['logs'], 'events') IS NULL,
    'a staged table returns null')
FROM pglakekeeper.warehouse t WHERE t.warehouse_name = 'wh_hard';
ROLLBACK;

-- A format version 1 table raises rather than return a document of the wrong shape.
SELECT pglakekeeper.table_metadata(t.warehouse_id, t.table_id)
FROM pglakekeeper.iceberg_table t WHERE t.full_name = 'logs.legacy_v1';

-- So does a table whose document would carry wrapped encryption keys.
SELECT pglakekeeper.table_metadata(t.warehouse_id, t.table_id)
FROM pglakekeeper.iceberg_table t WHERE t.full_name = 'logs.encrypted_v3';

SELECT t.full_name, k.key_id, k.encrypted_by_id, k.properties
FROM pglakekeeper.table_encryption_key k
JOIN pglakekeeper.iceberg_table t USING (warehouse_id, table_id)
ORDER BY t.full_name, k.key_id;

SELECT pgl_test.inlined('SELECT * FROM pglakekeeper.table_encryption_key');
