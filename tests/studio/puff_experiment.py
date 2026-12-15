"""Print a detached Studio fixture. Supply your own Michael Swarm PuffshroomManager export."""
from pathlib import Path
import sys

root = Path(__file__).resolve().parents[2]
def read(name):
    return (root / name).read_text(encoding="utf-8")

manager = Path(sys.argv[1]).read_text(encoding="utf-8").splitlines()
def lines(first, last):
    return "\n".join(manager[first-1:last]) + "\n"

# Fail on source drift. Review the selected sections before running in Studio.
assert "local function spawnSpores" in lines(1016,1016)
assert "model:PivotTo" in lines(1148,1148)
for name in ("Registry", "Lifecycle", "Membership"):
    body = read("KartaCore/src/" + name + ".luau")
    body = body.replace('local Registry = require("./Registry")', '').replace('local Lifecycle = require("./Lifecycle")', '')
    print("local " + name + "=(function()\n" + body + "\nend)()")
print("""local state={farmCore={Registry=Registry,Membership=Membership},farmEpoch=1}
local tracked={}
local workspace=Instance.new("Folder")
local h=Instance.new("Folder",workspace) h.Name="Happenings"
local folder=Instance.new("Folder",h) folder.Name="Puffshrooms" """)
print(read("release").split("-- BEGIN FARM WORLD\n")[1].split("-- END FARM WORLD")[0])
print(lines(24,24), lines(29,31), lines(513,571), lines(969,974))
print(read("tests/studio/PuffExperiment.luau.in")
      .replace("-- ADAPTER", (root / "KartaCore/studio/MichaelSwarm.luau").read_text(encoding="utf-8").replace(
    "require(script.Parent.PuffForecast)", "(function()\n" + (root / "KartaCore/studio/PuffForecast.luau").read_text(encoding="utf-8") + "\nend)()"))
      .replace("-- GEOMETRY", lines(1141,1148))
      .replace("-- SPAWN", lines(1016,1063)))
