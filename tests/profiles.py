"""Exercise only the pure data block. Never run release."""
from pathlib import Path
import json
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
source = (root / "release").read_text(encoding="utf-8")
body = source.split("-- BEGIN PROFILE DATA\n", 1)[1].split("-- END PROFILE DATA", 1)[0]
views = source.split("-- BEGIN PROFILE VIEWS\n", 1)[1].split("-- END PROFILE VIEWS", 1)[0]
spec_views = "local function renderers(E, panel, Enum)\n" + views + "\nend\n"
diagnostics = (root / "KartaCore/src/Diagnostics.luau").read_text(encoding="utf-8").strip()
assert diagnostics in body, "Refresh the embedded KartaCore Diagnostics module"
settings = (root / "KartaUI/src/Settings.luau").read_text(encoding="utf-8")
spec = (root / "tests/Profiles.luau").read_text(encoding="utf-8")
# Data literals only. Never execute the source of a preset.
def literal(value):
    if isinstance(value, list):
        value = dict(enumerate(value, 1))
    if isinstance(value, dict):
        return "{" + ",".join(f"[{literal(k)}]={literal(v)}" for k,v in value.items()) + "}"
    return json.dumps(value, ensure_ascii=False)

defaults = source.split("local PRECISE_METHOD_SPEED", 1)[1]
defaults = "local PRECISE_METHOD_SPEED" + defaults.split("local cache = {}", 1)[0]
presets = json.loads((root / "tests/fixtures/legacy-presets.json").read_text(encoding="utf-8"))
assert len(presets) >= 12
defaults += """
assert(cfg.vars.glidertweencover == false and cfg.vars.smartgliderdash == false)
assert(cfg.ant.waitforbees==false)
local function checkLegacy(input)
    local loaded=assert(Profiles.decode(cfg,function() return input end,"{}"))
    local settings={vars=table.clone(cfg.vars),ant=table.clone(cfg.ant)}
    Profiles.merge(settings,loaded)
    assert(settings.ant.waitforbees==false and (not input.ant or input.ant.waitforbees==nil))
    assert(settings.vars.glidertweencover==false and settings.vars.smartgliderdash==false)
    assert(not input.vars or input.vars.glidertweencover==nil and input.vars.smartgliderdash==nil)
end
assert(cfg.rbc.whirligig == false)
for _,enabled in {true,false} do
    local function profile() return {rbc={whirligig=enabled}} end
    local loaded=assert(Profiles.decode(cfg, profile, "{}"))
    assert(loaded.rbc.whirligig==enabled)
end
assert(not Profiles.decode(cfg,function() return {rbc={whirligig=1}} end,"{}"))
local old=assert(Profiles.decode(cfg,function() return {rbc={cogconvert=true}} end,"{}"))
local merged={rbc=table.clone(cfg.rbc)}
Profiles.merge(merged,old)
assert(merged.rbc.cogconvert and merged.rbc.whirligig==false)
assert(merged.rbc.combobeemode=="Off" and merged.rbc.combobeeprotect==3)
assert(merged.rbc.combobeeminround==1 and merged.rbc.combobeeupgradesonly==false)
assert(old.rbc.combobeemode==nil, "merge rewrote the original profile")
"""

cases = "\n".join("checkLegacy(" + literal(raw) + ")" for raw in presets.values())
with tempfile.TemporaryDirectory() as tmp:
    path = Path(tmp) / "profiles.luau"
    path.write_text(body + "\nlocal Settings = (function()\n" + settings + "\nend)()\n" + spec_views + spec + "\n" + defaults + cases, encoding="utf-8")
    subprocess.run([sys.argv[1] if len(sys.argv)>1 else "luau", str(path)], check=True, timeout=30)
    print(len(presets), "legacy profile fixtures OK")
