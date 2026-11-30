"""Repair shop API. Based on Group 10's Project 1 PostgreSQL schema."""
import logging
import os
from contextlib import asynccontextmanager
from typing import Literal

import psycopg
from psycopg import errors
from psycopg.rows import dict_row
from fastapi import FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field, field_validator
from dotenv import load_dotenv

load_dotenv()
logging.basicConfig(level=logging.INFO)
log = logging.getLogger("repair_shop")

Priority = Literal["low", "normal", "high", "urgent"]
Status = Literal["received", "diagnosing", "waiting_for_parts", "in_repair", "ready_for_pickup", "completed", "cancelled"]

class TicketCreate(BaseModel):
    device_id: int = Field(gt=0)
    problem_description: str = Field(min_length=1)
    priority: Priority = "normal"

    @field_validator("problem_description")
    @classmethod
    def description_not_blank(cls, value: str) -> str:
        value = value.strip()
        if not value:
            raise ValueError("Problem description cannot be blank")
        return value


def connect():
    database_url = os.getenv("DATABASE_URL")
    if not database_url:
        raise RuntimeError("DATABASE_URL is not configured")
    return psycopg.connect(database_url, row_factory=dict_row, connect_timeout=5)

@asynccontextmanager
async def lifespan(app: FastAPI):
    if not os.getenv("DATABASE_URL"):
        raise RuntimeError("Set DATABASE_URL in the environment or .env file")
    yield

app = FastAPI(title="Repair Shop API", version="1.0", lifespan=lifespan)
origins = [item.strip() for item in os.getenv("FRONTEND_ORIGINS", "http://localhost:3000,http://localhost:5173").split(",") if item.strip()]
app.add_middleware(CORSMiddleware, allow_origins=origins, allow_methods=["GET", "POST"], allow_headers=["Content-Type"])

@app.get("/api/health")
def health():
    return {"status": "ok", "note": "API is running; this endpoint does not check the database"}

@app.get("/api/devices")
def list_devices():
    """List existing devices for the ticket form."""
    try:
        with connect() as conn:
            return conn.execute("""
                SELECT d.device_id, d.device_type, d.brand, d.model, c.customer_name
                FROM device d JOIN customer c ON c.customer_id = d.customer_id
                ORDER BY d.device_id
            """).fetchall()
    except (psycopg.Error, RuntimeError):
        log.exception("Failed to retrieve devices")
        raise HTTPException(status_code=500, detail="Unable to retrieve devices. Please try again later.")

@app.get("/api/tickets")
def list_tickets(status: Status | None = None, search: str | None = Query(default=None, max_length=100)):
    """Search by customer, device, or problem description; optionally filter status."""
    sql = """
        SELECT t.ticket_id, t.device_id, c.customer_name, d.device_type,
               d.brand, d.model, t.problem_description, t.priority,
               t.current_status, t.opened_at, t.closed_at
        FROM service_ticket t
        JOIN device d ON d.device_id = t.device_id
        JOIN customer c ON c.customer_id = d.customer_id
        WHERE (%s::text IS NULL OR t.current_status::text = %s)
          AND (%s::text IS NULL OR c.customer_name ILIKE %s
               OR d.brand ILIKE %s OR COALESCE(d.model, '') ILIKE %s
               OR t.problem_description ILIKE %s)
        ORDER BY t.opened_at DESC, t.ticket_id DESC
    """
    cleaned = search.strip() if search else None
    cleaned = cleaned or None
    # Treat %, _ and backslash as literal characters in user searches.
    escaped = cleaned.replace('\\', '\\\\').replace('%', '\\%').replace('_', '\\_') if cleaned else None
    pattern = f"%{escaped}%" if escaped else None
    try:
        with connect() as conn:
            return conn.execute(sql, (status, status, cleaned, pattern, pattern, pattern, pattern)).fetchall()
    except (psycopg.Error, RuntimeError):
        log.exception("Failed to retrieve tickets")
        raise HTTPException(status_code=500, detail="Unable to retrieve tickets. Please try again later.")

@app.post("/api/tickets", status_code=201)
def create_ticket(ticket: TicketCreate):
    """Insert a ticket and its initial history entry in one transaction."""
    try:
        with connect() as conn:
            row = conn.execute("""
                INSERT INTO service_ticket (device_id, problem_description, priority)
                VALUES (%s, %s, %s)
                RETURNING ticket_id, device_id, problem_description, priority, current_status, opened_at
            """, (ticket.device_id, ticket.problem_description, ticket.priority)).fetchone()
            conn.execute("""
                INSERT INTO status_history (ticket_id, old_status, new_status, note)
                VALUES (%s, NULL, %s, %s)
            """, (row["ticket_id"], row["current_status"], "Ticket created"))
        return {"message": "Ticket created successfully", "ticket": row}
    except errors.ForeignKeyViolation:
        raise HTTPException(status_code=404, detail="Device not found. Select an existing device.")
    except (errors.CheckViolation, errors.NotNullViolation, errors.InvalidTextRepresentation):
        raise HTTPException(status_code=400, detail="The submitted ticket data does not meet database rules.")
    except (psycopg.Error, RuntimeError):
        log.exception("Failed to create ticket")
        raise HTTPException(status_code=500, detail="Unable to create ticket. Please try again later.")
