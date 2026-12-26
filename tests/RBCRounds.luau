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
local selected, random = 0, 0
local function collectTarget() selected+=1 end
local function randomFieldPosition() random+=1 end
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
assert(rbc.Mob("mech",nil,tasks)==closer)
assert(rbc.Mob("mech",nil,tasks,dead)==closer)
assert(rbc.Mob("mech",nil,tasks,body)==body)
assert(rbc.Mob("mech",nil,tasks,outside)==closer)
assert(rbc.Mob("mech",nil,{mech={}})==nil)
assert(rbc.Mob("mech",nil,{mech={{Field=other.Name}}})==outside)
availableFields[other.Name]=nil
assert(not rbc.Mob("mech",nil,{mech={{Field=other.Name}}}))

for _=1,20 do farmStep({rbc=true}) end
assert(selected==20 and random==0 and not destination, "no random round fallback")
farmStep({})
assert(random==1, "ordinary field roaming stays enabled")
local opts={rbc=true,mob=body}
farmStep(opts)
assert(math.abs(destination.X-11)<0.01 and math.abs(destination.Z)<0.01 and selected==21)
body.Position=Vector3.new(34,12,0)
assert(stale(), "replan after the monster moves")
body.Position=Vector3.new(26,12,0)
blocked="direct"
farmStep(opts)
assert(math.abs(destination.Z)>1, "blocked approach takes a safe flank")
destination,blocked=nil,"all"
farmStep(opts)
assert(not destination and random==1, "no random flight through a blocked route")
blocked=nil
cfg.rbc.trackmobs=true
body.AssemblyLinearVelocity=Vector3.new(10,0,0)
farmStep(opts)
assert(math.abs(destination.X-12.8)<0.01, "predictive pursuit")
root.Position=destination
destination=nil
farmStep(opts)
assert(selected==22 and random==1 and not destination, "hold and allow nearby pickups")
root.Position=Vector3.new(24,0,0)
farmStep(opts)
assert(destination.X<15 and selected==22, "back off from contact")
state.rbcEpoch+=1
assert(stale(), "RBC restart cancels movement")
destination,busy=nil,true
farmStep(opts)
assert(not destination, "do not steal another movement")
busy,body.Parent=false,nil
farmStep(opts)
assert(not destination, "do not chase stale targets")
print("RBC: no idle drift, quest filtering, target lock, prediction, safe pursuit and hold passed")
