"""Run the production Server Hop core with mocks and verify integration points."""
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
src = (root / "release").read_text(encoding="utf-8")


def between(start, end):
    assert src.count(start) == 1, start
    return src.split(start, 1)[1].split(end, 1)[0]


core = between("-- BEGIN SERVER HOP CORE\n", "-- END SERVER HOP CORE")
assert "state.serverHopActive" not in core, "Controller core must stay free of Roblox globals"
assert "TeleportService" not in core and "task.wait" not in core

spec = (root / "tests/ServerHop.luau").read_text(encoding="utf-8")
assert spec.count("-- INSERT CORE\n") == 1
with tempfile.TemporaryDirectory() as tmp:
    path = Path(tmp) / "serverhop.luau"
    path.write_text(spec.replace("-- INSERT CORE\n", core + "\n"), encoding="utf-8")
    subprocess.run(
        [sys.argv[1] if len(sys.argv) > 1 else "luau", str(path)],
        check=True,
        timeout=30,
    )

defaults = between("serverhop = {\n", "\t},\n\tstickbug = {")
for field in ("enabled = false", "waitforworld = true", "mindelay = 3", "maxfailures = 5",
              "avoidvisited = true", "resethistory = 50"):
    assert field in defaults, field
assert "sprout = { enabled = false }" in defaults
assert "vicious = { enabled = false }" in defaults
assert "windy = { enabled = false }" in defaults
assert "fireflies = { enabled = false, fieldsblacklist = false }" in defaults
assert '["serverhop.mindelay"] = {0, 120}' in src
assert '["serverhop.maxfailures"] = {1, 20}' in src
assert '["serverhop.resethistory"] = {0, 500}' in src

# Both gates must precede every executable action, irrespective of comments.
entry = between("local function v134()", "if cfg.beesmas.roboparty then")
guards = [line.split("--", 1)[0].strip() for line in entry.splitlines()]
assert [line for line in guards if line] == [
    "if state.convertRun then return end",
    "if state.serverHopActive then return end",
]
assert "if not state.stop and not state.fasttween and not state.serverHopActive then" in src
assert "and not state.serverHopActive\n\t\t\tand not (cfg.rbc.enabled" in src
assert "if settings and not gameGui.MinigameLayer.Visible and not state.serverHopActive then" in src
assert "if not state.stop and not state.retroOwner and not state.stopdig and not state.serverHopActive" in src
assert "and not (state.hubActive and state.hubActive()) then" in src
assert "if not state.stop and not state.fasttween and not state.serverHopActive and not state.retroOwner and not cfg.autofarm.enabled then" in src
assert "if state.serverHopActive then return end\n\t\t\t\t\tthreads:Add(\"face\"" in src
assert "state.serverHopActive = true" in src and "state.serverHopActive = nil" in src
assert "local only = state.serverHopAction" in src
assert src.count('allowed("') == 10
assert 'if allowed("vicious") and (combat.killvicious or only == "vicious") then' in src
assert 'if allowed("windy") and (combat.killwindy or only == "windy") then' in src
assert 'while (combat.killwindy or only == "windy") and k.Parent and field2 do' in src
assert "state.serverHopScanVicious" in src and "state.serverHopScanWindy" in src

assert "local function newTeleportFlow(env)" in src
assert 'local transferKey = env.transferField or "rbcTransfer"' in src
assert 'elseif route.kind == "job" then' in src
assert "function flow.rejoin(reason, selectedRoutes)" in src
assert "state.newTeleportFlow = newTeleportFlow" in src
assert "if state.serverHopTeleportFlow and state.serverHopTeleportFlow.onTeleportInitFailed" in src
assert "not state.serverHopTransfer and not state.serverHopActive" in src

assert "local function createServerHop(env)" in src
assert "function client:start()" in src and "function client:stop(reason)" in src
assert "function client:chooseServer(candidates, currentJob)" in src
assert "function client:chooseEvent(scan)" in src
assert "function client:run()" in src
assert "K.readServerHopSession" in src and "K.writeServerHopSession" in src and "K.clearServerHopSession" in src

icons = between("-- BEGIN SERVER HOP ICONS\n", "local okItems,items")
for name in ('sprout="Sprout"', 'vicious="Waxing Crescent Moon"', 'windy="Tornado"',
             'fireflies="Glowing Smile"'):
    assert name in icons, name
assert 'register("serverhop",key,iconOf(types[stickerName]))' in icons

for label in (
    "Enable Server Hop", "Wait For World Load", "Minimum Delay Between Hops (seconds)",
    "Maximum Consecutive Hop Failures", "Avoid Previously Visited Servers",
    "Reset Visited Server History After N Hops", "Diagnostics / Current State",
    "Sprout Hop", "Vicious Hop", "Windy Hop", "Fireflies Hop",
):
    assert f'"{label}"' in src or f"AddLabel(\"{label}\")" in src, label
for event in ("sprout", "vicious", "windy", "fireflies"):
    assert f'Image = "serverhop/{event}"' in src, event
for icon in ("Sprout", "Waxing Crescent Moon", "Tornado", "Glowing Smile"):
    assert f'Icon = "{icon}"' not in between("local sproutHop =", "local combat = controls.combat"), icon
# The Server Hop folder must be created beside the other Farming folders while
# the local `farming` handle is still in scope. The later UI block only uses
# the captured ServerHop handle.
assert "local patternFolder, faceFolder, Puffshrooms, followFolder, Badges, ServerHop" in src
assert 'ServerHop = farming.AddFolder("Server Hop", true)' in src
assert 'local ServerHop = farming.AddFolder("Server Hop", true)' not in src
assert 'state.serverHopDiagnostics = hopDebug.AddLabel' in src
assert 'ServerHop.Group("Event priority")' in src
for control in ("Sprout Allowed Fields", "Sprout Rarity", "Collect Sprout Loot",
                "Gifted Vicious Only", "Minimum Vicious Level", "Maximum Vicious Level",
                "Minimum Windy Level", "Maximum Windy Level", "Fireflies Allowed Fields"):
    assert f'"{control}"' in src, control

assert "d.image = o.Image" in src
assert "d.icon = o.Icon" in src
assert "if d.image or d.icon then" in src
ui_settings = (root / "KartaUI/src/Widgets.luau").read_text(encoding="utf-8")
ui_dist = (root / "KartaUI/dist/KartaUI.luau").read_text(encoding="utf-8")
ui_bridge = (root / "KartaUI/integration/Bridge.luau").read_text(encoding="utf-8")
assert "if d.image or d.icon then" in ui_settings and "if d.image or d.icon then" in ui_dist
assert "d.image = o.Image" in ui_bridge and "d.icon = o.Icon" in ui_bridge
ui_icons = (root / "KartaUI/src/Icons.luau").read_text(encoding="utf-8")
assert "Sprout =" in ui_icons and "Tornado =" in ui_icons
assert '"Waxing Crescent Moon"' in ui_icons and '"Glowing Smile"' in ui_icons
assert "state.serverHop" in src and "ScreenGui.Destroying" in src
assert "serverHop:shutdown()" in src
print("Server Hop integration and icon contracts OK")
