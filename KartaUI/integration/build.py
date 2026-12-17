"""Compose a single release from the reviewed base. No game code is executed."""
from pathlib import Path
import subprocess, sys, re

here = Path(__file__).resolve().parent
repo = here.parents[1]
base = "56b2c9ef26b5ce0da4616623986c84acd2127ca1"
original = subprocess.check_output(["git","show",base+":release"],cwd=repo).decode()
lines = original.splitlines(keepends=True)
assert len(lines) == 67991 and "controls = {" in lines[5067]

def part(a,b):
    return "".join(lines[a-1:b])
def inline(name,path):
    return "local "+name+" = (function()\n"+path.read_text(encoding="utf8")+"\nend)()\n"

subprocess.run([sys.executable,here.parent/"build.py"],check=True)
bundle = inline("UI",here.parent/"dist/KartaUI.luau")
for name in ("Bridge","Editors","Views","Host"):
    bundle += inline(name,here/(name+".luau"))

guard = part(2786,2797).replace("not isOn and options", "options").replace("options.Bee and", "not init and options.Bee and")
guard = re.sub(r'ui.Notify\(text, ("[^"]+")\)',lambda m:"return "+m[1]+(", true" if "Tween" in m[1] or "hooking" in m[1] else ""),guard)
glue = """
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local manifest = {}
local function register(kind, name, uri)
    local id = uri and (uri:match("^rbxassetid://(%d+)$") or uri:match("^https?://www%.roblox%.com/asset/%?id=(%d+)$"))
    if id then manifest[kind.."/"..name] = {id="rbxassetid://"..id} end
end
for n,id in fieldImages do register("field",n,id) end
for n,id in planterImages do register("planter",n,id) end
register("stamp","Sunflower Field","rbxassetid://15617806418")
register("stamp","Stump Field","rbxassetid://15617805381")
register("stamp","Strawberry Field","rbxassetid://15617805499")
register("stamp","Spider Field","rbxassetid://15617805611")
register("stamp","Rose Field","rbxassetid://15617805712")
register("stamp","Pumpkin Patch","rbxassetid://15617805864")
register("stamp","Pineapple Patch","rbxassetid://15617805930")
register("stamp","Pine Tree Forest","rbxassetid://15617805993")
register("stamp","Pepper Patch","rbxassetid://15617806096")
register("stamp","Mushroom Field","rbxassetid://15617806189")
register("stamp","Mountain Top Field","rbxassetid://15617806273")
register("stamp","Clover Field","rbxassetid://15617806641")
register("stamp","Cactus Field","rbxassetid://15617806727")
register("stamp","Blue Flower Field","rbxassetid://15617806925")
register("stamp","Bamboo Field","rbxassetid://15617807109")
register("stamp","Dandelion Field","rbxassetid://15617826387")
register("stamp","Coconut Field","rbxassetid://15617838168")
register("nectar","Comforting","rbxassetid://8137322789")
register("nectar","Invigorating","rbxassetid://8137321630")
register("nectar","Motivating","rbxassetid://8137317537")
register("nectar","Refreshing","rbxassetid://8137318809")
register("nectar","Satisfying","rbxassetid://8137320184")
-- NectarTypes supplies white textures and a separate buff color.
for name, tint in pairs({
    Refreshing = Color3.fromRGB(172, 255, 167),
    Invigorating = Color3.fromRGB(255, 128, 116),
    Motivating = Color3.fromRGB(210, 178, 255),
    Satisfying = Color3.fromRGB(255, 217, 238),
    Comforting = Color3.fromRGB(180, 225, 255),
}) do
    local spec = manifest["nectar/"..name]
    spec.mask, spec.tint = true, tint
end
local models = ReplicatedStorage:FindFirstChild("BeeModels")
if models then
    for _,model in models:GetChildren() do
        local face = model:FindFirstChild("FaceTexture")
        if face and face:IsA("Decal") then register("bee",model.Name,face.Texture) end
    end
end
local function image(kind,name)
    local key = kind.."/"..tostring(name)
    if manifest[key] then return key end
end
local function hive()
    local rows = {}
    local cells = state.hive and state.hive:FindFirstChild("Cells")
    for x=1,5 do
        for y=1,10 do
            local id = x..","..y
            local cell = cells and cells:FindFirstChild("C"..id)
            local item = {id=id,name=id,empty=true}
            if cell and cell:FindFirstChild("Faceplate") and cell:FindFirstChild("CellType") then
                item.empty=false
                item.name=cell.CellType.Value:gsub("Bee","")
                item.alt=item.name:sub(1,3)
                item.image=image("bee",item.name)
                item.gifted=cell:FindFirstChild("GiftedCell")~=nil
                item.level="1"
                for _,obj in cell:GetChildren() do
                    local tag=obj.Name=="LevelPart" and obj:FindFirstChildWhichIsA("TextLabel",true)
                    if tag and tag.Text~="☢️" then item.level=tag.Text break end
                end
            end
            table.insert(rows,item)
        end
    end
    return rows
end
local function stats()
    local s=state.honeySourceStats or {}
    local a,b,c=s.Conversion or 0,s.HoneyTokens or 0,s.OtherDirect or 0
    local rows={}
    for name,v in pairs(state.fieldFarmStats or {}) do
        table.insert(rows,{id=name,name=name,image=image("field",name),pollen=v.Pollen or 0,conversion=v.Honey or 0,tokens=v.TokenHoney or 0})
    end
    table.sort(rows,function(x,y) return x.name<y.name end)
    return string.format("Conversion %s   ·   Tokens %s   ·   Other %s   ·   Total %s",formatNumber(a),formatNumber(b),formatNumber(c),formatNumber(a+b+c)),rows
end
local function players(h)
    local service=getService("Players")
    for _,p in service:GetPlayers() do if p~=localPlayer then h.Add(p.Name) end end
    local a=service.PlayerAdded:Connect(function(p) h.Add(p.Name) end)
    local b=service.PlayerRemoving:Connect(function(p) h.Remove(p.Name) end)
    return function() a:Disconnect() b:Disconnect() end
end
local function guard(options,init)
""" + guard + """
    end
end
local function amulets()
""" + part(4702,4704) + """
    return state.amulets
end
ui=Bridge(UI,{screen=ScreenGui,config=cfg,save=saveConfig,image=image,hive=hive,stats=stats,
    manifest=manifest,format=formatNumber,amulets=amulets,players=players,guard=guard,log=function(s) logger.log(s) end},Editors,Views)
Host(ui,logger)
"""
logging = (part(1991,1992)+part(1995,2021)+part(2024,2025)+'prefix = ""\nui.PushLog(text,textColor3)\n'
           +part(2039,2077)+"end\nend\n"+part(2093,2111))
block = ("do\n"+bundle+part(1395,1432)+glue+logging+
         part(2212,2222).replace("footer.Text","ui.status") + "end\n")
output = (part(1,1364)+block+part(5068,63619)+part(63643,63833)
          +'card.nectarName.Text = name\n'+part(63840,66170).replace("mergeTable(cfg, result)","ui.Import(cfg, result)")
          +'rbcBeePriorityFolder.AddPriorities(beePriorityNames, cfg.rbc.beepriorities)\n'
          +part(66361,67981).replace("ScreenGui.Button.Visible = n","ui.Mobile(n)")
          +"ui.Mount()\n"+part(67982,67991))
assert output.count("ui.Mount()")==1
for token in ("AddSwitch","AddDropdown","AddTextBox","AddSlider","AddTab","AddFolder","AddAmuletModal","AddBeeModal","AddModal"):
    assert original.count("."+token+"(")==output.split(block,1)[1].count("."+token+"("),token
# Match the repository's existing CRLF release, independent of client settings.
output=output.replace("\r\n","\n").replace("\n","\r\n")
dest=repo/"release"
if "--check" in sys.argv:
    assert dest.read_bytes().decode().replace("\r\n","\n")==output.replace("\r\n","\n")
elif "--write" in sys.argv:
    dest.write_bytes(output.encode())
else:
    sys.exit("Use --check or --write (regenerates release from the pinned base)")
