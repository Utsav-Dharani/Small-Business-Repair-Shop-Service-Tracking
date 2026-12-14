# Frontend

Plain HTML, CSS, and JavaScript. Two pages:

- **Tickets**: lists tickets from the database, newest first, with a search box (customer, brand, model, or problem) and a status filter.
- **New ticket**: creates a ticket for an existing device and shows the new ticket ID.

Built by David. The browser only talks to the backend API; it never connects to PostgreSQL directly.

## Run locally

1. Start the backend first (see the main README). It must be running on `http://127.0.0.1:8000`.
2. From the project root, run:

   ```bash
   python3 -m http.server 5173 --bind 127.0.0.1 --directory Frontend
   ```

3. Open **http://localhost:5173**. Keep the terminal open.

Open the page through this server, not by double-clicking `index.html`. The backend only accepts requests from the addresses listed in `FRONTEND_ORIGINS` in `backend/.env`. `http://localhost:5173` and `http://127.0.0.1:5173` count as different addresses.

`config.js` holds the backend address (`http://127.0.0.1:8000`).

## Using the pages

On **Tickets**, type a search term and/or choose a status, then click **Search**. **Clear** removes both filters. **Refresh** reloads the current results.

On **New ticket**, choose a customer and device, describe the problem, choose a priority, and click **Create ticket**. The confirmation shows the saved ticket ID and its status (Received). **View tickets** returns to the list.

## Screen states

| State | What the user sees | Screenshot |
| --- | --- | --- |
| Loaded list | Ticket table and "N tickets · Newest first" | `evidence/frontend/01_ticket_list.png` |
| Loading | "Loading tickets..." while the request is pending | `evidence/frontend/02_loading.png` |
| Search/filter | Only matching tickets | `evidence/frontend/03_search_filter.png` |
| Empty | "No tickets found. Try a different search or status." | `evidence/frontend/04_empty.png` |
| Success | "Ticket #N was created. Status: Received." | `evidence/frontend/05_create_success.png` |
| Error | "Could not load data. Check that the server is running, then try again." | `evidence/frontend/06_error.png` |

Other behavior: form values stay in place after a failed save, the Create button is disabled while saving to prevent duplicate tickets, requests time out instead of hanging, and returned text is inserted with `textContent`.

## API requests

| Action | Request |
| --- | --- |
| Load tickets | `GET /api/tickets` |
| Search and filter | `GET /api/tickets?search=...&status=...` |
| Load device choices | `GET /api/devices` |
| Create a ticket | `POST /api/tickets` with `device_id`, `problem_description`, `priority` |

## Not included

Adding customers or devices, assigning technicians, and changing ticket status need backend endpoints that this version does not have.
