"""Exercise the REST wire contract entirely on loopback with synthetic data."""
import base64
from contextlib import redirect_stderr, redirect_stdout
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from io import StringIO
import json
import os
from pathlib import Path
import secrets
from tempfile import TemporaryDirectory
import threading
import unittest
from unittest.mock import patch

from tools.build_pipeline import pack_release
from tools.build_pipeline.luraph_client import LuraphClient, LuraphError, resolve_options


def options():
    return {
        "TARGET_VERSION": {"name": "Target Version", "type": "DROPDOWN", "required": True,
                           "choices": ["Lua 5.1", "Luau", "Roblox"]},
        "STATIC_ENVIRONMENT": {"name": "Static Environment", "type": "CHECKBOX",
                               "tier": "PREMIUM_ONLY"},
        "INTENSE": {"name": "Intense VM Structure", "type": "CHECKBOX", "tier": "PREMIUM_ONLY"},
        "VM_COMPRESSION": {"name": "VM Compression", "type": "CHECKBOX", "tier": "PREMIUM_ONLY"},
        "USE_DEBUG_LIBRARY": {"name": "Use Debug Library", "type": "CHECKBOX"},
        "ENABLE_COMPATIBILITY_MODE": {"name": "Enable Compatibility Mode", "type": "CHECKBOX"},
        "HARDCODE_GLOBALS": {"name": "Hardcode Globals", "type": "CHECKBOX"},
        "ENABLE_FFI_LIBRARY": {"name": "Enable FFI Library", "type": "CHECKBOX",
                               "dependencies": {"TARGET_VERSION": ["LuaJIT"]}},
        "EXTRA": {"name": "Extra", "type": "CHECKBOX", "dependencies": {"VM_COMPRESSION": [True]}},
        "LABEL": {"name": "Label", "type": "TEXT"},
    }


class LuraphTests(unittest.TestCase):
    def setUp(self):
        self.key = secrets.token_urlsafe(24)
        self.calls = []
        self.schema = options()
        self.listing = {"recommendedId": "main", "nodes": {
            "main": {"version": "14.9", "options": self.schema},
            "v15": {"version": "15.2", "options": self.schema},
        }}
        self.replies = {
            "nodes": (200, self.listing, {}),
            "new": (200, {"jobId": "id_123-45"}, {}),
            "status/id_123-45": (200, b"", {}),
            "download/id_123-45": (200, b"return 123", {"Content-Type": "text/x-lua"}),
        }
        case = self

        class Handler(BaseHTTPRequestHandler):
            def log_message(self, *args):
                pass

            def do_GET(self):
                raw = self.rfile.read(int(self.headers.get("Content-Length", 0)))
                case.calls.append((self.command, self.path, self.headers["Luraph-API-Key"] == case.key,
                                   json.loads(raw) if raw else None))
                route = self.path.removeprefix("/v1/obfuscate/")
                status, obj, headers = case.replies.get(route, (404, {}, {}))
                data = obj if isinstance(obj, bytes) else json.dumps(obj).encode()
                self.send_response(status)
                for name, value in {"Content-Type": "application/json",
                                    "Content-Length": str(len(data)), **headers}.items():
                    self.send_header(name, value)
                self.end_headers()
                self.wfile.write(data)

            do_POST = do_GET

        server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        self.addCleanup(server.server_close)
        thread = threading.Thread(target=server.serve_forever, args=(.01,), daemon=True)
        thread.start()
        self.addCleanup(thread.join)
        self.addCleanup(server.shutdown)
        self.url = f"http://127.0.0.1:{server.server_port}/v1"
        self.client = LuraphClient(self.key, base_url=self.url, timeout=2)
        tmp = TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.output = Path(tmp.name) / "build.luau"

    def test_nodes_and_free_preflight(self):
        self.assertEqual(self.client.get_nodes(), self.listing)
        for profile, intense in (("stage1", True), ("stage2", False)):
            plan = self.client.prepare(profile, node_id="v15")
            self.assertEqual(plan, {
                "node": "v15", "version": "15.2", "enforceSettings": True,
                "options": {"TARGET_VERSION": "Roblox", "STATIC_ENVIRONMENT": False,
                            "VM_COMPRESSION": True, "INTENSE": intense,
                            "USE_DEBUG_LIBRARY": False, "ENABLE_COMPATIBILITY_MODE": False,
                            "HARDCODE_GLOBALS": False, "ENABLE_FFI_LIBRARY": False,
                            "EXTRA": False, "LABEL": ""},
            })
        recommended = self.client.prepare("stage1", node_id="recommended")
        self.assertEqual((recommended["node"], recommended["version"]), ("main", "14.9"))
        self.assertTrue(all(call[0] == "GET" for call in self.calls))
        self.assertEqual(len(self.calls), 4)
        self.listing["recommendedId"] = None
        with self.assertRaises(LuraphError):
            self.client.prepare()
        self.assertEqual(self.client.prepare(node_id="v15"), plan)
        self.assertEqual(len(self.calls), 6)

    def test_packer_through_loopback_and_failed_gate(self):
        source = self.output.with_name("fixture.luau")
        out = self.output.with_name("job")
        args = ["--input", str(source), "--out-dir", str(out), "--stage", "2"]
        log = StringIO()
        with patch.object(pack_release, "LuraphClient", return_value=self.client), \
                redirect_stdout(log), redirect_stderr(log):
            source.write_text("local broken = (", encoding="utf-8")
            self.assertEqual(pack_release.main([*args, "--obfuscate-luraph"]), 1)
            self.assertEqual(self.calls, [])
            self.assertEqual(pack_release.main(["--stage", "2", "--luraph-dry-run"]), 0)
            self.assertEqual([x[0] for x in self.calls], ["GET"])
            source.write_text(
                'local state = {hidden=1}\nprint("[DEBUG] skip")\n'
                "local function protected()\n"
                '    LPH_ATTRIBUTES(ENCRYPT("__KARTA_LPH_FUNC_KEY__", runtimeKey))\n'
                "    return state.hidden\n"
                "end\n"
                "return protected()\n", encoding="utf-8")
            self.assertEqual(pack_release.main([*args, "--obfuscate-luraph"]), 0)
            self.assertEqual(pack_release.main(["--out-dir", str(out), "--resume"]), 0)
        self.assertEqual([x[0] for x in self.calls], ["GET", "GET", "POST", "GET", "GET"])
        secret = (out / "private/func_key.secret.txt").read_bytes().strip()
        submitted = base64.b64decode(self.calls[2][3]["script"], validate=True)
        self.assertTrue(secret in submitted and b"hidden" not in submitted and b"[DEBUG]" not in submitted)
        self.assertTrue(self.key not in log.getvalue() and secret.decode() not in log.getvalue())
        self.assertEqual((out / "final.luau").read_bytes(), b"return 123")
        self.assertEqual(json.loads((out / "build_manifest.json").read_bytes())["luraph_job_id"],
                         "id_123-45")

    def test_preflight_validates_every_option_before_submit(self):
        for flag in ("TARGET_VERSION=LuaX", "Bad=false", "VM_COMPRESSION=1", "missing_equals"):
            with self.subTest(flag=flag), self.assertRaises(LuraphError):
                self.client.prepare(overrides=[flag])
        with self.assertRaisesRegex(LuraphError, "dependency"):
            self.client.prepare(overrides=["VM_COMPRESSION=false", "EXTRA=true"])
        with self.assertRaisesRegex(LuraphError, "dependency"):
            self.client.prepare(overrides=["ENABLE_FFI_LIBRARY=true"])
        with self.assertRaisesRegex(LuraphError, "type"):
            resolve_options(options(), {"TARGET_VERSION": "Luau", "INTENSE": 1})
        self.schema["LABEL"]["required"] = True
        with self.assertRaisesRegex(LuraphError, "Explicit"):
            self.client.prepare()
        self.schema["LABEL"]["type"] = "UNSUPPORTED"
        with self.assertRaisesRegex(LuraphError, "Unsupported"):
            self.client.prepare(overrides=["LABEL=demo"])
        self.assertTrue(all(call[0] == "GET" for call in self.calls))

    def test_submit_revalidates_no_unchecked_plans(self):
        plan = self.client.prepare()
        for data, name, tokens in ((b"", "x", True), (b"x", "../x", True),
                                   (b"x", "x" * 256, True), (b"x", "x", 1)):
            with self.assertRaises(LuraphError):
                self.client.submit(data, name, plan, use_tokens=tokens)
        plan["options"]["INTENSE"] = 0
        with self.assertRaises(LuraphError):
            self.client.submit(b"return true", "file.lua", plan)
        self.assertEqual(len(self.calls), 1)

    def test_wire_and_atomic_download(self):
        for tokens in (True, False):
            with self.subTest(tokens=tokens):
                self.calls.clear()
                plan = self.client.prepare("stage1", ["VM_COMPRESSION=false", "Label=contains=equals"],
                                           node_id="v15")
                script = b"return 'demo'"
                job = self.client.submit(script, "file.luau", plan, use_tokens=tokens)
                self.assertEqual(job, "id_123-45")
                self.assertEqual(self.calls[1][3], {
                    "fileName": "file.luau", "node": "v15", "options": {
                        "TARGET_VERSION": "Roblox", "STATIC_ENVIRONMENT": False,
                        "INTENSE": True, "VM_COMPRESSION": False,
                        "USE_DEBUG_LIBRARY": False, "ENABLE_COMPATIBILITY_MODE": False,
                        "HARDCODE_GLOBALS": False, "ENABLE_FFI_LIBRARY": False,
                        "EXTRA": False, "LABEL": "contains=equals",
                    }, "script": base64.b64encode(script).decode(), "useTokens": tokens,
                    "enforceSettings": True,
                })
                self.assertEqual(self.client.finish(job, self.output), self.output)
                self.assertEqual(self.output.read_bytes(), b"return 123")
                self.assertEqual([(m, p) for m, p, _, _ in self.calls], [
                    ("GET", "/v1/obfuscate/nodes"), ("POST", "/v1/obfuscate/new"),
                    ("GET", "/v1/obfuscate/status/id_123-45"),
                    ("GET", "/v1/obfuscate/download/id_123-45"),
                ])
                self.assertTrue(all(authorized for _, _, authorized, _ in self.calls))

    def test_paid_request_never_retried_or_redirected(self):
        plan = self.client.prepare()
        for code in (302, 307, 400, 402, 429, 503):
            self.calls.clear()
            self.replies["new"] = (code, {"errors": [{"message": self.key}]},
                                   {"Location": self.url + "/obfuscate/nodes"})
            with self.subTest(status=code), self.assertRaisesRegex(LuraphError, str(code)) as err:
                self.client.submit(b"return true", "file.lua", plan)
            self.assertNotIn(self.key, str(err.exception))
            self.assertEqual(len(self.calls), 1)
        self.replies["new"] = (200, {"jobId": "../another"}, {})
        with self.assertRaises(LuraphError):
            self.client.submit(b"return true", "file.lua", plan)

    def test_resume_after_status_failure_and_timeout(self):
        job = "id_123-45"
        route = f"status/{job}"
        self.replies[route] = (200, {"error": self.key}, {})
        with self.assertRaises(LuraphError) as err:
            self.client.finish(job, self.output)
        self.assertNotIn(self.key, str(err.exception))
        self.assertFalse(self.output.exists())
        self.replies[route] = (200, {"status": "pending"}, {})
        with self.assertRaisesRegex(LuraphError, "timeout"):
            LuraphClient(self.key, base_url=self.url, timeout=.05).finish(job, self.output)
        self.replies[route] = (200, {}, {})
        self.client.finish(job, self.output)
        self.assertEqual(self.output.read_bytes(), b"return 123")
        self.assertTrue(all(call[0] == "GET" for call in self.calls))

    def test_bad_download_preserves_existing_file(self):
        self.output.write_bytes(b"old")
        for code, body, headers in ((200, b" \n", {}), (200, b"incomplete", {"Content-Length": "4096"}),
                                    (200, {"error": "failed"}, {"Content-Type": "application/json"}),
                                    (410, {}, {})):
            self.replies["download/id_123-45"] = code, body, {"Content-Type": "text/x-lua", **headers}
            with self.assertRaises(LuraphError):
                self.client.download("id_123-45", self.output)
            self.assertEqual(self.output.read_bytes(), b"old")
            self.assertEqual(list(self.output.parent.iterdir()), [self.output])

    def test_production_credentials_never_forwarded_to_arbitrary_hosts(self):
        with patch.dict(os.environ, LURAPH_API_KEY=self.key):
            LuraphClient()
            with self.assertRaises(LuraphError):
                LuraphClient(base_url=self.url)
            with self.assertRaises(LuraphError):
                LuraphClient(self.key, base_url="https://test.invalid/v1")
        with patch.dict(os.environ, LURAPH_API_KEY=""), self.assertRaises(LuraphError):
            LuraphClient()
        self.assertEqual(self.calls, [])
