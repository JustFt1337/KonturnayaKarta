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
local debug={getupvalue=function() return "FlyingEntities",flights end}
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
for _,lanes in ipairs({sample(-7,0),sample(-7,-12),sample(-24,30),sample(-10,30,7)}) do
	assert(safe(lanes)==position)
end
assert(safe(sample(-10,20),point(20))==position,"safe parallel motion")
assert(safe(sample(-7,0),point(-20))~=position,"player heading into a stationary mob")
local marginOnly = {{point(7),0,0,5}}
assert(safe(marginOnly)==position, "refuge margin alone must not trigger Evade")
assert(safe(marginOnly,point(20))~=position, "real collision must interrupt")
local incoming=sample(-12,24)
local exit=safe(incoming)
assert(exit.Magnitude==6 and rbc.EdgeClear(position,exit,incoming[1],0.3,0),"unsafe escape")
assert(rbc.LaneDistance(position,sample(-24,30)[1],1.5)>12,"sweep limit lost at ETA")
assert(rbc.SafePoint(position,position,vector,sample(-10,0),false)==position,"safe field entry displaced")
assert(rbc.SafePoint(position,position,vector,sample(-4,0),false)~=position,"unsafe landing")
-- Already too late for a collision-free first step. Move out of the sweep,
-- while preserving a saw across the preferred side of the field.
local late=sample(-8,40)
local side=safe(late)
assert(side.Magnitude>5.99 and math.abs(side.Z)>5.99,"froze in a fast charge")
local sawLine={point(-12,10),24,0,5}
table.insert(late,sawLine)
side=safe(late)
assert(side.Z<0 and rbc.EdgeClear(position,side,sawLine,0.3,0),"lateral exit crossed a saw")
local margin=rbc.FieldAvoid(nil,sample(-7,0),0)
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

-- A partial flight feed can shadow a world body that already has velocity.
-- Check the very first snapshot, including the long spelling of Golden.
do
	local function approaching(name,kind,at,speed)
		local part={Position=point(at),AssemblyLinearVelocity=point(speed),Parent=true}
		local record={Alive=true,Part=part,Pos=part.Position,Moving=true,PosNext=point(40)}
		local frame={time=now,zones={},flying={[name]={record}}}
		local lanes=rbc.Hazards({[kind]={[model({Body=part})]=true}},frame)
		assert(#lanes==1 and #frame.zones==1 and frame.zones[1].kind==kind)
		assert(safe(lanes)~=position,"flight feed masked incoming "..name)
	end
	approaching("Cogmower","cogs",-12,24)
	approaching("Mechsquito","mech",-10,24)
	approaching("Mega Mechsquito","megamech",-12,24)
	approaching("Golden Cogmower","goldcogs",-12,24)
	for _,name in ipairs({"Golden Cogmower","Gold Cogmower"}) do
		local record={Alive=true,Pos=point(-4)}
		local lanes=rbc.Hazards({}, {time=now,zones={},flying={[name]={record}}})
		assert(#lanes==1 and safe(lanes)~=position,"missed flight-only golden")
	end
	-- With a 150 ms observation delay the measured approach enters the
	-- six-stud disk within 0.27 s. Do not inflate a stationary or near miss.
	state.pingLead=function() return 0.15 end
	assert(safe(sample(-16,24))~=position,"late reaction to a delayed approach")
	assert(safe(sample(-7,0))==position and safe(sample(-16,24,7))==position)
	assert(safe(sample(-16,-24))==position and safe(sample(-30,60))==position)
	assert(safe({rbc.Sweep({Pos=point(-16),Part={AssemblyLinearVelocity=point(24)},
		Moving=true,PosNext=point(-9)},now,"cogs",true)})==position,"overshot destination with lag")
	state.pingLead=nil
end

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
mech.Pos,mech.PosNext=point(-8),point(-7)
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
body.Position=point(8)
assert(safe((rbc.HazardSnapshot(tracked)))==position,"stale velocity after profile change")

-- A token behind an enemy, or a priority token outside the objective radius,
-- cannot steal pursuit. Compare XZ even when the target is airborne.
body.Position=point(-12,0,18)
now+=0.5
seek=rbc.RoundOptions(currentField.Name,true,body)
local far={Name=true,Icon="rbxassetid://1629547638",Position=point(23)}
local near={Name=true,Icon="rbxassetid://777",Position=point(6)}
local blocked={Name=true,Icon="rbxassetid://1629547638",Position=point(-21)}
-- INSERT LIVENESS
tracked.syncTokens=tracked.tokenAnimatorIndex
tracked.tokens={[far]={position=far.Position},[near]={position=near.Position},[blocked]={position=blocked.Position}}
tracked.fieldTokens=function() return tracked.tokens,tracked.tokenAnimatorIndex() end
tracked.tokenCollected,tracked.tokenlink={},{}
tracked.cooling=function() return false end
local deferred
tracked.deferTarget=function(item) deferred=item end
assert(select(2,chooseTokens(seek))==near and deferred==blocked)
far.Icon="rbxassetid://2000457501"
assert(rbc.PriorityToken(seek)==nil)
do
	local ghost = 0.699999988079071
	local item = model({Name="C",Position=point(2),Transparency=0,
		FrontDecal={Texture="rbxassetid://2000457501",Transparency=0}})
	local entry = {Body=item}
	state.tokenAnimatorMap=function() return {[61]=entry} end
	tracked.tokens[item]={position=item.Position}
	for _,hidden in ipairs({0,1}) do
		item.LocalTransparencyModifier=hidden
		assert(rbc.PriorityToken(seek)==item and select(2,chooseTokens(seek))==item)
		item.Transparency=ghost
		assert(not rbc.PriorityToken(seek) and select(2,chooseTokens(seek))==near)
		item.Transparency,item.FrontDecal.Transparency=0,ghost
		assert(not rbc.PriorityToken(seek) and select(2,chooseTokens(seek))==near)
		item.FrontDecal.Transparency,entry.Transparency=0,ghost
		assert(not rbc.PriorityToken(seek) and select(2,chooseTokens(seek))==near)
		entry.Transparency=nil
		tracked.tokenCollected[item]=true
		assert(not rbc.PriorityToken(seek) and select(2,chooseTokens(seek))==near)
		tracked.tokenCollected[item]=nil
	end
	item.Parent=nil
	assert(not rbc.PriorityToken(seek) and select(2,chooseTokens(seek))==near)
	tracked.tokens[item],state.tokenAnimatorMap=nil,nil
end
print("Evade world/flight merge, Mechsquito sampling, trajectory limits, turret and pickup routing passed")

-- Retain P4's analytic segment test, time-expanded wait and saw deadline.
local saw={Start=point(6,-24),End=point(6,12),spawned=now-0.5,deadline=now+1,
	epoch=state.rbcEpoch,farm=state.farmEpoch}
local data={cogsaws={[saw]=true}}
local timed=rbc.HazardSnapshot(data)[1]
assert(timed.life==1 and timed[1].Z==-12)
assert(not rbc.EdgeClear(position,point(12),timed,1,0) and rbc.EdgeClear(position,point(12),timed,1,0.6))
assert(#rbc.HazardSnapshot(data,saw.deadline-0.01)==1 and #rbc.HazardSnapshot(data,saw.deadline)==0)
local narrow={ {point(-5),0,0,4}, {point(3,-9),0,18,1,vx=0,vz=36,life=0.5} }
local first,hold=rbc.EscapeRoute(position,position,point(16,2),narrow,12)
assert(first==position and hold)
assert(rbc.EscapeRoute(position,position,point(16,2),narrow,6).X==6)
assert(not rbc.EscapeRoute(position,position,vector,narrow,12,0,now),"planning budget exceeded")

-- A live owned pickup can be preempted only for a real threat.
rbc.ResetHazards()
tracked={cogs={[model({Body=body})]=true}}
body.Position=point(-7)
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

-- Use the real clocked saw, sweep and A* planner. Mock only the glider
-- boundary; the 6-stud first action itself isn't a valid dash target.
do
	state.convertRun=nil
	cfg.vars={smartgliderdash=true}
	human.WalkSpeed=25
	local air,active,dashes=false,true,0
	local last,goal,attempt
	function rbc.RoundActive(running)
		assert(running==true)
		return active
	end
	state.glider={}
	function state.glider:ReadyInAir(h)
		assert(h==human)
		return air
	end
	function state.glider:DashTo(p,opts)
		assert(not owner and opts.kind=="evade" and opts.field==currentField and opts.rbc)
		assert(opts.live() and (p-root.Position).Magnitude>=20)
		assert(air or opts.impact>=0.55 and 0.28+p.Magnitude/70<p.Magnitude/human.WalkSpeed)
		dashes+=1
		last,goal=opts,p
		if attempt then return attempt(opts,p) end
		return true
	end
	local function setup(x)
		now+=0.1
		rbc.ResetHazards()
		root.Position,human.target=position,nil
		local record={Start=point(-x),End=point(48-x),spawned=now,deadline=now+2,
			epoch=state.rbcEpoch,farm=state.farmEpoch}
		tracked={cogsaws={[record]=true}}
	end
	setup(20)
	local firstStep=safe((rbc.HazardSnapshot(tracked)))
	assert(firstStep.Magnitude==6)
	owner=coroutine.running()
	assert(rbc.Escape() and not owner and dashes==1 and not human.target)
	assert(math.abs(last.impact-0.625)<0.001 and goal.Magnitude==24,"ground dash never reached a timed saw")
	assert((goal-firstStep*4).Magnitude<0.001,"changed direction from the safe first action")
	local lanes=rbc.HazardSnapshot(tracked)
	assert(math.abs(rbc.EscapeImpact(position,lanes,0.1,nil)-0.525)<0.001,"ignored sample age")
	assert(rbc.EscapeImpact(position,lanes,2,nil)==0,"extrapolated an expired saw")
	assert(rbc.EscapeImpact(position,sample(-24,30),0,nil)==0,"invented a long mob horizon")
	assert(rbc.EscapeImpact(position,{{point(6),0,0,5}},0,point(20))<0.051,"ignored player velocity")
	local barrier={goal*0.6,0,0,2}
	assert(not rbc.GlideClear(position,goal,{barrier},0,0.28,25),"assumed immunity in the air")
	assert(not rbc.GlideClear(position,goal,{{goal,0,0,3}},0,0,25),"unsafe landing")
	setup(17)
	assert(rbc.Escape() and dashes==1 and human.target,"urgent ground dodge tried to launch")
	setup(20)
	tracked.cogs={[model({Body={Position=point(-12),AssemblyLinearVelocity=point(24)}})]=true}
	assert(rbc.Escape() and dashes==1 and human.target,"nearer mob lost priority")
	air=true
	setup(17)
	assert(rbc.Escape() and dashes==2 and not human.target and math.abs(last.impact-0.5)<0.001,"ready Freefall skipped")
	air=false
	setup(20)
	active=false
	assert(rbc.Escape() and dashes==2 and human.target,"dash in preparation")
	active=true
	setup(20)
	cfg.vars.smartgliderdash=false
	assert(rbc.Escape() and dashes==2 and (human.target-firstStep).Magnitude==0,"disabled glider changed Evade")
	cfg.vars.smartgliderdash=true
	setup(20)
	local oldSize=vector
	vector=point(32,32)
	assert(rbc.Escape() and dashes==2 and human.target,"extended outside the field")
	vector=oldSize
	setup(20)
	attempt=function() return false end
	assert(rbc.Escape() and dashes==3 and (human.target-firstStep).Magnitude==0,"lost walking fallback")
	setup(20)
	attempt=function(opts,p)
		now+=0.08
		tracked={cogsaws={[{Start=p,End=p}]=true}}
		assert(not opts.live(),"ignored new hazard at landing")
		return false,"interrupted"
	end
	assert(rbc.Escape() and dashes==4 and not human.target,"walked stale route after interruption")
	setup(20)
	attempt=function()
		now+=0.3
		root.Position=point(8)
		tracked={cogs={[model({Body={Position=point(13)}})]=true}}
		return false,"open failed"
	end
	assert(rbc.Escape() and dashes==5 and human.target and human.target.X<8,"failed launch did not replan on foot")
	setup(20)
	attempt=function(opts)
		active=false
		assert(not opts.live())
		return false,"interrupted"
	end
	assert(rbc.Escape() and dashes==6 and not human.target,"resumed movement after round end")
	state.glider,cfg.vars,rbc.RoundActive=nil,nil,nil
	human.WalkSpeed=20
	rbc.ResetHazards()
	print("Evade real saw ETA, ground / Freefall dashes, close walking, field limits and interruption passed")
end

-- Normal Mechsquitos target the player's previous position. The
-- fallback is necessary even with movement prediction switched off.
do
	local originalRead=getupvalue
	getupvalue=nil -- debug.getupvalue may return the name before the value
	local oldTick=RunService.Heartbeat.Wait
	local oldField=getFieldAt
	local active=true
	rbc.RoundActive=function(requireRunning) assert(requireRunning) return active end
	rbc.controller=coroutine.running()
	tracked={avoid={}}
	root.Position,root.AssemblyLinearVelocity=position,point(0)
	human.target=nil
	local shooter={Alive=true,Pos=point(-28)}
	local mega={Alive=true,Pos=point(-33),Moving=true,PosNext=point(22)}
	flights={Mechsquito={[shooter]=true},Cogmower={{Alive=true,Pos=position}},
		["Mega Mechsquito"]={{Alive=true,Pos=position,ClientParams={Party=true}}}}
	rbc.ResetHazards()
	local opts=rbc.RoundOptions(currentField.Name,false)
	assert(#opts.hazardLanes==1 and not cfg.rbc.trackmobs)
	assert(isPathClear(point(8),opts.avoid),"missed player-centred exclusion")
	assert(not isPathClear(point(14),opts.avoid),"could not leave the targeted position")
	-- No interruption of a player already moving away.
	for i=1,5 do
		now+=0.1
		root.Position=point(3*i)
		assert(not rbc.Escape() and not human.target)
	end
	human.WalkSpeed=6
	for i=1,5 do
		now+=0.1
		root.Position=point(15+i*0.6)
		assert(not rbc.Escape() and not human.target,"slow walk lost to a needless strafe")
	end
	human.WalkSpeed=20
	-- A stationary player can dodge without going over the field edge.
	root.Position=point(0,47)
	now+=0.1
	assert(not rbc.Escape())
	now+=0.25
	owner="foreign"
	assert(not rbc.Escape() and owner=="foreign")
	owner=coroutine.running()
	local at=root.Position
	local beats=0
	RunService.Heartbeat.Wait=function()
		beats+=1
		assert(beats<=8,"stalled dodge")
		now+=0.1
		root.Position=at:Lerp(human.target,math.min(1,beats/6))
		return true
	end
	now+=0.1
	assert(rbc.Escape() and not owner and (root.Position-at).Magnitude>=10)
	assert(math.abs(human.target.Z)<=50 and math.abs(human.target.X)<=50)
	-- A newly spawned threat must take over mid-step.
	now+=0.1
	assert(not rbc.Escape())
	now+=0.25
	beats=0
	RunService.Heartbeat.Wait=function()
		beats+=1
		now+=0.06
		tracked.cogs={[model({Body={Position=root.Position}})]=true}
		return true
	end
	assert(rbc.Escape() and beats==1 and not owner)
	tracked.cogs=nil
	RunService.Heartbeat.Wait=oldTick
	-- No stale dodges after a round change or when the shooter leaves.
	human.target=nil
	for _,mode in ipairs({"hidden","dead","foreign","offfield","gone"}) do
		rbc.ResetHazards()
		active=mode~="hidden"
		shooter.Alive=mode~="dead"
		shooter.ClientParams={Party=mode=="foreign"}
		getFieldAt=function(p)
			if p==shooter.Pos and mode=="offfield" then return {Name="Other"} end
			return currentField
		end
		if mode=="gone" then flights.Mechsquito={} end
		assert(not rbc.Escape())
		now+=0.25
		assert(not rbc.Escape() and not human.target,mode)
	end
	-- A Mega covers both its body and the announced corridor despite
	-- zero velocity in the first replicated sample.
	getFieldAt=oldField
	root.Position=position
	flights={["Mega Mechsquito"]={[mega]=true}}
	now+=0.1
	opts=rbc.RoundOptions(currentField.Name,false)
	assert(#opts.hazardLanes==1 and opts.hazardLanes[1][4]==15)
	assert(safe(opts.hazardLanes)~=position and isPathClear(point(22),opts.avoid))
	mega.Part={AssemblyLinearVelocity=point(16)}
	now+=0.1
	opts=rbc.RoundOptions(currentField.Name,false)
	assert(isPathClear(point(18),opts.avoid),"ignored moving Mega destination")
	assert(not isPathClear(point(0,26),opts.avoid),"could not exit Mega corridor")
	mega.Moving=false
	now+=0.1
	assert(not isPathClear(point(18),rbc.RoundOptions(currentField.Name,false).avoid))
	rbc.controller,rbc.RoundActive=nil,nil
	flights,tracked,getupvalue={},{},originalRead
	rbc.ResetHazards()
	print("Evade: ranged Mechsquito strafe, active movement, borders, new danger, cleanup and Mega corridor passed")
end

-- An ordinary round may start in the centre, more than 16 studs from every corner.
state.convertRun=nil
cfg.autofarm.farmtriangulate=true
currentField.CFrame={PointToWorldSpace=function(_,p) return p end}
local touchedMarks, effect = {}, {Parent=true}
tracked={precise2={},particles=function(kind) return kind=="triangulate" and {[effect]=true} or {} end}
rbc.RoundActive=function() return true end
local walked
function state.walk(target,_,_,cancel)
	assert(not cancel())
	walked=target
	effect.Parent=nil
	return true
end
-- INSERT CORNERS
fieldCorners(effect,{rbc=true})
assert(walked and math.abs(walked.X)==50 and math.abs(walked.Z)==50, "Triangulate was confined to a 16 stud corner")
print("Triangulate from field centre passed")
