"""The generated Stage 1/Stage 2 pair stays tied to repository sources."""
import unittest
from pathlib import Path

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

    def test_stage1_is_an_autonomous_loader(self):
        source = self.stage1
        self.assertIn("localFirst = false", source)
        self.assertIn('local accountOrigin = "https://getkarta.store"', source)
        self.assertIn('local site = "https://getkarta.store"', source)
        self.assertIn("local _KKCrypto =", source)
        self.assertIn("local _KKAutoTamper =", source)
        self.assertIn("local _KKLoaderModule =", source)
        self.assertIn("chunk(kk, serverData, funcKey, watermarkId)", source)
        self.assertIn("buffer.fill(plain, 0, 0)", source)
        self.assertIn("LPH_OBFUSCATED", source)
        self.assertGreaterEqual(source.count("LPH_NO_VIRTUALIZE("), 2)
        self.assertNotIn("__KARTA_LPH_FUNC_KEY__", source)
        for forbidden in ("planterInfo", "rbcMasks", "ReplicatedStorage", "Paper Planter"):
            self.assertNotIn(forbidden, source)

    def test_stage2_hydrates_and_marks_luraph_blocks(self):
        source = self.stage2
        self.assertIn("local kk, serverData, funcKey, watermarkId = ...", source)
        self.assertIn("serverData.schemaVersion ~= 1", source)
        self.assertIn("local planterInfo = _kkHydrated.planterInfo", source)
        self.assertIn("local locations = _kkHydrated.locations", source)
        for name in sorted(PROFILE_LISTS):
            self.assertIn(f"Profiles.{name} = _kkHydrated.Profiles.{name}", source)
            self.assertNotIn(f"Profiles.{name} = {{", source)
        self.assertNotIn("local planterInfo = {", source)
        self.assertNotIn("local locations = {", source)
        self.assertIn("LPH_ENCFUNC(function()", source)
        self.assertIn('"__KARTA_LPH_FUNC_KEY__"', source)
        self.assertEqual(source.count("__KARTA_LPH_FUNC_KEY__"), 1)
        self.assertGreaterEqual(source.count("LPH_NO_VIRTUALIZE("), 8)
        self.assertIn("heartbeat:Connect(LPH_NO_VIRTUALIZE(", source)
        self.assertGreaterEqual(self.stats["hot_loops"], 8)

    def test_generated_stages_compile(self):
        compile_source(self.stage1)
        compile_source(self.stage2)


if __name__ == "__main__":
    unittest.main()
