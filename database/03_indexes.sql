-- CSE 5720 Group 10, Project 2: indexes
-- Run after 01_schema.sql and 02_seed.sql, in the same database.
-- In pgAdmin, highlight ONE part at a time and press F5.
-- Nothing here changes table data. Part 1 is safe to run more than once.

-- ---------------------------------------------------------------
-- Indexes PostgreSQL already created automatically (B-tree):
--   PRIMARY KEY: pk_customer, pk_device, pk_technician, pk_part,
--                pk_service_ticket, pk_ticket_assignment (ticket_id, technician_id),
--                pk_ticket_part (ticket_id, part_id), pk_status_history
--   UNIQUE:      uq_customer_email, uq_device_serial, uq_technician_email,
--                uq_part_name, uq_history_ticket_time (ticket_id, changed_at)
-- PostgreSQL does NOT index foreign-key columns automatically.
-- ---------------------------------------------------------------

-- =============== PART 1: create the two indexes ===============
-- No result grid. Messages should say CREATE INDEX (or 'already exists, skipping').

-- Index 1: ticket search screen (GET /api/tickets) and Q3.
-- The API filters on current_status and sorts by opened_at DESC, ticket_id DESC.
-- Column order matches that: equality column first, then the sort columns,
-- so PostgreSQL can return one status's tickets already in display order.
CREATE INDEX IF NOT EXISTS idx_ticket_status_opened
    ON service_ticket (current_status, opened_at DESC, ticket_id DESC);

-- Index 2: technician workload (Q4).
-- pk_ticket_assignment starts with ticket_id, so it cannot efficiently find
-- all assignments for one technician. This index puts technician_id first.
CREATE INDEX IF NOT EXISTS idx_assignment_technician
    ON ticket_assignment (technician_id);

-- Refresh planner statistics after creating the indexes.
ANALYZE service_ticket;
ANALYZE ticket_assignment;

-- =============== PART 2: list all indexes ===============
-- Expected: 15 rows (8 PRIMARY KEY, 5 UNIQUE, 2 added), all btree.
-- SAVE: export the result grid as evidence/index_list.csv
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
-- This is the ticket search screen's SQL from backend/main.py
-- (GET /api/tickets?status=waiting_for_parts, no search text),
-- with the API's parameters written in as literal values.
-- Expected: Seq Scan on service_ticket, then a Sort step.
-- SAVE: export the result grid as evidence/query_plan_normal.csv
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
-- Same query. Shows the index can serve it once the table is large enough.
-- enable_seqscan affects only this Query Tool session; Part 5 turns it back on.
-- Highlight from SET down to the semicolon after the query.
-- Expected: Index Scan using idx_ticket_status_opened, and NO Sort step.
-- SAVE: export the result grid as evidence/query_plan_index.csv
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
-- Expected: on. Nothing to save.
RESET enable_seqscan;
SHOW enable_seqscan;   -- expected: on
