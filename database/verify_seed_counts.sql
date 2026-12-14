
WITH counts (table_name, expected_rows, actual_rows) AS (
    VALUES
        ('customer',           8, (SELECT count(*) FROM public.customer)),
        ('device',            10, (SELECT count(*) FROM public.device)),
        ('technician',         5, (SELECT count(*) FROM public.technician)),
        ('part',               8, (SELECT count(*) FROM public.part)),
        ('service_ticket',    20, (SELECT count(*) FROM public.service_ticket)),
        ('ticket_assignment', 21, (SELECT count(*) FROM public.ticket_assignment)),
        ('ticket_part',       26, (SELECT count(*) FROM public.ticket_part)),
        ('status_history',    63, (SELECT count(*) FROM public.status_history))
)
SELECT current_database() AS database_name,
       statement_timestamp() AS checked_at,
       table_name,
       expected_rows,
       actual_rows,
       CASE WHEN actual_rows = expected_rows THEN 'MATCH' ELSE 'MISMATCH' END AS result
FROM counts
ORDER BY table_name;
