"""Replay mobile threats, timed saws, token selection and motion ownership offline."""
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
src = (root / "release").read_text(encoding="utf-8")
spec = (root / "tests/Evade.luau").read_text(encoding="utf-8")
for section, start, end in (
    ("PATH", "function state.avoidZone(", "randomFieldPosition = function("),
    ("CORNERS", "-- BEGIN TRIANGULATE ROUTE", "-- END TRIANGULATE ROUTE"),
    ("LIVENESS", "-- BEGIN TOKEN LIVENESS", "-- END TOKEN LIVENESS"),
    ("TOKENS", "function state.outsideLineup(", "local function nearest(opts, group)"),
    ("PRIORITY", "PriorityToken = function(options)", "PrepareShower = function("),
    ("PLANNER", 'Motion = setmetatable({},{__mode="k"})', "TakeShower = function()"),
    ("OPTIONS", "Avoid = function(avoidTable, startPosition,", "MaterialFlags = function("),
):
    assert src.count(start) == 1, start
    i = src.index(start)
    marker = "-- INSERT " + section
    assert spec.count(marker) == 1
    spec = spec.replace(marker, src[i:src.index(end, i)])

with tempfile.TemporaryDirectory() as tmp:
    path = Path(tmp) / "Evade.luau"
    path.write_text(spec, encoding="utf-8")
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "luau", str(path)], check=True, timeout=15)
