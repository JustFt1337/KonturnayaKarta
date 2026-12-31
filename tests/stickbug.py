"""Run production Stick Bug, NPC, reward, task and cleanup code under a virtual clock."""
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
src = (root / "release").read_text(encoding="utf-8")
spec = (root / "tests/StickBug.luau").read_text(encoding="utf-8")


def between(start, end):
    i = src.index(start)
    return src[i:src.index(end, i)]


for name in ("FARM OWNERS", "REWARD OFFERS", "MASK OWNERSHIP", "TOKEN SOURCE", "PARTICLE EVENTS", "TOKEN INDEX", "STICK BUG CHALLENGE"):
    marker = "-- INSERT " + name
    assert spec.count(marker) == 1
    spec = spec.replace(marker, between("-- BEGIN " + name + "\n", "-- END " + name))

for name, start, end in (
    ("COOLDOWN", 'local skipped = setmetatable({}, {__mode="k"})', "local slots, empty, closed ="),
    ("GROUND PICKER", "function state.outsideLineup(", "local function nearest(opts, group)"),
    ("SPEED", "function state.releasePreciseSpeed(", "-- END WALK SPEED OWNER"),
    ("ADAPTIVE", "local function adaptiveSpeed(base, bonus)", "function state.tweenVelocity()"),
    ("MOTION", "function state.withFieldMotion(fn, ...)", "threads.retire = function(worker, report)"),
    ("RETIRE", "threads.retire = function(worker, report)", "function state.walk("),
    ("FIND", "local function findMatch(list, text, byKey)", "local function formatNumber"),
    ("PASS", "function state.checkFarmPass()", "setField = function(fieldName"),
    ("CLICK", "input.clickButton = function(", "input.pressActivateButton = function("),
    ("INPUT", "input.open = function(", "input.handleShiftLock = function("),
    ("ALIVE", "local function alive(character)", "local function readBag()"),
    ("BOSSES", "local v127, v128, v129\n", "questData = {"),
    ("STOP", "function(stop)", ")\n\n\tHome.Toggle(true)"),
    ("SWITCH", "if state.resetStickBug then state.resetStickBug() end", "if state.retirePrecise then"),
):
    marker = "-- INSERT " + name
    assert spec.count(marker) == 1, name
    spec = spec.replace(marker, between(start, end))

# Log the actual selected group separately from incidental physical touches.
entry = "local function walkRing(run, ring, fieldName, current)"
assert spec.count(entry) == 1
spec = spec.replace(entry, entry + "\n table.insert(routes,ring)")
assert "-- INSERT " not in spec
assert 'threads:Add("stickbugfield"' not in src
assert "handleMondoChick" not in src
assert "state.stickBugWindowActive()" in between("v129 = function(options)", "local data = {}")
assert "state.stickBugWindowActive()" in between("autofarmLoop = function()", 'operation = "farm"')
gold = (root / "tests/RBCPriority.luau").read_text(encoding="utf-8")
for marker, start, end in (
    ("KEY", "RoundKey = function(value)", "ValidNumber = function(value)"),
    ("WINDOW", "GoldAllowed = function(settings, round)", "ResetChallenge = function("),
    ("BODY", "MobBody = function(model)", "NearField = function(p)"),
    ("FAST", "TakeShower = function()", "HasPrecise = function()"),
    ("HUNT", "GoldTarget = function(round, focus)", "DefaultMask = function("),
    ("ROUND", "local activeChallenge, _, currentRound = rbc.RunningSnapshot()", 'elseif between == "wait" then'),
    ("CONTROLLER", "local function rbcAmuletCheck()", "local function findPartyMob("),
):
    gold = gold.replace("-- INSERT " + marker, between(start, end))
assert "-- INSERT " not in gold
with tempfile.TemporaryDirectory() as tmp:
    path = Path(tmp) / "RBCPriority.luau"
    path.write_text(gold, encoding="utf-8")
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "luau", str(path)], check=True, timeout=10)
    path = Path(tmp) / "StickBug.luau"
    path.write_text(spec, encoding="utf-8")
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "luau", str(path)], check=True, timeout=30)
