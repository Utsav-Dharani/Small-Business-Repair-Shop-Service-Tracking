# Backend

FastAPI application that connects the frontend to PostgreSQL. Built by Utsav Dharani.

- Validates every request with Pydantic before it reaches the database.
- Uses parameterized SQL only (Psycopg 3).
- Saves a new ticket and its first `status_history` row in one transaction.
- Returns plain error messages and logs details on the server, so connection details and stack traces never reach the browser.

## Setup

From this folder:

```bash
python3 -m venv .venv
source .venv/bin/activate              # Windows: .\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
cp .env.example .env
```

Edit `.env`:

```env
DATABASE_URL=postgresql://YOUR_DB_USER:YOUR_DB_PASSWORD@localhost:5432/repair_shop_project2
FRONTEND_ORIGINS=http://localhost:5173,http://127.0.0.1:5173
```

Never commit `.env`. The database must already be created and loaded (see the main README).

## Run

```bash
python -m uvicorn main:app --reload
```

API docs: http://127.0.0.1:8000/docs. Restart after changing `.env`.

## Endpoints

| Method | Endpoint | Success | Errors |
| --- | --- | --- | --- |
| GET | `/api/health` | 200 | – |
| GET | `/api/devices` | 200, list of devices with customer names | 500 if the database is unavailable |
| GET | `/api/tickets?search=&status=` | 200, list (empty list if nothing matches) | 422 invalid status; 500 if the database is unavailable |
| POST | `/api/tickets` | 201, new ticket with `ticket_id` and status `received` | 422 missing or invalid input; 404 device does not exist (foreign-key error); 400 other database rule; 500 database unavailable |

## Tests

With the backend running, from the project root:

```bash
python3 backend/test_api.py            # 14 tests; creates one ticket
python3 backend/test_api.py db-down    # stop PostgreSQL first; 2 tests
```

Results are saved to `evidence/api_tests/`.
