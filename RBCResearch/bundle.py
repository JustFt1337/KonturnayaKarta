"""Generate standalone local scripts from a fixed allowlist. No application or Atlas source."""
from pathlib import Path
import sys
import re

root = Path(__file__).resolve().parent
out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)

def wrap(name, source):
    return f"local {name}=(function()\n{source}\nend)()\n"

def module(name):
    source = (root / (name + ".luau")).read_text(encoding="utf-8")
    source = re.sub(r'require\(script\.Parent\.(Policy|Model|Demo)\)', r'\1', source)
    return wrap(name, source)

core = module("Policy") + module("Model")
(out / "Tests.luau").write_bytes((core + module("Demo") + module("Spec") + "return Spec()\n").encode())
if (root / "Demo.luau").exists():
    ui = (root.parent / "KartaUI/dist/KartaUI.luau").read_text(encoding="utf8")
    (out / "RBC.client.luau").write_bytes((wrap("UI",ui)+core+module("Demo")+"Demo(UI)\n").encode())
