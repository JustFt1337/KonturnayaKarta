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
        assert code in source
        prefix = "local Profiles = {Diagnostics = (function()\n" + code + "\nend)()}\n"
    else:
        assert f"local {module} = (function()\n{code}\nend)()" in body, module
    if module == "Registry":
        prefix += "local Registry = (function()\n" + code + "\nend)()\n"
for section in ("BINDING", "DEBUG"):
    code = source.split(f"-- BEGIN SERVICE {section}\n", 1)[1].split(f"-- END SERVICE {section}", 1)[0]
    body += f"\nlocal function bind{section}(api, RunService, localPlayer, ui, Debug)\n{code}\nend\n"
dirty = source.split("-- BEGIN BRIDGE DIRTY\n", 1)[1].split("-- END BRIDGE DIRTY", 1)[0]
body += "\nlocal function bridgeDirty(api, warn)\n" + dirty + "\nreturn dirty\nend\n"
spec = (root / "tests/LocalServices.luau").read_text(encoding="utf-8")
with tempfile.TemporaryDirectory() as tmp:
    path = Path(tmp) / "services.luau"
    path.write_text(prefix + body + "\n" + spec, encoding="utf-8")
    subprocess.run([sys.argv[1] if len(sys.argv)>1 else "luau", str(path)], check=True, timeout=30)
