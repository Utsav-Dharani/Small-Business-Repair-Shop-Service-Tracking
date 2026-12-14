"""
API tests for the Group 10 Repair Shop backend (CSE 5720 Project 2).

Uses only the Python standard library, so no extra packages are needed.

HOW TO RUN (from the project root, with the backend already running):

    python3 backend/test_api.py            # normal tests, database running
    python3 backend/test_api.py db-down    # after stopping PostgreSQL

Results are printed and saved to:
    evidence/api_tests/api_test_results.txt
    evidence/api_tests/api_test_db_down.txt   (db-down mode)

Note: the "valid ticket" test creates one real ticket in the database.
"""

import json
import sys
import urllib.error
import urllib.request
from datetime import datetime
from pathlib import Path

BASE_URL = "http://127.0.0.1:8000"
EVIDENCE_DIR = Path(__file__).resolve().parent.parent / "evidence" / "api_tests"

results = []
lines = []


def log(text=""):
    print(text)
    lines.append(text)


def call(method, path, body=None):
    """Send one request. Return (status code, parsed JSON or text)."""
    data = None
    headers = {}
    if body is not None:
        data = json.dumps(body).encode("utf-8")
        headers["Content-Type"] = "application/json"
    request = urllib.request.Request(BASE_URL + path, data=data,
                                     headers=headers, method=method)
    try:
        with urllib.request.urlopen(request, timeout=10) as response:
            status, raw = response.status, response.read()
    except urllib.error.HTTPError as error:
        status, raw = error.code, error.read()
    text = raw.decode("utf-8", errors="replace")
    try:
        return status, json.loads(text)
    except ValueError:
        return status, text


def short(value, limit=600):
    text = json.dumps(value, default=str)
    return text if len(text) <= limit else text[:limit] + " ...(shortened)"


def test(number, name, requirement, method, path, body,
         expected_status, check=None, check_text=""):
    """Run one request and record PASS or FAIL."""
    try:
        status, payload = call(method, path, body)
    except Exception as error:  # backend not reachable
        status, payload = None, f"Request failed: {error}"

    passed = status == expected_status
    note = ""
    if passed and check is not None:
        ok, note = check(payload)
        passed = passed and ok

    result = "PASS" if passed else "FAIL"
    results.append(result)

    log(f"Test {number}: {name}  [{result}]")
    log(f"  Requirement : {requirement}")
    log(f"  Request     : {method} {path}")
    if body is not None:
        log(f"  Body        : {json.dumps(body)}")
    log(f"  Expected    : HTTP {expected_status}"
        + (f", {check_text}" if check_text else ""))
    log(f"  Actual      : HTTP {status}" + (f", {note}" if note else ""))
    log(f"  Response    : {short(payload)}")
    log()
    return status, payload


def is_list_with_at_least(minimum):
    def check(payload):
        if not isinstance(payload, list):
            return False, "response is not a list"
        return len(payload) >= minimum, f"{len(payload)} rows returned"
    return check


def all_have_status(status_value):
    def check(payload):
        if not isinstance(payload, list) or not payload:
            return False, "no rows returned"
        wrong = [row for row in payload if row.get("current_status") != status_value]
        return not wrong, (f"{len(payload)} rows, all {status_value}"
                           if not wrong else f"{len(wrong)} rows have another status")
    return check


def is_empty_list(payload):
    return payload == [], "0 rows returned" if payload == [] else "rows returned"


def detail_contains(text):
    def check(payload):
        detail = json.dumps(payload)
        return text.lower() in detail.lower(), f"detail mentions '{text}'"
    return check


def run_normal_tests():
    stamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    unique_problem = f"API test ticket {stamp}: screen flickers after drop"

    # ---------- Successful reads ----------
    test(1, "Health check", "Successful read",
         "GET", "/api/health", None, 200,
         lambda p: (isinstance(p, dict) and p.get("status") == "ok", "status ok"),
         'body has "status": "ok"')

    test(2, "List devices for the new-ticket form", "Successful read",
         "GET", "/api/devices", None, 200,
         is_list_with_at_least(10), "at least 10 devices")

    test(3, "List all tickets", "Successful read",
         "GET", "/api/tickets", None, 200,
         is_list_with_at_least(20), "at least 20 tickets")

    test(4, "Filter tickets by status", "Successful read (filter)",
         "GET", "/api/tickets?status=waiting_for_parts", None, 200,
         all_have_status("waiting_for_parts"), "every row is waiting_for_parts")

    test(5, "Search tickets by brand", "Successful read (search)",
         "GET", "/api/tickets?search=Samsung", None, 200,
         is_list_with_at_least(1), "at least 1 matching ticket")

    test(6, "Search with no match", "No-match result",
         "GET", "/api/tickets?search=zzqx-no-such-ticket", None, 200,
         is_empty_list, "empty list []")

    # ---------- Successful write ----------
    status, payload = test(
        7, "Create a ticket for existing device 1", "Successful write",
        "POST", "/api/tickets",
        {"device_id": 1, "problem_description": unique_problem, "priority": "high"},
        201,
        lambda p: (isinstance(p, dict) and isinstance(p.get("ticket"), dict)
                   and p["ticket"].get("current_status") == "received",
                   f"ticket_id {p.get('ticket', {}).get('ticket_id')} with status received"
                   if isinstance(p, dict) else "unexpected body"),
        "returns a ticket_id with status received")

    new_id = None
    if isinstance(payload, dict) and isinstance(payload.get("ticket"), dict):
        new_id = payload["ticket"].get("ticket_id")

    test(8, "New ticket appears in search results", "Write is visible through read",
         "GET", "/api/tickets?search=" + urllib.request.quote(stamp), None, 200,
         lambda p: (isinstance(p, list) and any(r.get("ticket_id") == new_id for r in p),
                    f"ticket_id {new_id} found" if new_id else "no ticket_id from Test 7"),
         f"the ticket from Test 7 is returned")

    # ---------- Missing and invalid input ----------
    test(9, "Missing problem description", "Missing input",
         "POST", "/api/tickets", {"device_id": 1, "priority": "normal"}, 422,
         detail_contains("problem_description"), "validation error names the field")

    test(10, "Missing device_id", "Missing input",
         "POST", "/api/tickets",
         {"problem_description": "Will not charge", "priority": "normal"}, 422,
         detail_contains("device_id"), "validation error names the field")

    test(11, "Blank problem description", "Invalid input",
         "POST", "/api/tickets",
         {"device_id": 1, "problem_description": "   ", "priority": "normal"}, 422,
         detail_contains("cannot be blank"), "explains the description is blank")

    test(12, "Invalid priority", "Invalid input",
         "POST", "/api/tickets",
         {"device_id": 1, "problem_description": "Cracked screen", "priority": "critical"},
         422, detail_contains("priority"), "validation error names the field")

    test(13, "Invalid status filter", "Invalid input",
         "GET", "/api/tickets?status=broken", None, 422,
         detail_contains("status"), "validation error names the field")

    # ---------- Handled database error ----------
    test(14, "Ticket for a device that does not exist", "Handled database error (foreign key)",
         "POST", "/api/tickets",
         {"device_id": 999999, "problem_description": "Does not turn on", "priority": "normal"},
         404, detail_contains("Device not found"),
         'PostgreSQL rejects the foreign key; API returns "Device not found"')

    return "api_test_results.txt", new_id


def run_db_down_test():
    def safe_message(payload):
        text = json.dumps(payload).lower()
        leaked = any(word in text for word in
                     ("postgresql://", "password", "traceback", "psycopg", "connection refused"))
        return (not leaked,
                "no connection details or stack trace exposed" if not leaked
                else "response exposes internal details")

    test(15, "List tickets while PostgreSQL is stopped",
         "Handled database error (database unavailable)",
         "GET", "/api/tickets", None, 500, safe_message,
         "generic error message, no credentials or stack trace")

    test(16, "Create a ticket while PostgreSQL is stopped",
         "Handled database error (database unavailable)",
         "POST", "/api/tickets",
         {"device_id": 1, "problem_description": "Database down test", "priority": "normal"},
         500, safe_message, "generic error message, no credentials or stack trace")

    return "api_test_db_down.txt", None


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "normal"
    log("CSE 5720 Group 10 - Repair Shop API tests")
    log(f"Run at   : {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
    log(f"Backend  : {BASE_URL}")
    log(f"Mode     : {mode}")
    log("=" * 60)
    log()

    if mode == "db-down":
        filename, new_id = run_db_down_test()
    else:
        filename, new_id = run_normal_tests()

    log("=" * 60)
    log(f"Summary: {results.count('PASS')} PASS, {results.count('FAIL')} FAIL "
        f"out of {len(results)} tests")
    if new_id:
        log(f"Ticket created by Test 7: ticket_id {new_id} (use it in the end-to-end check)")

    EVIDENCE_DIR.mkdir(parents=True, exist_ok=True)
    output = EVIDENCE_DIR / filename
    output.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"\nSaved to {output}")


if __name__ == "__main__":
    main()
