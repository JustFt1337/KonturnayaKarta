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
assert "state.observeLocalFX(effectName, effectData)" in section("LOCAL FX TRACKING")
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
    path.write_text("local Profiles = {Diagnostics=(function()\n" + diag + "\nend)()}\n" + spec, encoding="utf-8")
    subprocess.run([sys.argv[1] if len(sys.argv)>1 else "luau", str(path)], check=True, timeout=30)

    returns = (root / "tests/ReportReturns.luau").read_text(encoding="utf-8")
    wrapper = between("\t\tcollectTarget = function(options)\n", "\t\tfarmStep = function(options)")
    path.write_text(returns.replace("-- INSERT WRAPPER", wrapper), encoding="utf-8")
    subprocess.run([sys.argv[1] if len(sys.argv)>1 else "luau", str(path)], check=True, timeout=10)

    terminal = (root / "tests/TerminalStop.luau").read_text(encoding="utf-8")
    terminal = terminal.replace("-- INSERT OWNERS", section("FARM OWNERS"))
    path.write_text(terminal.replace("-- INSERT STOP", section("TERMINAL STOP")), encoding="utf-8")
    for test in (path, root / "tests/PreciseObserver.luau"):
        subprocess.run([sys.argv[1] if len(sys.argv)>1 else "luau", str(test)], check=True, timeout=15)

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
        if name == "Convert" and "-- BEGIN RETRO SWARM" in src:
            # Exercise the same session and clock as Convert, including the actual Retro pulse.
            retro = section("RETRO SWARM")
            assert retro.count('threads:Add("Retro Swarm"') == 1
            joint = (root / "tests/ConvertRetro.luau").read_text()
            spec += "\n" + joint.replace("-- INSERT ITEMS", section("RETRO ITEMS")).replace(
                "-- INSERT CONTROLLER", retro.split('threads:Add("Retro Swarm"', 1)[0])
        path.write_text(spec.replace("-- INSERT RELEASE", section(name.upper())))
        subprocess.run([sys.argv[1] if len(sys.argv)>1 else "luau", str(path)], check=True, timeout=30)

subprocess.run([sys.argv[1] if len(sys.argv)>1 else "luau",
                str(root / "tests/PuffForecastResearch.luau")], check=True, timeout=10)
