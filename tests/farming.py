"""Run production Farming fragments with mock signals and a deterministic clock."""
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
src = (root / "release").read_text(encoding="utf-8")


def between(start, end):
    assert src.count(start) == 1, start
    return src.split(start, 1)[1].split(end, 1)[0]


def section(name):
    end = "-- END " + name
    assert src.count(end) == 1
    return between("-- BEGIN " + name + "\n", end)


membership = (root / "KartaCore/src/Membership.luau").read_text(encoding="utf-8")
embedded = membership.replace('local Lifecycle = require("./Lifecycle")\n\n', '').strip()
assert section("LOCAL SERVICES").count("local Membership = (function()\n" + embedded + "\nend)()") == 1
assert src.count("state.farmCore = farmCore") == 1
assert src.index("findMeteor, tokenFilter\n") < src.index("local function syncLocalFXTracking")
assert src.count("local watchBlooms, watchNpcBees, watchRbcMobs, findMeteor, tokenFilter") == 1
assert "pickBoostedField, tokenFilter" not in src
assert 'Minimum Time Left To Farm Precise (secs)", nil, 0, 60, "autofarm", "precisemin"' in src
assert 'Finish Precise Groups' in src and '"autofarm", "precisegroup"' in src
assert 'Bypass method' in src and '"autofarm", "precisemethod"' in src
assert 'Enable Precise Speed Limit' in src and '"autofarm", "preciselimitenabled"' in src
assert '"autofarm", "precisepace"' not in src
assert 'Precise Refresh (secs)' in src and '"autofarm", "preciserefresh"' in src
assert 'Precise Speed Limit' in src and '"vars", "precisespeedbonus"' in src
assert src.count("preciseMarkActive = state.canUsePreciseMark(opts, autofarm, precision)") == 1
assert 'local minimum = cfg.rbc.precisemin' in src
assert 'Minimum Scorching Tokens To Line Up", nil, 0, 29, "autofarm", "xflametokens"' in src
assert "tracked.sprouts" not in src and "state.followfield" not in src
assert 'connections:Add("movetofinished"' not in src
assert "threads.list[threadCount]" not in src
assert 'local options = state.chooseFarmField()' in src
assert 'tracked.closeSprouts()' in src
assert 'setField(field.Name, "Puffshrooms")' in src
assert 'setField(sproutField.Name, "Sprouts")' in src
assert 'setField(bestCandidate.field, "Boosters")' in src
assert src.count('Predict Puffshroom Spawns (Experimental)') == 1
assert "Generation" not in section("FARM PUFF FORECAST")
assert "Generation" not in (root / "KartaCore/studio/PuffForecast.luau").read_text(encoding="utf-8")
local_fx_tracking = section("LOCAL FX TRACKING")
assert "hookfunction" in local_fx_tracking
assert "restorefunction" in local_fx_tracking
assert "state.syncFlightFeed" in local_fx_tracking
assert "state.syncPreciseColor" in local_fx_tracking
assert "state.syncAbilityFeed" in local_fx_tracking
assert "state.observeLocalFX" in section("FARM ABILITY WINDOWS")
assert 'local smile = farmFolder.AddSwitch("Farm Smiley Tokens"' in src
assert 'local child = { ParentSwitch = smile }' in src
assert 'local requirements = { ParentSwitch = boosts }' in src
assert 'sproutFolder.AddSwitch("Plant Only (Alt Mode)"' in src and 'ParentSwitch = plant' in src

spec = (root / "tests/Farming.luau").read_text(encoding="utf-8")
for name in ("LOCAL SERVICES", "FARM WORLD", "PARTICLE EVENTS", "PRECISE HOLD", "FARM OVERLAP", "TOKEN SOURCE", "TOKEN INDEX", "FARM ENGINE", "FARM SPECIAL", "PUFF DECISION", "PUFF RUN", "FARM OWNERS", "FARM FIELD", "FARM PRECISION", "FARM LINEUP",
             "FARM ABILITY WINDOWS", "FARM PUFF FORECAST", "FARM SPRINKLERS", "FARM WALK", "SPROUT ADAPTER", "FARM OVERRIDES"):
    marker = "-- INSERT " + name + "\n"
    assert spec.count(marker) == 1
    spec = spec.replace(marker, section(name) + "\n")

assert src.count("return state.commonTarget(opts)") == 1
assert 'tracked.flames[k] = nil' not in src and "tracked.puffshrooms[" not in src
for key in ("smileyboosts", "smileymorph", "smileylove", "smileyfocus", "smileyredboost",
            "smileyblueboost", "smileyinspire", "smileymarks", "smileyduped", "precisemarkstand"):
    assert f'"autofarm", "{key}"' in src and f'{key} = ' in src
spec = spec.replace("-- INSERT EXPIRY", section("PRECISE EXPIRY"))
spec = spec.replace("-- INSERT FAST SWITCHES", between("local function fastSwitch(title,key,tooltip)", "detectedFolder.Toggle(true, true)"))
# The isolated spawn fixture uses a separate tracker from the field loop.
spawn_tracker = "local tracked = {tokens={},tokenlink={}}"
assert spec.count(spawn_tracker) == 1
spec = spec.replace(spawn_tracker, spawn_tracker + "\n" + section("TOKEN LIVENESS"))
spec = spec.replace("-- INSERT TOKEN SPAWN", between("TokenSpawn = function(tokenData)", "DupedTokenSpawn = function(owner, tokenData)"))
spec = spec.replace("-- INSERT DUPED FILTER", between('farmFolder.AddDropdown("Allowed Duped Tokens", dupedTokenIconIds, true, ', ', "autofarm", "dupedtokens", { Multiple = true, ItemIcons = catalog })'))
spec = spec.replace("-- INSERT LOOT PRIORITY", between("local applyLoot=", "local function projectRanks()"))
spec = spec.replace("-- INSERT PRIORITY", between("local applyAbilities=", "local applyLoot="))
spec = spec.replace("-- INSERT PICK", between("\t\tpickTarget = function(opts)", "\t\tcollectObject = function("))
spec = spec.replace("-- INSERT COLLECT", between("\t\tcollectObject = function(", "\t\tlocal function waitUntilNear("))
spec = spec.replace("-- INSERT DISPATCH", between("\t\tlocal function dispatchTarget(", "\t\tcollectTarget = function("))
# Frozen pickTarget body from feb6110d14a0d14bfa875652b1e010c31eb18a8b, LF.
legacy = (root / "tests/fixtures/pickTarget-feb6110.txt").read_text(encoding="utf-8")
entry = "for k in pairs(tracked.tokenlink) do"
parts = legacy.split(entry)
assert len(parts) == 13
legacy = parts[0] + "".join(f"route = {i}\n" + entry + body for i, body in enumerate(parts[1:], 1))
spec = spec.replace("-- INSERT LEGACY", legacy)
spec = spec.replace("-- INSERT PREVIOUS INDEX", (root / "tests/fixtures/token-index-5285764.txt").read_text(encoding="utf-8"))
spec = spec.replace("-- INSERT LOOP", between("\tlocal findSprout = tracked.chooseSprout", "\tlocal killCommando"))
spec = spec.replace("-- INSERT PROFILE", between("local previousSeason = K.season\n", "local ok,err = pcall(function()"))
spec = spec.replace("-- INSERT TOGGLE", between('sproutFolder.AddSwitch("Farm Sprouts", ', ', "sprouts", "enabled")'))
diag = (root / "KartaCore/src/Diagnostics.luau").read_text(encoding="utf-8")
with tempfile.TemporaryDirectory() as tmp:
    path = Path(tmp) / "farming.luau"
    rounds = (root / "tests/RBCRounds.luau").read_text(encoding="utf-8")
    for marker, start, end in (
        ("VELOCITY", "Velocity = function(key,p,v,now,ordinary)", "Sweep = function(body,"),
        ("BODY", "MobBody = function(model)", "FieldSpecies = {"),
        ("MOB", "Mob = function(kind, targetField, groups, preferred)", "DefaultMask = function("),
        ("PURSUE", "Pursue = function(options)", "FieldOptions = function("),
        ("STEP", "\n\t\tfarmStep = function(options)", "\n\t\tfarmFor = function("),
    ):
        rounds = rounds.replace("-- INSERT " + marker, between(start, end))
    rounds = rounds.replace("-- INSERT STOP IDLE", "function state.stopIdleMove(" + between(
        "function state.stopIdleMove(", "function state.cancelWalk("))
    rounds = rounds.replace("-- INSERT ROUND LOOP", "local function rbcAmuletCheck()" + between(
        "local function rbcAmuletCheck()", "local function findPartyMob("))
    rounds = rounds.replace("-- INSERT RANDOM", "randomFieldPosition = function(" + between(
        "randomFieldPosition = function(", "updateAvailableFields = function("))
    path.write_text(rounds, encoding="utf-8")
    subprocess.run([sys.argv[1] if len(sys.argv)>1 else "luau", str(path)], check=True, timeout=10)

    path.write_text("local Profiles = {Diagnostics=(function()\n" + diag + "\nend)()}\n" + spec, encoding="utf-8")
    subprocess.run([sys.argv[1] if len(sys.argv)>1 else "luau", str(path)], check=True, timeout=30)

    analytics = (root / "tests/ScorchAnalytics.luau").read_text(encoding="utf-8")
    path.write_text(analytics.replace("-- INSERT ANALYTICS", section("SCORCH ANALYTICS")), encoding="utf-8")
    subprocess.run([sys.argv[1] if len(sys.argv)>1 else "luau", str(path)], check=True, timeout=10)

    reports = (root / "tests/FarmReports.luau").read_text(encoding="utf-8")
    reports = reports.replace("-- INSERT FILES", section("FARM FILES"))
    reports = reports.replace("-- INSERT ANALYTICS", section("SCORCH ANALYTICS"))
    path.write_text(reports.replace("-- INSERT REPORTS", section("FARM REPORTS")), encoding="utf-8")
    subprocess.run([sys.argv[1] if len(sys.argv)>1 else "luau", str(path)], check=True, timeout=15)

    for name in ("Convert", "Face"):
        spec = (root / "tests" / (name + ".luau")).read_text()
        spec = spec.replace("-- INSERT FOLLOW", section("FARM FIELD"))
        spec = spec.replace("-- INSERT FLAME", section("FLAME REFRESH"))
        spec = spec.replace("-- INSERT LIVE FLAME", section("LIVE FLAME"))
        path.write_text(spec.replace("-- INSERT RELEASE", section(name.upper())))
        subprocess.run([sys.argv[1] if len(sys.argv)>1 else "luau", str(path)], check=True, timeout=30)

subprocess.run([sys.argv[1] if len(sys.argv)>1 else "luau",
                str(root / "tests/PuffForecastResearch.luau")], check=True, timeout=10)
