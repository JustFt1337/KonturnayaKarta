"""Run production Mondo movement and Tunnel Bear dispatch against a virtual clock."""
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
src = (Path(sys.argv[2]) if len(sys.argv) > 2 else root / "release").read_text(encoding="utf-8")
spec = (root / "tests/BossCombat.luau").read_text(encoding="utf-8")
for name, start, end in (
    ("PATH", "function state.avoidZone(", "randomFieldPosition = function("),
    ("STEP", "-- BEGIN MONDO DODGE", "\n\t\tfarmFor = function("),
    ("MONDO", "function state.mondoReady(", "-- BEGIN SNAIL PATH"),
    ("OUTCOME", "function state.recordCombatOutcome(", "function state.fieldFight("),
    ("OWNER", "function state.bossAlive(", "function state.retireCombat("),
    ("RUN", "local function retryTunnel(", "-- One coroutine owns travel"),
    ("DISPATCH", "function state.bossPass(", "-- For mixed pairs"),
):
    i = src.index(start)
    marker = "-- INSERT " + name
    assert spec.count(marker) == 1, name
    spec = spec.replace(marker, src[i:src.index(end, i)])

with tempfile.TemporaryDirectory() as tmp:
    path = Path(tmp) / "BossCombat.luau"
    path.write_text(spec, encoding="utf-8")
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "luau", str(path)], check=True, timeout=15)
