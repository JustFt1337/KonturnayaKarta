"""Run production movement, target selection and glider logic with a simulated Controls listener."""
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
src = (Path(sys.argv[2]) if len(sys.argv)>2 else root / "release").read_text(encoding="utf-8")
spec = (root / "tests/Glider.luau").read_text(encoding="utf-8")

align_start = src.index("function state.alignMotion(request")
align = src[align_start:src.index("\n\ttweenTo = function(position2", align_start)]
cover_start = align.index("if cover then")
cover_end = align.index("\n\t\telse", cover_start)
cover = align[cover_start:cover_end]
assert "ChangeState(Enum.HumanoidStateType.Physics)" not in cover
assert "HumanoidStateType.Freefall" in cover
assert "request.gliderCover" in align

for key, start, end in (
    ("REGISTRY", "local Registry = (function()", "local Lifecycle = (function()"),
    ("MOTION", "-- BEGIN FARM WALK", "-- END FARM WALK"),
    ("CONTROLLER", "-- BEGIN GLIDER CONTROLLER", "-- END GLIDER CONTROLLER"),
    ("TWEEN", "tweenTo = function(position2, gentle, skipCaveCheck, approach)", "local function travelTo("),
    ("PATH", "function state.avoidZone(", "randomFieldPosition = function("),
    ("PLANNER", "function state.preciseInField(", "function state.releasePreciseSpeed("),
    ("MOVING", "Moving = function(lane)", "FieldAvoid = function(avoid,lanes,height)"),
    ("ESCAPE", "LaneDistance = function(pos,lane,arrival)", "TakeShower = function()"),
    ("COCONUT", "function tracked.coconutRemaining(", "function tracked.comboSnapshot()"),
    ("AGE", "-- BEGIN FLIGHT TIMING", "-- END FLIGHT TIMING"),
    ("LIVENESS", "-- BEGIN TOKEN LIVENESS", "-- END TOKEN LIVENESS"),
    ("DEADLINES", "local function tokenDeadlines(", "local function nearest(opts, group)"),
    ("TOKEN", "local function tokenIconId(", "-- BEGIN PRECISE HOLD"),
    ("COLLECT", "collectObject = function(object,", "local function waitUntilNear("),
    ("FOLLOW", "local function followMarks(", "-- BEGIN TRIANGULATE ROUTE"),
    ("SHOWERS", "local function showers(opts)", "local petalReach = 2"),
    ("COCOS", "local function coconuts(opts)", "local function bloom(opts)"),
    ("COMBO", "local function combo(opts)", "local function precise(opts,continuation)"),
    ("DISPATCH", "local function dispatchTarget(options,measurement)", 'if targetKind == "X-Flame" then'),
):
    marker = "-- INSERT " + key + "\n"
    assert spec.count(marker) == src.count(start) == 1, key
    i = src.index(start)
    spec = spec.replace(marker, src[i:src.index(end, i)] + "\n")

align_function = align.replace("function state.alignMotion(request", "function productionAlignMotion(request", 1)
assert spec.count("-- INSERT ALIGN\n") == 1
spec = spec.replace("-- INSERT ALIGN\n", align_function + "\n")

with tempfile.TemporaryDirectory() as tmp:
    path = Path(tmp) / "Glider.luau"
    path.write_text(spec, encoding="utf-8")
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "luau", str(path)], check=True, timeout=30)
