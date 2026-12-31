"""The generated Stage 1/Stage 2 pair stays tied to repository sources."""
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

from tools.build_pipeline import build_stages
from tools.build_pipeline.luau_cli import compile_source
from tools.build_pipeline.server_data import PROFILE_LISTS

REPO = Path(__file__).resolve().parents[3]


class StageTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.stage1, cls.stage2, cls.stats = build_stages.build()

    def test_tracked_outputs_match_sources(self):
        self.assertEqual((REPO / "stage1_loader.luau").read_text(encoding="utf-8"), self.stage1)
        self.assertEqual((REPO / "stage2_core.luau").read_text(encoding="utf-8"), self.stage2)

    def assert_v15_shims(self, source):
        for marker in ("LPH_ATTRIBUTES = __attribute", "ENCRYPT = __attribute",
                       "VM = __attribute", "NONE = __attribute", "PRESET = __attribute",
                       "FAST = __attribute", "ERROR_HANDLING = __attribute",
                       "OPTIMIZE = __attribute", "TRANSFORM = __attribute"):
            self.assertIn(marker, source)

    def test_stage1_is_an_autonomous_loader(self):
        source = self.stage1
        self.assert_v15_shims(source)
        self.assertIn("localFirst = false", source)
        self.assertIn('local accountOrigin = "https://getkarta.store"', source)
        self.assertIn('local site = "https://getkarta.store"', source)
        self.assertIn("local _KKCrypto =", source)
        self.assertIn("local _KKAutoTamper =", source)
        self.assertIn("local _KKLoaderModule =", source)
        self.assertIn("chunk(kk, serverData, funcKey, watermarkId)", source)
        self.assertIn("buffer.fill(plain, 0, 0)", source)
        self.assertIn("LPH_OBFUSCATED", source)
        self.assertGreaterEqual(source.count("LPH_ATTRIBUTES(VM(NONE))"), 2)
        self.assertNotIn("LPH_NO_VIRTUALIZE", source)
        self.assertNotIn("LPH_ENCFUNC", source)
        self.assertNotIn("__KARTA_LPH_FUNC_KEY__", source)
        for forbidden in ("planterInfo", "rbcMasks", "ReplicatedStorage", "Paper Planter"):
            self.assertNotIn(forbidden, source)

    def test_stage2_hydrates_and_marks_luraph_blocks(self):
        source = self.stage2
        self.assert_v15_shims(source)
        self.assertIn("local kk, serverData, funcKey, watermarkId = ...", source)
        self.assertIn("serverData.schemaVersion ~= 1", source)
        self.assertIn("local planterInfo = _kkHydrated.planterInfo", source)
        self.assertIn("local locations = _kkHydrated.locations", source)
        for name in sorted(PROFILE_LISTS):
            self.assertIn(f"Profiles.{name} = _kkHydrated.Profiles.{name}", source)
            self.assertNotIn(f"Profiles.{name} = {{", source)
        self.assertNotIn("local planterInfo = {", source)
        self.assertNotIn("local locations = {", source)
        self.assertIn('LPH_ATTRIBUTES(ENCRYPT("__KARTA_LPH_FUNC_KEY__", funcKey))', source)
        self.assertIn('"__KARTA_LPH_FUNC_KEY__"', source)
        self.assertEqual(source.count("__KARTA_LPH_FUNC_KEY__"), 1)
        self.assertGreaterEqual(source.count("LPH_ATTRIBUTES(VM(NONE))"), 8)
        self.assertNotIn("LPH_NO_VIRTUALIZE", source)
        self.assertNotIn("LPH_ENCFUNC", source)
        self.assertGreaterEqual(self.stats["hot_loops"], 8)
        self.assertGreaterEqual(source.count("LPH_ATTRIBUTES(VM(NONE))"), 60)
        self.assertGreaterEqual(self.stats["stage2_hot_function_count"], 50)
        for name in ("chooseTokens", "tracked.syncTokens", "findPath",
                     "state.preciseRoute", "refreshTile", "kuRefreshDetails"):
            self.assertIn(name, self.stats["stage2_hot_functions"])
        self.assertIn("local function _kkYield()", source)
        self.assertIn('type(task) == "table" and type(task.wait) == "function"', source)
        self.assertGreaterEqual(self.stats["stage2_startup_yields"], 4)

    def test_generated_stages_compile(self):
        compile_source(self.stage1)
        compile_source(self.stage2)

    def test_v15_shims_execute_without_obfuscation(self):
        key = "a" * 64
        program = (
            build_stages.MACRO_SDK
            + "\nlocal function critical()\n"
            + f'    LPH_ATTRIBUTES(ENCRYPT("{key}", "{key}"))\n'
            + "    return true\nend\n"
            + "local function hot()\n"
            + "    LPH_ATTRIBUTES(VM(NONE), PRESET(FAST), ERROR_HANDLING(false), OPTIMIZE(2))\n"
            + "    return true\nend\n"
            + "assert(critical() and hot())\nreturn true\n"
        )
        luau = shutil.which("luau")
        self.assertIsNotNone(luau)
        with tempfile.TemporaryDirectory() as temporary:
            path = Path(temporary) / "shim.luau"
            path.write_text(program, encoding="utf-8")
            result = subprocess.run([luau, str(path)], capture_output=True, text=True, timeout=30)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stderr, "")


if __name__ == "__main__":
    unittest.main()
