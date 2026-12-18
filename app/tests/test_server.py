import json
import threading
import unittest
from http.client import HTTPConnection
from http.server import ThreadingHTTPServer

from app.server import SampleRequestHandler


class SampleRequestHandlerTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.server = ThreadingHTTPServer(("127.0.0.1", 0), SampleRequestHandler)
        cls.server_thread = threading.Thread(
            target=cls.server.serve_forever,
            daemon=True,
        )
        cls.server_thread.start()
        cls.port = cls.server.server_address[1]

    @classmethod
    def tearDownClass(cls):
        cls.server.shutdown()
        cls.server.server_close()
        cls.server_thread.join(timeout=2)

    def get_json(self, path):
        connection = HTTPConnection("127.0.0.1", self.port, timeout=2)
        try:
            connection.request("GET", path)
            response = connection.getresponse()
            body = json.loads(response.read().decode("utf-8"))
            return response.status, response.getheader("Content-Type"), body
        finally:
            connection.close()

    def get_text(self, path):
        connection = HTTPConnection("127.0.0.1", self.port, timeout=2)
        try:
            connection.request("GET", path)
            response = connection.getresponse()
            body = response.read()
            return response.status, response.getheader("Content-Type"), body
        finally:
            connection.close()

    def test_health_and_readiness_endpoints(self):
        health_status, health_type, health_body = self.get_json("/healthz")
        ready_status, ready_type, ready_body = self.get_json("/readyz")

        self.assertEqual(health_status, 200)
        self.assertEqual(ready_status, 200)
        self.assertTrue(health_type.startswith("application/json"))
        self.assertTrue(ready_type.startswith("application/json"))
        self.assertEqual(health_body, {"status": "ok"})
        self.assertEqual(ready_body, {"status": "ready"})

    def test_root_serves_the_counter_page(self):
        status, content_type, body = self.get_text("/")

        self.assertEqual(status, 200)
        self.assertTrue(content_type.startswith("text/html"))
        self.assertIn(b"<title>Counter</title>", body)

    def test_static_assets_are_served(self):
        css_status, css_type, css_body = self.get_text("/styles.css")
        js_status, js_type, js_body = self.get_text("/app.js")

        self.assertEqual(css_status, 200)
        self.assertEqual(js_status, 200)
        self.assertTrue(css_type.startswith("text/css"))
        self.assertTrue(js_type.startswith("application/javascript"))
        self.assertIn(b".counter-card", css_body)
        self.assertIn(b"incrementButton", js_body)

    def test_unknown_route_returns_json_404(self):
        status, content_type, body = self.get_json("/missing")

        self.assertEqual(status, 404)
        self.assertTrue(content_type.startswith("application/json"))
        self.assertEqual(body, {"error": "not found"})

    def test_health_route_ignores_query_parameters(self):
        status, _, body = self.get_json("/healthz?probe=1")

        self.assertEqual(status, 200)
        self.assertEqual(body, {"status": "ok"})


if __name__ == "__main__":
    unittest.main()
