"""Test HTTP and diagnostic behavior without AWS calls or a listening socket."""

from http import HTTPStatus
from io import BytesIO
import json
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
from types import SimpleNamespace
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "application"))
from diagnose import check_database, check_s3_deny
from server import Handler, render_tickets
from tickets import export


class ApplicationTests(unittest.TestCase):
    def response(self, path):
        handler = Handler.__new__(Handler)
        handler.server = SimpleNamespace(node="app_a")
        handler.requestline = f"GET {path} HTTP/1.1"
        handler.request_version = "HTTP/1.1"
        handler.wfile = BytesIO()
        handler.path = path
        with patch("builtins.print") as log:
            handler.do_GET()
        return handler.wfile.getvalue(), log.call_args.args[0]

    def test_public_routes_are_minimal(self):
        response, log = self.response("/")
        self.assertIn(b"200 OK", response)
        self.assertIn(b"Served by app_a", response)
        self.assertIn(b"Content-Security-Policy: default-src 'none'", response)
        self.assertIn('"route": "/"', log)
        self.assertIn(b'"node": "app_a"', self.response("/node")[0])
        self.assertIn(b'{"status": "ok"}', self.response("/healthz")[0])

    def test_diagnostics_are_not_public_or_logged(self):
        response, log = self.response("/diagnose?token=fake")
        self.assertIn(str(HTTPStatus.NOT_FOUND.value).encode(), response)
        self.assertNotIn(b"token", response)
        self.assertNotIn("token", log)

    def test_queue_escapes_content_and_survives_missing_data(self):
        with TemporaryDirectory() as folder:
            path = Path(folder) / "tickets.json"
            self.assertIn("not available", render_tickets(path))
            path.write_text(json.dumps([{"id": 7, "subject": "<script>", "team": "IT", "owner": None,
                                         "priority": "high", "status": "open"}]))
            rendered = render_tickets(path)
        self.assertIn("&lt;script&gt;", rendered)
        self.assertNotIn("<script>", rendered)
        self.assertIn("Unassigned", rendered)

    @patch("diagnose.command")
    @patch("diagnose.aws")
    def test_failed_export_keeps_the_last_queue(self, aws, command):
        aws.return_value = subprocess.CompletedProcess([], 0, '{"username":"app","password":"secret"}', "")
        config = {"db_hostname": "db.example.invalid", "diagnostic_secret_arn": "mock"}
        with TemporaryDirectory() as folder:
            path = Path(folder) / "tickets.json"
            command.return_value = subprocess.CompletedProcess([], 0, '[{"id": 1}]\n', "")
            self.assertTrue(export(config, path))
            command.return_value = subprocess.CompletedProcess([], 1, "", "timeout")
            self.assertFalse(export(config, path))
            self.assertEqual(json.loads(path.read_text()), [{"id": 1}])

    @patch("diagnose.aws")
    def test_s3_denial_is_distinct_from_connectivity_failure(self, aws):
        aws.return_value = subprocess.CompletedProcess([], 1, "", "timeout")
        self.assertFalse(check_s3_deny({"bucket": "offline-test"}))
        aws.return_value = subprocess.CompletedProcess([], 1, "", "AccessDenied")
        self.assertTrue(check_s3_deny({"bucket": "offline-test"}))

    @patch("builtins.print")
    @patch("diagnose.command")
    @patch("diagnose.aws")
    def test_database_requires_reported_tls_and_keeps_password_out_of_command(self, aws, command, log):
        aws.return_value = subprocess.CompletedProcess([], 0, '{"username":"demo","password":"fixture"}', "")
        command.return_value = subprocess.CompletedProcess([], 0, "t\n", "")
        config = {"db_hostname": "db.example.invalid", "diagnostic_secret_arn": "mock"}
        self.assertTrue(check_database(config))
        self.assertEqual(command.call_args.kwargs["extra_env"]["PGSSLMODE"], "verify-full")
        self.assertNotIn("fixture", " ".join(command.call_args.args[0]))
        self.assertNotIn("fixture", log.call_args.args[0])
        command.return_value = subprocess.CompletedProcess([], 0, "f\n", "")
        self.assertFalse(check_database(config))


if __name__ == "__main__":
    unittest.main()
