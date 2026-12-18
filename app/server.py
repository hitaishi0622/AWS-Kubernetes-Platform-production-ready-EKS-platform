import json
import os
from pathlib import Path
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlsplit


class SampleRequestHandler(BaseHTTPRequestHandler):
    app_directory = Path(__file__).resolve().parent

    def do_GET(self):
        path = urlsplit(self.path).path
        if path == "/":
            self.serve_static_file("index.html", "text/html; charset=utf-8")
            return
        if path == "/styles.css":
            self.serve_static_file("styles.css", "text/css; charset=utf-8")
            return
        if path == "/app.js":
            self.serve_static_file("app.js", "application/javascript; charset=utf-8")
            return

        responses = {
            "/healthz": (200, {"status": "ok"}),
            "/readyz": (200, {"status": "ready"}),
        }
        status, payload = responses.get(path, (404, {"error": "not found"}))
        body = json.dumps(payload, separators=(",", ":")).encode("utf-8")

        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def serve_static_file(self, filename, content_type):
        file_path = self.app_directory / filename
        try:
            body = file_path.read_bytes()
        except FileNotFoundError:
            body = b"not found"
            self.send_response(404)
            self.send_header("Content-Type", "text/plain; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
            return

        self.send_response(200)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-cache")
        self.end_headers()
        self.wfile.write(body)


def main():
    port = int(os.environ.get("PORT", "8080"))
    with ThreadingHTTPServer(("0.0.0.0", port), SampleRequestHandler) as server:
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass


if __name__ == "__main__":
    main()
