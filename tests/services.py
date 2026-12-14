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
if "--studio" in sys.argv[1:]:
    studio = (root / "tests/RuntimeStudio.luau").read_text(encoding="utf-8")
    manager = source[source.index("threads.Add = function"):source.index("connections.Add = function")]
    print(prefix + body + "\n" + studio.replace("-- INSERT THREAD MANAGER", manager))
    sys.exit(0)
for section in ("BINDING", "DEBUG"):
    code = source.split(f"-- BEGIN SERVICE {section}\n", 1)[1].split(f"-- END SERVICE {section}", 1)[0]
    body += f"\nlocal function bind{section}(api, RunService, localPlayer, ui, Debug)\n{code}\nend\n"
dirty = source.split("-- BEGIN BRIDGE DIRTY\n", 1)[1].split("-- END BRIDGE DIRTY", 1)[0]
body += "\nlocal function bridgeDirty(api, warn)\n" + dirty + "\nreturn dirty\nend\n"
spec = (root / "tests/LocalServices.luau").read_text(encoding="utf-8")
if "--bench" in sys.argv[1:]:
    spec = (root / "tests/RuntimeBench.luau").read_text(encoding="utf-8")
elif "--soak" not in sys.argv[1:]:
    runtime = (root / "tests/Runtime.luau").read_text(encoding="utf-8")
    for section in ("FIELD SAMPLER", "BOSS SAMPLER"):
        snippet = source.split(f"-- BEGIN {section}\n", 1)[1].split(f"-- END {section}", 1)[0]
        runtime = runtime.replace(f"-- INSERT {section}", snippet)
    for name in ("Stats", "PlanterStats"):
        start = source.index(f'assert(ui.runtime.every("{name}"')
        end = source.index("end))", start) + len("end))")
        runtime = runtime.replace(f"-- INSERT {name}", source[start:end])
    assert source.count("ui.runtime.expire(") == 14
    for name in ("Stats", "PlanterStats", "Field Farming Stats", "Boss Stats"):
        assert f'threads:Add("{name}"' not in source
    spec += "\ndo\n" + runtime + "\nend\n"
    joint = (root / "tests/JointRuntime.luau").read_text(encoding="utf-8")
    for section in ("CHARACTER LIFETIME", "VISIBILITY LIFETIME", "CATALOG", "APPLICATION SHUTDOWN"):
        code = source.split(f"-- BEGIN {section}\n", 1)[1].split(f"-- END {section}", 1)[0]
        joint = joint.replace(f"-- {section}", code)
    managers = source[source.index("threads.Add = function"):source.index("local ui = {}")]
    spec += "\ndo\n" + joint.replace("-- MANAGERS", managers) + "\nend\n"
if "--soak" in sys.argv[1:]:
    assert body.count("q.frame(time)") == 1
    body = "local sampleIndex, frameTimes\n" + body.replace("q.frame(time)",
        "local t=os.clock() q.frame(time) if sampleIndex then frameTimes[sampleIndex]=(os.clock()-t)*1000 end")
    spec = (root / "tests/ServicesSoak.luau").read_text(encoding="utf-8")
with tempfile.TemporaryDirectory() as tmp:
    path = Path(tmp) / "services.luau"
    path.write_text(prefix + body + "\n" + spec, encoding="utf-8")
    subprocess.run([sys.argv[1] if len(sys.argv)>1 and sys.argv[1] != "--soak" else "luau", str(path)], check=True, timeout=30)

if not any(flag in sys.argv for flag in ("--bench", "--soak")):
    subprocess.run([sys.executable, str(root / "tests/reports.py"),
                    sys.argv[1] if len(sys.argv)>1 else "luau"], check=True)
    subprocess.run([sys.executable, str(root / "tests/passes.py"),
                    sys.argv[1] if len(sys.argv)>1 else "luau"], check=True)
