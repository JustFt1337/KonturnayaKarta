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
	t.Transparency=0
	function t:FindFirstChild(name) return self[name] end
	function t:IsA(class) return (self.ClassName or "Model")==class end
	return t
end
local function p(x,z) return v(x,39,z or 593) end
local position,vector=p(92),v(144,0,54)
local currentField={Name="Ant Field",Position=position,Size=vector}
local currentFieldName,HUB_FIELD_NAME=currentField.Name,"Hub Field"
local threads={}
local function getFieldAt(at)
	if math.abs(at.X-position.X)<=vector.X/2 and math.abs(at.Z-position.Z)<=vector.Z/2 then return currentField end
end
local signal={Connect=function() return {Disconnect=function() end} end}
local origin,target=p(68),p(116)
local root={Position=origin,CFrame={Rotation=1},AssemblyLinearVelocity=Vector3.zero}
local walk,tween,started,cancelled,tick,timeout
local human={Health=100,WalkSpeed=24,Died=signal,MoveTo=function(_,goal) walk=goal end}
local steers=0
function human:Move(unit)
	if unit.Magnitude>0 then steers+=1 end
	walk=root.Position+unit*10
end
local character=model({HumanoidRootPart=root,Humanoid=human})
human.Parent,root.Parent=character,character
local localPlayer={UserId=321,Character=character,CharacterRemoving=signal,GetNetworkPing=function() return 0.12 end}
local function getRootPart() return root end
local function getHumanoid() return human end
local function distanceTo(at) return (root.Position-at).Magnitude end
local pending={}
local task={delay=function(dt,fn) table.insert(pending,{at=now+dt,run=fn}) end}
local Enum={EasingStyle={Linear=true},PlaybackState={Playing=true}}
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
	for i=#pending,1,-1 do
		if pending[i].at<=now then table.remove(pending,i).run() end
	end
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
	CanCatchAt=function(f,t) return t>=f.TimeFloor-0.05 and t<f.TimeFloor end,
	CatchSpotAt=function(f) return f.goal end,
	Reach=function() return 4 end,
}
state.lobs=tracker(path,{"Focus","Inspire"})
-- INSERT OBSERVE
local opts,walls
local function reset()
	assert(not state.walkOwned() and not state.lobMove and not tween,"leaked Lob motion")
	now+=1
	timeout=now+2
	table.clear(pending)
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
	local eta=distanceTo(goal)/state.lobs.antSpeed+state.pingLead()-0.002+(delay or 0)
	return assert(state.lobs.observe({ID=id or 1,Start=origin,Goal=goal,StartTime=server()+eta+0.05-1,
		FlightTime=1,Icon=icon or "1629649299"},server()))
end
local function ant(at,speed,name)
	local body=model({ClassName="BasePart",Position=at,AssemblyLinearVelocity=v(speed or 0,0,0)})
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
	if path.CanCatchAt(safe.flight,server()-safe.start) then
		assert(distanceTo(target)<0.01)
		state.lobs.observe({Caught=safe.id,By=localPlayer.UserId},server())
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
	assert(server()>=candidate.departAt and candidate.catchAt-server()>=distanceTo(target)/state.lobs.antSpeed)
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
	local inventory={time={}}
	local eggs={AntPass=1,Ticket=100}
	local purchased,entered=0,0
	local toyUse={time={}}
	local function getTimer() return nil end
	function toyUse:Do(name,probe,needPass)
		assert(name=="Ant Pass Dispenser" and not probe and cfg.ant.antpass and eggs.AntPass==0 and eggs.Ticket>=10,
			"paid for a pass despite stock, budget or settings")
		assert(needPass())
		eggs.AntPass=1
		assert(not needPass(),"a free pass arrived en route")
		eggs.AntPass=0
		challenge.Busy.Value=true
		assert(not needPass(),"someone else started the challenge en route")
		challenge.Busy.Value=false
		assert(needPass())
		purchased+=1
		assert(purchased==1,"repeated an unconfirmed paid purchase")
		eggs.Ticket-=10
		task.delay(0.1,function() eggs.AntPass=1 end)
		return true
	end
	local goTo,reportStatus,logger=noop,noop,{log=noop}
	local function setField(name) assert(name==currentField.Name) end
	local buffs,gameApi={},{}
	function gameApi:Cache(key)
		if not key then return {Eggs=eggs} end
		if type(key)=="table" then return eggs[key[2]] end
		if key=="Eggs" then return eggs end
	end
	function inventory:GetName(key) return key=="AntPass" and "Ant Pass" or key end
	-- INSERT INVENTORY
	cfg.ant,state.bees={enabled=true,antpass=true},35
	local function secureCall(_,player,toy)
		assert(player==localPlayer and toy==challenge and eggs.AntPass>0)
		entered+=1
		eggs.AntPass-=1
		buffs.AntChallenge,toy.Busy.Value=true,true
	end
	local threads={Add=function(self,k,f) self[k]=f end,Cancel=function(self,k) self[k]=nil end}
	state.tweenVelocity=function() return 100 end
	state.fightCheck=function() return state.checkFarmPass end
	task.wait=noop
	local nextMoveTime,randomFieldPosition
	-- INSERT CHALLENGE
	local ball
	-- An unfinished Precise cast in the previous field is not an Ant goal.
	cfg.autofarm.precisegroup,cfg.autofarm.farmprecise,cfg.autofarm.trackprecise=true,true,true
	state.preciseGroupLock={Collect=true,Group=1,Field={Name="Rose Field"}}
	state.precisionTarget=function() error("Ant loot should not resume Precise") end
	tick=function()
		if not ball then ball=lob(target) return end
		if not path.CanCatchAt(ball.flight,server()-ball.start) then return end
		assert(started and distanceTo(target)<0.01)
		state.lobs.observe({Caught=ball.id,By=localPlayer.UserId},server())
		challenge.Busy.Value=false
	end
	doAntChallenge()
	assert(cancelled and not threads.Lawnmower and state.targetStage=="Lob")

	-- No Fast Lob Tween: the Ant loot pass must still walk for tokens.
	-- The previous token's delayed AntiGlide must not cancel the next leg.
	reset()
	workspace.Toys["Ant Challenge"]=opts.ant.challenge
	challenge=opts.ant.challenge
	challenge.Platform,challenge.Busy.Value={Position=origin},false
	cfg.detected.fastlobtween=false
	-- A fresh pass must override a previous miss or post-run negative cache.
	assert(inventory.time["Ant Pass"] or not inventory:Has({["Ant Pass"]=1}))
	eggs.AntPass=1
	local coin=model({Position=p(71)})
	local seen=false
	state.commonTarget=function(o)
		assert(o.ant and o.loot)
		if coin.Parent then return "Token",coin end
	end
	local sampled,warned,dodged=false,false,false
	randomFieldPosition=function(o)
		assert(o.ant and o.loot)
		sampled=true
		return target
	end
	nextMoveTime=nil
	tick=function()
		if not seen then
			seen=true
			lob(target)
		elseif not sampled then
			assert(walk==coin.Position and not tween)
			coin.Parent=nil
		elseif warned then
			assert(walk and walk~=target and distanceTo(walk)>1 and not tween,"no ordinary dodge with Fast Lob off")
			dodged=true
			challenge.Busy.Value=false
		elseif #pending==0 then
			assert(walk==target,"stale AntiGlide stopped the next Ant leg")
			-- A red door must still trigger walking avoidance with Fast Lob off.
			walls.WallRight.Door2.BrickColor.Name="Really red"
			warned=true
		end
	end
	doAntChallenge()
	assert(sampled and dodged and not started and not threads.Lawnmower,"disabled Ant pickup failed")
	assert(not state.idleMove and distanceTo(walk)==0,"dodge continued after the Ant round")
	assert(purchased==0 and entered==2)
	cfg.detected.fastlobtween=true
	state.preciseGroupLock,state.precisionTarget,state.commonTarget=nil,nil,nil

	-- With no passes, the paid dispenser is optional. Give a successful
	-- purchase time to replicate before considering another activation.
	cfg.ant.antpass=false
	doAntChallenge()
	cfg.ant.antpass,eggs.Ticket=true,9
	doAntChallenge()
	assert(purchased==0 and entered==2)
	now+=31
	timeout=now+5
	eggs.Ticket=100
	tick=function() if challenge.Busy.Value then challenge.Busy.Value=false end end
	local beforePurchase=now
	doAntChallenge()
	assert(purchased==1 and eggs.Ticket==90 and eggs.AntPass==1 and now-beforePurchase<4,
		"wait for the pass credit, then leave the dispenser")
	doAntChallenge()
	assert(entered==3 and purchased==1 and eggs.AntPass==0 and not threads.Lawnmower)

	-- A mower may appear after ordinary loot dispatch, with no Lob to
	-- trigger a rescan. Abort the pickup and actually leave the lane.
	cfg.detected.fastlobtween=false
	cfg.autofarm.tokenhold=1.5
	state.tokenCollectHook=true
	for _,steer in ipairs({false,true}) do
		for _,holding in ipairs({false,true}) do
			for _,door in ipairs({false,true}) do
				reset()
				challenge=opts.ant.challenge
				challenge.Platform,challenge.Busy.Value={Position=origin},false
				workspace.Toys["Ant Challenge"]=challenge
				root.Position=p(68,596)
				eggs.AntPass,steers=1,0
				cfg.autofarm.steerto=steer
				local item=model({Position=p(84,596)})
				local waiting,alarm,escaped
				state.commonTarget=function() return "Token",item end
				state.tokenAnimatorMap=function()
					if distanceTo(item.Position)<=1.5 then waiting=true end
					return {{Body=item}}
				end
				tick=function()
					if not alarm then
						if not state.walkOwned() or holding and not waiting then return end
						assert((not not waiting)==holding and (steers>0)==steer)
						alarm=now
						if door then
							walls.WallRight.Door2.BrickColor.Name="Really red"
						else
							local mower=model({ClassName="BasePart",Size=v(14,8,12),Position=p(118),
								AssemblyLinearVelocity=Vector3.zero})
							challenge.Obstacles=model({GetChildren=function() return {mower} end})
						end
					elseif not state.walkOwned() and walk and walk.Z>596 and root.Position.Z>596 then
						escaped=true
						challenge.Busy.Value=false
					else
						assert(now-alarm<0.08,"Ant pickup ignored a new mower during "..(holding and "Smart Wait" or "approach"))
					end
				end
				doAntChallenge()
				assert(escaped and item.Parent and not started and not threads.Lawnmower and not state.walkOwned())
			end
		end
	end
	cfg.detected.fastlobtween,cfg.autofarm.steerto,cfg.autofarm.tokenhold=true,false,0
	state.commonTarget,state.tokenCollectHook,state.tokenAnimatorMap=nil,nil,nil

	-- A cancellation must retire the worker and only its own idle command.
	for _,replacement in ipairs({false,true}) do
		reset()
		challenge=opts.ant.challenge
		challenge.Platform,challenge.Busy.Value={Position=origin},false
		workspace.Toys["Ant Challenge"]=challenge
		eggs.AntPass=1
		state.commonTarget=function() return nil end
		nextMoveTime=now+10 -- an unrelated route cannot delay Ant movement
		tick=function()
			if not walk then return end
			assert(walk==target)
			if replacement then
				state.motionGeneration+=1
				human:MoveTo(p(121))
			end
			error("return",0)
		end
		local ok,reason=pcall(doAntChallenge)
		assert(not ok and reason=="return" and not threads.Lawnmower and not state.idleMove)
		assert((replacement and walk.X==121) or (not replacement and distanceTo(walk)==0))
	end
	state.commonTarget=nil
end

-- A token walk that began before departure must yield the motion lease.
reset()
local delayed=lob(target,1,nil,0.049)
local token=model({Position=p(140)})
tick=function()
	if not started then
		assert(walk==token.Position and state.walkOwned())
	elseif path.CanCatchAt(delayed.flight,server()-delayed.start) then
		assert(distanceTo(target)<0.01)
		state.lobs.observe({Caught=delayed.id,By=localPlayer.UserId},server())
	end
end
assert(not chosen() and collectToken(token,opts) and cancelled and not state.lobs.live[delayed.id])

-- End a challenge during either approach or Smart Wait, including with Fast Lob off.
for _,steer in ipairs({false,true}) do
	for _,holding in ipairs({false,true}) do
		reset()
		steers=0
		cfg.autofarm.steerto=steer
		cfg.detected.fastlobtween=false
		local item=model({Position=p(84)})
		local waited,stopped
		cfg.autofarm.tokenhold=1.5
		state.tokenCollectHook=true
		state.tokenAnimatorMap=function()
			if distanceTo(item.Position)<=1.5 then waited=true end
			return {{Body=item}}
		end
		tick=function()
			if not stopped and (not holding or waited) then
				stopped=now
				opts.ant.challenge.Busy.Value=false
			end
			assert(not stopped or now-stopped<=step+1e-6,"Ant token retained after Busy cleared")
		end
		assert(collectToken(item,opts))
		assert(stopped and (not not waited)==holding and (steers>0)==steer)
		assert(not started and not state.walkOwned() and not state.lobMove)
		assert(not walk or distanceTo(walk)==0,"Ant token retained direction after stop")
		cfg.autofarm.steerto,cfg.autofarm.tokenhold=false,0
		cfg.detected.fastlobtween,state.tokenCollectHook,state.tokenAnimatorMap=true,nil,nil
	end
end

-- A token confirmation and its deferred stop can coincide with a mower warning.
reset()
local coin=model({Position=p(84)})
tick=function() coin.Parent=nil end
assert(collectToken(coin,opts) and #pending==1)
walls.WallRight.Door2.BrickColor.Name="Really red"
assert(state.antDodge(root,human,state.antScan(opts)))
local escape=walk
for _=1,10 do advance() end
assert(walk==escape and distanceTo(walk)>1,"stale AntiGlide cancelled the Ant dodge")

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
	assert(chosen()==ended and not state.collectLob(ended,opts))
	assert(cancelled and server()<ended.catchAt and (not walk or distanceTo(walk)==0),"kept moving after the challenge")
end

-- Keep caller exclusions live even after the initial avoid-map snapshot.
reset()
local blocked=lob(target)
tick=function() opts.avoid[target]=5 end
assert(chosen()==blocked and not state.collectLob(blocked,opts))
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
		assert((hold or tween) and state.lobMove and state.walkOwned())
		danger,hitAt=root.Position,now
		if hold then
			moving.HumanoidRootPart.Position=p(danger.X-4)
		else
			walls.WallLeft.Door2.BrickColor.Name="Really red"
		end
	end
	assert(chosen()==item and not state.collectLob(item,opts))
	assert(danger and cancelled and cancelled-hitAt<=step+1e-6 and server()<item.deadline,"held a threatened Lob until timeout")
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
-- Heartbeat-level motion safety at 30 Hz. The fire may appear between
-- selection and arrival, inside a segment yet outside either endpoint.
do
	local oldStep=step
	step=1/30
	for _,when in ipairs({"approach","hold","grace"}) do
		reset()
		local item=lob(target)
		local prior,ignited,at=root.Position
		tick=function()
			assert((root.Position-prior).Magnitude<=6.001,"moved too far before the next fire scan")
			prior=root.Position
			if when=="hold" and distanceTo(target)>0.01 or when=="grace" and server()<item.deadline+0.07 then return end
			assert(not ignited,"continued an unsafe approach or hold")
			ignited,at=now,root.Position
			-- The part is on the floor, away from the root vertically.
			local x=at.X+(when=="approach" and 11 or -4)
			tracked.antfire[model({Position=v(x,30.52,at.Z)})]=true
		end
		assert(chosen()==item and not state.collectLob(item,opts))
		assert(ignited==now and not tween and not state.walkOwned() and opts.lobAttempted)
		assert(next(opts.antZones) and not item.caught)
		if when=="approach" then
			assert(distanceTo(at)<0.01 and distanceTo(target)>20,"crossed a new fire")
		else
			assert(walk and (walk-at).Magnitude>1,"no dodge on a new fire under the root")
		end
	end
	step=oldStep
end

-- Keep the same request through an in-flight correction and a late Bounce.
-- The old timer must never expire a new arc. CatchSpotAt, not the height
-- of the animated ball, defines the 3D interception center.
do
	local original={Make=path.Make,CanCatchAt=path.CanCatchAt,CatchSpotAt=path.CatchSpotAt,Reach=path.Reach}
	path.Reach=function() return 9.025 end
	path.Make=function(_,goal,floor,top,_,duration)
		return {TimeUp=0.25,TimeFloor=duration,goal=goal,FloorY=floor,TopY=top}
	end
	path.MakeFrom=function(pos,velocity,gravity,floor,top)
		assert(gravity==35 and floor==34 and top==36)
		return {TimeUp=0.22,TimeFloor=1.1,goal=pos,velocity=velocity,FloorY=floor,TopY=top}
	end
	path.CanCatchAt=function(f,t) return t>=f.TimeUp and t<f.TimeFloor end
	path.CatchSpotAt=function(f,t)
		local point=f.goal+(f.velocity or Vector3.zero)*t
		return v(point.X,f.TopY+3,point.Z)
	end
	path.PositionAt=function(f,t) return path.CatchSpotAt(f,t)+v(0,20,0) end
	local function launch()
		state.observeLob({ID=300,Start=origin,Goal=target,Icon="1629649299",FloorY=31,TopY=35,StartTime=server(),
			GroundBounces=1,FlightTime=0.70})
		return assert(state.lobs.live[300])
	end
	local function bounce(start)
		state.observeLob({Bounce=300,StartTime=start,Pos=p(124),Velocity=v(-24,30,0),
			Gravity=35,GroundBounces=0,FloorY=34,TopY=36})
	end
	for _,late in ipairs({false,true}) do
		reset()
		step=1/30
		timeout=now+3
		local item=launch()
		local lease,firstAim,updated
		local deadline,expiry=item.deadline,item.expires
		assert(math.abs(expiry-deadline-0.45)<1e-6 and chosen()==item)
		tick=function()
			lease=lease or state.lobMove
			assert(lease and lease==state.lobMove and lease.current(),"lost the lease at Bounce")
			if item.arc==1 then
				if late and server()<deadline+0.31 then
					if server()>deadline then
						assert(not chosen() and state.lobs.live[300]==item,"select evicted the old arc before Bounce")
					end
					return
				end
				local start=late and deadline or server()
				bounce(start)
				bounce(start) -- replay of the same packet
				assert(item.arc==2 and item.start==start and item.groundBounces==0 and state.lobs.live[300]==item)
				return
			end
			assert(item.Position and item.Position.Y==39 and state.lobs.live[300]==item,"old timer evicted the bounce")
			firstAim=firstAim or item.Position
			if (item.Position-firstAim).Magnitude>1 then updated=true end
			local t=server()-item.start
			if t>=0.65 then
				assert(updated and path.CanCatchAt(item.flight,t) and distanceTo(path.CatchSpotAt(item.flight,t))<path.Reach())
				assert(server()<item.deadline-0.35 and (not late or server()>expiry))
				state.observeLob({Caught=300,By=localPlayer.UserId})
			end
		end
		assert(state.collectLob(item,opts) and item.caught and item.by==localPlayer.UserId)
		assert(not state.walkOwned() and not state.lobMove and not tween and not state.lobs.live[300])
		step=0.01
	end
	reset()
	local unsafe=launch()
	tick=function()
		bounce(server())
		tracked.antfire[model({Position=p(90)})]=true
	end
	assert(chosen()==unsafe and not state.collectLob(unsafe,opts))
	assert(unsafe.arc==2 and not tween and not state.walkOwned() and root.Position.X<80)
	reset()
	local expired=launch()
	now+=1.17
	bounce(expired.deadline)
	assert(expired.arc==1 and not chosen() and not state.lobs.live[300],"revived an expired Lob")
	-- A faulty feed that continues to deliver arcs cannot keep ownership forever.
	reset()
	timeout=now+5
	local endless=launch()
	local start=now
	tick=function()
		if server()-endless.start>0.42 then bounce(server()) end
	end
	assert(chosen()==endless and not state.collectLob(endless,opts))
	assert(endless.arc>5 and now-start>=4 and now-start<4.03 and not state.walkOwned() and not tween)
	path.MakeFrom,path.PositionAt=nil,nil
	for name,fn in pairs(original) do path[name]=fn end
end

-- Neither a completed tween nor deadline expiry is a catch. A matching
-- late confirmation succeeds, but a different player's catch ends the job.
for _,case in ipairs({"mine","other","unknown","timeout"}) do
	reset()
	local item=lob(target)
	tick=function()
		if server()<item.deadline+0.13 then
			state.observeLob({Caught=999,By=localPlayer.UserId})
		elseif case~="timeout" then
			state.observeLob({Caught=item.id,By=if case=="mine" then localPlayer.UserId elseif case=="other" then 888 else nil})
		end
	end
	assert(chosen()==item)
	local caught=state.collectLob(item,opts)
	assert(caught==(case=="mine") and server()>=item.deadline+0.13 and server()<item.deadline+0.27)
	assert(not state.walkOwned() and not state.lobMove and not tween)
	assert(not chosen() and not state.lobs.live[item.id])
end
print("Ant Lob: timed hazards, 30 Hz fire, Bounce, Caught/By, timeout, token handoff, Precise, AntiGlide and Ant Pass passed")
