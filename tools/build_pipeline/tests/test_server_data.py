"""Catalog projection tests. Inputs are inspected as text, never executed."""

import json
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

from tools.build_pipeline.luau_lexer import tokenize
from tools.build_pipeline.server_data import PROFILE_LISTS, encode_server_data, extract_server_data


def _literal(value):
    """Only literal JSON primitives, records and arrays from the local test fixture."""
    if isinstance(value, list):
        return "{" + ",".join(map(_literal, value)) + "}"
    if isinstance(value, dict):
        return "{" + ",".join(f"[{_literal(k)}]={_literal(v)}" for k, v in value.items()) + "}"
    return json.dumps(value, ensure_ascii=False, allow_nan=False)


class CatalogTests(unittest.TestCase):
    def test_empty_catalogs_include_numeric_schema(self):
        self.assertEqual(encode_server_data(extract_server_data("")), b'{"schemaVersion":1}')
        self.assertEqual(extract_server_data("local locations = {}"), {"schemaVersion": 1, "locations": {}})

    def test_static_tables_and_lists(self):
        src = r'''
            local planterInfo = {
                ["Example"] = 1_000, timers = {}, enabled = true,
                nested = { ["mixed case"] = { "A\032B"; [=[beta]=]; false, 0x2a; 0b110, }, },
            }
            local locations = { blender = { Oil = true }, A = Vector3.new(-4, .5, 1e2) }
            local Profiles = { lobNames = { 'A', 'B' } }
            Profiles.speedMethods = { "Flat" }
            Profiles.rbcMasks = {}
            Profiles.unrelated = request()
            planterInfo.timers = K.timers
            local function view()
                local Profiles = api.env.profiles
                return Profiles.lobNames
            end
        '''
        expected = {
            "schemaVersion": 1,
            "planterInfo": {"Example": 1000, "enabled": True,
                            "nested": {"mixed case": ["A B", "beta", False, 42, 6]}},
            "locations": {"blender": {"Oil": True}, "A": [-4, 0.5, 100.0]},
            "Profiles": {"lobNames": ["A", "B"], "speedMethods": ["Flat"], "rbcMasks": []},
        }
        self.assertEqual(extract_server_data(src), expected)
        self.assertEqual(extract_server_data(src, tokens=tokenize(src)), expected)

    def test_skip_comments_text_interpolations_and_unrelated_paths(self):
        src = '''
            -- local locations = { fake = true }
            --[=[ Profiles.rbcTools = {"X"} ]=]
            local x = [[local planterInfo = { secret = "ignored" }]]
            local message = `{(function() local locations = { test = 0 } return 0 end)()}`
            unrelated.Profiles.rbcMasks = {"X"}
            local cfg = { locations = {}, planterInfo = {} }
            local settings = getSettings()
        '''
        self.assertEqual(extract_server_data(src), {"schemaVersion": 1})

    def test_fail_closed_on_computed_or_ambiguous_values(self):
        for src in (
            "local locations = fetch()",
            "local locations = { pair = Vector3.new(0, getX(), 1) }",
            "local locations = { value = Vector3.new(0, 1) }",
            "local locations = { field = string.format('bad') }",
            "local locations = { a = 1, b = 1 + 1 }",
            "local locations = {} or other",
            "local locations = {} local locations = {}",
            'local planterInfo = { [name] = 100 }',
            'local planterInfo = { a = true, ["a"] = false }',
            'local planterInfo = { a = 0, "mixed" }',
            'local planterInfo = { x = 1e309 }',
            'local planterInfo = { x = 9007199254740993 }',
            'local planterInfo = { x = `{1}` }',
            'local planterInfo = { x = {"a"}',
            'Profiles.rbcTools = {"X"} Profiles.rbcTools = {"Y"}',
            'Profiles.rbcTools = {"X", false}',
            'Profiles.lobNames = { "X" .. dynamic }',
            'local Profiles = {speedMethods={"X"}} Profiles.speedMethods = {}',
        ):
            with self.subTest(case=src):
                with self.assertRaises(ValueError):
                    extract_server_data(src)

    def test_utf8_contract(self):
        sample = {"x": "é" * 4092}
        raw = encode_server_data(sample)
        self.assertEqual(len(raw), 8192)
        self.assertEqual(json.loads(raw), sample)
        self.assertFalse(raw.endswith(b"\n"))
        with self.assertRaisesRegex(ValueError, "8193 bytes"):
            encode_server_data({"x": sample["x"] + "!"})
        with self.assertRaisesRegex(ValueError, "8192"):
            extract_server_data('local planterInfo = { x = "' + ("é" * 4096) + '" }')
        for data in ([], {"x": float("inf")}, {"x": float("nan")}, {"x": "\udcff"},
                     {"x": [{1: "A", "1": "B"}]}):
            with self.assertRaises(ValueError):
                encode_server_data(data)

    def test_real_catalogs_fit_server_contract(self):
        root = Path(__file__).resolve().parents[3]
        data = extract_server_data((root / "release").read_text(encoding="utf-8"))
        self.assertEqual(set(data), {"schemaVersion", "planterInfo", "locations", "Profiles"})
        self.assertIs(type(data["schemaVersion"]), int)
        self.assertEqual(data["schemaVersion"], 1)
        self.assertNotIn("timers", data["planterInfo"])
        self.assertEqual(len(data["planterInfo"]["planters"]), 14)
        self.assertEqual(len(data["locations"]["blender"]), 20)
        coords = [p for k, p in data["locations"].items() if k != "blender"]
        self.assertEqual(len(coords), 16)
        self.assertTrue(all(isinstance(x, list) and len(x) == 3 for x in coords))
        self.assertEqual(set(data["Profiles"]), PROFILE_LISTS)
        self.assertEqual(sum(map(len, data["Profiles"].values())), 32)
        raw = encode_server_data(data)
        self.assertLessEqual(len(raw), 8192)
        self.assertEqual(json.loads(raw), data)
        # Test the decoded catalog in a standalone Luau VM, never the game script.
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            shutil.copyfile(root / "KartaConfig/ServerData.luau", folder / "ServerData.luau")
            shutil.copyfile(root / "tests/ServerData.luau", folder / "spec.luau")
            fixture = _literal(json.loads(raw))
            (folder / "test.luau").write_text(
                'local check = require("./spec")\n'
                'check(require("./ServerData"), ' + fixture + ')\n', encoding="utf-8")
            subprocess.run(["luau", "test.luau"], cwd=folder, timeout=30, check=True)


if __name__ == "__main__":
    unittest.main()
