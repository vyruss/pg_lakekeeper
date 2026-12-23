-- Grant assignments.

SELECT pgl_test.inlined('SELECT * FROM pglakekeeper."grant"');

SELECT resource_type, resource_name, privilege, principal_type,
       CASE principal_type
           WHEN 'user' THEN principal_id
           ELSE (SELECT r.name FROM pglakekeeper.role r WHERE r.role_id::text = principal_id)
       END AS principal,
       tabular_type
FROM pglakekeeper."grant"
ORDER BY resource_type, resource_name, privilege;

SELECT pgl_test.ok(
    (SELECT count(*) FROM pglakekeeper."grant"
     WHERE principal_type = 'user' AND (user_id IS NULL OR role_id IS NOT NULL)) = 0
    AND (SELECT count(*) FROM pglakekeeper."grant"
         WHERE principal_type = 'role' AND (role_id IS NULL OR user_id IS NOT NULL)) = 0,
    'exactly one principal column is set per row');

-- Compared as whole grants, not counted: principal, privilege and resource.
SELECT pgl_test.ok(
    (SELECT jsonb_agg(jsonb_build_object(
                'privilege', g.privilege,
                'principal', jsonb_build_object('role', g.role_id),
                'resource', jsonb_build_object('type', g.resource_type,
                                               'warehouse-id', g.warehouse_id))
            ORDER BY g.privilege)
     FROM pglakekeeper."grant" g
     WHERE g.resource_type = 'warehouse')
    = (SELECT jsonb_agg(x - 'created-at' - 'recognized' ORDER BY x->>'privilege')
       FROM pgl_test.api a, jsonb_array_elements(a.body->'grants') x
       WHERE a.name = 'grant_list'),
    'the warehouse grant matches the endpoint, principal and resource included');
