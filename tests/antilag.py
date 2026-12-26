"""Compile only the isolated visual controller, binding and real local services."""
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
src = (root / "release").read_text(encoding="utf-8")
services = src.split("-- BEGIN LOCAL SERVICES\n", 1)[1].split("-- END LOCAL SERVICES", 1)[0]
controller = src.split("-- BEGIN ANTILAG CONTROLLER\n", 1)[1].split("-- END ANTILAG CONTROLLER", 1)[0]
binding = src.split("-- END ANTILAG CONTROLLER\n", 1)[1].split("antiLagFolder.Toggle(", 1)[0]
# Include the actual registrations in the visual binding test.
recommended = 'antiLagFolder.AddButton("Enable Recommended", enableRecommended, 180)'
visual = 'Diagnostics.AddButton("Visual Status", showVisualStatus)'
assert src.count('"Enable Recommended"') == src.count('"Visual Status"') == 1
assert binding.index('{"decorations","Hide Decorations"') < binding.index(recommended)
assert src.split(recommended, 1)[1].lstrip().startswith("antiLagFolder.Toggle(")
assert src.index('debug_.AddFolder("Diagnostics")') < src.index(visual)
binding += "\n" + visual + "\n"
diag = (root / "KartaCore/src/Diagnostics.luau").read_text(encoding="utf-8")
for forbidden in ("hookfunction", "workspace:GetDescendants", "env.world:GetDescendants", "queue.enqueue", "antiLagFolder.AddLabel", "Heartbeat:Wait", "pathLinks", "FireServer"):
    assert forbidden not in controller + binding, forbidden
assert 'if cfg.antilag.decorations then raycastParams.RespectCanCollide = true end' in src
# Only the decorations filter can change physics, through reversible writes.
scenery = controller.split('if k == "decorations" then', 1)[1].split('elseif k == "particles"', 1)[0]
assert (controller + binding).count("CanCollide") == 1
assert 'set(s, obj, "CanCollide", false)' in scenery
spec = (root / "tests/AntiLag.luau").read_text(encoding="utf-8")
assert spec.count("-- BIND VISUALS") == 1
world = src.split("-- BEGIN FARM WORLD", 1)[1].split("-- END FARM WORLD", 1)[0]
assert spec.count("-- INSERT FARM WORLD") == 1
spec = spec.replace("-- INSERT FARM WORLD", world)
body = "local Profiles = {Diagnostics=(function()\n" + diag + "\nend)()}\n"
body += "local UDim2 = {fromOffset=function(x,y) return {x,y} end}\n"
body += "local task={defer=function(fn)fn()end}\n"
for module in ("Bridge", "Views"):
    code = (root / f"KartaUI/integration/{module}.luau").read_text(encoding="utf-8")
    assert code.strip() in src, module
    body += f"local {module} = (function()\n{code}\nend)()\n"
settings = (root / "KartaUI/src/Settings.luau").read_text(encoding="utf-8")
body += "local Settings = (function()\n" + settings + "\nend)()\n"
migration = src[src.index("local visual = result.antilag"):src.index("local ranks = result.rbc")]
body += "local function migrate(old) local src,result={antilag=old},{antilag=table.clone(old)}\n" + migration + "\nreturn result.antilag end\n"
body += 'local Color3 = {fromRGB=function(r,g,b) return r..","..g..","..b end}\n'
body += services + controller + spec.replace("-- BIND VISUALS", binding)
# Optional benchmark. Only extract the old property loop from a trusted checkout.
if len(sys.argv) > 2:
    baseline = Path(sys.argv[2]).read_text(encoding="utf-8")
    loop = baseline.split('local destroyTexturesSwitch = antiLagFolder.AddSwitch', 1)[1]
    loop = loop[loop.index("for p, p in ipairs(workspace:GetDescendants())"):]
    loop = loop[:loop.index("cfg.antilag.textures = n")]
    body = body.replace("-- BASELINE LOOP", loop)
with tempfile.TemporaryDirectory() as tmp:
    path = Path(tmp) / "visuals.luau"
    path.write_text(body, encoding="utf-8")
    subprocess.run([sys.argv[1] if len(sys.argv)>1 else "luau", str(path)], check=True, timeout=60)
