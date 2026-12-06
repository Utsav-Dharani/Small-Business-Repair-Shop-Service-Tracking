-- Project 2 synthetic demo data. Run once, immediately after 01_schema.sql.
-- Identity keys are assigned in insert order in an empty database.

BEGIN;

-- 8 customers; customer 8 has no device, and customers 7 and 8 have no email.
INSERT INTO customer (customer_name, email, phone)
VALUES
    ('Avery Cole', 'avery.cole@example.com', '555-0101'),
    ('Maya Reed', 'maya.reed@example.com', '555-0102'),
    ('Noah Park', 'noah.park@example.com', '555-0103'),
    ('Lena Brooks', 'lena.brooks@example.com', '555-0104'),
    ('Eli Stone', 'eli.stone@example.com', '555-0105'),
    ('Sofia Lane', 'sofia.lane@example.com', '555-0106'),
    ('Owen Bell', NULL, '555-0107'),
    ('Nina West', NULL, NULL);

-- 10 devices; customer 1 owns devices 1 and 2; device 10 has no ticket.
INSERT INTO device (customer_id, device_type, brand, model, serial_number)
VALUES
    (1, 'phone', 'Apple', 'iPhone 12', 'DEMO-PH-001'),
    (1, 'laptop', 'Dell', 'Latitude 5420', 'DEMO-LT-002'),
    (2, 'tablet', 'Samsung', 'Galaxy Tab S7', 'DEMO-TB-003'),
    (3, 'desktop', 'HP', 'Pavilion', 'DEMO-DT-004'),
    (4, 'phone', 'Samsung', 'Galaxy S21', 'DEMO-PH-005'),
    (5, 'laptop', 'Lenovo', 'ThinkPad T14', 'DEMO-LT-006'),
    (6, 'tablet', 'Apple', 'iPad 9', 'DEMO-TB-007'),
    (7, 'game_console', 'Nintendo', 'Switch', NULL),
    (2, 'phone', 'Google', 'Pixel 6', 'DEMO-PH-009'),
    (3, 'other', 'Sony', NULL, NULL);

-- 5 technicians; technician 5 has no assignments.
INSERT INTO technician (technician_name, email, specialty, is_active)
VALUES
    ('Alex Rivera', 'alex.rivera@example.com', 'phones', TRUE),
    ('Sam Chen', 'sam.chen@example.com', 'computers', TRUE),
    ('Jordan Ellis', 'jordan.ellis@example.com', 'tablets', TRUE),
    ('Casey Morgan', 'casey.morgan@example.com', 'general repairs', TRUE),
    ('Taylor Quinn', NULL, 'game consoles', TRUE);

-- 8 parts; part 8 has never been used.
INSERT INTO part (part_name, part_category)
VALUES
    ('Phone screen', 'display'),
    ('Phone battery', 'power'),
    ('Laptop keyboard', 'input'),
    ('Laptop charger', 'power'),
    ('Tablet screen', 'display'),
    ('Desktop fan', 'cooling'),
    ('USB-C port', 'connector'),
    ('Console joystick', 'input');

-- Tickets 1-12 are open, 13-18 completed, and 19-20 cancelled. IDs follow row order.
INSERT INTO service_ticket (device_id, problem_description, priority, current_status, opened_at, closed_at)
VALUES
    (1, 'Cracked screen and loose charging port', 'urgent', 'waiting_for_parts', CURRENT_TIMESTAMP - INTERVAL '12 days', NULL),
    (2, 'Keyboard keys do not respond', 'high', 'in_repair', CURRENT_TIMESTAMP - INTERVAL '9 days', NULL),
    (3, 'Cracked tablet screen', 'high', 'diagnosing', CURRENT_TIMESTAMP - INTERVAL '8 days', NULL),
    (4, 'Fan rattles during startup', 'normal', 'in_repair', CURRENT_TIMESTAMP - INTERVAL '7 days', NULL),
    (5, 'Battery drains quickly', 'high', 'received', CURRENT_TIMESTAMP - INTERVAL '2 days', NULL),
    (6, 'Charger connection is intermittent', 'normal', 'waiting_for_parts', CURRENT_TIMESTAMP - INTERVAL '6 days', NULL),
    (7, 'USB-C connector is damaged', 'low', 'ready_for_pickup', CURRENT_TIMESTAMP - INTERVAL '4 days', NULL),
    (8, 'Console does not start reliably', 'normal', 'received', CURRENT_TIMESTAMP - INTERVAL '3 days', NULL),
    (9, 'Battery swelling reported at intake', 'urgent', 'received', CURRENT_TIMESTAMP - INTERVAL '10 days', NULL),
    (1, 'Screen flickers after a drop', 'normal', 'diagnosing', CURRENT_TIMESTAMP - INTERVAL '1 days', NULL),
    (2, 'Charger and keyboard need replacement', 'normal', 'waiting_for_parts', CURRENT_TIMESTAMP - INTERVAL '11 days', NULL),
    (3, 'Screen and charging connector need replacement', 'low', 'in_repair', CURRENT_TIMESTAMP - INTERVAL '6 days', NULL),
    (5, 'Replace worn phone battery', 'normal', 'completed', CURRENT_TIMESTAMP - INTERVAL '20 days', CURRENT_TIMESTAMP - INTERVAL '16 days'),
    (9, 'Replace cracked phone screen', 'high', 'completed', CURRENT_TIMESTAMP - INTERVAL '18 days', CURRENT_TIMESTAMP - INTERVAL '12 days'),
    (6, 'Replace laptop keyboard', 'normal', 'completed', CURRENT_TIMESTAMP - INTERVAL '22 days', CURRENT_TIMESTAMP - INTERVAL '17 days'),
    (2, 'Replace damaged laptop charger', 'normal', 'completed', CURRENT_TIMESTAMP - INTERVAL '16 days', CURRENT_TIMESTAMP - INTERVAL '9 days'),
    (7, 'Replace tablet screen', 'normal', 'completed', CURRENT_TIMESTAMP - INTERVAL '14 days', CURRENT_TIMESTAMP - INTERVAL '11 days'),
    (4, 'Replace noisy desktop fan', 'normal', 'completed', CURRENT_TIMESTAMP - INTERVAL '15 days', CURRENT_TIMESTAMP - INTERVAL '7 days'),
    (8, 'Customer declined diagnostic service', 'low', 'cancelled', CURRENT_TIMESTAMP - INTERVAL '13 days', CURRENT_TIMESTAMP - INTERVAL '12 days'),
    (1, 'Customer withdrew duplicate request', 'high', 'cancelled', CURRENT_TIMESTAMP - INTERVAL '5 days', CURRENT_TIMESTAMP - INTERVAL '4 days');

-- 21 assignments; ticket 1 has lead 1 and support 2; tickets 5 and 9 are unassigned.
INSERT INTO ticket_assignment (ticket_id, technician_id, assignment_role, assigned_at)
VALUES
    (1, 1, 'lead', CURRENT_TIMESTAMP - INTERVAL '12 days'),
    (2, 1, 'lead', CURRENT_TIMESTAMP - INTERVAL '9 days'),
    (3, 1, 'lead', CURRENT_TIMESTAMP - INTERVAL '8 days'),
    (4, 1, 'lead', CURRENT_TIMESTAMP - INTERVAL '7 days'),
    (1, 2, 'support', CURRENT_TIMESTAMP - INTERVAL '12 days'),
    (6, 2, 'lead', CURRENT_TIMESTAMP - INTERVAL '6 days'),
    (11, 2, 'lead', CURRENT_TIMESTAMP - INTERVAL '11 days'),
    (7, 3, 'lead', CURRENT_TIMESTAMP - INTERVAL '4 days'),
    (12, 3, 'lead', CURRENT_TIMESTAMP - INTERVAL '6 days'),
    (8, 4, 'lead', CURRENT_TIMESTAMP - INTERVAL '3 days'),
    (10, 4, 'lead', CURRENT_TIMESTAMP - INTERVAL '1 days'),
    (13, 1, 'lead', CURRENT_TIMESTAMP - INTERVAL '20 days'),
    (14, 1, 'lead', CURRENT_TIMESTAMP - INTERVAL '18 days'),
    (15, 2, 'lead', CURRENT_TIMESTAMP - INTERVAL '22 days'),
    (16, 2, 'lead', CURRENT_TIMESTAMP - INTERVAL '16 days'),
    (17, 3, 'lead', CURRENT_TIMESTAMP - INTERVAL '14 days'),
    (18, 4, 'lead', CURRENT_TIMESTAMP - INTERVAL '15 days'),
    (19, 4, 'lead', CURRENT_TIMESTAMP - INTERVAL '13 days'),
    (20, 1, 'lead', CURRENT_TIMESTAMP - INTERVAL '5 days'),
    (15, 4, 'support', CURRENT_TIMESTAMP - INTERVAL '22 days'),
    (17, 4, 'support', CURRENT_TIMESTAMP - INTERVAL '14 days');

-- 26 ticket-part rows. PostgreSQL derives each fulfillment label from the two quantities.
INSERT INTO ticket_part (ticket_id, part_id, quantity_required, quantity_fulfilled)
VALUES
    (1, 1, 1, 0),
    (1, 7, 2, 1),
    (2, 3, 1, 1),
    (2, 4, 1, 1),
    (3, 5, 1, 0),
    (4, 6, 2, 2),
    (5, 2, 1, 0),
    (6, 4, 2, 1),
    (7, 7, 1, 1),
    (9, 2, 1, 0),
    (10, 1, 1, 0),
    (11, 3, 1, 0),
    (11, 4, 2, 1),
    (12, 5, 1, 1),
    (12, 7, 1, 1),
    (13, 2, 1, 1),
    (13, 7, 1, 1),
    (14, 1, 1, 1),
    (14, 2, 1, 1),
    (15, 3, 1, 1),
    (15, 4, 1, 1),
    (16, 4, 1, 1),
    (17, 5, 1, 1),
    (17, 7, 1, 1),
    (18, 6, 2, 2),
    (20, 1, 1, 1);

-- Every ticket starts with NULL -> received; later rows form a continuous history.
INSERT INTO status_history (ticket_id, old_status, new_status, changed_at, changed_by_technician_id, note)
VALUES
    (1, NULL, 'received', CURRENT_TIMESTAMP - INTERVAL '12 days', NULL, 'Ticket opened at front desk'),
    (1, 'received', 'diagnosing', CURRENT_TIMESTAMP - INTERVAL '12 days' + INTERVAL '4 hours', 1, 'Repair status updated'),
    (1, 'diagnosing', 'waiting_for_parts', CURRENT_TIMESTAMP - INTERVAL '12 days' + INTERVAL '8 hours', 1, 'Repair status updated'),
    (2, NULL, 'received', CURRENT_TIMESTAMP - INTERVAL '9 days', NULL, 'Ticket opened at front desk'),
    (2, 'received', 'diagnosing', CURRENT_TIMESTAMP - INTERVAL '9 days' + INTERVAL '4 hours', 1, 'Repair status updated'),
    (2, 'diagnosing', 'in_repair', CURRENT_TIMESTAMP - INTERVAL '9 days' + INTERVAL '8 hours', 1, 'Repair status updated'),
    (3, NULL, 'received', CURRENT_TIMESTAMP - INTERVAL '8 days', NULL, 'Ticket opened at front desk'),
    (3, 'received', 'diagnosing', CURRENT_TIMESTAMP - INTERVAL '8 days' + INTERVAL '4 hours', 1, 'Repair status updated'),
    (4, NULL, 'received', CURRENT_TIMESTAMP - INTERVAL '7 days', NULL, 'Ticket opened at front desk'),
    (4, 'received', 'diagnosing', CURRENT_TIMESTAMP - INTERVAL '7 days' + INTERVAL '4 hours', 1, 'Repair status updated'),
    (4, 'diagnosing', 'in_repair', CURRENT_TIMESTAMP - INTERVAL '7 days' + INTERVAL '8 hours', 1, 'Repair status updated'),
    (5, NULL, 'received', CURRENT_TIMESTAMP - INTERVAL '2 days', NULL, 'Ticket opened at front desk'),
    (6, NULL, 'received', CURRENT_TIMESTAMP - INTERVAL '6 days', NULL, 'Ticket opened at front desk'),
    (6, 'received', 'diagnosing', CURRENT_TIMESTAMP - INTERVAL '6 days' + INTERVAL '4 hours', 2, 'Repair status updated'),
    (6, 'diagnosing', 'waiting_for_parts', CURRENT_TIMESTAMP - INTERVAL '6 days' + INTERVAL '8 hours', 2, 'Repair status updated'),
    (7, NULL, 'received', CURRENT_TIMESTAMP - INTERVAL '4 days', NULL, 'Ticket opened at front desk'),
    (7, 'received', 'diagnosing', CURRENT_TIMESTAMP - INTERVAL '4 days' + INTERVAL '4 hours', 3, 'Repair status updated'),
    (7, 'diagnosing', 'in_repair', CURRENT_TIMESTAMP - INTERVAL '4 days' + INTERVAL '8 hours', 3, 'Repair status updated'),
    (7, 'in_repair', 'ready_for_pickup', CURRENT_TIMESTAMP - INTERVAL '4 days' + INTERVAL '12 hours', 3, 'Repair status updated'),
    (8, NULL, 'received', CURRENT_TIMESTAMP - INTERVAL '3 days', NULL, 'Ticket opened at front desk'),
    (9, NULL, 'received', CURRENT_TIMESTAMP - INTERVAL '10 days', NULL, 'Ticket opened at front desk'),
    (10, NULL, 'received', CURRENT_TIMESTAMP - INTERVAL '1 days', NULL, 'Ticket opened at front desk'),
    (10, 'received', 'diagnosing', CURRENT_TIMESTAMP - INTERVAL '1 days' + INTERVAL '4 hours', 4, 'Repair status updated'),
    (11, NULL, 'received', CURRENT_TIMESTAMP - INTERVAL '11 days', NULL, 'Ticket opened at front desk'),
    (11, 'received', 'diagnosing', CURRENT_TIMESTAMP - INTERVAL '11 days' + INTERVAL '4 hours', 2, 'Repair status updated'),
    (11, 'diagnosing', 'waiting_for_parts', CURRENT_TIMESTAMP - INTERVAL '11 days' + INTERVAL '8 hours', 2, 'Repair status updated'),
    (12, NULL, 'received', CURRENT_TIMESTAMP - INTERVAL '6 days', NULL, 'Ticket opened at front desk'),
    (12, 'received', 'diagnosing', CURRENT_TIMESTAMP - INTERVAL '6 days' + INTERVAL '4 hours', 3, 'Repair status updated'),
    (12, 'diagnosing', 'in_repair', CURRENT_TIMESTAMP - INTERVAL '6 days' + INTERVAL '8 hours', 3, 'Repair status updated'),
    (13, NULL, 'received', CURRENT_TIMESTAMP - INTERVAL '20 days', NULL, 'Ticket opened at front desk'),
    (13, 'received', 'diagnosing', CURRENT_TIMESTAMP - INTERVAL '20 days' + INTERVAL '4 hours', 1, 'Repair status updated'),
    (13, 'diagnosing', 'in_repair', CURRENT_TIMESTAMP - INTERVAL '20 days' + INTERVAL '8 hours', 1, 'Repair status updated'),
    (13, 'in_repair', 'ready_for_pickup', CURRENT_TIMESTAMP - INTERVAL '20 days' + INTERVAL '12 hours', 1, 'Repair status updated'),
    (13, 'ready_for_pickup', 'completed', CURRENT_TIMESTAMP - INTERVAL '16 days', 1, 'Repair status updated'),
    (14, NULL, 'received', CURRENT_TIMESTAMP - INTERVAL '18 days', NULL, 'Ticket opened at front desk'),
    (14, 'received', 'diagnosing', CURRENT_TIMESTAMP - INTERVAL '18 days' + INTERVAL '4 hours', 1, 'Repair status updated'),
    (14, 'diagnosing', 'in_repair', CURRENT_TIMESTAMP - INTERVAL '18 days' + INTERVAL '8 hours', 1, 'Repair status updated'),
    (14, 'in_repair', 'ready_for_pickup', CURRENT_TIMESTAMP - INTERVAL '18 days' + INTERVAL '12 hours', 1, 'Repair status updated'),
    (14, 'ready_for_pickup', 'completed', CURRENT_TIMESTAMP - INTERVAL '12 days', 1, 'Repair status updated'),
    (15, NULL, 'received', CURRENT_TIMESTAMP - INTERVAL '22 days', NULL, 'Ticket opened at front desk'),
    (15, 'received', 'diagnosing', CURRENT_TIMESTAMP - INTERVAL '22 days' + INTERVAL '4 hours', 2, 'Repair status updated'),
    (15, 'diagnosing', 'in_repair', CURRENT_TIMESTAMP - INTERVAL '22 days' + INTERVAL '8 hours', 2, 'Repair status updated'),
    (15, 'in_repair', 'ready_for_pickup', CURRENT_TIMESTAMP - INTERVAL '22 days' + INTERVAL '12 hours', 2, 'Repair status updated'),
    (15, 'ready_for_pickup', 'completed', CURRENT_TIMESTAMP - INTERVAL '17 days', 2, 'Repair status updated'),
    (16, NULL, 'received', CURRENT_TIMESTAMP - INTERVAL '16 days', NULL, 'Ticket opened at front desk'),
    (16, 'received', 'diagnosing', CURRENT_TIMESTAMP - INTERVAL '16 days' + INTERVAL '4 hours', 2, 'Repair status updated'),
    (16, 'diagnosing', 'in_repair', CURRENT_TIMESTAMP - INTERVAL '16 days' + INTERVAL '8 hours', 2, 'Repair status updated'),
    (16, 'in_repair', 'ready_for_pickup', CURRENT_TIMESTAMP - INTERVAL '16 days' + INTERVAL '12 hours', 2, 'Repair status updated'),
    (16, 'ready_for_pickup', 'completed', CURRENT_TIMESTAMP - INTERVAL '9 days', 2, 'Repair status updated'),
    (17, NULL, 'received', CURRENT_TIMESTAMP - INTERVAL '14 days', NULL, 'Ticket opened at front desk'),
    (17, 'received', 'diagnosing', CURRENT_TIMESTAMP - INTERVAL '14 days' + INTERVAL '4 hours', 3, 'Repair status updated'),
    (17, 'diagnosing', 'in_repair', CURRENT_TIMESTAMP - INTERVAL '14 days' + INTERVAL '8 hours', 3, 'Repair status updated'),
    (17, 'in_repair', 'ready_for_pickup', CURRENT_TIMESTAMP - INTERVAL '14 days' + INTERVAL '12 hours', 3, 'Repair status updated'),
    (17, 'ready_for_pickup', 'completed', CURRENT_TIMESTAMP - INTERVAL '11 days', 3, 'Repair status updated'),
    (18, NULL, 'received', CURRENT_TIMESTAMP - INTERVAL '15 days', NULL, 'Ticket opened at front desk'),
    (18, 'received', 'diagnosing', CURRENT_TIMESTAMP - INTERVAL '15 days' + INTERVAL '4 hours', 4, 'Repair status updated'),
    (18, 'diagnosing', 'in_repair', CURRENT_TIMESTAMP - INTERVAL '15 days' + INTERVAL '8 hours', 4, 'Repair status updated'),
    (18, 'in_repair', 'ready_for_pickup', CURRENT_TIMESTAMP - INTERVAL '15 days' + INTERVAL '12 hours', 4, 'Repair status updated'),
    (18, 'ready_for_pickup', 'completed', CURRENT_TIMESTAMP - INTERVAL '7 days', 4, 'Repair status updated'),
    (19, NULL, 'received', CURRENT_TIMESTAMP - INTERVAL '13 days', NULL, 'Ticket opened at front desk'),
    (19, 'received', 'cancelled', CURRENT_TIMESTAMP - INTERVAL '12 days', NULL, 'Customer cancelled the request'),
    (20, NULL, 'received', CURRENT_TIMESTAMP - INTERVAL '5 days', NULL, 'Ticket opened at front desk'),
    (20, 'received', 'cancelled', CURRENT_TIMESTAMP - INTERVAL '4 days', NULL, 'Customer cancelled the request');

COMMIT;
