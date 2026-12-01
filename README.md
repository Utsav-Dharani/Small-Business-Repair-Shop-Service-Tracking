# Small Business Repair Shop Service Tracking

**CSE 5720 - Project 2 | Group 10**

A database-backed web application for an electronics repair shop. The application builds on the Group 10 Project 1 PostgreSQL database to help staff find repair tickets and create a service ticket for an existing device.

## Project structure

```text
Small-Business-Repair-Shop-Service-Tracking/
├── README.md
├── .gitignore
├── backend/
│   ├── main.py
│   └── requirements.txt
└── Frontend/
    ├── index.html
    ├── styles.css
    ├── app.js
    ├── config.js
    └── README.md
```

The final Project 2 database scripts are not yet included. Obtain the team's approved schema and seed scripts before setting up that database.

## Team roles

- **Omar:** Requirements, report, and submission coordination.
- **Utsav:** Backend API, database integration, backend testing, and setup documentation.
- **David:** Frontend screens and frontend integration.
- **Kishan:** Database design, PostgreSQL scripts, SQL queries, and indexing.

## How the application works

1. Staff use the frontend to search repair tickets or submit a ticket for an existing device.
2. The frontend sends the request to the backend API.
3. The backend validates the request and communicates with PostgreSQL using parameterized SQL.
4. The API returns ticket information, a new ticket ID, or an error for the frontend to display.

## Technologies

- **Database:** PostgreSQL.
- **Backend:** Python, FastAPI, and Psycopg.
- **Frontend:** HTML, CSS, and JavaScript.

## Setup

### 1. Set up the database

Install PostgreSQL and create a separate project database. Obtain Kishan's final Project 2 schema and seed scripts and run them in the order he provides. The current backend was built against the Project 1 schema and must be checked against the final Project 2 database before use.

The Project 1 schema script drops and recreates project tables. Run it only in a separate test database if your team chooses to use it as a starting point.

### 2. Set up and start the backend

From the project root on macOS or Linux:

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
export DATABASE_URL='postgresql://USER:PASSWORD@localhost:5432/DATABASE'
```

Replace the connection placeholders with your local database details. On Windows PowerShell, from the project root:

```powershell
cd backend
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
$env:DATABASE_URL = 'postgresql://USER:PASSWORD@localhost:5432/DATABASE'
.\.venv\Scripts\python.exe -m uvicorn main:app --reload
```

The backend also reads a local `.env` file. Keep passwords and local connection files out of Git.

On macOS or Linux, start the API after activating the environment:

```bash
uvicorn main:app --reload
```

Open the API documentation at `http://127.0.0.1:8000/docs`. The health endpoint confirms that the API process is running; use a database-backed endpoint to check the database connection.

### 3. Set up the frontend

In another terminal, from the project root:

```bash
python -m http.server 5173 --bind 127.0.0.1 --directory Frontend
```

Use `python3` if needed on macOS or Linux. Open [http://localhost:5173](http://localhost:5173). The interface connects to `http://127.0.0.1:8000`, configured in `Frontend/config.js`. The backend's default allowed origins include `http://localhost:5173`. See [Frontend/README.md](Frontend/README.md) for page controls and connection settings.

## Backend API

| Method | Endpoint | Purpose |
| --- | --- | --- |
| GET | `/api/health` | Check that the API process is running. |
| GET | `/api/devices` | List existing devices for ticket creation. |
| GET | `/api/tickets` | Retrieve tickets; optionally filter by `status` or search with `search`. |
| POST | `/api/tickets` | Create a service ticket for an existing device. |

Example request body:

```json
{
  "device_id": 1,
  "problem_description": "The screen is cracked",
  "priority": "high"
}
```

The `device_id` must exist in the database. A successful creation returns a ticket ID and status. The API documentation at `/docs` lists request fields and responses.

## Testing and evidence

Use synthetic data and record actual results. At minimum:

- Verify a successful ticket read, filtering/search, and a no-match result.
- Create a ticket and verify its ID and database record.
- Check missing and invalid input, a nonexistent device, and a handled database error.
- Verify frontend loading, empty, success, and error states once the frontend is available.
- Run Kishan's database integrity and index tests and capture the observed query plan.
- Test the complete setup from these instructions on a clean test database.

## Project 2 deliverables

The complete team submission requires the final report, database package, backend, frontend, recorded demo, and class presentation. The report should cover the revised database design, functional dependencies and normalization, indexes, query explanations, testing, limitations, and AI provenance. The final submission should document AI use and the team's review and verification.

## Current status and limitations

The backend uses the Project 1 schema. The frontend supports ticket search, status filtering, and ticket creation through the existing endpoints. It does not add customers or devices, assign technicians, or change ticket status. The team still needs to verify the application against the final Project 2 database before submission.
