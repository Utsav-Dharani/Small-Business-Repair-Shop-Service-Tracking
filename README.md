# Small Business Repair Shop Service Tracking

**CSE 5720 Database Systems — Project 2 | Group 10**

A database-backed web application for an electronics repair shop. Staff can view and search repair tickets, filter by status, and create a ticket for an existing device. The project extends the team's Project 1 PostgreSQL database.

## Project structure

```text
Small-Business-Repair-Shop-Service-Tracking/
├── database/
│   ├── 01_schema.sql        # Tables, constraints, and view
│   └── 02_seed.sql          # Synthetic sample data
├── backend/
│   ├── main.py              # FastAPI application
│   ├── requirements.txt     # Python dependencies
│   └── .env                 # Each teammate creates this locally; do not commit
├── frontend/                # Use the folder name in your checkout
│   ├── index.html
│   ├── styles.css
│   ├── config.js
│   └── app.js
├── .gitignore
└── README.md                # All project setup instructions
```

The folder might be named `Frontend` with a capital F in your checkout. Use the exact name on your computer. Additional database scripts for indexes, queries, and tests should be added when the database team supplies them.

## Team roles

- **Omar:** requirements and report.
- **Utsav:** backend, database connection, and integration.
- **David:** frontend.
- **Kishan:** database design and SQL.

## Technologies

- PostgreSQL for the database.
- Python and FastAPI for the backend.
- HTML, CSS, and JavaScript for the frontend.

The frontend communicates with the backend API; the backend connects to PostgreSQL. Each teammate can run a separate local database using the same schema and sample data.

## Requirements

- PostgreSQL server, running locally or otherwise accessible to you.
- pgAdmin or the `psql` command-line client.
- Python 3.9 or later and pip.
- A web browser and Git.

pgAdmin is a database management tool; it must connect to a running PostgreSQL server. The frontend is plain HTML/CSS/JavaScript, so React and npm are not needed to run it.

## 1. Get the project

If you have not already cloned the repository:

```bash
git clone https://github.com/Utsav-Dharani/Small-Business-Repair-Shop-Service-Tracking.git
cd Small-Business-Repair-Shop-Service-Tracking
```

For an existing checkout, update your project from the appropriate team branch after checking for local changes:

```bash
git status
```

## 2. Set up your own PostgreSQL database

Each person must use **their own database connection details**. Your host, port, PostgreSQL username, and password depend on your installation. A local PostgreSQL server commonly uses port `5432`; use the actual port configured on your system. Utsav's separate Postgres.app server uses `5433`.

### Option A: pgAdmin

1. Start your PostgreSQL server.
2. Open pgAdmin and connect to your server using your PostgreSQL host, port, username, and password if required.
3. Right-click **Databases → Create → Database**. Name the new database:

   ```text
   repair_shop_project2
   ```

4. If creation fails due to an ICU/libc locale-provider mismatch, select `template0` in the database creation settings and retry with your intended locale provider.
5. Right-click `repair_shop_project2` and open **Query Tool**.
6. Open and execute `database/01_schema.sql`. Check the Messages tab for success.
7. Open and execute `database/02_seed.sql` in the same database. Check for success.

**Use a new, empty database.** The scripts are intended to run once; the seed relies on IDs assigned in insert order. If a script fails, stop and inspect the error and transaction state before retrying. Do not delete an existing database or rerun the seed without checking first.

### Option B: Terminal

From the project root, replace `YOUR_DB_USER` and `5432` with your PostgreSQL username and port:

```bash
createdb -h localhost -p 5432 -U YOUR_DB_USER repair_shop_project2
psql -h localhost -p 5432 -U YOUR_DB_USER -d repair_shop_project2 -v ON_ERROR_STOP=1 -f database/01_schema.sql
psql -h localhost -p 5432 -U YOUR_DB_USER -d repair_shop_project2 -v ON_ERROR_STOP=1 -f database/02_seed.sql
```

The PostgreSQL tools must be available in your PATH. Your installation may ask for a password. Use port `5433` in all three commands if that is your server's actual port.

### Verify the database

In pgAdmin's Query Tool for `repair_shop_project2`, run:

```sql
SELECT COUNT(*) AS device_count FROM device;
SELECT COUNT(*) AS ticket_count FROM service_ticket;
```

Immediately after loading the supplied seed into an empty database, expect **10 devices** and **20 tickets**. The ticket count increases when you create test tickets.

## 3. Configure the backend connection

From the project root, create and activate a virtual environment.

**macOS / Linux:**

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
```

**Windows PowerShell:**

```powershell
cd backend
py -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
```

Create a file named `.env` inside `backend/` if it does not exist. If an `.env.example` file is provided, you may copy it as a starting point. **Do not overwrite an existing `.env`** without checking its contents.

Set the connection to **your own** PostgreSQL server:

```env
DATABASE_URL=postgresql://YOUR_DB_USER:YOUR_DB_PASSWORD@localhost:5432/repair_shop_project2
FRONTEND_ORIGINS=http://localhost:3000,http://localhost:5173
```

Replace the username, password, host, and port to match your database. If your local server allows passwordless authentication, omit the colon and password. For example, a local Postgres.app user on port 5433 can use:

```env
DATABASE_URL=postgresql://YOUR_MAC_USERNAME@localhost:5433/repair_shop_project2
FRONTEND_ORIGINS=http://localhost:3000,http://localhost:5173
```

These are examples; do not copy another person's username or password. URL-encode reserved characters in URL usernames and passwords. Never commit or share a real `.env`; ensure `.gitignore` excludes it.

## 4. Start the backend

With the virtual environment active, from the `backend` folder run:

```bash
python -m uvicorn main:app --reload
```

Keep this terminal open. Visit http://127.0.0.1:8000/docs and test:

1. `GET /api/health` — confirms the API process is running, but does not check the database.
2. `GET /api/devices` — should return the devices from your database with status 200.
3. `GET /api/tickets` — should return the ticket list.

If you change `.env`, stop and restart the backend. If an old `DATABASE_URL` is set in your shell, it can take precedence over `.env`; remove the old environment variable in that shell before restarting.

## 5. Start the frontend

Keep the backend running. Open a **second terminal** and go to the frontend folder using its actual capitalization:

```bash
cd frontend
python3 -m http.server 5173 --bind 127.0.0.1
```

On Windows, use `python -m http.server 5173 --bind 127.0.0.1`. Open **http://localhost:5173**. The command above assumes you started from the project root; use `cd Frontend` if that is the actual folder name.

`config.js` points to the backend at `http://127.0.0.1:8000`. If the frontend URL changes, add the exact browser origin to `FRONTEND_ORIGINS` in `backend/.env`, then restart the backend. `http://localhost:5173` and `http://127.0.0.1:5173` are different origins. Open the frontend through the local server rather than directly opening `index.html`.

## 6. Test the complete application

1. On **Tickets**, confirm records load; search by customer or device and filter by status.
2. Search for a value that doesn't exist and confirm the empty-results message.
3. On **New ticket**, select an existing device, enter a description and priority, then submit.
4. Confirm the success message shows a ticket ID and the ticket appears in the list.
5. In PostgreSQL, check the new ticket and its initial `status_history` entry.
6. Test missing/invalid input, a nonexistent device, and an isolated handled database error. Verify frontend loading, empty, success, and error states.

Creating a ticket writes to your local database. Save actual screenshots or results for the report; do not label unperformed tests as passed.

## API endpoints

| Method | Endpoint | Purpose |
| --- | --- | --- |
| GET | `/api/health` | Check that the API process is running. |
| GET | `/api/devices` | List devices and their customers. |
| GET | `/api/tickets` | List tickets; supports `search` and `status` filters. |
| POST | `/api/tickets` | Create a ticket for an existing device. |

Example POST body:

```json
{
  "device_id": 1,
  "problem_description": "Screen is cracked",
  "priority": "high"
}
```

Valid priorities: `low`, `normal`, `high`, `urgent`. The new ticket uses the database's default status, and the backend creates its initial status-history record in the same transaction.

## Common issues

- **PostgreSQL port is in use:** Use your existing server if authorized, or configure a separate server on a free port. Update your `.env` accordingly.
- **Password authentication failed:** Check the PostgreSQL username, password, host, and port. Your pgAdmin account is not necessarily your database user.
- **API returns 500:** Check the running server, database name, tables, seed data, and backend logs. Do not share credentials.
- **Frontend cannot load tickets:** Confirm both servers are running, the backend URL in `config.js`, and the exact allowed frontend origin.
- **SQL fails:** Ensure you're connected to the correct new, empty database and run schema before seed. Review errors before retrying.

## Project deliverables

The complete submission includes the report, schema and synthetic data, indexes, SQL query and integrity-test scripts, backend, frontend, recorded demonstration, and class presentation. The report should explain functional dependencies, normalization, indexing and observed EXPLAIN output, tests, limitations, and AI provenance. Add the final database scripts when available.
