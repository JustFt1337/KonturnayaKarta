"""CLI integration using the local Luau tools, isolated files and an API double."""
from contextlib import redirect_stderr, redirect_stdout
import hashlib
from io import StringIO
import json
import os
from pathlib import Path
import secrets
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

from tools.build_pipeline import pack_release as pack


class PackTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.source = self.root / "fixture.luau"
        self.output = self.root / "out"
        self.private = self.output / "private"
        self.key = secrets.token_hex(32)
        self.source.write_text('local planterInfo = { name = "Test" }\nreturn planterInfo.name\n',
                               encoding="utf-8")
        self.args = ["--input", str(self.source), "--stage", "2", "--out-dir", str(self.output),
                     "--func-key", "-", "--version", "v2", "--seed", "test"]
        self.paid = [*self.args, "--obfuscate-luraph"]
        self.resume = ["--resume", "--out-dir", str(self.output)]
        self.api = self.enterContext(patch.object(pack, "LuraphClient", autospec=True))
        self.client = self.api.return_value
        self.client.prepare.return_value = {"node": "v15", "version": "15.2",
                                            "options": {"TARGET_VERSION": "Luau"},
                                            "enforceSettings": True}
        self.client.submit.return_value = "job-01"
        self.client.finish.side_effect = self.finish
        self.enterContext(patch.dict(os.environ, LURAPH_API_KEY=secrets.token_urlsafe(24)))

    def finish(self, job, path):
        # The ID must survive a process failure before status or download.
        self.assertEqual(self.manifest()["luraph_job_id"], job)
        Path(path).write_bytes(b"return 'result'")
        return path

    def manifest(self):
        return json.loads((self.output / "build_manifest.json").read_bytes())

    def invoke(self, args, expected=0, stdin=None):
        out, err = StringIO(), StringIO()
        with redirect_stdout(out), redirect_stderr(err), patch.object(
            sys, "stdin", StringIO((stdin or self.key) + "\n")
        ):
            status = pack.main(args)
        messages = out.getvalue() + err.getvalue()
        self.assertFalse(self.key in messages or os.environ["LURAPH_API_KEY"] in messages)
        self.assertEqual(status, expected, messages)
        return messages

    def test_prepared_stage2(self):
        original = self.source.read_bytes()
        self.invoke(self.args)
        self.api.assert_not_called()
        self.assertEqual(self.source.read_bytes(), original)
        self.assertTrue((self.private / "func_key.secret.txt").read_text().strip() == self.key)
        self.assertTrue((self.private / "private_sourcemap.json").is_file())
        self.assertIn("*", (self.output / ".gitignore").read_text())
        data = (self.output / "server_data.json").read_bytes()
        self.assertEqual(json.loads(data), {"schemaVersion": 1, "planterInfo": {"name": "Test"}})
        manifest = self.manifest()
        self.assertEqual(manifest["server_data_bytes"], len(data))
        self.assertEqual(manifest["stage"], 2)
        self.assertEqual(manifest["version"], "v2")
        self.assertFalse(manifest["obfuscated"])
        final = (self.output / "final.luau").read_bytes()
        self.assertTrue(final == (self.private / "prepared.luau").read_bytes())
        self.assertEqual(manifest["pre_sha256"], hashlib.sha256(final).hexdigest())
        self.assertEqual(manifest["pre_sha256"], manifest["final_sha256"])
        self.assertEqual(manifest["bytes"], len(final))

    def test_direct_script_stage1(self):
        result = subprocess.run([sys.executable, "-B", pack.__file__, "--input", str(self.source),
                                 "--stage", "1", "--out-dir", str(self.output)],
                                cwd=self.root, capture_output=True)
        self.assertEqual(result.returncode, 0)
        self.assertFalse((self.output / "server_data.json").exists())
        self.assertEqual(self.manifest()["server_data_bytes"], 0)
        self.assertEqual(len(bytes.fromhex((self.private / "func_key.secret.txt").read_text())), 32)

    def test_substituted_key_remains_private(self):
        self.source.write_text(
            "local function protected()\n"
            '    LPH_ATTRIBUTES(ENCRYPT("__KARTA_LPH_FUNC_KEY__", runtimeKey))\n'
            "    return 7\n"
            "end\n"
            "return protected()\n", encoding="utf-8")
        self.invoke(self.args)
        prepared = (self.private / "prepared.luau").read_bytes()
        self.assertTrue(self.key.encode() in prepared and b"__KARTA_" not in prepared)
        self.assertFalse((self.output / "final.luau").exists())
        self.assertEqual(self.manifest()["key_substitutions"], 1)
        for path in self.output.iterdir():
            if path.is_file():
                self.assertFalse(self.key.encode() in path.read_bytes())

    def test_hydrated_stage2_uses_catalog_input(self):
        self.source.write_text(
            "local planterInfo = _kkHydrated.planterInfo\n"
            "local locations = _kkHydrated.locations\n"
            "return true\n", encoding="utf-8")
        catalog = self.root / "catalog.luau"
        catalog.write_text('local planterInfo = { name = "Test" }\n', encoding="utf-8")
        self.invoke([*self.args, "--catalog-input", str(catalog)])
        data = json.loads((self.output / "server_data.json").read_bytes())
        self.assertEqual(data, {"schemaVersion": 1, "planterInfo": {"name": "Test"}})

    def test_reject_invalid_key_placeholder_and_oversized_data(self):
        self.invoke(self.paid, expected=1, stdin="g" * 64)
        self.source.write_text('return "__KARTA_LPH_FUNC_KEY__"', encoding="utf-8")
        self.invoke(self.paid, expected=1)
        self.source.write_text('local planterInfo = {x="' + "X" * 8192 + '"}', encoding="utf-8")
        self.invoke(self.paid, expected=1)
        self.assertFalse(self.output.exists())
        self.api.assert_not_called()

    def test_compile_gate_precedes_network(self):
        self.source.write_text('local broken = (', encoding="utf-8")
        self.invoke(self.paid, expected=1)
        self.source.write_text('return true', encoding="utf-8")
        # A transform could break otherwise valid syntax. Run a real compiler
        # on a broken post-transform string, after parsing has succeeded.
        original = pack.mangle

        def broken(*args, **kwargs):
            from types import SimpleNamespace
            result = original(*args, **kwargs)
            return SimpleNamespace(source=result.source + "\nlocal broken = (")

        with patch.object(pack, "mangle", side_effect=broken):
            self.invoke(self.paid, expected=1)
        self.api.assert_not_called()
        self.assertFalse(self.output.exists())

    def test_free_only(self):
        self.client.get_nodes.return_value = {"nodes": {}, "recommendedId": None}
        self.invoke(["--list-luraph-options"])
        self.client.get_nodes.assert_called_once()
        plan = self.invoke(["--luraph-dry-run", "--stage", "1"])
        self.assertEqual(json.loads(plan)["options"], {"TARGET_VERSION": "Luau"})
        self.invoke([*self.args, "--luraph-dry-run", "--luraph-option", "EXTRA=true"])
        self.client.prepare.assert_called_with("stage2", ["EXTRA=true"], node_id="v15")
        self.client.submit.assert_not_called()

    def test_lph_attributes_reject_v14_node(self):
        self.source.write_text(
            'local planterInfo = { name = "Test" }\n'
            "local function protected()\n"
            '    LPH_ATTRIBUTES(ENCRYPT("__KARTA_LPH_FUNC_KEY__", runtimeKey))\n'
            "    return planterInfo.name\n"
            "end\n"
            "return protected()\n", encoding="utf-8")
        self.client.prepare.return_value = {"node": "main", "version": "14.9",
                                            "options": {"TARGET_VERSION": "Roblox"},
                                            "enforceSettings": True}
        self.invoke([*self.paid, "--luraph-node", "main"], expected=1)
        self.client.prepare.assert_called_with("stage2", [], node_id="main")
        self.client.submit.assert_not_called()
        self.assertFalse((self.output / "final.luau").exists())
        self.assertEqual(self.manifest()["state"], "prepared")
        self.assertIsNone(self.manifest()["luraph_job_id"])

    def test_api_metadata_cannot_echo_credentials(self):
        self.client.get_nodes.return_value = {"description": os.environ["LURAPH_API_KEY"]}
        self.invoke(["--list-luraph-options"], expected=1)
        self.client.prepare.return_value["options"]["LABEL"] = os.environ["LURAPH_API_KEY"]
        self.invoke(["--luraph-dry-run", "--stage", "2"], expected=1)
        self.invoke(self.paid, expected=1)
        self.client.submit.assert_not_called()

    def test_paid_hash_and_no_rebilling(self):
        self.invoke([*self.paid, "--no-use-tokens"])
        self.assertIs(self.client.submit.call_args.kwargs["use_tokens"], False)
        manifest = self.manifest()
        self.assertTrue(manifest["obfuscated"])
        self.assertEqual(manifest["final_sha256"], hashlib.sha256(b"return 'result'").hexdigest())
        self.assertEqual(manifest["bytes"], len(b"return 'result'"))
        self.invoke(self.paid, expected=1)
        self.invoke(self.resume)
        self.client.submit.assert_called_once()
        self.client.finish.assert_called_once()

    def test_resume_from_job_id(self):
        self.client.finish.side_effect = pack.LuraphError("timeout")
        self.invoke(self.paid, expected=1)
        self.assertIs(self.client.submit.call_args.kwargs["use_tokens"], True)
        self.assertEqual(self.manifest()["luraph_job_id"], "job-01")
        self.client.finish.side_effect = self.finish
        self.invoke(self.resume)
        self.client.submit.assert_called_once()
        self.assertTrue(self.manifest()["obfuscated"])

    def test_resume_cached_file_offline(self):
        with patch.object(pack, "_publish", side_effect=OSError):
            self.invoke(self.paid, expected=1)
        self.api.reset_mock()
        self.invoke(self.resume)
        self.api.assert_not_called()
        self.assertEqual((self.output / "final.luau").read_bytes(), b"return 'result'")

    def test_resume_rejects_mixed_inputs_before_network(self):
        self.source.write_text(
            "local function protected()\n"
            '    LPH_ATTRIBUTES(ENCRYPT("__KARTA_LPH_FUNC_KEY__", runtimeKey))\n'
            "    return 7\n"
            "end\n"
            "return protected()\n", encoding="utf-8")
        self.client.finish.side_effect = pack.LuraphError("timeout")
        self.invoke(self.paid, expected=1)
        self.api.reset_mock()
        for path, replacement in ((self.private / "prepared.luau", b"return true"),
                                  (self.output / "server_data.json", b'{"a":1}'),
                                  (self.private / "func_key.secret.txt", secrets.token_hex(32).encode())):
            original = path.read_bytes()
            path.write_bytes(replacement)
            self.invoke(self.resume, expected=1)
            path.write_bytes(original)
        self.api.assert_not_called()
        self.assertFalse((self.output / "final.luau").exists())

    def test_reject_download_echoing_key(self):
        self.client.finish.side_effect = lambda _, path: path.write_bytes(self.key.encode())
        self.invoke(self.paid, expected=1)
        self.assertFalse((self.output / "final.luau").exists())
        self.assertFalse(self.manifest()["obfuscated"])
        self.invoke(self.resume, expected=1)
        self.client.submit.assert_called_once()
