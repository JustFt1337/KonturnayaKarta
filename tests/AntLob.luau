-- Run the real tracker, Ant planner and motion owner on a single simulated heartbeat.
local now,step=12,0.01
local os={clock=function() return now end}
local function server() return 80000+now end
local workspace={GetServerTimeNow=server,FindFirstChild=function(self,name) return self[name] end}
local mt={}
local function v(x,y,z)
	return setmetatable({X=x,Y=y,Z=z,Magnitude=math.sqrt(x*x+y*y+z*z)},mt)
end
local Vector3={new=v,zero=v(0,0,0)}
local function typeof(p) return getmetatable(p)==mt and "Vector3" or type(p) end
mt.__add=function(a,b) return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
mt.__sub=function(a,b) return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
mt.__mul=function(a,t) return v(a.X*t,a.Y*t,a.Z*t) end
mt.__index={
	Lerp=function(a,b,t) return a+(b-a)*t end,
	Dot=function(a,b) return a.X*b.X+a.Y*b.Y+a.Z*b.Z end,
}
local function model(t)
	t.Parent=true
	function t:FindFirstChild(name) return self[name] end
	function t:IsA(class) return (self.ClassName or "Model")==class end
	return t
end
local function p(x,z) return v(x,39,z or 593) end
local position,vector=p(92),v(144,0,54)
local currentField={Name="Ant Field",Position=position,Size=vector}
local function getFieldAt(at)
	if math.abs(at.X-position.X)<=vector.X/2 and math.abs(at.Z-position.Z)<=vector.Z/2 then return currentField end
end
local signal={Connect=function() return {Disconnect=function() end} end}
local origin,target=p(68),p(116)
local root={Position=origin,CFrame={Rotation=1},AssemblyLinearVelocity=Vector3.zero}
local walk,tween,started,cancelled,tick,timeout
local human={Health=100,WalkSpeed=24,Died=signal,MoveTo=function(_,goal) walk=goal end}
local character=model({HumanoidRootPart=root,Humanoid=human})
human.Parent,root.Parent=character,character
local localPlayer={Character=character,CharacterRemoving=signal,GetNetworkPing=function() return 0.12 end}
local function getRootPart() return root end
local function getHumanoid() return human end
local function distanceTo(at) return (root.Position-at).Magnitude end
local task={}
local Enum={EasingStyle={Linear=true}}
local TweenInfo={new=function(duration) return duration end}
local CFrame={new=function(pt) return setmetatable({Position=pt},{__mul=function(a) return a end}) end}
local TweenService={Create=function(_,part,duration,props)
	local goal=props.CFrame.Position
	assert(part==root and math.abs(duration-distanceTo(goal)/400)<1e-6)
	return {
		Play=function() assert(not tween) tween,started=goal,now end,
		Cancel=function() assert(tween==goal) tween,cancelled=nil,now end,
	}
end}
local function advance()
	now+=step
	local goal=tween or walk
	if goal and distanceTo(goal)>0 then
		root.Position=root.Position:Lerp(goal,math.min(1,(tween and 400 or human.WalkSpeed)*step/distanceTo(goal)))
	end
end
local RunService={Heartbeat={Wait=function()
	advance()
	assert(now<timeout,"motion failed to terminate")
	tick()
	return true
end}}
local cfg={autofarm={enabled=true,farmlobs=true,prioritytokens={Inspire=true}},
	detected={fastlobtween=true,fastloballowed={Focus=true}},combat={},rbc={}}
local state={farmEpoch=1,rbcEpoch=1}
local tracked={mobs={},antfire={},tokenCollected={}}
local isPathClear,rbc
-- INSERT REGISTRY
state.farmCore={Registry=Registry}
-- INSERT PASS
-- INSERT MOTION
-- INSERT PATH
rbc={
	-- INSERT PLANNER
}
state.rbc=rbc
-- INSERT ANT
-- INSERT ELIGIBLE
-- INSERT TIMING
-- INSERT SELECTION
-- INSERT SPECIAL
-- INSERT TOKENS
local tracker=(function()
-- INSERT TRACKER
end)()
-- A short descending catch window at a fixed spot isolates the choice of route.
local path={
	Make=function(_,goal,_,_,_,duration) return {TimeUp=duration/2,TimeFloor=duration,goal=goal} end,
	CanCatchAt=function(f,t) return t>=f.TimeFloor-0.05 and t<=f.TimeFloor end,
	CatchSpotAt=function(f) return f.goal end,
	Reach=function() return 4 end,
}
state.lobs=tracker(path,{"Focus","Inspire"})
local opts,walls
local function reset()
	assert(not state.walkOwned() and not state.lobMove and not tween,"leaked Lob motion")
	now+=1
	timeout=now+2
	root.Position,walk,started,cancelled,tick=origin,nil,nil,nil,nil
	tracked.mobs,tracked.antfire={},{}
	state.lobs.clear()
	walls=model({WallLeft=model({}),WallRight=model({})})
	for i=1,3 do
		local z=593+(i-2)*19
		walls.WallLeft["Door"..i]={Position=p(20,z),BrickColor={Name="White"}}
		walls.WallRight["Door"..i]={Position=p(164,z),BrickColor={Name="White"}}
	end
	local challenge=model({Walls=walls,Busy={Value=true}})
	opts={loot=true,avoid={},ant={challenge=challenge,lanes={},session=state.rbcEpoch}}
end
-- Issue observations just inside the departure window, well after the apex.
local function lob(goal,id,icon,delay)
	local eta=distanceTo(goal)/400+state.pingLead()-0.002+(delay or 0)
	return assert(state.lobs.observe({ID=id or 1,Start=origin,Goal=goal,StartTime=server()+eta+0.045-1,
		FlightTime=1,Icon=icon or "1629649299"},server()))
end
local function ant(at,speed,name)
	local body=model({Position=at,AssemblyLinearVelocity=v(speed or 0,0,0)})
	local mob=model({Name=name or "Ant (Lvl 3)",HumanoidRootPart=body,Humanoid={Health=100}})
	tracked.mobs[mob]=true
	return mob
end
local function chosen()
	local kind,item=state.lobTarget(opts)
	assert(not kind or kind=="Lob" and item.fast)
	return item
end

reset()
local due=lob(target)
assert(not state.lobTarget({}) and not state.lobTarget({ant=opts.ant,loot=true,rbc=true}))
assert(chosen()==due and server()>=due.departAt)
opts.ant.challenge.Busy.Value=false
assert(not chosen(),"Ant Challenge has ended")
reset()
lob(target)
opts.avoid[p(92)]=6
assert(not chosen(),"ignored a caller-supplied obstacle")
reset()
local tooEarly=lob(target,1,nil,0.08)
assert(not chosen(),"do not fly out before departAt")
now+=0.08
assert(chosen()==tooEarly)
reset()
local walkLob=lob(p(71),1,"2000457501")
currentField.Name="Pepper Patch"
assert(not state.lobTarget({loot=true}) and select(2,state.lobTarget({}))==walkLob and not walkLob.fast)
currentField.Name="Ant Field"
assert(not chosen(),"a reachable starred Walk Lob cannot claim Ant motion")
local focus=lob(target,2)
assert(chosen()==focus,"a Walk Lob masked a permitted fast Lob")
cfg.detected.fastlobtween=false
assert(not chosen())
cfg.detected.fastlobtween=true

-- Door warnings, including a scheduled lane that is still free now.
reset()
local warned=lob(target)
opts.ant.lanes[2]={z=593,fromAt=now+3,untilAt=now+8}
assert(chosen()==warned,"a later warning blocked a safe window")
assert(not state.antDodge(root,human,state.antScan(opts)) and not walk,"distant warning forced early retreat")
opts.ant.lanes[2].fromAt=now+0.44 -- safe through catch and margin, no safe first exit
assert(not chosen(),"trapped on a lane during departure")
opts.ant.lanes[2].fromAt=now+0.29 -- after catch, during the stay margin
assert(not chosen(),"did not cover the post-catch margin")
opts.ant.lanes[2].fromAt=now+0.15 -- after arrival but before catchAt
assert(not chosen(),"a mower reaches the catch lane before the Lob")
opts.ant.lanes[2]=nil
walls.WallLeft.Door1.BrickColor.Name="Really red"
assert(chosen()==warned,"warning displaced the safe adjacent lane")
walls.WallRight.Door2.BrickColor.Name="Really red"
assert(not chosen())
walls.WallRight.Door2.BrickColor.Name="White"
assert(not chosen(),"warning was forgotten as soon as the door changed")
now+=9
local expired=lob(target)
assert(chosen()==expired,"expired warning blocked the lane")

reset()
local third=lob(p(116,612))
local door=walls.WallRight.Door3
walls.WallLeft.Door3,walls.WallRight.Door3=nil,nil
assert(not chosen(),"sealed lane")
walls.WallRight.Door3=door
assert(chosen()==third,"third lane did not reopen")

-- A safe approach and landing on the opposite side still cross the middle lane.
reset()
root.Position=p(68,574)
lob(p(116,612))
walls.WallRight.Door2.BrickColor.Name="Really red"
assert(not chosen(),"flew across a blocked lane between safe endpoints")
reset()
lob(v(116,60,593))
walls.WallLeft.Door2.Color={R=1,G=0.18,B=0.18}
assert(not chosen(),"height or a non-BrickColor red warning bypassed the lane")

-- Exercise a moving model and an exposed part even without a door warning.
for _,boxed in ipairs({true,false}) do
	reset()
	lob(target)
	local hit=model({ClassName="BasePart",Size=v(14,8,12),Position=p(134),AssemblyLinearVelocity=v(-100,0,0)})
	local mower=boxed and model({HitBox=hit}) or hit
	local folder=model({GetChildren=function() return {mower} end})
	if boxed then opts.ant.challenge.Obstacles=folder else workspace.AntChallengeMowers=folder end
	assert(not chosen(),"missed a moving mower with no door warning")
	workspace.AntChallengeMowers=nil
end

-- Read live threats even when the ordinary loot avoid map is empty.
reset()
local risky=lob(target)
local mob=ant(p(121))
assert(not chosen(),"Lob next to a live ant")
mob.Humanoid.Health=0
assert(chosen()==risky,"dead ant blocked the catch")
local giant=ant(p(136),0,"Giant Ant (Lvl 5)")
assert(not chosen(),"giant ant needs its wider radius")
tracked.mobs[giant]=nil
local incoming=ant(p(140),-100)
assert(not chosen(),"approaching ant projected into the catch window")
incoming.HumanoidRootPart.AssemblyLinearVelocity=v(80,0,0)
assert(chosen()==risky,"receding ant outside the route")
local fire=model({Position=p(92)})
tracked.antfire[fire]=true
assert(not chosen(),"fire crossed during tween")
tracked.antfire[fire]=nil
assert(chosen()==risky)

-- A moving ant crosses the tween between safe end points.
reset()
lob(target)
local crossing=ant(p(92,611),0,"Flying Ant (Lvl 4)")
crossing.HumanoidRootPart.AssemblyLinearVelocity=v(0,0,-110)
assert(not chosen(),"missed an in-flight crossing on a clear approach")

-- A safe earlier catch on the descending arc can rescue a blocked landing.
reset()
local arc=lob(target)
local originalSpot,originalCan=path.CatchSpotAt,path.CanCatchAt
path.CanCatchAt=function(_,t) return t>=0.92 end
path.CatchSpotAt=function(f,t) return t>=0.954 and f.goal or p(108) end
tracked.antfire[model({Position=p(121)})]=true
assert(chosen()==arc and arc.targetT<0.954 and arc.Position.X==108)
path.CatchSpotAt,path.CanCatchAt=originalSpot,originalCan

-- Anchored ant roots may report zero velocity even while positions change.
reset()
local anchored=ant(p(161))
state.antScan(opts)
now+=0.1
anchored.HumanoidRootPart.Position=p(151)
lob(target)
assert(not chosen(),"ignored measured approach velocity")
now+=0.4
local still=lob(target)
assert(chosen()==still,"kept projecting a stale velocity")

reset()
lob(p(108))
ant(p(110))
local other=lob(p(24),2)
assert(chosen()==other,"an unsafe, earlier Lob masked a safe one")

reset()
local safe=lob(target)
tick=function()
	if server()>=safe.catchAt then
		assert(path.CanCatchAt(safe.flight,server()-safe.start) and distanceTo(target)<0.01)
		state.lobs.observe({Caught=safe.id},server())
	end
end
assert(select(2,state.specialTarget(opts,true))==safe and state.collectLob(safe,opts))
assert(started and cancelled and not state.lobs.live[safe.id] and server()<safe.deadline)

-- 30 Hz polling cannot skip the whole departure window. Higher frame rates
-- still use the same ping lead, without taking motion before departure.
for _,hz in ipairs({30,60,144}) do
	reset()
	local candidate=lob(target,1,nil,0.22)
	local calls=0
	while not chosen() do
		assert(not state.walkOwned() and not started and not walk)
		now+=1/hz
		calls+=1
		assert(calls<hz,"skipped the departure window")
	end
	assert(server()>=candidate.departAt and candidate.catchAt-server()>=distanceTo(target)/400)
end

-- Run the production loot-only Ant loop through pickTarget and dispatch, with
-- the usual field, pass and toy dependencies replaced by local fixtures.
do
	reset()
	local pickTarget,collectTarget,doAntChallenge
	-- INSERT PICK
	-- INSERT DISPATCH
	local challenge=opts.ant.challenge
	challenge.Platform,challenge.Busy.Value={Position=origin},false
	workspace.Toys={["Ant Challenge"]=challenge}
	local function noop() end
	local inventory={time={},Has=function() return true end}
	local goTo,reportStatus,logger=noop,noop,{log=noop}
	local function setField(name) assert(name==currentField.Name) end
	local buffs,gameApi={},{}
	local function secureCall(_,player,toy)
		assert(player==localPlayer and toy==challenge)
		buffs.AntChallenge,toy.Busy.Value=true,true
	end
	local threads={Add=function(self,k,f) self[k]=f end,Cancel=function(self,k) self[k]=nil end}
	state.tweenVelocity=function() return 100 end
	state.fightCheck=function() return state.checkFarmPass end
	task.wait=noop
	-- INSERT CHALLENGE
	local ball
	tick=function()
		if not ball then ball=lob(target) return end
		if server()<ball.catchAt then return end
		assert(started and distanceTo(target)<0.01)
		state.lobs.observe({Caught=ball.id},server())
		challenge.Busy.Value=false
	end
	doAntChallenge()
	assert(cancelled and not threads.Lawnmower and state.targetStage=="Lob")
end

-- A token walk that began before departure must yield the motion lease.
reset()
local delayed=lob(target,1,nil,0.049)
local token=model({Position=p(140)})
tick=function()
	if not started then
		assert(walk==token.Position and state.walkOwned())
	elseif server()>=delayed.catchAt then
		assert(distanceTo(target)<0.01)
		state.lobs.observe({Caught=delayed.id},server())
	end
end
assert(not chosen() and collectToken(token,opts) and cancelled and not state.lobs.live[delayed.id])

reset()
local changed=lob(target)
assert(chosen()==changed)
walls.WallRight.Door2.BrickColor.Name="Really red"
state.collectLob(changed,opts)
assert(not started and walk and walk.Z~=origin.Z,"ignored a warning between selection and launch")

for _,stop in ipairs({function() opts.ant.challenge.Busy.Value=false end, function() state.rbcEpoch+=1 end}) do
	reset()
	local ended=lob(target)
	tick=stop
	assert(chosen()==ended and state.collectLob(ended,opts))
	assert(cancelled and server()<ended.catchAt and (not walk or distanceTo(walk)==0),"kept moving after the challenge")
end

-- Keep caller exclusions live even after the initial avoid-map snapshot.
reset()
local blocked=lob(target)
tick=function() opts.avoid[target]=5 end
assert(chosen()==blocked and state.collectLob(blocked,opts))
assert(cancelled and cancelled-started<=step+1e-6 and distanceTo(walk)==0)
assert(not state.walkOwned() and not state.lobMove)

-- Change a real observation in transit or after arrival. A mere Cancel() or
-- MoveTo(root.Position) is insufficient when the character is in the hazard.
local function surprise(hold)
	reset()
	local item=lob(target)
	local danger,hitAt
	local moving=hold and ant(p(153))
	tick=function()
		if danger or (distanceTo(target)<0.01)~=hold then return end
		assert(tween==target and state.lobMove and state.walkOwned())
		danger,hitAt=root.Position,now
		if hold then
			moving.HumanoidRootPart.Position=p(danger.X-4)
		else
			walls.WallLeft.Door2.BrickColor.Name="Really red"
		end
	end
	assert(chosen()==item and state.collectLob(item,opts))
	assert(danger and cancelled and cancelled-hitAt<=step and server()<item.deadline,"held a threatened Lob until timeout")
	assert(not tween and not state.lobMove and not state.walkOwned())
	assert(walk and getFieldAt(walk) and (walk-danger).Magnitude>1,"no retreat after cancellation")
	advance()
	if hold then
		assert(distanceTo(p(danger.X-4))>4,"moved closer to the ant")
	else
		assert(math.abs(root.Position.Z-danger.Z)>0.01,"still moving along the warned lane")
	end
end
surprise(false)
surprise(true)
print("Ant Lob: departure, permissions, lanes, mowers, ants, fire, token handoff, catch and escapes passed")
