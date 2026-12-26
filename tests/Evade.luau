-- Exercise the production planner with a deterministic clock and XZ geometry.
local now = 1
local os = {clock=function() return now end}
local mt = {}
local function point(x,z,y)
	z,y = z or 0,y or 0
	return setmetatable({X=x,Y=y,Z=z,Magnitude=math.sqrt(x*x+y*y+z*z)},mt)
end
local Vector3 = {new=function(x,y,z) return point(x,z,y) end}
mt.__add = function(a,b) return point(a.X+b.X,a.Z+b.Z,a.Y+b.Y) end
mt.__sub = function(a,b) return point(a.X-b.X,a.Z-b.Z,a.Y-b.Y) end
mt.__mul = function(a,t) return point(a.X*t,a.Z*t,a.Y*t) end
mt.__index = {
	Lerp=function(a,b,t) return a+(b-a)*t end,
	Dot=function(a,b) return a.X*b.X+a.Z*b.Z+a.Y*b.Y end,
}
local function model(t)
	t.Parent=true
	function t:FindFirstChild(name) return self[name] end
	return t
end
local position,vector=point(0),point(100,100)
local currentField={Name="Rose Field"}
local function getFieldAt() return currentField end
local root={Position=position,AssemblyLinearVelocity=point(0)}
local human={Health=100,WalkSpeed=20}
local character=model({Humanoid=human,HumanoidRootPart=root})
root.Parent,human.Parent=character,character
local localPlayer={Name="Player",Character=character}
local function getRootPart() return root end
local function distanceTo(p) return (root.Position-p).Magnitude end
local cfg={combat={avoidmobs=true},rbc={enabled=true},autofarm={farmshowers=true},detected={fastshowertween=true}}
local state={rbcEpoch=1,farmEpoch=1}
local tracked,flights,owner={},{}
local ReplicatedStorage={LocalFlyingEntity={}}
local function require(module) return module end
local function getupvalue() return flights end
local RunService={Heartbeat={Wait=function() now+=0.03 return true end}}
function human:MoveTo(target) self.target=target end
function state.checkFarmPass() end
function state.walkOwned() return owner~=nil end
function state.cancelOwnedMotion(who)
	if who~=owner then return false end
	owner=nil
	return true
end
function state.beginMotion()
	assert(not owner)
	owner=coroutine.running()
	return {current=function() return owner==coroutine.running() end,close=function() owner=nil end}
end
local tokenPriority,buffNames={autofarm={["1629547638"]=true}},{}
local isPathClear,rbc
-- INSERT PATH
-- INSERT TOKENS
rbc={
	-- INSERT PRIORITY
	-- INSERT PLANNER
	-- INSERT OPTIONS
}
state.rbc=rbc
local function safe(lanes,v)
	return rbc.SafePoint(position,position,vector,lanes,true,v)
end
local function sample(x,vx,z)
	local body={Position=point(x,z),AssemblyLinearVelocity=point(vx)}
	return rbc.Hazards({cogs={[model({Body=body})]=true}})
end

-- Don't intercept a safe pickup for an arbitrary buffer, a near miss, a
-- retreating mob, or a distant crossing outside the sampled trajectory.
for _,lanes in ipairs({sample(-20,0),sample(-20,-12),sample(-40,30),sample(-45,30,7)}) do
	assert(safe(lanes)==position)
end
assert(sample(-30,0)[1][4]==15,"Cogmower Atlas radius")
local mechLanes=rbc.Hazards({mech={[model({Body={Position=point(-30),AssemblyLinearVelocity=point(-30)}})]=true}})
assert(mechLanes[1][4]==10,"Mechsquito Atlas radius")
assert(safe(sample(-30,20),point(20))==position,"safe parallel motion")
assert(safe(sample(-7,0),point(-20))~=position,"player heading into a stationary mob")
local incoming=sample(-24,24)
local exit=safe(incoming)
assert(exit~=position and rbc.EdgeClear(position,exit,incoming[1],0.3,0),"unsafe escape")
assert(rbc.LaneDistance(position,sample(-40,30)[1],1.5)>12,"sweep limit lost at ETA")
assert(rbc.SafePoint(position,position,vector,sample(-20,0),false)==position,"safe field entry displaced")
assert(rbc.SafePoint(position,position,vector,sample(-10,0),false)~=position,"unsafe landing")
-- Already too late for a collision-free first step. Move out of the sweep,
-- while preserving a saw across the preferred side of the field.
local late=sample(-8,40)
local side=safe(late)
assert(side.Magnitude>5.99 and math.abs(side.Z)>5.99,"froze in a fast charge")
local sawLine={point(-12,10),24,0,5}
table.insert(late,sawLine)
side=safe(late)
assert(side~=position and rbc.EdgeClear(position,side,sawLine,0.3,0),"escape crossed a saw")
local margin=rbc.FieldAvoid(nil,sample(-20,0),0)
assert(not state.segmentBlocked(position,point(10),margin),"moving out of the pickup margin was blocked")
assert(state.segmentBlocked(position,point(-20),margin),"path through a mob")

local spider=model({Name="Spider (Lvl 4)",HumanoidRootPart={Position=point(-24)},Target={Value=localPlayer}})
local mobs={mobs={[spider]=true}}
spider.HumanoidRootPart.AssemblyLinearVelocity=point(40,0,10)
assert(safe(rbc.Hazards(mobs))~=position,"airborne lunge")
now+=0.1
spider.Target.Value={Name="Other"}
assert(#rbc.Hazards(mobs)==0,"other player's aggro")
spider.Target.Value=localPlayer
now+=0.1
assert(#rbc.HazardSnapshot(mobs)==1)
cfg.combat.avoidmobs=false
assert(#rbc.HazardSnapshot(mobs)==0 and #sample(-12,24)==1)
cfg.combat.avoidmobs=true
print("Evade mobile approach, near misses, safe exits, jump and aggro passed")

-- Partial LocalFlyingEntity data may include another representation of the
-- same body. Missing flight records must not hide a world model.
local body={Position=point(-14),Parent=true}
local mech={Alive=true,Part=body,Pos=body.Position,Moving=true,PosNext=point(35)}
local turret={Position=point(38,25)}
tracked={mech={[model({Body=body})]=true},megamech={[model({HumanoidRootPart={Position=point(-38)}})]=true},
	cogturrets={[model({Body=turret})]=true}}
flights={Mechsquito={[mech]=true},Bee={{Alive=true,Pos=position}},Cogmower={{Alive=false,Pos=position}}}
cfg.rbc.trackmobs=true
local ordinary=rbc.RoundOptions(currentField.Name,false)
local seek=rbc.RoundOptions(currentField.Name,true,body)
assert(ordinary.hazardLanes==seek.hazardLanes and #seek.hazardLanes==3)
assert(ordinary.avoid[turret.Position]==15 and seek.avoid[turret.Position]==20)
assert(not ordinary.origin and not ordinary.range and seek.mob==body and seek.range==22)
assert(safe(seek.hazardLanes)==position,"unmeasured PosNext treated as a static wall")
now+=0.1
mech.Pos=point(-11)
assert(safe((rbc.HazardSnapshot(tracked)))~=position,"anchored mosquito ignored")
now+=0.1
mech.Pos,mech.PosNext=point(-15),point(-14)
assert(safe((rbc.HazardSnapshot(tracked)))==position,"projected past PosNext")
cfg.rbc.trackmobs=false
local lanes=rbc.HazardSnapshot(tracked)
assert(#lanes==3)
now+=0.1
body.Position=point(-11)
assert(safe((rbc.HazardSnapshot(tracked)))~=position,"world mosquito not sampled")
now+=0.1
body.Position=point(10)
assert(safe((rbc.HazardSnapshot(tracked)))==position,"teleport inferred as motion")
state.farmEpoch+=1
body.Position=point(25)
assert(safe((rbc.HazardSnapshot(tracked)))==position,"stale velocity after profile change")

-- MechsquitoShot/BeamShot LocalFX hazards are independent of the tracked body.
do
	local saved=tracked
	rbc.ResetHazards()
	tracked={shotHazards={{kind="shot",pos=point(-11),radius=10,at=now,expires=now+5,
		epoch=state.rbcEpoch,farm=state.farmEpoch}}}
	local lanes=rbc.Hazards(tracked)
	assert(#lanes==1 and lanes[1][4]==10,"shot hazard lane")
	assert(safe(lanes)~=position,"MechsquitoShot danger not avoided")
	tracked.shotHazards[1].expires=now-1
	now+=0.1
	assert(#rbc.Hazards(tracked)==0,"expired shot retained")
	rbc.ResetHazards()
	tracked={shotHazards={{kind="beam",start=point(-15),goal=point(15),radius=5,at=now,expires=now+5,
		epoch=state.rbcEpoch,farm=state.farmEpoch}}}
	local beam=rbc.Hazards(tracked)
	assert(#beam==1 and beam[1][4]==5,"beam hazard lane")
	assert(safe(beam)~=position,"BeamShot danger not avoided")
	tracked=saved
end

-- A token behind an enemy, or a priority token outside the objective radius,
-- cannot steal pursuit. Compare XZ even when the target is airborne.
body.Position=point(-12,0,18)
now+=0.5
seek=rbc.RoundOptions(currentField.Name,true,body)
local far={Name=true,Icon="rbxassetid://1629547638",Position=point(23)}
local near={Name=true,Icon="rbxassetid://777",Position=point(6)}
local blocked={Name=true,Icon="rbxassetid://1629547638",Position=point(-21)}
tracked.tokens={[far]={position=far.Position},[near]={position=near.Position},[blocked]={position=blocked.Position}}
tracked.fieldTokens=function() return tracked.tokens end
tracked.tokenCollected,tracked.tokenlink={},{}
tracked.cooling=function() return false end
local deferred
tracked.deferTarget=function(item) deferred=item end
assert(select(2,chooseTokens(seek))==near and deferred==blocked)
far.Icon="rbxassetid://2000457501"
assert(rbc.PriorityToken(seek)==nil)
print("Evade world/flight merge, Mechsquito sampling, trajectory limits, turret and pickup routing passed")

-- Retain P4's analytic segment test, time-expanded wait and saw deadline.
local saw={Start=point(6,-24),End=point(6,12),spawned=now-0.5,deadline=now+1,
	epoch=state.rbcEpoch,farm=state.farmEpoch}
local data={cogsaws={[saw]=true}}
local timed=rbc.HazardSnapshot(data)[1]
assert(timed.life==1 and timed[1].Z==-12)
assert(not rbc.EdgeClear(position,point(12),timed,1,0) and rbc.EdgeClear(position,point(12),timed,1,1))
assert(#rbc.HazardSnapshot(data,saw.deadline-0.01)==1 and #rbc.HazardSnapshot(data,saw.deadline)==0)
local narrow={ {point(-5),0,0,4}, {point(3,-9),0,18,1,vx=0,vz=36,life=0.5} }
local first,hold=rbc.EscapeRoute(position,position,point(16,2),narrow,12)
assert(first==position and hold)
assert(rbc.EscapeRoute(position,position,point(16,2),narrow,6).X==6)
assert(not rbc.EscapeRoute(position,position,vector,narrow,12,0,now),"planning budget exceeded")

-- A live owned pickup can be preempted only for a real threat.
rbc.ResetHazards()
tracked={cogs={[model({Body=body})]=true}}
body.Position=point(-20)
owner=coroutine.running()
for i=1,30 do
	now+=0.06
	assert(not rbc.Escape() and owner==coroutine.running() and not human.target)
end
body.Position=point(-5)
now+=0.1
owner="foreign"
assert(not rbc.Escape() and owner=="foreign")
owner=coroutine.running()
now+=0.1
assert(rbc.Escape() and not owner and human.target.X>0)
state.convertRun=true
assert(not rbc.Escape())
print("Evade timed saw, bounded A*, sustained safe pickup and motion ownership passed")
