-- Production farmStep, movement predictor, pursuit and quest selector, without a live client.
local Vector3 = {new=vector.create}
local position, vector = Vector3.new(0,0,0), Vector3.new(100,0,80)
local currentField, other = {Name="Spider Field"}, {Name="Rose Field"}
local availableFields = {[currentField.Name]=true,[other.Name]=true}
local function getFieldAt(p) return p.X <= 50 and currentField or other end
local root = {Position=Vector3.new(-28,0,0)}
local function getRootPart() return root end
local function distanceTo(p) return math.abs(p.X-root.Position.X) end
local tracked = {mech={}}
local state, cfg = {rbcEpoch=1,farmEpoch=1}, {rbc={enabled=true},autofarm={}}
local rbc
rbc = {
	Motion={}, RoundActive=function() return true end, Escape=function() return false end, TakeShower=function() return false end, FieldLanes=function() end,
	Velocity = function(key,p,v,now,ordinary) -- INSERT VELOCITY
	MobBody = function(model) -- INSERT BODY
	Mob = function(kind, targetField, groups, preferred) -- INSERT MOB
	Pursue = function(options) -- INSERT PURSUE
}
state.rbc=rbc
local blocked, busy, stale, destination
function state.checkFarmPass() end
function state.walkOwned() return busy end
function state.walk(at, _, radius, cancel)
	assert(radius==2 and not cancel())
	destination,stale=at,cancel
end
function state.segmentBlocked(_,at)
	return blocked=="all" or blocked=="direct" and math.abs(at.Z)<1
end
local selected, pickups, moves, goal, now = 0, false, 0, nil, 1
local os = {clock=function() return now end}
local stops=0
local human = {WalkSpeed=20,Health=100,MoveTo=function(_,p)
	goal=p
	if p==root.Position then stops+=1 else moves+=1 end
end}
local function getHumanoid() return human end
local localPlayer={Character={FindFirstChild=function(_,name) if name=="HumanoidRootPart" then return root end end}}
human.Parent=localPlayer.Character
-- INSERT STOP IDLE
local rbcStep,RunService
-- INSERT ROUND LOOP
local function collectTarget() selected+=1 return pickups end
local questTasks = {check=function(_,point) return point.X>=10 end}
local function isPathClear(at,avoid) return state.segmentBlocked(root.Position,at,avoid) end
local attempts = 0
local math = setmetatable({random=function(a,b)
	attempts+=1
	return attempts <= 2 and -28 or 15
end},{__index=math})
local task={wait=function() error("field sampling must yield to the next farm step") end}
local randomFieldPosition
-- INSERT RANDOM
local nextMoveTime
local farmStep = function(options) -- INSERT STEP

local function spawn(x, alive)
	local part={Position=Vector3.new(x,10,0),Parent=true}
	local model={Parent=true}
	function model:FindFirstChild(name)
		if name=="Humanoid" then return {Health=alive and 10 or 0} end
		if name=="HumanoidRootPart" then return part end
	end
	tracked.mech[model]=true
	return part
end
local dead=spawn(-27,false)
local body=spawn(26,true)
local closer=spawn(-12,true)
local outside=spawn(70,true)
local tasks={mech={{Field=currentField.Name}}}
assert(not rbc.Mob("cogs",nil,{cogs={{}}}),"missing mob bucket")
local bad={Parent=true,FindFirstChild=function(_,key)
	if key=="Body" then return {Parent=true,IsA=function() return false end} end
end}
tracked.mech[bad]=true
assert(not rbc.MobBody(bad), "partial model has no position")
assert(rbc.Mob("mech",nil,tasks)==closer)
assert(rbc.Mob("mech",nil,tasks,dead)==closer)
assert(rbc.Mob("mech",nil,tasks,body)==body)
assert(rbc.Mob("mech",nil,tasks,outside)==closer)
assert(rbc.Mob("mech",nil,{mech={}})==nil)
assert(rbc.Mob("mech",nil,{mech={{Field=other.Name}}})==outside)
availableFields[other.Name]=nil
assert(not rbc.Mob("mech",nil,{mech={{Field=other.Name}}}))

-- An old AntiGlide timer is keyed to the previous motion generation.
state.motionGeneration=20
cfg.autofarm.farmmarks=true
for _=1,20 do farmStep({}) end
assert(moves==1 and goal.X==15 and state.motionGeneration~=20, "idle MoveTo lost to overlap or stale brake")
assert(attempts==4 and goal.Z==15 and selected==20,
	"reject the first sample, then keep the safe destination while checking pickups every tick")
assert(state.idleMove.target==goal and state.idleMove.field==currentField and state.idleMove.untilAt>now,
	"remember the current field route until arrival or timeout")
cfg.autofarm.farmmarks=false
now+=0.1
for _=1,20 do farmStep({rbc=true}) end
assert(moves==2 and selected==40, "roam in non-combat rounds without reissuing MoveTo every tick")
now+=1.1
farmStep({rbc=true})
assert(moves==2,"no mid-route zigzag on a long leg")
pickups=true
farmStep({rbc=true})
assert(moves==2, "token always wins")
pickups=false
now+=3
busy=true
farmStep({})
busy=false
farmStep({ignoreflower=true})
assert(moves==2, "no takeover of owned or excluded motion")
blocked="all"
farmStep({rbc=true,avoid={hazard=true}})
assert(moves==2 and stops==1 and goal==root.Position, "stop the old route when every exit is blocked")
blocked=nil
now+=0.3
farmStep({rbc=true})
assert(moves==3,"resume after danger")
selected=0
farmStep({rbc=true,mob=closer})
assert(stops==2 and goal==root.Position and not destination, "combat hold did not cancel idle MoveTo")
selected=0
local opts={rbc=true,mob=body}
farmStep(opts)
assert(math.abs(destination.X-11)<0.01 and math.abs(destination.Z)<0.01 and selected==0)
farmStep({rbc=true,mob=body,megaTarget=true})
assert(math.abs(destination.X-7)<0.01, "Mega approach entered its own avoidance radius")
local oldPosition=root.Position
root.Position=Vector3.new(11,0,0)
destination=nil
farmStep({rbc=true,mob=body,megaTarget=true})
assert(destination and math.abs(destination.X-7)<0.01, "Mega pursuit held at unsafe distance")
root.Position=oldPosition
farmStep(opts)
body.Position=Vector3.new(34,12,0)
assert(stale(), "replan after the monster moves")
body.Position=Vector3.new(26,12,0)
blocked="direct"
farmStep(opts)
assert(math.abs(destination.Z)>1, "blocked approach takes a safe flank")
destination,blocked=nil,"all"
farmStep(opts)
assert(not destination and moves==3, "no random flight through a blocked route")
blocked=nil
cfg.rbc.trackmobs=true
body.AssemblyLinearVelocity=Vector3.new(10,0,0)
farmStep(opts)
assert(math.abs(destination.X-12.8)<0.01, "predictive pursuit")
root.Position=destination
destination=nil
farmStep(opts)
assert(selected==1 and moves==3 and not destination, "hold and allow nearby pickups")
root.Position=Vector3.new(24,0,0)
farmStep(opts)
assert(destination.X<15 and selected==1, "back off from contact")
state.rbcEpoch+=1
assert(stale(), "RBC restart cancels movement")
destination,busy=nil,true
farmStep(opts)
assert(not destination, "do not steal another movement")
busy,body.Parent=false,nil
farmStep(opts)
assert(not destination, "do not chase stale targets")
for _,mode in ipairs({"menu","cancel","lease","ordinary"}) do
	local before=stops
	rbcStep=function()
		farmStep({rbc=mode~="ordinary"})
		assert(state.idleMove and state.idleMove.target)
		if mode=="cancel" then error("return",0) end
		if mode=="lease" then busy=true end
		return false
	end
	local ok,reason=pcall(rbcAmuletCheck)
	assert((mode=="cancel" and not ok and reason=="return") or (mode~="cancel" and ok))
	assert(stops==before+((mode=="menu" or mode=="cancel") and 1 or 0), "round cleanup: "..mode)
	busy=false
end
print("Field and RBC roaming, quest filtering, target lock, prediction, safe pursuit and hold passed")
