# Frontend

The interface uses HTML, CSS, and JavaScript. It has two pages: a ticket list with search and status filters, and a form for creating a ticket for an existing device.

## Run locally

Start the backend on port 8000 with its database connection configured. From the project root, run:

```bash
python -m http.server 5173 --bind 127.0.0.1 --directory Frontend
```

On macOS or Linux, use `python3` if needed. Open [http://localhost:5173](http://localhost:5173). Keep this terminal open while using the app.

`config.js` contains the backend address. Its default is `http://127.0.0.1:8000`. The backend already allows requests from `http://localhost:5173`. If you use a different frontend address, include that exact address in the backend's `FRONTEND_ORIGINS` setting.

Open the page through the local server. Opening `index.html` directly will not use the expected browser origin.

## Using the pages

On **Tickets**, search by customer name, brand, model, or problem description. Choose a status and click **Search** to apply the filters together. **Clear** removes both filters. **Refresh** reloads the current results.

On **New ticket**, select a customer/device, enter the problem, and choose a priority. Click **Create ticket**. The confirmation shows the saved ticket ID. **View tickets** clears the search filters and shows the ticket list again.

The form uses existing devices only. Adding customers or devices, assigning technicians, and changing ticket status need backend endpoints that are not currently included.

## API requests

| Action | Request |
| --- | --- |
| Load tickets | `GET /api/tickets` |
| Search and filter | `GET /api/tickets?search=...&status=...` |
| Load device choices | `GET /api/devices` |
| Create a ticket | `POST /api/tickets` with `device_id`, `problem_description`, and `priority` |

The page displays loading, empty, error, and saved states. Form values stay in place after a failed save. If the connection drops while saving, check the ticket list before submitting again because the first request may have reached the database.
