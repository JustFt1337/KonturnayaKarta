"""Run deterministic flight tests with a Luau CLI, or print the Studio harness."""
from pathlib import Path
import subprocess
import sys
import tempfile
from textwrap import dedent

root = Path(__file__).resolve().parents[1]
src = (root / "release").read_text(encoding="utf8")


def block(a, b):
    i = src.index(a)
    return src[i:src.index(b, i)]


lob = (root / "KartaCore/studio/LobTracker.luau").read_text(encoding="utf8")
tracker = src[src.index("local newLobs=(function()"):]
assert dedent(tracker[tracker.index("\t\t\t\t\tlocal function finite(n)"):tracker.index("\n\n\n\t\t\tend)()")]) == dedent(
    lob[lob.index("\tlocal function finite(n)"):].rstrip())
timing = block("-- BEGIN FLIGHT TIMING", "-- END FLIGHT TIMING")
selection = block("function state.lobTarget(opts)", "local function puppy(opts)")
eligible = block("local function eligible(opts,pos)", "local function eligiblePrecise(")
if len(sys.argv) > 1:
    spec = (root / "tests/FlightTiming.luau").read_text(encoding="utf8")
    for marker, code in {
        "TRACKER": lob,
        "REGISTRY": block("local Registry = (function()", "local Lifecycle = (function()"),
        "MOTION": block("-- BEGIN FARM WALK", "threads.retire = function") + "end",
        "TIMING": eligible + timing + selection,
        "TOKENS": block("-- BEGIN TOKEN LIVENESS", "-- END TOKEN LIVENESS")
                  + block("local function tokenIconId(", "-- BEGIN PRECISE HOLD"),
        "PAIR": block("SameDrop = function(star,other,clock)", "ShowerBlocked = function("),
        "LOCALFX": block("LocalFX = function(owner, effectName, effectData)", "ClientCall = function(callName, callArg)"),
        "FEED": block("local function emit(name,data)", "\n\t\tend\n\t\t-- BEGIN FARM ABILITY WINDOWS"),
        "ROUNDKEY": block("RoundKey = function(value)", "ValidNumber = function(value)"),
        "RUNNING": block("RunningSnapshot = function(expected)", "QuitRound = function(expected)"),
        "CACHE": block("ChallengeSnapshot = function()", "MenuSnapshot = function(box)"),
        "TAKE": block("TakeShower = function()", "HasPrecise = function()"),
        "PURSUE": block("Pursue = function(options)", "FieldOptions = function("),
        "PASS": block("function state.checkFarmPass()", "setField = function(fieldName, reason)"),
        "SHOWERS": block("local function showers(opts)", "local petalReach = 2"),
        "PICK": block("pickTarget = function(opts)", "collectObject = function(object,"),
        "DISPATCH": block("local function dispatchTarget(options,measurement)", "walkPattern = function()"),
    }.items():
        spec = spec.replace("-- INSERT " + marker, code)
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "FlightTiming.luau"
        path.write_text(spec, encoding="utf8")
        subprocess.run([sys.argv[1], str(path)], check=True, timeout=15)
else:
    for name in ("PuffForecast", "LobTracker"):
        print("local " + name + "=(function()")
        print((root / f"KartaCore/studio/{name}.luau").read_text(encoding="utf8"))
        print("end)()")
    print("local state,availableFields={},{}\nlocal getFieldAt")
    print(block("getFieldAt = function(point)", "isPathClear = function"))
    print(block("function state.sporeField(point)", "-- BEGIN FARM PUFF FORECAST"))
    print(block("state.lobNames={", "local icons={}"))
    print("local function setup(workspace,RunService,TweenService,localPlayer,cfg,currentField)")
    print(eligible + timing + selection)
    print("return state.lobTarget end")
    print("local function receiver(decoder,cfg) local loaded=true")
    print(block("local function emit(name,data)", "function state.observeLob(data)"))
    print(block("local function receive(...)", 'connections:Add("flightFX"'))
    print("return receive end")
    print((root / "tests/Flights.luau").read_text(encoding="utf-8-sig"))
