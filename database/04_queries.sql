-- Q1 – Open High-Priority or Urgent Tickets Older Than Five Days
SELECT t.ticket_id, c.customer_name, d.device_type, t.priority,
       t.current_status, t.opened_at
FROM service_ticket AS t
JOIN device AS d ON d.device_id = t.device_id
JOIN customer AS c ON c.customer_id = d.customer_id
WHERE t.current_status NOT IN ('completed', 'cancelled')
  AND t.priority IN ('high', 'urgent')
  AND t.opened_at < CURRENT_TIMESTAMP - INTERVAL '5 days'
ORDER BY CASE WHEN t.priority = 'urgent' THEN 0 ELSE 1 END,
         t.opened_at, t.ticket_id;

-- Q2 – Ticket Details: Customer, Device, Assigned Technicians, and Outstanding Parts
WITH assigned_staff AS (
    SELECT a.ticket_id,
           string_agg(tech.technician_name || ' (' || a.assignment_role || ')',
                      ', ' ORDER BY a.assignment_role, tech.technician_id) AS technicians
    FROM ticket_assignment AS a
    JOIN technician AS tech ON tech.technician_id = a.technician_id
    GROUP BY a.ticket_id
), missing_parts AS (
    SELECT tp.ticket_id,
           string_agg(p.part_name || ' (' || tp.quantity_fulfilled::text || '/' ||
                      tp.quantity_required::text || ', ' || tp.fulfillment_status || ')',
                      ', ' ORDER BY p.part_name, p.part_id) AS outstanding_parts
    FROM ticket_part AS tp
    JOIN part AS p ON p.part_id = tp.part_id
    WHERE tp.fulfillment_status IN ('not_fulfilled', 'partial')
    GROUP BY tp.ticket_id
)
SELECT t.ticket_id, c.customer_name, d.device_id, d.device_type, d.brand, d.model,
       t.current_status, staff.technicians, parts.outstanding_parts
FROM service_ticket AS t
JOIN device AS d ON d.device_id = t.device_id
JOIN customer AS c ON c.customer_id = d.customer_id
LEFT JOIN assigned_staff AS staff ON staff.ticket_id = t.ticket_id
LEFT JOIN missing_parts AS parts ON parts.ticket_id = t.ticket_id
ORDER BY t.ticket_id;

-- Q3 – Average Repair Turnaround Time by Device Type
SELECT d.device_type, COUNT(*) AS completed_tickets,
       ROUND(AVG(t.closed_at::date - t.opened_at::date), 2) AS average_days
FROM service_ticket AS t
JOIN device AS d ON d.device_id = t.device_id
WHERE t.current_status = 'completed'
GROUP BY d.device_type
ORDER BY d.device_type;

-- Q4 – Technicians with Three or More Open Tickets
SELECT tech.technician_id, tech.technician_name, COUNT(*) AS open_tickets
FROM technician AS tech
JOIN ticket_assignment AS a ON a.technician_id = tech.technician_id
JOIN service_ticket AS t ON t.ticket_id = a.ticket_id
WHERE t.current_status NOT IN ('completed', 'cancelled')
GROUP BY tech.technician_id, tech.technician_name
HAVING COUNT(*) >= 3
ORDER BY open_tickets DESC, tech.technician_id;

-- Q5 – Tickets with Unfulfilled Part Requirements
SELECT t.ticket_id, t.device_id, t.current_status, t.priority
FROM service_ticket AS t
WHERE EXISTS (
    SELECT 1
    FROM ticket_part AS tp
    WHERE tp.ticket_id = t.ticket_id
      AND tp.quantity_fulfilled < tp.quantity_required
)
ORDER BY t.ticket_id;
