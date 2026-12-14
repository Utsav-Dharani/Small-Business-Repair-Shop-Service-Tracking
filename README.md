# Small Business Repair Shop Service Tracking

**CSE 5720 Database Systems — Project 2 | Group 10**

A database-backed web application for an electronics repair shop. Staff can search repair tickets, filter them by status, and create a ticket for an existing device. Project 2 extends the team's Project 1 PostgreSQL database.

## Team roles

| Member | Responsibility |
| --- | --- |
| Omar Hernandez | Documentation and final report |
| Utsav Dharani | Backend (FastAPI) and connections between the frontend, API, and database |
| David | Frontend UI |
| Kishan | Database, SQL scripts, indexes, and database tests |

## Project structure

```text
Small-Business-Repair-Shop-Service-Tracking/
├── database/
│   ├── 01_schema.sql            # Tables, constraints, generated column, view
│   ├── 02_seed.sql              # Synthetic sample data
│   ├── 03_indexes.sql           # Two B-tree indexes, index list, EXPLAIN ANALYZE
│   ├── 04_queries.sql           # SQL query portfolio (Q1–Q5)
│   ├── 05_tests.sql             # Integrity tests (9 tests, changes rolled back)
│   ├── verify_erd.sql           # Checks the ERD against the live schema
│   └── verify_seed_counts.sql   # Checks row counts after seeding
├── backend/
│   ├── main.py                  # FastAPI application
│   ├── requirements.txt
│   ├── test_api.py              # API tests (standard library only)
│   ├── .env.example             # Copy to .env; never commit .env
│   └── README.md
├── Frontend/
│   ├── index.html, styles.css, app.js, config.js
│   └── README.md
├── docs/
│   ├── erd.png, erd.svg         # Entity-relationship diagram
│   └── normalization.md         # FDs, keys, closure, 1NF–BCNF, decomposition
├── evidence/                    # Saved test output and screenshots (see below)
└── README.md
```

## Requirements

- PostgreSQL server (we used PostgreSQL through Postgres.app on port 5433; port 5432 is the common default).
- pgAdmin, or the `psql` and `createdb` command-line tools.
- Python 3.9 or later.
- Chrome or another modern browser, and Git.

The frontend is plain HTML, CSS, and JavaScript. It does not need npm or React.

## 1. Get the project

```bash
git clone https://github.com/Utsav-Dharani/Small-Business-Repair-Shop-Service-Tracking.git
cd Small-Business-Repair-Shop-Service-Tracking
```

## 2. Create and load the database

Use a **new, empty database**. Run the scripts in this order: `01_schema.sql` → `02_seed.sql` → `03_indexes.sql`. The verification and test scripts can run afterward.

### Option A: Terminal

Replace `YOUR_DB_USER` and `5432` with your own PostgreSQL username and port. If `psql` is not in your PATH, set `PG` to the folder that contains it (for example `/Library/PostgreSQL/19/bin`) and write `$PG/psql` and `$PG/createdb`.

```bash
createdb -h localhost -p 5432 -U YOUR_DB_USER repair_shop_project2

for f in 01_schema 02_seed 03_indexes verify_seed_counts 05_tests; do
  echo "===== database/$f.sql"
  psql -h localhost -p 5432 -U YOUR_DB_USER -d repair_shop_project2 \
       -v ON_ERROR_STOP=1 -P pager=off -f database/$f.sql
done
```

### Option B: pgAdmin

1. Right-click **Databases → Create → Database** and name it `repair_shop_project2`.
2. Right-click the new database → **Query Tool**.
3. Open and run each script with **F5**, in order: `01_schema.sql`, `02_seed.sql`, `03_indexes.sql`, then `verify_seed_counts.sql` and `05_tests.sql`.

### Expected results on a fresh database

| Script | Expected result |
| --- | --- |
| `verify_seed_counts.sql` | 8 rows, all `MATCH` (20 tickets, 63 status-history rows) |
| `03_indexes.sql` | 15 indexes: 8 primary key, 5 unique, 2 added B-tree indexes |
| `05_tests.sql` | 9 rows, all `PASS`; no data is changed |
| `verify_erd.sql` | 30 rows, all `MATCH` |

`05_tests.sql` attempts three invalid ticket inserts that PostgreSQL rejects. PostgreSQL still consumes those identity values, so the first ticket created through the app after the tests is **#24**, not #21. Gaps in IDs are normal.

## 3. Configure the backend

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate              # Windows: .\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
cp .env.example .env                   # then edit .env
```

Edit `backend/.env` with **your own** connection details:

```env
DATABASE_URL=postgresql://YOUR_DB_USER:YOUR_DB_PASSWORD@localhost:5432/repair_shop_project2
FRONTEND_ORIGINS=http://localhost:5173,http://127.0.0.1:5173
```

For Postgres.app without a password: `postgresql://YOUR_MAC_USERNAME@localhost:5433/repair_shop_project2`. Never commit `.env`; `.gitignore` already excludes it.

## 4. Start the backend

From `backend/`, with the virtual environment active:

```bash
python -m uvicorn main:app --reload
```

Wait for `Application startup complete.` The interactive API docs are at http://127.0.0.1:8000/docs. Restart the backend whenever you change `.env`.

## 5. Start the frontend

In a **second terminal**, from the project root:

```bash
python3 -m http.server 5173 --bind 127.0.0.1 --directory Frontend
```

Open **http://localhost:5173**. Open the page through this server, not by double-clicking `index.html`. The browser address must be listed in `FRONTEND_ORIGINS`; `localhost:5173` and `127.0.0.1:5173` count as different addresses.

## 6. Run the tests

| Layer | How to run | Saved evidence |
| --- | --- | --- |
| Database | `05_tests.sql` (step 2) | `evidence/database_tests.csv` |
| Indexes | `03_indexes.sql` (step 2) | `evidence/index_list.csv`, `evidence/query_plan_normal.csv`, `evidence/query_plan_index.csv` |
| API | With the backend running: `python3 backend/test_api.py` | `evidence/api_tests/api_test_results.txt` (14 tests) |
| API, database down | Stop PostgreSQL, keep the backend running: `python3 backend/test_api.py db-down`, then restart PostgreSQL | `evidence/api_tests/api_test_db_down.txt` (2 tests) |
| Frontend | Manual: list, loading, search, empty, create, error | `evidence/frontend/01–06*.png` |
| End to end | Clean database → UI create → search → SQL check | `evidence/end_to_end/` |

`test_api.py` creates one real ticket each time it runs.

## API endpoints

| Method | Endpoint | Purpose |
| --- | --- | --- |
| GET | `/api/health` | Confirms the API process is running (does not check the database) |
| GET | `/api/devices` | Lists devices with their customer names |
| GET | `/api/tickets` | Lists tickets; optional `search` and `status` filters |
| POST | `/api/tickets` | Creates a ticket for an existing device |

Example POST body:

```json
{ "device_id": 1, "problem_description": "Screen is cracked", "priority": "high" }
```

Valid priorities: `low`, `normal`, `high`, `urgent`. A new ticket starts as `received`, and the backend saves the ticket and its first `status_history` row in one transaction.

## Evidence index

| Requirement | Location |
| --- | --- |
| ERD and its verification | `docs/erd.png`, `evidence/erd_verification.csv` |
| FDs, keys, closure, normalization, decomposition | `docs/normalization.md` |
| Seed row counts | `evidence/seed_counts.csv`, `evidence/end_to_end/01_clean_setup.txt` |
| SQL query results (Q1–Q5) | `evidence/q1_*.csv` … `evidence/q5_*.csv` |
| Indexes and EXPLAIN ANALYZE | `evidence/index_list.csv`, `evidence/query_plan_*.csv` |
| Database integrity tests | `evidence/database_tests.csv` |
| API tests | `evidence/api_tests/` |
| Frontend states | `evidence/frontend/` |
| Clean end-to-end run (ticket #24) | `evidence/end_to_end/` |

## Common issues

- **API returns 500 for every database request:** check the backend terminal for the `psycopg.OperationalError` line. It names the cause, such as a stopped server, wrong port, wrong user, or wrong database name.
- **Postgres.app rejected "trust" authentication:** open Postgres.app → **Settings → App Permissions** and allow the app that runs the backend (Terminal or Visual Studio Code).
- **"Could not load data" in the browser while the backend is running:** the page address is not in `FRONTEND_ORIGINS`. Open `http://localhost:5173`, or add the exact address to `.env` and restart the backend.
- **`createdb` or `psql` not found:** use the full path to your PostgreSQL `bin` folder (see step 2).
- **SQL script fails:** make sure you are connected to the correct, empty database and that the scripts run in order.
