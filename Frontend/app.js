const searchForm = document.querySelector("#search-form");
const ticketForm = document.querySelector("#ticket-form");
const ticketRows = document.querySelector("#ticket-rows");
const ticketCount = document.querySelector("#ticket-count");
const ticketsError = document.querySelector("#tickets-error");
const tableWrapper = document.querySelector("#ticket-table-wrapper");
const emptyMessage = document.querySelector("#tickets-empty");
const deviceSelect = document.querySelector("#device");
const ticketFields = document.querySelector("#ticket-fields");
const devicesMessage = document.querySelector("#devices-message");
const retryDevices = document.querySelector("#retry-devices");
const createError = document.querySelector("#create-error");
const createSuccess = document.querySelector("#create-success");
const createButton = document.querySelector("#create-ticket");
let ticketRequest = 0;
let devicesLoaded = false;
let devicesLoading = false;
let saving = false;

function label(value) {
  const words = String(value || "").replaceAll("_", " ");
  return words.charAt(0).toUpperCase() + words.slice(1);
}

async function request(path, options = {}) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), 15000);
  const isCreate = options.method === "POST";

  try {
    const response = await fetch(API_BASE_URL + path, { ...options, signal: controller.signal });
    const data = await response.json();
    if (!response.ok) {
      const message = typeof data.detail === "string"
        ? data.detail
        : "Check the device, problem description, and priority, then try again.";
      throw new Error(message);
    }
    return data;
  } catch (error) {
    if (error.name === "AbortError" || error instanceof TypeError) {
      throw new Error(isCreate
        ? "The connection was interrupted. Check the ticket list before trying again; the ticket may have been saved."
        : "Could not load data. Check that the server is running, then try again.");
    }
    if (error instanceof SyntaxError) {
      throw new Error(isCreate
        ? "The server returned an unexpected response. Check the ticket list before trying again."
        : "The server returned an unexpected response. Try again.");
    }
    throw error;
  } finally {
    clearTimeout(timer);
  }
}

function addCell(row, text, className = "") {
  const cell = document.createElement("td");
  cell.textContent = text;
  cell.className = className;
  row.append(cell);
  return cell;
}

function renderTickets(tickets) {
  ticketRows.replaceChildren();
  for (const ticket of tickets) {
    const row = document.createElement("tr");
    addCell(row, "#" + ticket.ticket_id, "ticket-number");
    addCell(row, ticket.customer_name);
    const device = addCell(row, [ticket.brand, ticket.model].filter(Boolean).join(" "), "device-cell");
    const type = document.createElement("span");
    type.className = "device-type";
    type.textContent = label(ticket.device_type) + " · Device #" + ticket.device_id;
    device.append(type);
    addCell(row, ticket.problem_description, "problem-cell");
    addCell(row, label(ticket.priority), "priority-" + ticket.priority);
    const statusCell = addCell(row, "");
    const status = document.createElement("span");
    status.className = "status " + ticket.current_status;
    status.textContent = label(ticket.current_status);
    statusCell.append(status);
    const opened = new Date(ticket.opened_at);
    addCell(row, Number.isNaN(opened.getTime()) ? "Date unavailable" : opened.toLocaleDateString(undefined, {
      month: "short", day: "numeric", year: "numeric"
    }), "date-cell");
    ticketRows.append(row);
  }
}

async function loadTickets() {
  const requestNumber = ++ticketRequest;
  const params = new URLSearchParams();
  const search = searchForm.elements.search.value.trim();
  const status = searchForm.elements.status.value;
  if (search) params.set("search", search);
  if (status) params.set("status", status);
  ticketsError.hidden = true;
  emptyMessage.hidden = true;
  tableWrapper.hidden = true;
  ticketCount.textContent = "Loading tickets...";

  try {
    const tickets = await request("/api/tickets?" + params.toString());
    if (requestNumber !== ticketRequest) return;
    if (!Array.isArray(tickets)) throw new Error("The server returned an unexpected response. Try again.");
    renderTickets(tickets);
    ticketCount.textContent = tickets.length + (tickets.length === 1 ? " ticket" : " tickets") + " · Newest first";
    emptyMessage.hidden = tickets.length > 0;
    tableWrapper.hidden = tickets.length === 0;
  } catch (error) {
    if (requestNumber !== ticketRequest) return;
    ticketCount.textContent = "Tickets unavailable";
    ticketsError.textContent = error.message;
    ticketsError.hidden = false;
  }
}

async function loadDevices() {
  if (devicesLoading) return;
  devicesLoading = true;
  ticketFields.disabled = true;
  devicesMessage.hidden = false;
  devicesMessage.textContent = "Loading devices...";
  retryDevices.hidden = true;
  try {
    const devices = await request("/api/devices");
    if (!Array.isArray(devices)) throw new Error("The server returned an unexpected response. Try again.");
    deviceSelect.replaceChildren(new Option("Select a device", ""));
    for (const device of devices) {
      const name = [device.brand, device.model].filter(Boolean).join(" ");
      deviceSelect.add(new Option(device.customer_name + " / " + name + " / Device #" + device.device_id, device.device_id));
    }
    devicesLoaded = devices.length > 0;
    ticketFields.disabled = !devicesLoaded || saving;
    devicesMessage.hidden = devicesLoaded;
    devicesMessage.textContent = "No devices are available. A customer and device must be added to the database first.";
    retryDevices.hidden = devicesLoaded;
  } catch (error) {
    devicesLoaded = false;
    devicesMessage.textContent = error.message;
    retryDevices.hidden = false;
  } finally {
    devicesLoading = false;
  }
}

async function createTicket(event) {
  event.preventDefault();
  if (saving || !devicesLoaded) return;
  createError.hidden = true;
  createSuccess.hidden = true;
  const problem = ticketForm.elements.problem_description;
  problem.value = problem.value.trim();
  if (!ticketForm.reportValidity()) return;
  const payload = {
    device_id: Number(deviceSelect.value),
    problem_description: problem.value,
    priority: ticketForm.elements.priority.value
  };
  saving = true;
  ticketFields.disabled = true;
  createButton.textContent = "Saving...";
  try {
    const data = await request("/api/tickets", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(payload)
    });
    if (!data.ticket?.ticket_id) {
      throw new Error("The server returned an unexpected response. Check the ticket list before trying again.");
    }
    document.querySelector("#success-text").textContent = "Ticket #" + data.ticket.ticket_id + " was created. Status: " + label(data.ticket.current_status) + ".";
    createSuccess.hidden = false;
    ticketForm.reset();
    if (location.hash !== "#new-ticket") loadTickets();
  } catch (error) {
    createError.textContent = error.message;
    createError.hidden = false;
  } finally {
    saving = false;
    ticketFields.disabled = !devicesLoaded;
    createButton.textContent = "Create ticket";
  }
}

function showPage() {
  const creating = location.hash === "#new-ticket";
  document.querySelector("#tickets-page").hidden = creating;
  document.querySelector("#new-ticket-page").hidden = !creating;
  document.querySelector("#tickets-link").toggleAttribute("aria-current", !creating);
  document.querySelector("#new-ticket-link").toggleAttribute("aria-current", creating);
  document.querySelector(creating ? "#new-ticket-link" : "#tickets-link").setAttribute("aria-current", "page");
  document.title = (creating ? "New ticket" : "Repair tickets") + " | Repair shop";
  if (creating) {
    if (!devicesLoaded) loadDevices();
  } else {
    loadTickets();
  }
}

searchForm.addEventListener("submit", (event) => { event.preventDefault(); loadTickets(); });
document.querySelector("#clear-filters").addEventListener("click", () => { searchForm.reset(); loadTickets(); });
document.querySelector("#refresh-tickets").addEventListener("click", loadTickets);
retryDevices.addEventListener("click", loadDevices);
ticketForm.addEventListener("submit", createTicket);
document.querySelector("#view-created-ticket").addEventListener("click", () => searchForm.reset());
document.querySelector(".skip-link").addEventListener("click", (event) => {
  event.preventDefault();
  document.querySelector("#main").focus();
});
window.addEventListener("hashchange", showPage);
showPage();
