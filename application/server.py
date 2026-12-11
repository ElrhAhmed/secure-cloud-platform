"""Public AtlasDesk demonstration endpoints."""

import argparse
import json
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


class Handler(BaseHTTPRequestHandler):
    server_version = "AtlasDesk"
    sys_version = ""

    def do_GET(self):
        if self.path == "/healthz":
            status, body = 200, {"status": "ok"}
        elif self.path == "/":
            status, body = 200, {"service": "AtlasDesk", "node": self.server.node}
        else:
            status, body = 404, {"status": "not_found"}
        payload = json.dumps(body).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(payload)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.end_headers()
        self.wfile.write(payload)

    def log_request(self, code="-", size="-"):
        route = self.path if self.path in ("/", "/healthz") else "unknown"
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
