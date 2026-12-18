// Exercise the embedded controller with a deterministic clock, synthetic tiles and character.
import {readFileSync} from "node:fs";
import {LuauState} from "luau-web";
const source=readFileSync(process.argv[2] ?? "release","utf8").replace(/\r\n/g,"\n");
const block=source.split("-- BEGIN RETRO SWARM")[1].split("-- END RETRO SWARM")[0];
const defaults=source.split("detected = {")[1].split("},")[0];
const vm=await LuauState.createAsync();
try {
    const test=vm.loadstring(`
local cfg={detected={${defaults}},rbc={},autofarm={},autoquest={}}
local state={hive=true}
${source.split("-- BEGIN RETRO ITEMS")[1].split("-- END RETRO ITEMS")[0]}
local tracked={tokens={},leaves={},syncTokens=function() end}
local function noop() end
local mt={}
local function vec(x,y,z)
	return setmetatable({X=x,Y=y,Z=z,Magnitude=math.sqrt(x*x+y*y+z*z)},mt)
end
mt.__add=function(a,b) return vec(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
mt.__sub=function(a,b) return vec(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
mt.__eq=function(a,b) return a.X==b.X and a.Y==b.Y and a.Z==b.Z end
local Vector3={new=vec,zero=vec(0,0,0)}
local Vector2={new=function(x,z) return vec(x,0,z) end}
local CFrame={new=function(x) return x end}
local function slot(x,y)
	return {X={Scale=0,Offset=x},Y={Scale=0,Offset=y or 0}}
end
local Enum={Font={Unknown="Unknown"}}
local UDim2={fromScale=noop,fromOffset=slot}
local function signal()
	local s={}
	function s:Connect(fn)
		self.fn=fn
		return {Disconnect=function() self.fn=nil end}
	end
	return s
end
local frames=0
local renderSignal=signal()
function renderSignal:Once(fn)
	assert(not self.fn,"multiple reflows queued")
	frames+=1
	return self:Connect(function()
		self.fn=nil
		fn()
	end)
end
local RunService={PreRender=renderSignal}
local task={defer=function(fn,x) fn(x) end,delay=noop}
local function getService(name)
	assert(name=="TextService")
	return {GetTextSize=function() return {X=230,Y=280} end}
end
local Instance={new=function() return {Activated={Connect=noop},Destroy=function(o) o.Parent=nil end} end}
local labels={}
local ui={window={Tooltip=function() error("unexpected second tooltip") end}}
function ui.window:box(parent) return {Parent=parent} end
function ui.window:label(parent)
	local label={Parent=parent}
	table.insert(labels,label)
	return label
end
function ui.window:Action(parent) return self:label({Parent=parent}) end
local threads={Get=noop,Cancel=noop,Add=noop}
local function watchFlowers(on) state.flowers=on end
local stopMovement=noop
local now,balance=0,0
local os={clock=function() return now end}
local gameApi={Cache=function() return {Brick=balance} end,LocalCollect=noop}
local function secureCall(fn,...) return fn(...) end
local function properties(obj)
	local events={}
	function obj:GetPropertyChangedSignal(key)
		events[key]=events[key] or signal()
		return events[key]
	end
	return obj
end
local function object(fields)
	properties(fields)
	fields.ChildAdded,fields.ChildRemoved=signal(),signal()
	fields.DescendantAdded,fields.DescendantRemoving=signal(),signal()
	fields.FindFirstChild=function(self,k) return self[k] end
	fields.GetChildren=function(self) return self.children or {} end
	return fields
end
local function character()
	local root={CFrame=vec(4,4,4),Position=vec(-47006,292,91),FindFirstChildOfClass=noop}
	root.Parent=object({HumanoidRootPart=root,Humanoid={Health=100}})
	return root.Parent
end
local grid=object({Name="TileGrid",children={},AbsoluteSize={X=500,Y=100},FindFirstChildWhichIsA=noop})
local localPlayer=object({Character=character(),CoreStats={Pollen={Value=0},Capacity={Value=100}},
	PlayerGui=object({ScreenGui=object({children={grid}})})})
local station=object({Button={CFrame=vec(100,50,5)}})
local workspace=object({Flowers=object({}),ClassicMinigame=object({TycoonButtons=object({["Buy Bloxiade"]=station})})})
local detectedFolder={Group=noop,AddModal=noop,AddSwitch=noop,Inline=function(build) assert(build({},0,300)==358) end}
local function formatTime(s) return s end
${block.slice(0,block.indexOf('threads:Add("Retro Swarm"'))}
local settings=cfg.detected
local function tick(t)
	now=t
	pulse()
	return run.phase
end
local function choose(mask)
	for i,item in ipairs(items) do settings[item.key]=bit32.btest(mask,2^(i-1)) end
end
assert(not settings.autoRetro and not settings.hideRetro and plan(settings,{},0).needed==1100)
for selected=0,15 do
	choose(selected)
	for have=0,15 do
		local active,expected,total,first={},0,0,nil
		for i,cost in ipairs({100,200,300,500}) do
			local bit=2^(i-1)
			if bit32.btest(have,bit) then active[items[i].name]=true end
			if bit32.btest(selected,bit) then
				total+=cost
				if not active[items[i].name] then expected+=cost first=first or items[i] end
			end
		end
		for _,n in ipairs({0,50,100,250,1100}) do
			local p=plan(settings,active,n)
			assert(p.needed==expected and p.total==total and p.nextItem==first)
			assert(p.remaining==math.max(0,expected-n))
			assert(math.abs(p.fraction-(total>0 and math.min(total,total-expected+n)/total or 0))<1e-6)
		end
	end
end
local function tile(id)
	return object({Name="IconTile",Parent=grid,Visible=true,Position=slot(#grid.children*50),
		MouseEnter=signal(),MouseLeave=signal(),InputBegan=signal(),InputEnded=signal(),
		Icon=properties({ImageTransparency=0,Image="rbxassetid://"..id,Visible=true,Parent=true,ZIndex=3})})
end
local other=tile("987")
grid.children={other}
for i,item in ipairs(items) do
	table.insert(grid.children,tile(item.icon))
	for _,hide in ipairs({false,true,false}) do
		settings.hideRetro=hide
		assert(observe() and other.Visible and other.Icon.Visible)
		assert((badge~=nil)==not hide)
		if badge then assert(badge.Image=="rbxassetid://125707477959809" and badge.Name=="KK Bustit😎") end
		for k=1,i do
			assert(model.active[items[k].name] and grid.children[k+1].Visible==(not hide and k==1))
		end
	end
end
local first=grid.children[2]
local tail=tile("999")
table.insert(grid.children,tail)
local initial=tail.Position
local changed=signal()
local original="Bloxiade (x1)\\n+50,000 Capacity"
local native={Text=original,Size=slot(120,50),Visible=true,Parent=true,
	IsA=function(_,name) return name=="TextLabel" end,GetPropertyChangedSignal=function() return changed end}
localPlayer.PlayerGui.GetDescendants=function() return {native} end
for i=1,3 do observe() assert(tail.Position.X.Offset==100) end
-- Game restores positions, shows suppressed tiles and inserts a burst between polls.
do
	local added={}
	local function reset()
		tail.Position=initial
		tail:GetPropertyChangedSignal("Position").fn()
		grid.children[3].Visible=true
		grid.children[3]:GetPropertyChangedSignal("Visible").fn()
	end
	reset()
	for i=1,32 do
		added[i]=tile(tostring(9000+i))
		table.insert(grid.children,added[i])
		grid.DescendantAdded.fn(added[i])
	end
	assert(frames==1 and renderSignal.fn)
	renderSignal.fn()
	assert(tail.Position.X.Offset==100 and not grid.children[3].Visible)
	for i,obj in ipairs(added) do assert(obj.Position.X.Offset==100+i*50) end
	tail:GetPropertyChangedSignal("Position").fn()
	grid.children[3]:GetPropertyChangedSignal("Visible").fn()
	assert(not renderSignal.fn,"self-induced display loop")
	local icon=added[1].Icon
	local savedImage=icon.Image
	icon.Image="rbxassetid://"..items[1].icon
	icon:GetPropertyChangedSignal("Image").fn()
	renderSignal.fn()
	assert(not added[1].Visible and added[2].Position.X.Offset==150)
	icon.Image=savedImage
	icon:GetPropertyChangedSignal("Image").fn()
	renderSignal.fn()
	assert(added[1].Visible and added[2].Position.X.Offset==200)
	for i=1,4 do
		reset()
		renderSignal.fn()
		assert(tail.Position.X.Offset==100 and not grid.children[3].Visible)
	end
	for i=32,1,-1 do
		grid.DescendantRemoving.fn(added[i])
		table.remove(grid.children)
		added[i].Parent=nil
	end
	renderSignal.fn()
	assert(not added[1]:GetPropertyChangedSignal("Position").fn)
	assert(not renderSignal.fn and tail.Position.X.Offset==100)
end
assert(first.Icon.Visible and first.Icon.ImageTransparency==1)
first.MouseEnter.fn()
assert(native.Size.Y.Offset>=280)
local expected={"KK Bustit😎","+650,000 Capacity","+25% Blue Pollen","+75% Red Pollen","+75% White Pollen",
	"+10% Critical Chance","+1% Super-Crit Chance","+2 Bee Attack","×1.05 Player Movespeed","+5% Bee Movespeed",
	"+25% Bee Gather Pollen","+50% Critical Power","+250% Convert Rate","+30% Bee Attack","+50% Pollen"}
assert(native.Text==table.concat(expected,"\\n"),native.Text)
local pizza=table.remove(grid.children,5)
observe()
assert(native.Text:find("+350,000 Capacity",1,true) and not native.Text:find("+50% Pollen",1,true))
native.Text=original
changed.fn()
assert(native.Text==summary)
native.Text="Haste (x3)"
changed.fn()
assert(native.Text=="Haste (x3)" and native.Size.Y.Offset==50 and not changed.fn)
first.MouseLeave.fn()
native.Text=original
first.MouseEnter.fn()
settings.hideRetro=true
observe()
assert(tail.Position.X.Offset==50 and not badge and native.Text==original and not first.MouseEnter.fn)
settings.hideRetro=false
table.insert(grid.children,5,pizza)
observe()
assert(tail.Position.X.Offset==100)
restore()
assert(tail.Position==initial and first.Icon.ImageTransparency==0)
for _,o in ipairs(grid.children) do assert(o.Visible and o.Icon.Visible) end
-- Native slot order can differ from insertion order. Do not count duplicate tiles twice.
local duplicate=tile(items[1].icon)
duplicate.Position=slot(0)
other.Position=slot(300)
grid.children={other,pizza,first,duplicate}
observe()
assert(host.tile==duplicate and other.Position==first.Position)
assert(summary:find("+350,000 Capacity",1,true))
other.Position=slot(0,50)
observe()
restore()
assert(other.Position.Y.Offset==50)
grid.FindFirstChildWhichIsA=function() return true end
observe()
assert(other.Position.Y.Offset==50)
restore()
grid.FindFirstChildWhichIsA=noop
grid.children={other}
settings.autoRetro=true
choose(0)
assert(tick(1)=="Idle" and not state.retroOwner)
choose(1)
assert(tick(2)=="Paused")
state.passOwner=true
assert(tick(4)=="Paused" and state.retroRequested and not state.retroOwner)
state.passOwner=nil
assert(tick(5)=="Farming" and state.retroOwner and state.flowers)
local leaf={Parent=true,FindFirstChild=function() return true end,GetPivot=function() return {Position=center} end}
tracked.leaves[leaf]=true
local drop={Name=true,Position=center+vec(10,0,0),Icon="rbxassetid://6869119000"}
tracked.tokens[drop]=true
assert(target(run.root)==drop.Position)
tracked.tokens[drop]=nil
assert(target(run.root)==center)
tracked.leaves[leaf]=nil
balance=100
assert(tick(6)=="Purchasing" and run.buy==items[1] and eta(200)==2)
assert(run.root.CFrame==station.Button.CFrame+vec(0,3,0))
togglePause()
assert(tick(30)=="Paused" and tick(60)=="Paused" and not run.floor and not state.retroRequested and not state.flowers)
togglePause()
assert(tick(61)=="Farming" and tick(62)=="Purchasing")
balance=0
assert(tick(63)=="Purchasing")
assert(string.find(labels[1].Text,"100.0%",1,true))
assert(tick(78)=="Error" and string.find(run.failure,"Unconfirmed purchase") and not model.active.Bloxiade)
assert(not state.retroOwner and not run.floor and labels[12].Text=="Resume")
assert(tick(80)=="Error" and not state.retroOwner)
togglePause()
grid.children={tile(items[1].icon)}
assert(tick(81)=="Completed" and not run.root)
assert(labels[4].Text=="All selected boosts active" and not labels[8].Parent.Visible and not labels[10].Parent.Visible)
assert(not labels[2].Text:find("0 / 0",1,true))
choose(3)
assert(tick(82)=="Farming")
for _,flag in ipairs({"blenderMoving","stop","disconnect","convertRun","serverHopActive","serverHopTransfer","rbcTransfer","fasttween"}) do
	state[flag]=true
	assert(tick(now+1)=="Paused" and not state.retroOwner)
	state[flag]=nil
	assert(tick(now+1)=="Farming")
end
cfg.rbc.enabled,cfg.autofarm.enabled=true,true
assert(tick(99)=="Paused" and not state.retroOwner)
cfg.rbc.enabled=false
assert(tick(100)=="Farming")
localPlayer.CoreStats.Pollen.Value=100
assert(tick(101)=="Paused" and localPlayer.Character.Humanoid.Health==0 and not state.retroOwner)
localPlayer.CoreStats.Pollen.Value=0
localPlayer.Character=character()
assert(tick(102)=="Paused" and tick(104)=="Farming" and run.root.Parent==localPlayer.Character)
state.farmEpoch=1
settings.autoRetro=false
assert(tick(105)=="Idle" and not run.root and run.elapsed==0)
grid.DescendantAdded.fn(grid.children[1])
assert(renderSignal.fn)
state.closeRetro()
assert(not renderSignal.fn and not grid.DescendantAdded.fn and not next(watches))
assert(not badge and grid.children[1].Icon.Visible)
print("Retro Swarm: 1,280 plans, merged stats, native tooltip, burst reflow, slot cleanup, ownership, pause, timeout, completion, respawn and live settings OK")
end
mountRetro(detectedFolder)
end
`,"RetroSwarm",true);
    await test();
} finally {vm.destroy()}
