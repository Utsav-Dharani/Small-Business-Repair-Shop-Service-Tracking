"""
Repair Shop Service Tracking API

Group 10 - CSE 5720 Project 2
Backend: Utsav Dharani

This API is based on the Project 1 PostgreSQL schema.
"""

import logging
import os
from contextlib import asynccontextmanager
from typing import Literal, Optional

import psycopg
from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from psycopg import errors
from psycopg.rows import dict_row
from pydantic import BaseModel, Field, field_validator


# Load environment variables from the .env file.
load_dotenv()

# Configure logging for server-side errors.
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger("repair_shop")


# Allowed values based on the Project 1 database schema.
Priority = Literal[
    "low",
    "normal",
    "high",
    "urgent",
]

Status = Literal[
    "received",
    "diagnosing",
    "waiting_for_parts",
    "in_repair",
    "ready_for_pickup",
    "completed",
    "cancelled",
]


class TicketCreate(BaseModel):
    """
    Request body for creating a new service ticket.
    """

    device_id: int = Field(gt=0)

    problem_description: str = Field(min_length=1)

    priority: Priority = "normal"

    @field_validator("problem_description")
    @classmethod
    def description_not_blank(cls, value: str) -> str:
        """
        Remove extra spaces and reject an empty description.
        """
        value = value.strip()

        if not value:
            raise ValueError("Problem description cannot be blank")

        return value


def connect():
    """
    Create a connection to the PostgreSQL database.
    """
    database_url = os.getenv("DATABASE_URL")

    if not database_url:
        raise RuntimeError(
            "DATABASE_URL is not configured in the environment or .env file."
        )

    return psycopg.connect(
        database_url,
        row_factory=dict_row,
        connect_timeout=5,
    )


@asynccontextmanager
async def lifespan(app: FastAPI):
    """
    Check that the database connection setting exists when the API starts.

    This checks the configuration only. It does not test the connection.
    """
    if not os.getenv("DATABASE_URL"):
        raise RuntimeError(
            "Set DATABASE_URL in the environment or .env file."
        )

    yield


app = FastAPI(
    title="Repair Shop Service Tracking API",
    description="Backend API for the Group 10 repair shop project.",
    version="1.0.0",
    lifespan=lifespan,
)


# Allow the frontend to communicate with the backend.
# Add David's actual frontend URL to FRONTEND_ORIGINS in .env if necessary.
frontend_origins = os.getenv(
    "FRONTEND_ORIGINS",
    "http://localhost:3000,http://localhost:5173",
)

origins = [
    origin.strip()
    for origin in frontend_origins.split(",")
    if origin.strip()
]

app.add_middleware(
    CORSMiddleware,
    allow_origins=origins,
    allow_methods=["GET", "POST"],
    allow_headers=["Content-Type"],
)


@app.get("/api/health")
def health():
    """
    Check whether the API is running.

    This endpoint does not check the database connection.
    """
    return {
        "status": "ok",
        "note": (
            "API is running; "
            "this endpoint does not check the database."
        ),
    }


@app.get("/api/devices")
def list_devices():
    """
    Retrieve existing devices and their customer names.

    The frontend can use this endpoint to select a device
    when creating a service ticket.
    """

    query = """
        SELECT
            d.device_id,
            d.device_type,
            d.brand,
            d.model,
            c.customer_name
        FROM device AS d
        JOIN customer AS c
            ON c.customer_id = d.customer_id
        ORDER BY d.device_id;
    """

    try:
        with connect() as connection:
            devices = connection.execute(query).fetchall()

        return devices

    except (psycopg.Error, RuntimeError):
        logger.exception("Failed to retrieve devices")

        raise HTTPException(
            status_code=500,
            detail="Unable to retrieve devices. Please try again later.",
        )


@app.get("/api/tickets")
def list_tickets(
    status: Optional[Status] = None,
    search: Optional[str] = Query(default=None, max_length=100),
):
    """
    Retrieve repair tickets.

    Optional filters:
    - status: Filter by the current ticket status.
    - search: Search customer name, brand, model, or problem description.
    """

    query = """
        SELECT
            t.ticket_id,
            t.device_id,
            c.customer_name,
            d.device_type,
            d.brand,
            d.model,
            t.problem_description,
            t.priority,
            t.current_status,
            t.opened_at,
            t.closed_at
        FROM service_ticket AS t
        JOIN device AS d
            ON d.device_id = t.device_id
        JOIN customer AS c
            ON c.customer_id = d.customer_id
        WHERE
            (
                %s::text IS NULL
                OR t.current_status::text = %s
            )
            AND
            (
                %s::text IS NULL
                OR c.customer_name ILIKE %s
                OR d.brand ILIKE %s
                OR COALESCE(d.model, '') ILIKE %s
                OR t.problem_description ILIKE %s
            )
        ORDER BY
            t.opened_at DESC,
            t.ticket_id DESC;
    """

    # Treat an empty search as no search filter.
    cleaned_search = search.strip() if search else None
    cleaned_search = cleaned_search or None

    # Treat %, _, and backslash as literal search characters.
    if cleaned_search:
        escaped_search = (
            cleaned_search
            .replace("\\", "\\\\")
            .replace("%", "\\%")
            .replace("_", "\\_")
        )

        search_pattern = f"%{escaped_search}%"

    else:
        search_pattern = None

    parameters = (
        status,
        status,
        cleaned_search,
        search_pattern,
        search_pattern,
        search_pattern,
        search_pattern,
    )

    try:
        with connect() as connection:
            tickets = connection.execute(
                query,
                parameters,
            ).fetchall()

        return tickets

    except (psycopg.Error, RuntimeError):
        logger.exception("Failed to retrieve tickets")

        raise HTTPException(
            status_code=500,
            detail="Unable to retrieve tickets. Please try again later.",
        )


@app.post("/api/tickets", status_code=201)
def create_ticket(ticket: TicketCreate):
    """
    Create a service ticket for an existing device.

    The service ticket and its initial status-history entry
    are saved in the same database transaction.
    """

    insert_ticket_query = """
        INSERT INTO service_ticket (
            device_id,
            problem_description,
            priority
        )
        VALUES (%s, %s, %s)
        RETURNING
            ticket_id,
            device_id,
            problem_description,
            priority,
            current_status,
            opened_at;
    """

    insert_history_query = """
        INSERT INTO status_history (
            ticket_id,
            old_status,
            new_status,
            note
        )
        VALUES (%s, NULL, %s, %s);
    """

    try:
        with connect() as connection:

            # Create the new ticket.
            new_ticket = connection.execute(
                insert_ticket_query,
                (
                    ticket.device_id,
                    ticket.problem_description,
                    ticket.priority,
                ),
            ).fetchone()

            # Record the initial status in the same transaction.
            connection.execute(
                insert_history_query,
                (
                    new_ticket["ticket_id"],
                    new_ticket["current_status"],
                    "Ticket created",
                ),
            )

        return {
            "message": "Ticket created successfully",
            "ticket": new_ticket,
        }

    except errors.ForeignKeyViolation:
        raise HTTPException(
            status_code=404,
            detail="Device not found. Select an existing device.",
        )

    except (
        errors.CheckViolation,
        errors.NotNullViolation,
        errors.InvalidTextRepresentation,
    ):
        raise HTTPException(
            status_code=400,
            detail=(
                "The submitted ticket data does not "
                "meet the database rules."
            ),
        )

    except (psycopg.Error, RuntimeError):
        logger.exception("Failed to create ticket")

        raise HTTPException(
            status_code=500,
            detail="Unable to create ticket. Please try again later.",
        )