"""Run the actual local service adapter without loading Roblox or executing release."""
from pathlib import Path
import re
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
source = (root / "release").read_text(encoding="utf-8")
body = source.split("-- BEGIN LOCAL SERVICES\n", 1)[1].split("-- END LOCAL SERVICES", 1)[0]
for module in ("Diagnostics", "Registry", "Lifecycle", "Scheduler"):
    code = (root / f"KartaCore/src/{module}.luau").read_text(encoding="utf-8").strip()
    code = re.sub(r'^local \w+ = require\("\./\w+"\)\n\n', '', code)
    if module == "Diagnostics":
        assert source.count(f"Profiles.Diagnostics = (function()\n{code}\nend)()") == 1, module
        prefix = "local Profiles = {Diagnostics = (function()\n" + code + "\nend)()}\n"
    else:
        assert body.count(f"local {module} = (function()\n{code}\nend)()") == 1, module
    if module == "Registry":
        prefix += "local Registry = (function()\n" + code + "\nend)()\n"
for section in ("BINDING", "DEBUG"):
    code = source.split(f"-- BEGIN SERVICE {section}\n", 1)[1].split(f"-- END SERVICE {section}", 1)[0]
    body += f"\nlocal function bind{section}(api, RunService, localPlayer, ui, Diagnostics)\n{code}\nend\n"
dirty = source.split("-- BEGIN BRIDGE DIRTY\n", 1)[1].split("-- END BRIDGE DIRTY", 1)[0]
body += "\nlocal function bridgeDirty(api, warn)\n" + dirty + "\nreturn dirty\nend\n"
spec = (root / "tests/LocalServices.luau").read_text(encoding="utf-8")
if "--soak" in sys.argv[1:]:
    assert body.count("q.frame(time)") == 1
    body = "local sampleIndex, frameTimes\n" + body.replace("q.frame(time)",
        "local t=os.clock() q.frame(time) if sampleIndex then frameTimes[sampleIndex]=(os.clock()-t)*1000 end")
    spec = (root / "tests/ServicesSoak.luau").read_text(encoding="utf-8")
host = (root / "KartaUI/integration/Host.luau").read_text(encoding="utf-8")
assert source.count(host) == 1, "Embedded KartaUI host is stale"
console = host.split("-- BEGIN LOCAL CONSOLE\n", 1)[1].split("-- END LOCAL CONSOLE", 1)[0]
assert ":Tooltip(" not in console
assert source.index('Debug.AddSwitch("Auto Rejoin"') < source.index('debug_.AddFolder("Diagnostics")')
with tempfile.TemporaryDirectory() as tmp:
    if "--soak" not in sys.argv:
        hud = (root / "KartaUI/src/Hud.luau").read_text(encoding="utf-8")
        boost = host.split("-- BEGIN BOOST HUD", 1)[1].split("-- END BOOST HUD", 1)[0]
        assert (root / "KartaUI/dist/KartaUI.luau").read_text(encoding="utf-8").strip() in source
        spec_hud = (root / "tests/Hud.luau").read_text(encoding="utf-8")
        path = Path(tmp) / "hud.luau"
        path.write_text(spec_hud.replace("-- HUD SOURCE", hud).replace("-- BOOST SOURCE", boost), encoding="utf-8")
        subprocess.run([sys.argv[1] if len(sys.argv)>1 else "luau", str(path)], check=True, timeout=30)
        live = (root / "KartaUI/integration/Boost.luau").read_text(encoding="utf-8")
        assert source.count(live.strip()) == 1
        fixtures = (root / "tests/ScorchAnalytics.luau").read_text(encoding="utf-8").split("-- INSERT ANALYTICS")[0]
        analytics = source.split("-- BEGIN SCORCH ANALYTICS")[1].split("-- END SCORCH ANALYTICS")[0]
        shell = spec_hud.split("local main,console,launcher")[0].replace("-- HUD SOURCE", hud).replace("-- BOOST SOURCE", boost)
        test = (root / "tests/BoostHelper.luau").read_text(encoding="utf-8").replace("-- LIVE SOURCE", live)
        widgets = (root / "KartaUI/src/Widgets.luau").read_text(encoding="utf-8")
        test = test.replace("-- SEGMENTS", widgets[widgets.index("function w:Segments"):widgets.index("function w:Action")])
        subprocess.run([sys.executable, "-B", str(root / "RedBoosting/embed_assist.py"), "--check"], check=True)
        entry = source.split("-- BEGIN RED MANUAL ASSIST", 1)[1].split("-- END RED MANUAL ASSIST", 1)[0]
        assist = (root / "tests/ManualAssist.luau").read_text(encoding="utf-8")
        harness = test.split("store.prefs.boostHelperV1=", 1)[0]
        path = Path(tmp) / "assist.luau"
        path.write_text(shell + fixtures + analytics + harness + assist.replace("-- ASSIST ENTRY", entry), encoding="utf-8")
        subprocess.run([sys.argv[1] if len(sys.argv)>1 else "luau", str(path)], check=True, timeout=30)
        extras = (root / "KartaUI/integration/BoostExtras.luau").read_text(encoding="utf-8")
        assert source.count(extras.strip()) == 1
        extra_test = (root / "tests/BoostExtras.luau").read_text(encoding="utf-8")
        test += "\n" + extra_test.replace("-- EXTRAS SOURCE", extras)
        tools = (root / "KartaUI/integration/BoostTools.luau").read_text(encoding="utf-8")
        assert source.count(tools.strip()) == 1
        tools_test = (root / "tests/BoostTools.luau").read_text(encoding="utf-8")
        bridge = source.split("-- BEGIN LIVE BOOST HELPER", 1)[1].split("tools=Tools,", 1)[1].split("extras=Extra,", 1)[0]
        test += "\n" + tools_test.replace("-- TOOLS SOURCE", tools).replace("-- MANUAL BRIDGE", bridge)
        path = Path(tmp) / "boost.luau"
        path.write_text(shell + fixtures + analytics + test, encoding="utf-8")
        subprocess.run([sys.argv[1] if len(sys.argv)>1 else "luau", str(path)], check=True, timeout=30)
        checks = (root / "tests/Console.luau").read_text(encoding="utf-8")
        path = Path(tmp) / "console.luau"
        path.write_text(checks.replace("-- CONSOLE SOURCE",console), encoding="utf-8")
        subprocess.run([sys.argv[1] if len(sys.argv)>1 else "luau", str(path)], check=True, timeout=30)
    path = Path(tmp) / "services.luau"
    path.write_text(prefix + body + "\n" + spec, encoding="utf-8")
    subprocess.run([sys.argv[1] if len(sys.argv)>1 and sys.argv[1] != "--soak" else "luau", str(path)], check=True, timeout=30)

if "--soak" not in sys.argv:
    subprocess.run([sys.executable, str(root / "tests" / "farming.py"),
                    sys.argv[1] if len(sys.argv) > 1 else "luau"], check=True, timeout=45)
