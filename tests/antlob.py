"""Exercise the production Ant Challenge Lob selector and motion with the Luau CLI."""
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
src = (root / "release").read_text(encoding="utf-8")
spec = (root / "tests/AntLob.luau").read_text(encoding="utf-8")


def block(start, end):
    assert src.count(start) == 1, start
    i = src.index(start)
    return src[i:src.index(end, i)]


for key, code in {
    "TRACKER": (root / "KartaCore/studio/LobTracker.luau").read_text(encoding="utf-8"),
    "REGISTRY": block("local Registry = (function()", "local Lifecycle = (function()"),
    "MOTION": block("-- BEGIN FARM WALK", "-- END FARM WALK"),
    "PASS": block("function state.checkFarmPass()", "setField = function(fieldName, reason)"),
    "PATH": block("function state.avoidZone(", "randomFieldPosition = function("),
    "PLANNER": block('Motion = setmetatable({},{__mode="k"})', "TakeShower = function()"),
    "OBSERVE": block("function state.observeLob(data)", "function state.syncFlightFeed(notify)"),
    "ANT": block("-- BEGIN ANT LANES", "-- END ANT LANES"),
    "ELIGIBLE": block("function state.outsideLineup(", "local function allowed(opts,pos,range)")
    + block("local function eligible(opts,pos)", "local function eligiblePrecise("),
    "TIMING": block("-- BEGIN FLIGHT TIMING", "-- END FLIGHT TIMING"),
    "SELECTION": block("function state.lobTarget(opts)", "local function puppy(opts)"),
    "SPECIAL": "do\n" + block("local function decide(name,fn,opts)", "-- END FARM SPECIAL"),
    "TOKENS": block("-- BEGIN TOKEN LIVENESS", "-- END TOKEN LIVENESS")
              + block("local function tokenIconId(", "-- BEGIN PRECISE HOLD"),
    "PICK": block("pickTarget = function(opts)", "collectObject = function(object,"),
    "DISPATCH": block("local function dispatchTarget(options,measurement)", "farmStep = function(options)"),
    "INVENTORY": block("inventory.Fetch = function(owner)", "inventory.Use = function(owner,"),
    "CHALLENGE": block("-- BEGIN ANT START", "windShrine = function(forcedItem, forcedAmount)"),
}.items():
    marker = "-- INSERT " + key
    assert spec.count(marker) == 1, key
    spec = spec.replace(marker, code)

start = (root / "tests/AntStart.luau").read_text(encoding="utf-8")
start = start.replace("-- INSERT FLOWERS", block("watchFlowers = function(enable)", "watchBlooms = function(enable)"))
start = start.replace("-- INSERT CHARACTER", block("local function bindCharacter(character)", 'connections:Add("char", localPlayer.CharacterAdded:Connect(bindCharacter))'))
start = start.replace("-- INSERT CHALLENGE", block("-- BEGIN ANT START", "windShrine = function(forcedItem, forcedAmount)"))
with tempfile.TemporaryDirectory() as tmp:
    for name, script in [("AntLob", spec), ("AntStart", start)]:
        path = Path(tmp) / (name + ".luau")
        path.write_text(script, encoding="utf-8")
        subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "luau", str(path)], check=True, timeout=15)
