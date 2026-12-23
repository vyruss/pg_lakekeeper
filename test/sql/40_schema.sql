-- Schemas and their fields.

SELECT pgl_test.inlined('SELECT * FROM pglakekeeper.tabular_schema');
SELECT pgl_test.inlined('SELECT * FROM pglakekeeper.field WHERE tabular_id = gen_random_uuid()');

SELECT t.full_name, s.schema_id, s.typ
FROM pglakekeeper.tabular_schema s
JOIN pglakekeeper.tabular t ON t.warehouse_id = s.warehouse_id
                         AND t.tabular_id = s.tabular_id
ORDER BY t.full_name, s.schema_id;

SELECT f.field_id, f.parent_field_id, f.ordinal, f.node_role, f.name,
       f.type_name, f.required, f.is_identifier, f.doc
FROM pglakekeeper.field f
JOIN pglakekeeper.tabular t ON t.warehouse_id = f.warehouse_id
                         AND t.tabular_id = f.tabular_id
WHERE t.full_name = 'sales.eu.orders' AND f.schema_id = 0
ORDER BY f.field_id;

SELECT pgl_test.ok(
    (SELECT count(*) FROM pglakekeeper.field f
     JOIN pglakekeeper.tabular t ON t.warehouse_id = f.warehouse_id
                              AND t.tabular_id = f.tabular_id
     WHERE t.full_name = 'sales.eu.eu_orders') = 3,
    'view schemas carry fields too');

SELECT pglakekeeper.iceberg_type_name('fixed', '{"length": 16}'::jsonb),
       pglakekeeper.iceberg_type_name('string', NULL);
