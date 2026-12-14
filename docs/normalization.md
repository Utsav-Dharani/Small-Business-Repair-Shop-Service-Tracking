# Repair Shop Database Normalization

CSE 5720 · Group 10 · Project 2

## Functional dependencies

A functional dependency `X → Y` means that two rows agreeing on X must agree on Y in every valid state of the relation. The inventory below links the shop’s business rules to `database/01_schema.sql`.

| Rule | Relation | Dependency | Business rule and design reason |
|---|---|---|---|
| 1 | `customer` | `customer_id → customer_name, email, phone` | One customer record holds the current contact details for that ID. A contact change can be made in one place. |
| 2 | `device` | `device_id → customer_id, device_type, brand, model, serial_number` | A registered device has one current owner and one device record. Multiple tickets can refer to that record. |
| 3 | `service_ticket` | `ticket_id → device_id, problem_description, priority, current_status, opened_at, closed_at` | Each ticket covers one device and one repair request. The device can return for another repair under a new ticket ID. |
| 4 | `technician` | `technician_id → technician_name, email, specialty, is_active` | The shop maintains one staff profile per technician. Assignments refer to the profile by ID. |
| 5 | `part` | `part_id → part_name, part_category` | Each inventory item has one catalog record. Tickets can reuse the same item. |
| 6 | `part` | `part_name → part_id` | The shop requires a unique, non-null catalog name for each part. A lookup by that name identifies exactly one part if it exists. |
| 7 | `ticket_assignment` | `(ticket_id, technician_id) → assignment_role, assigned_at` | The shop records one assignment per technician on a given ticket. A technician may have a different role on another ticket. |
| 8 | `ticket_part` | `(ticket_id, part_id) → quantity_required, quantity_fulfilled` | The shop keeps one line for each part on a ticket. The quantities belong to that specific repair and part. |
| 9 | `ticket_part` | `(quantity_required, quantity_fulfilled) → fulfillment_status` | PostgreSQL generates the label from the quantities. For valid quantities, zero fulfilled gives `not_fulfilled`, fully supplied gives `fulfilled`, and an intermediate amount gives `partial`. |
| 10 | `status_history` | `history_id → ticket_id, old_status, new_status, changed_at, changed_by_technician_id, note` | Each history ID identifies one recorded transition, including its ticket and time. |
| 11 | `status_history` | `(ticket_id, changed_at) → history_id` | A ticket can have at most one recorded transition at a given timestamp. Different tickets may record events at the same time. |

## Candidate keys

A candidate key is a set of attributes that uniquely identifies a row. Every proper subset loses that guarantee. Candidate keys of the same relation can have different sizes. Braces below enclose one candidate key.

| Relation | Candidate keys under the declared rules | Why each is minimal |
|---|---|---|
| `part` | `{part_id}` and `{part_name}` | The ID is the primary key. The name is both unique and required. Each identifies a catalog row using a single attribute. |
| `ticket_part` | `{ticket_id, part_id}` | The composite primary key allows a part to occur once per ticket. A ticket can use several parts, and the same part can appear on several tickets. Both IDs are needed. |
| `status_history` | `{history_id}` and `{ticket_id, changed_at}` | The history ID is a single-column primary key. The ticket/time pair is unique and both columns are required. A ticket can have several events, and different tickets may share a timestamp. |

A useful distinction in this schema is nullability. Customer email, technician email, and device serial number have unique constraints, but each can be NULL on multiple rows. They therefore cannot identify every row in their respective tables.

## Worked closure for a ticket-part line

Let X = `{ticket_id, part_id}` in `ticket_part`. Its closure X⁺ collects every attribute that the rules let us determine from these two IDs.

| Pass | Rule applied | Attributes now in the closure |
|---|---|---|
| 0 | Start with X. | `{ticket_id, part_id}` |
| 1 | Rule 8 adds the quantities for this ticket-part line. | `{ticket_id, part_id, quantity_required, quantity_fulfilled}` |
| 2 | Rule 9 uses the two quantities to determine the generated label. | `{ticket_id, part_id, quantity_required, quantity_fulfilled, fulfillment_status}` |

The closure now contains all five attributes of the relation. No further attribute can be added. Under these rules, starting from `{ticket_id}` alone yields only `{ticket_id}`. Starting from `{part_id}` alone yields only `{part_id}` within this relation. The pair therefore passes both the coverage and minimality tests for a candidate key.

## Project 1 update anomaly

Consider a ticket that requires two batteries. With one supplied, its fulfillment status is `partial`. When the second battery arrives, the status becomes `fulfilled`.

In Project 1, the application had to update both the fulfilled quantity and the status label. Changing only the quantity from 1 to 2 left the old label in the proposed row, so the database rejected the update under `ck_ticket_part_status_matches_quantity`. The constraint protected the data, but every writer still had to supply two coordinated changes for one delivery.

In Project 2, the writer updates only `quantity_fulfilled`. The database recalculates `fulfillment_status` using a stored generated column. Both schemas require a positive requested quantity and a fulfilled quantity between zero and the requested quantity.

## Normal forms

| Form | Finding under the listed dependencies |
|---|---|
| First normal form (1NF) | Each field holds one value. A ticket that needs three different parts has three rows in `ticket_part`. Separate `ticket_assignment` and `status_history` rows represent multiple technicians and events. |
| Second normal form (2NF) | No non-prime attribute depends on a proper subset of any candidate key under the listed rules. For example, repair quantities require both the ticket and the part. Catalog properties such as `part_name`, which depend on `part_id` alone, are stored in `part`. |
| Third normal form (3NF) | In the five-column `ticket_part` relation, the key determines the quantities, which in turn determine the generated label. The quantity pair is not a superkey, and the label belongs to no candidate key. This dependency violates 3NF when the generated column is included. |
| Boyce–Codd normal form (BCNF) | Every determinant of a nontrivial dependency must be a superkey. The seven other base tables satisfy this test for the listed dependencies. In `ticket_part`, unrelated repair lines can have identical quantity pairs. This prevents those quantities from being a superkey and leaves the five-column relation outside BCNF. |

If only the four independently entered fields of `ticket_part` are considered, the ticket/part pair determines both quantities and the relation satisfies BCNF under the listed dependencies. The implemented schema keeps the fifth field for direct reads and gives PostgreSQL sole responsibility for calculating it.

### BCNF decomposition of the fulfillment dependency

A formal BCNF decomposition of the five-column `ticket_part` relation yields these two relations:

| Theoretical relation | Attributes | Candidate key |
|---|---|---|
| Repair line | `ticket_id, part_id, quantity_required, quantity_fulfilled` | `(ticket_id, part_id)` |
| Fulfillment label | `quantity_required, quantity_fulfilled, fulfillment_status` | `(quantity_required, quantity_fulfilled)` |

The relations share the two quantities. Those quantities identify exactly one label, so joining the projections on both quantities reconstructs each original line with its correct status. The split is lossless and preserves both dependencies: the repair line determines its quantities in the first relation, and the quantities determine the status in the second. Both determinants are keys in their respective relations.

Maintaining a lookup row for each quantity pair would add work whenever a new combination occurred. Project 2 implements the same deterministic classification with a generated column. The decomposition above explains the design tradeoff; the deployed schema contains one `ticket_part` table.

## Lossless join and dependency preservation

Consider a repair-line report with these columns: `ticket_id`, `part_id`, `part_name`, `part_category`, `quantity_required`, `quantity_fulfilled`, and `fulfillment_status`. Storing this report as one table would repeat the catalog name and category every time a technician used the same part. Both project schemas already separate these facts into two relations.

| Relation | Attributes in the decomposition |
|---|---|
| `part` | `part_id`, `part_name`, `part_category` |
| `ticket_part` | `ticket_id`, `part_id`, `quantity_required`, `quantity_fulfilled`, `fulfillment_status` |

**Lossless join.** The shared attribute is `part_id`, the primary key of `part`. It determines every catalog attribute. Each repair line has a required foreign key to exactly one catalog row, so joining the tables on `part_id` recovers each original repair line once. A catalog part that has never been used remains available for future repairs.

**Dependency preservation.** The catalog dependencies `part_id → part_name, part_category` and `part_name → part_id` can be checked in `part`. The dependency from the ticket/part pair to its quantities and the dependency from those quantities to the label can be checked in `ticket_part`. All four dependency rules for the repair-line report therefore remain enforceable within individual tables.

## AI provenance

We built the repair-shop database and supplied our Project 1 and Project 2 schemas. During the project extension, we used ChatGPT for guidance on how to analyze the tables and to draft this document. Using our schemas, ChatGPT drafted the functional dependencies, checked the candidate keys and worked through the ticket-part closure. It also drafted the explanation of the normal forms and the BCNF decomposition. Our team ran a separate schema check in pgAdmin and observed all 30 items return `MATCH`. That check verified the database structure. The normalization conclusions are based on the dependencies and calculations shown above.
