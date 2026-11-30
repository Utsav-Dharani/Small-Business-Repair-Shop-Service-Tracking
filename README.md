# Small Business Repair Shop Service Tracking

**CSE 5720 — Project 2 | Group 10**

A database-backed web application for an electronics repair shop. The application builds on the Group 10 Project 1 PostgreSQL database to help staff find repair tickets and create a service ticket for an existing device.

## Project structure

```text
Small-Business-Repair-Shop-Service-Tracking/
├── README.md                 # Common project overview and setup
├── backend/
│   ├── main.py               # FastAPI application and API endpoints
│   ├── requirements.txt      # Python dependencies
│   ├── .env.example          # Database connection template
│   ├── .gitignore            # Excludes local credentials and temporary files
│   └── README.md             # Detailed backend setup and testing
└── Frontend/
    └── README.md             # Placeholder for frontend work
```

The final database scripts and frontend implementation are not yet included in this folder. Add the team's approved files and update this README when they become available.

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
- **Frontend:** To be supplied by David; technology and startup instructions are to be confirmed.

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
cp .env.example .env
```

Edit `backend/.env` with the PostgreSQL connection details and any frontend origin you need. Keep the real `.env` private. See [backend/README.md](backend/README.md) for Windows commands and full instructions.

Start the API:

```bash
uvicorn main:app --reload
```

Open the API documentation at `http://127.0.0.1:8000/docs`. The health endpoint confirms that the API process is running; use a database-backed endpoint to check the database connection.

### 3. Set up the frontend

David's frontend files and startup instructions have not yet been provided. After they are added to `Frontend/`, follow their instructions and confirm the configured backend URL and allowed frontend origin with Utsav.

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

The `device_id` must exist in the database. A successful creation returns a ticket ID and status. See the backend README for validation, responses, and examples.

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

The backend is based on the Project 1 submission. Its Python syntax was checked, but it has not been verified against the final Project 2 database or connected to the final frontend. The team must run and document the required end-to-end tests before submission.
