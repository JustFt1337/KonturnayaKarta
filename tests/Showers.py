"""Exercise the release's field star planner and movement loop with a virtual clock."""
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
src = (Path(sys.argv[2]) if len(sys.argv) > 2 else root / "release").read_text(encoding="utf-8")
spec = (root / "tests/Showers.luau").read_text(encoding="utf-8")
for key, start, end in (
    ("REGISTRY", "local Registry = (function()", "local Lifecycle = (function()"),
    ("MOTION", "-- BEGIN FARM WALK", "threads.retire = function"),
    ("MOVING", "Moving = function(lane)", "FieldAvoid = function("),
    ("HAZARDS", "LaneDistance = function(pos,lane,arrival)", "EdgeScore = function("),
    ("TIMING", "-- BEGIN FLIGHT TIMING", "-- END FLIGHT TIMING"),
):
    i = src.index(start)
    marker = "-- INSERT " + key
    assert spec.count(marker) == 1, key
    body = src[i:src.index(end, i)]
    spec = spec.replace(marker, body + ("end" if key == "MOTION" else ""))

with tempfile.TemporaryDirectory() as tmp:
    path = Path(tmp) / "Showers.luau"
    path.write_text(spec, encoding="utf-8")
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "luau", str(path)], check=True, timeout=15)
