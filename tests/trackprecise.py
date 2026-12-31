"""Run the production LocalFX precise handler and the batch observer."""
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
source = (Path(sys.argv[2]) if len(sys.argv)>2 else root / "release").read_text(encoding="utf-8")
luau = sys.argv[1] if len(sys.argv) > 1 else "luau"

start = source.index("\t\tLocalFX = function(owner, effectName, effectData)")
end = source.index("\n\t\tClientCall = function(callName, callArg)", start)
handler = source[start:end]
assert handler.count("LocalFX = function") == 1

spec = (root / "tests/TrackPrecise.luau").read_text(encoding="utf-8")
marker = "-- INSERT LOCALFX\n"
assert spec.count(marker) == 1
spec = spec.replace(marker, handler + "\n")

abilities = source[
    source.index("-- BEGIN FARM ABILITY WINDOWS\n"):source.index("-- END FARM ABILITY WINDOWS")
]
emit = source[
    source.index("\t\t\tlocal function emit(name,data)"):source.index("\t\t\tfunction state.observeLob(data)")
]
observer = f"""
local calls = {{}}
local state = {{ability={{}},farmEpoch=1}}
local buffs = {{}}
local cfg = {{autofarm={{autoxflame=true}},convert={{}},rbc={{}}}}
local localPlayer = {{Character={{}}}}
local tokenFilter = {{LocalFX=function(_,name,data)
	calls[#calls+1] = {{name,data}}
end}}
{abilities}
{emit}
state.observeLocalFX("__Batch", {{
	{{"LocalTargetPracticeBeam",{{Action="Make",Player=localPlayer,ID=1,FEID=2}}}},
	{{"__Batch",{{{{"LocalTargetPracticeBeam",{{Action="Touch",ID=1}}}}}}}},
}})
assert(#calls == 0, "state observer must not duplicate the effect dispatcher")
calls = {{}}
emit("LocalTargetPracticeBeam", {{Action="Make",Player=localPlayer,ID=2,FEID=3}})
assert(#calls == 1 and calls[1][1] == "LocalTargetPracticeBeam" and calls[1][2].Action == "Make")
calls = {{}}
emit("__Batch", {{
	{{"LocalTargetPracticeBeam",{{Action="Make",Player=localPlayer,ID=3,FEID=4}}}},
	{{"__Batch",{{{{"LocalTargetPracticeBeam",{{Action="Touch",ID=3}}}}}}}},
}})
assert(#calls == 2, "batch must reach tokenFilter once per event")
assert(calls[1][1] == "LocalTargetPracticeBeam" and calls[1][2].Action == "Make")
assert(calls[2][1] == "LocalTargetPracticeBeam" and calls[2][2].Action == "Touch")
calls = {{}}
state.localFXTarget = function() end
emit("LocalTargetPracticeBeam", {{Action="Make",Player=localPlayer,ID=4,FEID=5}})
assert(#calls == 0, "the hook owns tokenFilter while it is installed")
state.localFXTarget = nil
local window = state.ability
cfg.autofarm.autoxflame = true
cfg.autofarm.trackprecise = true
state.observeLocalFX("__Batch", {{{{"X-Flame",{{Action="Use"}}}}}})
assert(window.xflameUntil > 0, "batch X-Flame must still open the window")
print("Track Precise observer dispatch passed")
"""

color = source[
    source.index("-- BEGIN PRECISE COLOR\n"):source.index("-- END PRECISE COLOR")
]
color_spec = (root / "tests/PreciseColor.luau").read_text(encoding="utf-8")
color_spec = color_spec.replace("-- INSERT COLOR\n", color + "\n")

routes = source[source.index("local function followPreciseRoute("):source.index("local function followMarks(")]
route_spec = """
local mark, touchedMarks, localPlayer = {Position={}}, {}, {}
local logger = {warn=function() end}
local deferred, timer, records, path
local tracked = {deferTarget=function(item) deferred=item end}
local state = {preciseRoute=function(_, _, mode) records=mode return path end}
local task = {delay=function(seconds, fn) assert(seconds==3) timer=fn end}
local function distanceTo() return 0 end
""" + routes + """
for _, dodge in ipairs({dodgePrecise, dodgeMarks}) do
    path, deferred, timer = nil, nil, nil
    assert(dodge(mark, {}) and records == (dodge == dodgeMarks))
    assert(deferred == mark and not touchedMarks[mark] and not timer, "failed route leaked a touch")
    path, deferred = {}, nil
    assert(dodge(mark, {}) and touchedMarks[mark] and not deferred)
    timer()
    assert(not touchedMarks[mark], "successful touch did not expire")
end
"""

def fragment(start, end):
    return source[source.index(start):source.index(end, source.index(start))]


groups = (root / "tests/PreciseGroups.luau").read_text(encoding="utf-8")
for marker, body in {
    "LOCALFX": handler,
    "COLOR": color,
    "CONVERT": fragment("function state.convertConflict(source)", "local function claim(run)"),
    "PASS": fragment("function state.checkFarmPass()", "setField = function(fieldName, reason)"),
    "PLANNER": fragment("function state.preciseInField(", "function state.releasePreciseSpeed("),
    "SELECTOR": fragment("local function eligible(opts,pos)", "-- BEGIN FLIGHT TIMING"),
    "LOB": fragment("function state.lobTarget(opts)", "function state.collectLob(item,opts)"),
    "SPECIAL": fragment("local function decide(name,fn,opts)", "\n\t\tend\n\t\t-- END FARM SPECIAL"),
    "PICK": fragment("pickTarget = function(opts)", "collectObject = function(object,"),
    "COLLECT": fragment("collectObject = function(object,", "local function waitUntilNear("),
    "FOLLOW": fragment("local function followMarks(", "-- BEGIN TRIANGULATE ROUTE"),
    "ROUTE": fragment("function state.preciseRoute(", "local function followPreciseRoute("),
    "DISPATCH": fragment("local function dispatchTarget(", 'if targetKind == "Shower" then') + "end",
}.items():
    anchor = f"-- INSERT {marker}\n"
    assert groups.count(anchor) == 1
    groups = groups.replace(anchor, body + "\n")


with tempfile.TemporaryDirectory() as tmp:
    directory = Path(tmp)
    for name, text in (
        ("TrackPrecise.luau", spec),
        ("TrackPreciseObserver.luau", observer),
        ("PreciseColor.luau", color_spec),
        ("PreciseRoutes.luau", route_spec),
        ("PreciseGroups.luau", groups),
    ):
        path = directory / name
        path.write_text(text, encoding="utf-8")
        subprocess.run([luau, str(path)], check=True, timeout=30)

print("Track Precise regression tests passed")
