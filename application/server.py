"""Public AtlasDesk endpoints."""

import argparse
from html import escape
import json
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from string import Template

PAGE = Path(__file__).with_name("page.html")
FONTS = {f"/fonts/{name}.woff2": Path(__file__).with_name("fonts") / f"{name}.woff2"
         for name in ("plex-sans", "plex-mono")}
TICKETS = Path("/var/lib/atlasdesk/tickets.json")
STATES = {"open": "Open", "progress": "In progress", "resolved": "Resolved"}
ROUTES = ("/", "/healthz", "/node", *FONTS)


def render_tickets(path):
    """Render the queue exported by atlasdesk-tickets.service."""
    counts = dict.fromkeys(STATES, 0)
    rows = []
    try:
        for ticket in json.loads(path.read_text(encoding="utf-8")):
            state, owner, high = ticket["status"], ticket["owner"], ticket["priority"] == "high"
            counts[state] += 1
            who = f'<span class="who">{escape(owner[0])}</span>{escape(owner)}' if owner else "Unassigned"
            rows.append(
                f'<tr class="{escape(state)}"><td class="id">AD-{int(ticket["id"])}</td>'
                f'<td class="subject">{escape(ticket["subject"])}</td>'
                f'<td class="team">{escape(ticket["team"])}</td>'
                f'<td class="{"high" if high else "normal"}">{"High" if high else "Normal"}</td>'
                f'<td{"" if owner else " class=none"}>{who}</td>'
                f'<td class="last"><span class="state">{STATES[state]}</span></td></tr>'
            )
    except (OSError, ValueError, KeyError, TypeError):
        rows = []
    if not rows:
        return '<p class="empty">Requests are not available right now. Refresh in a minute.</p>'
    filters = "".join(
        f'<label>{label}<input type="radio" name="f" id="f-{key}"{" checked" if key == "all" else ""}>'
        f"<span>{count}</span></label>"
        for key, label, count in [("all", "All requests", len(rows))]
        + [(key, label, counts[key]) for key, label in STATES.items()]
    )
    heads = "".join(f'<th scope="col"{" class=team" if name == "Team" else ""}>{name}</th>'
                    for name in ("ID", "Request", "Team", "Priority", "Assignee", "Status"))
    return (f'<fieldset aria-label="Filter requests by status"><h2>Requests</h2>{filters}</fieldset>'
            f"<table><thead><tr>{heads}</tr></thead><tbody>{''.join(rows)}</tbody></table>")


class Handler(BaseHTTPRequestHandler):
    server_version = "AtlasDesk"
    sys_version = ""

    def do_GET(self):
        if self.path == "/":
            page = Template(PAGE.read_text(encoding="utf-8")).substitute(
                tickets=render_tickets(TICKETS), node=escape(self.server.node)
            )
            self.reply(200, page, "text/html; charset=utf-8")
        elif self.path == "/healthz":
            self.reply(200, json.dumps({"status": "ok"}))
        elif self.path == "/node":
            self.reply(200, json.dumps({"service": "AtlasDesk", "node": self.server.node}))
        elif self.path in FONTS and FONTS[self.path].is_file():
            self.reply(200, FONTS[self.path].read_bytes(), "font/woff2", "public, max-age=86400")
        else:
            self.reply(404, json.dumps({"status": "not_found"}))

    def reply(self, status, body, content_type="application/json", cache="no-store"):
        payload = body if isinstance(body, bytes) else body.encode()
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(payload)))
        self.send_header("Cache-Control", cache)
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("Referrer-Policy", "no-referrer")
        self.send_header(
            "Content-Security-Policy",
            "default-src 'none'; style-src 'unsafe-inline'; img-src data:; font-src 'self'; "
            "base-uri 'none'; form-action 'none'; frame-ancestors 'none'",
        )
        self.end_headers()
        self.wfile.write(payload)

    def log_request(self, code="-", size="-"):
        route = self.path if self.path in ROUTES else "unknown"
        print(json.dumps({"event": "http_request", "route": route, "status": code}), flush=True)

    def log_error(self, format, *args):
        print(json.dumps({"event": "http_protocol_error"}), flush=True)


class Server(ThreadingHTTPServer):
    def get_request(self):
        connection, address = super().get_request()
        connection.settimeout(5)
        return connection, address

    def handle_error(self, request, client_address):
        print(json.dumps({"event": "http_connection_error"}), flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--port", type=int, required=True)
    parser.add_argument("--node", required=True)
    args = parser.parse_args()
    with Server(("0.0.0.0", args.port), Handler) as server:
        server.node = args.node
        server.serve_forever()
