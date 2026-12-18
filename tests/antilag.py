"""Compile only the isolated visual controller, binding and real local services."""
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
src = (root / "release").read_text(encoding="utf-8")
services = src.split("-- BEGIN LOCAL SERVICES\n", 1)[1].split("-- END LOCAL SERVICES", 1)[0]
controller = src.split("-- BEGIN ANTILAG CONTROLLER\n", 1)[1].split("-- END ANTILAG CONTROLLER", 1)[0]
binding = src.split("-- END ANTILAG CONTROLLER\n", 1)[1].split('antiLagFolder.AddSwitch("Destroy Decorations"', 1)[0]
# Run the destructive callback in isolation with a shop and one disposable prop.
decorations = src.split('antiLagFolder.AddSwitch("Destroy Decorations", ', 1)[1].split(', "antilag", "decorations")', 1)[0]
shop_test = """
do
    local removelinks = {}
    local buttons = {["Buy Pizza"]={Button={}}}
    local shop = {TycoonButtons=buttons}
    local world = {ClassicMinigame=shop, Campsite={}}
    function shop:Destroy() world.ClassicMinigame=nil end
    function world.Campsite:Destroy() world.Campsite=nil end
    local workspace = {}
    function workspace:FindFirstChild(name) return world[name] end
    function workspace:GetChildren() return {shop} end
    local toggle = """ + decorations + """
    toggle(true)
    assert(not world.Campsite, "Decoration cleanup did not run")
    assert(world.ClassicMinigame==shop and shop.TycoonButtons==buttons and buttons["Buy Pizza"].Button,
        "Destroy Decorations removed the Retro shop")
end
"""
# Include the actual registrations in the visual binding test.
recommended = 'antiLagFolder.AddButton("Enable Recommended", enableRecommended, 180)'
visual = 'Diagnostics.AddButton("Visual Status", showVisualStatus)'
assert src.count('"Enable Recommended"') == src.count('"Visual Status"') == 1
assert src.index('end, "antilag", "decorations")') < src.index(recommended)
assert src.split(recommended, 1)[1].lstrip().startswith("antiLagFolder.Toggle(")
assert src.index('debug_.AddFolder("Diagnostics")') < src.index(visual)
binding += "\n" + recommended + "\n" + visual + "\n"
diag = (root / "KartaCore/src/Diagnostics.luau").read_text(encoding="utf-8")
for forbidden in ("hookfunction", "workspace:GetDescendants", "env.world:GetDescendants", "queue.enqueue", "antiLagFolder.AddLabel", "Heartbeat:Wait", "pathLinks", "FireServer", "CanCollide"):
    assert forbidden not in controller + binding, forbidden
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
migration = src.split('local result = project(defaults,src,"cfg")',1)[1].split('local ranks = result.rbc',1)[0]
body += "local function migrate(old) local src,result={antilag=old},{antilag=table.clone(old)}\n" + migration + "\nreturn result.antilag end\n"
body += 'local Color3 = {fromRGB=function(r,g,b) return r..","..g..","..b end}\n'
body += shop_test + services + controller + spec.replace("-- BIND VISUALS", binding)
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
