-- Step 1 only. Read-only check of the public schema in the Project 2 database.
-- Run the complete statement in pgAdmin Query Tool. Save its result grid as CSV.
WITH project_tables(name) AS (
    VALUES ('customer'), ('device'), ('service_ticket'), ('technician'),
           ('part'), ('ticket_assignment'), ('ticket_part'), ('status_history')
), project_rel AS (
    SELECT c.oid, c.relname::text AS name
    FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
    JOIN project_tables t ON t.name = c.relname
    WHERE n.nspname = 'public' AND c.relkind = 'r'
), actual_schema(item) AS (
    SELECT 'table ' || name FROM project_rel
    UNION ALL
    SELECT concat(CASE k.contype WHEN 'p' THEN 'PK ' ELSE 'UQ ' END,
                  r.name, ' (', string_agg(a.attname, ', ' ORDER BY u.ord), ')')
    FROM project_rel r JOIN pg_constraint k ON k.conrelid = r.oid
    CROSS JOIN LATERAL unnest(k.conkey) WITH ORDINALITY u(attnum, ord)
    JOIN pg_attribute a ON a.attrelid = r.oid AND a.attnum = u.attnum
    WHERE k.contype IN ('p', 'u')
    GROUP BY k.oid, k.contype, r.name
    UNION ALL
    SELECT concat('FK ', r.name, '.', a.attname, ' -> ', ns.nspname, '.', parent.relname, '.', b.attname,
                  CASE WHEN a.attnotnull THEN ' [required]' ELSE ' [optional]' END)
    FROM project_rel r JOIN pg_constraint k ON k.conrelid = r.oid AND k.contype = 'f'
    JOIN pg_class parent ON parent.oid = k.confrelid
    JOIN pg_namespace ns ON ns.oid = parent.relnamespace
    CROSS JOIN LATERAL unnest(k.conkey, k.confkey) u(child_num, parent_num)
    JOIN pg_attribute a ON a.attrelid = r.oid AND a.attnum = u.child_num
    JOIN pg_attribute b ON b.attrelid = parent.oid AND b.attnum = u.parent_num
    UNION ALL
    SELECT concat('stored generated ', r.name, '.', a.attname)
    FROM project_rel r JOIN pg_attribute a ON a.attrelid = r.oid
    WHERE a.attgenerated = 's' AND NOT a.attisdropped
), expected_schema(item) AS (
    SELECT 'table ' || name FROM project_tables
    UNION ALL SELECT * FROM (VALUES
      ('PK customer (customer_id)'), ('PK device (device_id)'), ('PK part (part_id)'),
      ('PK technician (technician_id)'), ('PK service_ticket (ticket_id)'),
      ('PK status_history (history_id)'), ('PK ticket_assignment (ticket_id, technician_id)'),
      ('PK ticket_part (ticket_id, part_id)'), ('UQ customer (email)'), ('UQ device (serial_number)'),
      ('UQ technician (email)'), ('UQ part (part_name)'), ('UQ status_history (ticket_id, changed_at)'),
      ('FK device.customer_id -> public.customer.customer_id [required]'),
      ('FK service_ticket.device_id -> public.device.device_id [required]'),
      ('FK ticket_assignment.ticket_id -> public.service_ticket.ticket_id [required]'),
      ('FK ticket_assignment.technician_id -> public.technician.technician_id [required]'),
      ('FK ticket_part.ticket_id -> public.service_ticket.ticket_id [required]'),
      ('FK ticket_part.part_id -> public.part.part_id [required]'),
      ('FK status_history.ticket_id -> public.service_ticket.ticket_id [required]'),
      ('FK status_history.changed_by_technician_id -> public.technician.technician_id [optional]'),
      ('stored generated ticket_part.fulfillment_status')
    ) expected(item)
)
SELECT CASE WHEN a.item IS NULL THEN 'MISSING' WHEN e.item IS NULL THEN 'EXTRA' ELSE 'MATCH' END AS result,
       COALESCE(e.item, a.item) AS schema_item
FROM expected_schema e FULL JOIN actual_schema a ON a.item = e.item
ORDER BY result, schema_item;
