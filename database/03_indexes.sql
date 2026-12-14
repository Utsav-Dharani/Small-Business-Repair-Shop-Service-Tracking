-- =============== PART 1: create the two indexes ===============
-- Index 1: ticket search screen (GET /api/tickets) and Q3.
CREATE INDEX IF NOT EXISTS idx_ticket_status_opened
    ON service_ticket (current_status, opened_at DESC, ticket_id DESC);

-- Index 2: technician workload (Q4).
CREATE INDEX IF NOT EXISTS idx_assignment_technician
    ON ticket_assignment (technician_id);

-- Refresh planner statistics after creating the indexes.
ANALYZE service_ticket;
ANALYZE ticket_assignment;

-- =============== PART 2: list all indexes ===============
SELECT i.tablename AS table_name,
       i.indexname AS index_name,
       CASE
           WHEN c.contype = 'p' THEN 'automatic (PRIMARY KEY)'
           WHEN c.contype = 'u' THEN 'automatic (UNIQUE)'
           ELSE 'added in 03_indexes.sql'
       END AS created_by,
       am.amname AS index_type,
       pg_size_pretty(pg_relation_size(ic.oid)) AS index_size,
       i.indexdef AS definition
FROM pg_indexes AS i
JOIN pg_class AS ic ON ic.relname = i.indexname
JOIN pg_namespace AS n ON n.oid = ic.relnamespace AND n.nspname = i.schemaname
JOIN pg_am AS am ON am.oid = ic.relam
LEFT JOIN pg_constraint AS c ON c.conindid = ic.oid AND c.contype IN ('p', 'u')
WHERE i.schemaname = 'public'
ORDER BY CASE c.contype WHEN 'p' THEN 1 WHEN 'u' THEN 2 ELSE 3 END,
         i.tablename, i.indexname;

-- =============== PART 3: EXPLAIN ANALYZE, normal plan ===============

EXPLAIN ANALYZE
SELECT t.ticket_id, t.device_id, c.customer_name, d.device_type, d.brand,
       d.model, t.problem_description, t.priority, t.current_status,
       t.opened_at, t.closed_at
FROM service_ticket AS t
JOIN device AS d ON d.device_id = t.device_id
JOIN customer AS c ON c.customer_id = d.customer_id
WHERE ('waiting_for_parts'::text IS NULL
       OR t.current_status::text = 'waiting_for_parts')
  AND (NULL::text IS NULL)
ORDER BY t.opened_at DESC, t.ticket_id DESC;

-- =============== PART 4: EXPLAIN ANALYZE, sequential scan discouraged ===============

SET enable_seqscan = off;
EXPLAIN ANALYZE
SELECT t.ticket_id, t.device_id, c.customer_name, d.device_type, d.brand,
       d.model, t.problem_description, t.priority, t.current_status,
       t.opened_at, t.closed_at
FROM service_ticket AS t
JOIN device AS d ON d.device_id = t.device_id
JOIN customer AS c ON c.customer_id = d.customer_id
WHERE ('waiting_for_parts'::text IS NULL
       OR t.current_status::text = 'waiting_for_parts')
  AND (NULL::text IS NULL)
ORDER BY t.opened_at DESC, t.ticket_id DESC;

-- =============== PART 5: restore the normal planner setting ===============

RESET enable_seqscan;
SHOW enable_seqscan;   -- expected: on
