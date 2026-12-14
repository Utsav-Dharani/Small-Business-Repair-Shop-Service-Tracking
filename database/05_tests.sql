DROP TABLE IF EXISTS test_results;
CREATE TEMP TABLE test_results (
    test_no        INTEGER PRIMARY KEY,
    test_name      TEXT,
    requirement    TEXT,
    test_sql       TEXT,
    expected       TEXT,
    actual         TEXT,
    result         TEXT
);

-- Row counts before testing, used by Test 9.
DROP TABLE IF EXISTS counts_before;
CREATE TEMP TABLE counts_before AS
SELECT (SELECT COUNT(*) FROM customer)        AS customers,
       (SELECT COUNT(*) FROM service_ticket)  AS tickets,
       (SELECT COUNT(*) FROM status_history)  AS history_rows,
       (SELECT string_agg(quantity_fulfilled::text, ',' ORDER BY ticket_id, part_id)
          FROM ticket_part)                   AS part_quantities;


CREATE OR REPLACE FUNCTION pg_temp.run_test(
    p_no INTEGER, p_name TEXT, p_requirement TEXT, p_sql TEXT,
    p_expected_error TEXT, p_expected_value TEXT, p_expected TEXT)
RETURNS VOID
LANGUAGE plpgsql AS $fn$
DECLARE
    v_value      TEXT;
    v_state      TEXT;
    v_message    TEXT;
    v_constraint TEXT;
    v_actual     TEXT;
    v_pass       BOOLEAN;
BEGIN
    BEGIN
        EXECUTE p_sql INTO v_value;
        v_state := '00000';
        RAISE EXCEPTION 'undo_test';          
    EXCEPTION WHEN OTHERS THEN
        IF SQLERRM <> 'undo_test' THEN
            v_state := SQLSTATE;
            v_message := SQLERRM;
            GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
        END IF;
    END;

    IF v_state = '00000' THEN
        v_actual := 'Succeeded, returned: ' || COALESCE(v_value, '(nothing)');
        v_pass := p_expected_error IS NULL
                  AND v_value IS NOT DISTINCT FROM p_expected_value;
    ELSE
        v_actual := 'ERROR ' || v_state
                    || COALESCE(' [' || NULLIF(v_constraint, '') || ']', '')
                    || ': ' || v_message;
        v_pass := v_state = p_expected_error;
    END IF;

    INSERT INTO test_results
    VALUES (p_no, p_name, p_requirement, p_sql, p_expected, v_actual,
            CASE WHEN v_pass THEN 'PASS' ELSE 'FAIL' END);
END;
$fn$;

-- Test 1: CHECK constraint
-- Business rule: a ticket cannot receive more of a part than it requires.
SELECT pg_temp.run_test(1,
 'Over-fulfilled part is rejected',
 'Constraint violation (CHECK)',
 $sql$UPDATE ticket_part
         SET quantity_fulfilled = quantity_required + 1
       WHERE ticket_id = 1 AND part_id = 7$sql$,
 '23514', NULL,
 'ERROR 23514 check_violation [ck_ticket_part_fulfilled_range]');

-- Test 2: UNIQUE constraint
-- Business rule: two customers cannot share one email address.
SELECT pg_temp.run_test(2,
 'Duplicate customer email is rejected',
 'Constraint violation (UNIQUE)',
 $sql$INSERT INTO customer (customer_name, email)
      VALUES ('Test Duplicate', 'avery.cole@example.com')$sql$,
 '23505', NULL,
 'ERROR 23505 unique_violation [uq_customer_email]');

-- Test 3: FOREIGN KEY
-- Business rule: a ticket must belong to a device that exists.
SELECT pg_temp.run_test(3,
 'Ticket for a missing device is rejected',
 'Foreign-key violation',
 $sql$INSERT INTO service_ticket (device_id, problem_description, priority)
      VALUES (999999, 'Screen cracked', 'normal')$sql$,
 '23503', NULL,
 'ERROR 23503 foreign_key_violation [fk_ticket_device]');

-- Test 4: invalid input (domain)
-- Business rule: priority must be low, normal, high or urgent.
SELECT pg_temp.run_test(4,
 'Invalid priority is rejected',
 'Invalid input',
 $sql$INSERT INTO service_ticket (device_id, problem_description, priority)
      VALUES (1, 'Battery drains fast', 'critical')$sql$,
 '23514', NULL,
 'ERROR 23514 check_violation [ticket_priority_check]');

-- Test 5: invalid input (blank text)
-- Business rule: a ticket must describe the problem.
SELECT pg_temp.run_test(5,
 'Blank problem description is rejected',
 'Invalid input',
 $sql$INSERT INTO service_ticket (device_id, problem_description, priority)
      VALUES (1, '   ', 'normal')$sql$,
 '23514', NULL,
 'ERROR 23514 check_violation [ck_ticket_problem_not_blank]');

-- Test 6: no-match query
-- The ticket search screen's filter with a term that matches nothing.
SELECT pg_temp.run_test(6,
 'Search with no matching ticket returns zero rows',
 'No-match query',
 $sql$SELECT COUNT(*)::text
        FROM service_ticket AS t
        JOIN device AS d ON d.device_id = t.device_id
        JOIN customer AS c ON c.customer_id = d.customer_id
       WHERE c.customer_name ILIKE '%zzqx-no-such-customer%'
          OR d.brand ILIKE '%zzqx-no-such-customer%'
          OR COALESCE(d.model, '') ILIKE '%zzqx-no-such-customer%'
          OR t.problem_description ILIKE '%zzqx-no-such-customer%'$sql$,
 NULL, '0',
 'Succeeds and returns 0 rows');

-- Test 7: Project 1 anomaly fix (generated column recalculates)
SELECT pg_temp.run_test(7,
 'Updating the quantity recalculates fulfillment_status',
 'Project 2 design improvement',
 $sql$UPDATE ticket_part
         SET quantity_fulfilled = 2
       WHERE ticket_id = 1 AND part_id = 7
   RETURNING fulfillment_status$sql$,
 NULL, 'fulfilled',
 'Succeeds and returns fulfilled');

-- Test 8: Project 1 anomaly fix (status cannot be written by hand)
SELECT pg_temp.run_test(8,
 'Writing fulfillment_status directly is rejected',
 'Project 2 design improvement',
 $sql$UPDATE ticket_part
         SET fulfillment_status = 'fulfilled'
       WHERE ticket_id = 1 AND part_id = 1$sql$,
 '428C9', NULL,
 'ERROR 428C9 generated_always (column can only be updated to DEFAULT)');

-- Test 9: the tests above left no changes behind
SELECT pg_temp.run_test(9,
 'Row counts and part quantities unchanged after tests',
 'Test cleanup',
 $sql$SELECT (b.customers = (SELECT COUNT(*) FROM customer)
          AND b.tickets = (SELECT COUNT(*) FROM service_ticket)
          AND b.history_rows = (SELECT COUNT(*) FROM status_history)
          AND b.part_quantities = (SELECT string_agg(quantity_fulfilled::text, ','
                                           ORDER BY ticket_id, part_id)
                                     FROM ticket_part))::text
        FROM counts_before AS b$sql$,
 NULL, 'true',
 'Succeeds and returns true');

-- Results: export this grid as evidence/database_tests.csv
SELECT current_database() AS database_name,
       now()::timestamp(0) AS tested_at,
       test_no, test_name, requirement, expected, actual, result, test_sql
FROM test_results
ORDER BY test_no;
