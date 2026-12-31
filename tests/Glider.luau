-- Offline integration. Only native Controls creates and removes SteeringVelocity.
-- Timing of the synthetic jump/landing is a fixture, not a server hitbox model.
local function signal()
	local listeners = {}
	return {
		Connect=function(_,fn)
			listeners[fn]=true
			return {Disconnect=function() listeners[fn]=nil end}
		end,
		emit=function(...)
			for fn in pairs(table.clone(listeners)) do if listeners[fn] then fn(...) end end
		end,
	}
end
local Vec = {}
local function point(x,y,z) return setmetatable({X=x,Y=y or 0,Z=z or 0},Vec) end
function Vec.__sub(a,b) return point(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function Vec.__add(a,b) return point(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function Vec.__mul(a,b) return point(a.X*b,a.Y*b,a.Z*b) end
function Vec:Lerp(b,t) return self+(b-self)*t end
function Vec:Dot(b) return self.X*b.X+self.Y*b.Y+self.Z*b.Z end
function Vec:__index(k)
	if k=="Magnitude" or k=="magnitude" then return math.sqrt(self:Dot(self)) end
	return Vec[k]
end
local Vector3 = {new=point}
local CFrame = {lookAt=function(p,target)
	local delta=target-p
	assert(delta.Y==0 and delta.Magnitude>0,"invalid horizontal heading")
	return {LookVector=delta*(1/delta.Magnitude)}
end}
local modes = {Freefall="air",Jumping="up",Landed="down",Running="run",Physics="physics"}
local Enum = {HumanoidStateType=modes,KeyCode={Space="Space"},
	PositionAlignmentMode={OneAttachment="OneAttachment"},OrientationAlignmentMode={OneAttachment="OneAttachment"}}
local now, pending, tick, commands, gear, keys
local offset=0
local os = {clock=function() return offset+now end}
local workspace={GetServerTimeNow=function() return os.clock()+1000 end}
local task = {delay=function(dt,fn,...) table.insert(pending,{now+dt,fn,...}) end}
local function advance(dt)
	now+=dt
	for i=#pending,1,-1 do
		if pending[i][1]<=now then
			local item=table.remove(pending,i)
			item[2](table.unpack(item,3))
		end
	end
end
local function child(self,key) return self[key] end
local localPlayer={CharacterRemoving=signal()}
local char={FindFirstChild=child,GetDescendants=function() return {} end}
local human={Died=signal(),StateChanged=signal(),MoveToFinished=signal(),Parent=char}
local root={FindFirstChild=child,Parent=char,ChildAdded=signal(),RootAttachment={Name="RootAttachment"}}
localPlayer.Character,char.Humanoid,char.HumanoidRootPart=char,human,root
local currentField,currentFieldName,HUB_FIELD_NAME={Name="Field"},"Field","Hub Field"
local function getFieldAt() return currentField end
local function getRootPart() return root end
local function getHumanoid() return human end
local function distanceTo(target,flat)
	local d=target-root.Position
	return flat and math.sqrt(d.X^2+d.Z^2) or d.Magnitude
end
local function noop() end
local cfg={vars={},autofarm={preciselimitenabled=true,enabled=true},detected={},rbc={enabled=true}}
local tracked={tokenBorn={},cooling=noop,deferTarget=function(item) item.deferred=true end,comboLimitReached=noop,confirmCombo=noop}
local touchedMarks, tokenPriority={}, {autofarm={},sprout={}}
local state={checkFarmPass=noop, farmEpoch=1,rbcEpoch=4, outsideLineup=noop,pacePreciseTarget=noop,
	startPreciseChase=noop,finishPreciseChase=noop,releaseFace=noop,tokenCollectHook=true}
local running, hazards
state.rbc={Escape=noop,TakeShower=noop,RoundActive=function(strict) assert(strict) return running end,
	HazardSnapshot=function() return hazards end}
local connections={Add=function(self,key,listener)
	if self[key] then self[key]:Disconnect() end
	self[key]=listener
end}
local gameApi={ClientStatCache={Get=function(_,key) assert(key=="EquippedParachute") return gear end},Events={FindFirstChild=child}}
gameApi.Events.ParachuteCommand={FireServer=function(_,...)
	assert(select("#",...)==1)
	local arg=...
	assert(arg=="Open" or arg=="Close")
	table.insert(commands,arg)
	char.Glider=arg=="Open" and {} or nil
end}
local UserInputService={JumpRequest=signal()}
local function emit(sig) assert(sig==UserInputService.JumpRequest) sig.emit() end
local firesignal=emit
local VirtualInputManager={SendKeyEvent=function(_,down,key)
	assert(key=="Space")
	table.insert(keys,down)
	if down then emit(UserInputService.JumpRequest) end
end}
local mode,goal,jumped,fallAt,opened,closed,requests,failOpen,heading,steerAt
local launches,landings
local function velocity(on)
	root.SteeringVelocity=on and {Name="SteeringVelocity"} or nil
	char.Glider=on and {} or nil
	if on then root.ChildAdded.emit(root.SteeringVelocity) end
end
local function transition(m)
	local old=mode
	mode=m
	if mode==modes.Freefall then fallAt=now end
	if mode==modes.Running then
		if root.SteeringVelocity then landings+=1 end
		velocity(false)
	end
	human.StateChanged.emit(old,m)
end
function human:GetState() return mode end
local steering
function human:MoveTo(p) steering,goal=nil,p end
function human:Move(dir,relative)
	assert(not relative and (dir.Magnitude==0 or math.abs(dir.Magnitude-1)<1e-5))
	steering=dir
	goal=root.Position + dir*10
end
function human:ChangeState(m) transition(m) end
UserInputService.JumpRequest:Connect(function()
	requests+=1
	assert(mode==modes.Freefall and now-fallAt>=0.2,"early JumpRequest")
	if root.SteeringVelocity then
		assert(now-opened>=0.15-1e-6,"toggle throttle")
		closed=now
		velocity(false)
	else
		assert(jumped,"no first jump")
		opened=now
		launches+=1
		if not failOpen then velocity(true) end
	end
end)
local Instance={new=function(className)
	local item={ClassName=className}
	function item:Destroy() item.Parent=nil end
	return item
end}
local threads,RunService={}, {Heartbeat={},PreSimulation=signal()}
function RunService.Heartbeat:Wait()
	local dt=0.01
	advance(dt)
	assert(now<12,"unbounded motion")
	if human.Jump then
		if state.glider.active then
			assert(mode~=modes.Jumping,"Jump remained pressed after takeoff")
		else
			human.Jump=false
		end
		jumped,opened,steerAt=now,nil,nil
		transition(modes.Jumping)
	end
	if mode==modes.Jumping and now-jumped>=0.05 then transition(modes.Freefall) end
	if root.SteeringVelocity then
		if not steerAt or now-steerAt>=0.1 then
			steerAt=now
			heading=steering or root.CFrame.LookVector
		end
		root.Position+=heading*(70*dt)-point(0,24*dt)
	elseif goal then
		local delta=point(goal.X-root.Position.X,0,goal.Z-root.Position.Z)
		if delta.Magnitude>0 then root.Position+=delta*math.min(1,human.WalkSpeed*dt/delta.Magnitude) end
		if jumped and not opened and mode~=modes.Running then root.Position+=point(0,55*dt)
		elseif mode==modes.Freefall then root.Position-=point(0,50*dt) end
	end
	if root.Position.Y<=0 and mode==modes.Freefall then
		root.Position=point(root.Position.X,0,root.Position.Z)
		transition(modes.Running)
	end
	if tick then tick() end
	return dt
end
local function stopMovement() state.cancelWalk() end
local isPathClear,tweenTo,collectObject
local function tokenRank() return 999 end
local buffNames={}
local function eligible() return true end
local function waitConvertMark(last) return last end
local function holdPrecise() end
local selected, object
local function pickTarget() return selected,object end
function state.tweenVelocity() return 80 end
function state.alignMotion() return {} end
-- INSERT REGISTRY
state.farmCore={Registry=Registry}
-- INSERT MOTION
-- INSERT CONTROLLER
-- INSERT TWEEN
-- INSERT PATH
-- INSERT PLANNER
-- INSERT COCONUT
-- INSERT AGE
-- INSERT LIVENESS
-- INSERT DEADLINES
-- INSERT TOKEN
-- INSERT COLLECT
-- INSERT FOLLOW
-- INSERT SHOWERS
-- INSERT COCOS
-- INSERT COMBO
-- INSERT DISPATCH
end

-- INSERT ALIGN
local glider=state.glider
local function reset()
	assert(not state.walkOwned() and not glider.active,"lease leak")
	offset+=20
	now,pending,tick,commands,gear,keys=0,{},nil,{},"Glider",{}
	currentFieldName= "Field"
	localPlayer.Character=char
	root.Position,root.Anchored,root.CFrame=point(0),false,CFrame.lookAt(point(0),point(1))
	velocity(false)
	human.Jump,human.WalkSpeed,human.Health=false,40,100
	steering=nil
	launches,landings=0,0
	mode,goal,jumped,fallAt,opened,closed,requests,failOpen,heading,steerAt=modes.Running,nil,nil,nil,nil,nil,0,false,nil,nil
	cfg.vars={smartgliderdash=true,glidertweencover=true}
	cfg.detected={}
	cfg.autofarm.comboamount,cfg.autofarm.farmshowers,cfg.autofarm.farmcoconuts=0,true,true
	state.stop,state.unloading,state.convertRun,state.idleMove=nil,nil,nil,{target=point(-1)}
	state.tokenAnimatorMap=nil
	state.checkFarmPass=noop
	touchedMarks,tracked.precise2,tracked.precisegroup,tracked.tokenCollected={},{},{},{}
	tracked.tokens,tracked.tokenlink,tracked.showers,tracked.showerClock={},{},{},{}
	tracked.coconuts,tracked.combococonuts={},{}
	tokenPriority.autofarm,tokenPriority.sprout={},{}
	running,hazards,firesignal=true,{},emit
	-- Bind a new character epoch and monotonic clock for each case.
	glider:Bind(human)
end

for _,outcome in ipairs({"finish","cancel","death","respawn","error","stop","unload","short","none","parachute","existing","steering","off","unexpected"}) do
	reset()
	local d=outcome=="short" and 19.99 or 20
	if outcome=="none" then gear="None" end
	if outcome=="parachute" then gear="Parachute" end
	if outcome=="existing" then char.Glider={} end
	if outcome=="steering" then root.SteeringVelocity={} end
	if outcome=="off" then cfg.vars.glidertweencover=false end
	tick=function()
		if outcome=="cancel" then state.cancelWalk()
		elseif outcome=="death" then human.Health=0 human.Died.emit()
		elseif outcome=="respawn" then localPlayer.Character={} localPlayer.CharacterRemoving.emit(char)
		elseif outcome=="error" then error("injected tween error")
		elseif outcome=="stop" then state.stop=true
		elseif outcome=="unload" then state.unloading=true stopMovement()
		elseif outcome=="unexpected" then
			opened,jumped=now,now-0.3
			transition(modes.Freefall)
			fallAt=now-0.3
			velocity(true)
		end
		root.Position=point(d)
	end
	local ok=pcall(tweenTo,point(d))
	local cover=gear=="Glider" and d>=20 and outcome~="off"
	local existing=outcome=="existing" or outcome=="steering"
	assert(table.concat(commands,",")==(cover and (existing and "Close" or "Open,Close") or ""),outcome)
	local finishes=outcome~="cancel" and outcome~="death" and outcome~="respawn" and outcome~="error" and outcome~="stop" and outcome~="unload"
	assert(ok==finishes and not state.walkOwned(),outcome)
	advance(0.17)
	assert(requests==(outcome=="unexpected" and 1 or 0) and (jumped==nil)==(outcome~="unexpected"),outcome)
	if outcome=="existing" then assert(not char.Glider) end
	assert((root.SteeringVelocity~=nil)==(outcome=="steering"),outcome)
end
for _,existingFlight in ipairs({"existing","steering"}) do
	reset()
	if existingFlight=="existing" then char.Glider={} else root.SteeringVelocity={} end
	tick=function()
		state.cancelWalk()
		root.Position=point(20)
	end
	local ok=pcall(tweenTo,point(20))
	assert(not ok and table.concat(commands,",")=="Close" and not state.walkOwned(),existingFlight.." cancellation")
	advance(0.17)
	assert(requests==0 and (jumped==nil),existingFlight.." cancellation request")
	if existingFlight=="existing" then assert(not char.Glider) end
	assert((root.SteeringVelocity~=nil)==(existingFlight=="steering"),existingFlight.." cancellation")
end
-- The real alignMotion replaces Physics with a short lift and Freefall.
do
	reset()
	local steps=0
	tick=function()
		steps+=1
		if steps==1 then
			root.Position=point(0,1,0)
			RunService.PreSimulation:emit()
		else
			root.Position=point(20,25,0)
		end
	end
	local previousAlign=state.alignMotion
	state.alignMotion=productionAlignMotion
	local ok=pcall(tweenTo,point(20,25,0))
	state.alignMotion=previousAlign
	assert(ok and steps==2 and mode==modes.Freefall,"cover tween did not reach Freefall")
	assert(table.concat(commands,",")=="Open,Close","cover tween did not close on completion")
end
print("Cover: 20 studs, equipment, existing flight, Freefall alignment, cancellation, death, replacement, errors and unexpected velocity passed")

local function mark(id,x,seconds)
	local item={ID=id,Name=true,Position=point(x),ExpiresAt=os.clock()+(seconds or 6)}
	tracked.precise2[id],tracked.precisegroup[id]=item,123
	return item
end
for _,distance in ipairs({22,36,55}) do
	reset()
	local m=mark(3,distance)
	local version=state.motionGeneration or 0
	assert(collectObject(m,nil,3,nil,nil,nil,nil,true,nil,{}))
	assert(opened and opened-fallAt>=0.21 and now<=2.5 and human.WalkSpeed==40)
	assert(mode==modes.Running and not root.SteeringVelocity and distanceTo(m.Position)<5 and touchedMarks[m])
	assert(not state.idleMove and state.motionGeneration==version+2 and #commands==0)
	assert(requests==1 or closed and requests==2)
end
reset()
local a,b,c=mark(1,43),mark(2,86),mark(3,129)
assert(followMarks(a,{})==c and touchedMarks[a] and touchedMarks[b] and touchedMarks[c])
assert(launches==3 and requests+landings==6 and now<4 and mode==modes.Running and distanceTo(c.Position)<5,"all three legs should glide")
reset()
local distant=mark(3,55,1.22)
cfg.vars.smartgliderdash=false
assert(not state.preciseOrder({distant},{},40,nil,3))
cfg.vars.smartgliderdash=true
local route,cost=state.preciseOrder({distant},{},40,nil,3)
assert(route[1]==distant and cost<1.22)
local first,second=mark(1,1),mark(2,2)
touchedMarks[first]=true
assert(followMarks(second,{})==distant and touchedMarks[first] and touchedMarks[second] and touchedMarks[distant])
assert(distanceTo(distant.Position)<5 and mode==modes.Running and requests>=1)
reset()
local avoid={[{Position=point(12)}]=3}
assert(not glider:DashTo(point(25),{kind="precise",avoid=avoid}))
for _,key in ipairs({"ant","toyLoot"}) do assert(not glider:DashTo(point(32),{kind="precise",[key]=true})) end
for _,key in ipairs({"convertRun","unloading","stop"}) do
	state[key]=true
	assert(not glider:DashTo(point(32),{kind="precise"}))
	state[key]=nil
end
local occupied=state.beginMotion(char,human,root)
assert(not glider:DashTo(point(32),{kind="precise"}) and occupied.current())
occupied.close(true)
currentFieldName=HUB_FIELD_NAME
assert(not glider:DashTo(point(32),{kind="precise"}))
currentFieldName="Field"
assert(not glider:DashTo(point(16),{kind="precise"}))
gear="Parachute"
assert(not glider:DashTo(point(28),{kind="precise"}))
gear="Glider"
human.WalkSpeed=65
assert(not glider:DashTo(point(28),{kind="precise"}))
assert(not jumped and requests==0)
print("Precise: real DashTo, 3D arrival, Stand, third-leg deadline, speed limit, ownership, Ant, Hub, blocked path passed")

-- A short leg at low MS is worth a jump. The ETA includes ground movement.
for _,kind in ipairs({"token","precise","showers","coconuts","combococonuts"}) do
	reset()
	human.WalkSpeed=8
	local eta=glider:Estimate(kind,12,8,{},1)
	assert(eta and math.abs(eta-(.28+(12-8*.28)/70))<1e-6,kind)
	assert(not glider:CanDash(point(9.9),{kind=kind,deadline=os.clock()+1}))
	assert(not glider:CanDash(point(12),{kind=kind,deadline=os.clock()+.33}))
	assert(glider:DashTo(point(12),{kind=kind,deadline=os.clock()+1}) and launches==1,kind)
	assert(distanceTo(point(12))<3 and not human.Jump and not state.walkOwned(),kind)
end
reset()
human.WalkSpeed=0
assert(not glider:CanDash(point(28),{kind="precise"}))
reset()
tick=function() if jumped then state.cancelWalk() end end
assert(not pcall(function() glider:DashTo(point(25),{kind="precise"}) end))
assert(not human.Jump and requests==0 and not glider.active)

-- Turn after a valid first touch near the ground. Only part of the second
-- leg fits in the remaining flight. Controls must receive a new heading.
reset()
human.WalkSpeed=15
local firstMark,secondMark=mark(1,37),mark(2,37)
secondMark.Position=point(37,0,20)
local turned=false
tick=function()
	if steering and steering.Z>.8 and root.SteeringVelocity then
		assert(touchedMarks[firstMark] and not touchedMarks[secondMark])
		turned=true
	end
end
local nextMark,attempt=state.glideCast(firstMark,{},true,os.clock()+4)
assert(turned and nextMark==secondMark and not attempt and not touchedMarks[secondMark])
assert(mode==modes.Running and not state.walkOwned() and not human.Jump)
print("Glider: short low-MS dashes, remaining ETA, jump release, airborne turn and grounded handoff passed")

local function token(d,life)
	local t={Name=true,Icon="rbxassetid://777",Position=point(d),ExpiresAt=os.clock()+life}
	tracked.tokens[t]=true
	return t
end
-- Cross the platform boundary in one worker with both glider settings enabled.
-- Use a starred pickup to exercise Smart Dash independently of Tween Cover.
coroutine.wrap(function()
	reset()
	local run={stickbug=true,stickPlatform={},owner=coroutine.running()}
	state.combatRun=run
	local align, fieldTokens=state.alignMotion,tracked.fieldTokens
	state.alignMotion=productionAlignMotion
	tokenPriority.sprout["777"]=true
	for _,onPlatform in ipairs({true,false}) do
		if not onPlatform then run.stickPlatform=nil end
		local destination=root.Position+point(32)
		tick=function()
			if onPlatform then assert(mode==modes.Physics,"platform tween entered cover flight") end
			root.Position=destination
		end
		tweenTo(destination,true)
		assert(not state.walkOwned() and table.concat(commands,",")==(onPlatform and "" or "Open,Close"),
			"Tween Cover must be suppressed only on the Stick Bug platform")
		local t=token(root.Position.X+28,2)
		tracked.fieldTokens=function() return {[t]={position=t.Position}} end
		local opts={loot=true}
		local priority,target=chooseTokens(opts)
		assert(priority=="Priority" and target==t)
		tick=function() if distanceTo(t.Position)<1.5 then tracked.tokenCollected[t]=true end end
		assert(collectToken(target,opts) and tracked.tokenCollected[t] and not t.deferred)
		assert(not glider.active and not state.walkOwned() and not root.SteeringVelocity)
		if onPlatform then
			assert(not jumped and requests==0 and not opened,"platform pickup deployed Smart Dash")
		else
			assert(requests==2 and opened and closed,"Smart Dash stayed disabled after leaving the platform")
		end
		assert(cfg.vars.smartgliderdash and cfg.vars.glidertweencover)
	end
	state.combatRun,state.alignMotion,tracked.fieldTokens=nil,align,fieldTokens
end)()
print("Stick Bug: platform tween and priority pickup stay grounded, then Cover and Smart Dash resume")
for _,case in ipairs({"ability","loot","normal","short","late","timeout","vim","throw"}) do
	reset()
	local t=token(case=="short" and 16 or 28,case=="late" and 0.42 or 2)
	local loot=case=="loot"
	if case~="normal" then (loot and tokenPriority.sprout or tokenPriority.autofarm)["777"]=true end
	if case=="timeout" then failOpen=true end
	if case=="vim" then firesignal=nil elseif case=="throw" then firesignal=function() error("unavailable") end end
	tick=function()
		if distanceTo(t.Position)<1.5 then tracked.tokenCollected[t]=true end
	end
	assert(collectToken(t,{loot=loot}) and tracked.tokenCollected[t] and not t.deferred,case)
	if case=="normal" or case=="short" or case=="late" then assert(not jumped and requests==0,case)
	elseif case=="timeout" then assert(requests==1 and opened and now-opened>=0.35 and mode==modes.Running)
	else assert(requests==2 and closed and distanceTo(t.Position)<5,case) end
	if case=="vim" or case=="throw" then assert(#keys==4 and keys[1] and not keys[2] and keys[3] and not keys[4]) end
end
reset()
-- The real animator deadline and final Smart Wait both use a physical token.
local physical={Name="Part",Parent=true,Transparency=0,FindFirstChild=child,Position=point(32),
	FrontDecal={Texture="rbxassetid://777",Transparency=0}}
local waiting,expires=false,workspace:GetServerTimeNow()+3
local smartWait=waitForToken
waitForToken=function(...)
	assert(mode==modes.Running and distanceTo(physical.Position)<1.5,"airborne Smart Wait")
	waiting=true
	return smartWait(...)
end
state.tokenAnimatorMap=function() return {{Body=physical,EndTime=expires}} end
cfg.autofarm.tokenhold=0.25
tokenPriority.autofarm["777"]=true
tick=function() if waiting then tracked.tokenCollected[physical]=true end end
assert(collectToken(physical,{}) and not physical.deferred and requests==2 and waiting)
waitForToken=smartWait
cfg.autofarm.tokenhold=nil
reset()
local unknown=token(36,1)
unknown.ExpiresAt=nil
tokenPriority.autofarm["777"]=true
tick=function() if distanceTo(unknown.Position)<1.5 then tracked.tokenCollected[unknown]=true end end
assert(collectToken(unknown,{}) and not jumped,"unknown token deadline should keep walking")
reset()
local t=token(56,1.36)
tracked.fieldTokens=function() return {[t]={position=t.Position}} end
assert(not chooseTokens({}))
tokenPriority.autofarm["777"]=true
assert(chooseTokens({})=="Priority")
print("Tokens: starred ability/loot, ordinary, distance and deadline cutoffs, timeout walk, Space fallback passed")

for _,row in ipairs({{"showers","fastshowertween",showers},{"coconuts","fastcoconuttween",coconuts},
	{"combococonuts","fastcombococonuttween",combo}}) do
	reset()
	local key,flag,choose=table.unpack(row)
	local item={Name=true,Position=point(56),End=os.clock()+1.20}
	tracked[key][item]=true
	tracked.showerClock[item]=item.End-2
	assert(choose({}),key)
	selected,object=choose({})
	assert(object==item and dispatchTarget({}),key)
	assert(opened and distanceTo(item.Position)<5 and not state.walkOwned(),key)
	reset()
	cfg.detected[flag]=true
	-- Fast Shower can only hop within 22 studs. A longer leg can still glide.
	if key=="showers" then
		assert(glider:CanDash(point(32),{kind=key,deadline=os.clock()+2}))
	else
		assert(not glider:DashTo(point(32),{kind=key,deadline=os.clock()+2}) and not jumped and requests==0)
	end
	cfg.detected[flag]=false
	assert(not glider:CanDash(point(32),{kind=key,deadline=os.clock()+0.52}))
	assert(glider:CanDash(point(28),{kind=key,deadline=os.clock()+0.55}))
end
print("Star Shower, Coconut and Combo: selectors, dispatch, fast-mode exclusion and deadlines passed")

reset()
human.WalkSpeed=25
local dodge={kind="evade",impact=0.549,rbc=true}
assert(not glider:DashTo(point(24),dodge) and not jumped)
dodge.impact=0.55
assert(not glider:DashTo(point(19.99),dodge))
assert(glider:DashTo(point(20),dodge) and opened)
reset()
dodge.impact=0.12
human.WalkSpeed=65
jumped=-0.05
root.Position=point(0,20)
transition(modes.Freefall)
advance(0.19)
assert(not glider:DashTo(point(18),dodge))
advance(0.02)
assert(glider:DashTo(point(18),dodge) and opened==0.21 and closed)
print("Evade: ground collision threshold, fast walk, ready Freefall passed")

-- Feed the production planner and DashTo one timed saw without mocking the handoff.
do
	local position,vector=point(0),point(100,0,100)
	local rbc
	rbc={
		-- INSERT MOVING
		-- INSERT ESCAPE
	}
	local original=state.rbc
	for key,value in pairs(original) do if not rbc[key] then rbc[key]=value end end
	state.rbc=rbc
	for _,case in ipairs({"far","near","air","quick","fallback"}) do
		reset()
		human.WalkSpeed=case=="quick" and 65 or 25
		local midair=case=="air" or case=="quick"
		if midair then
			jumped=-0.05
			root.Position=point(0,20)
			transition(modes.Freefall)
			advance(0.21)
		end
		local start=os.clock()
		local x=(case=="far" or case=="fallback") and -20 or -17
		rbc.HazardSnapshot=function()
			local time=os.clock()
			local frame={field=currentField,time=time,validUntil=time+0.05,farm=state.farmEpoch,epoch=state.rbcEpoch}
			local t=time-start
			return {{point(x+24*t),0,0,5,vx=24,vz=0,life=2-t,time=time}},frame
		end
		if case=="fallback" then failOpen=true end
		assert(rbc.Escape() and not state.walkOwned(),case)
		if case=="near" then
			assert(not jumped and root.Position.Magnitude>0 and requests==0,case)
		elseif case=="fallback" then
			assert(requests==1 and not root.SteeringVelocity,case)
		else
			assert(opened and not root.SteeringVelocity and root.Position.Magnitude>=18,case)
		end
	end
	state.rbc=original
	print("Motion owner + RBC SafePoint + moving saw: takeoff, walking, Freefall and failed deployment passed")
end

for _,case in ipairs({"stop","cancel","round","vanish","threat","pass","unload","deadline","generation","hang"}) do
	reset()
	local m=mark(1,45)
	local opts={kind="precise",rbc=true,live=function() return not m.Gone end}
	tick=function()
		if not root.SteeringVelocity then return end
		if case=="stop" then state.stop=true
		elseif case=="unload" then state.unloading=true
		elseif case=="cancel" then state.cancelWalk()
		elseif case=="round" then running=false
		elseif case=="vanish" then m.Gone=true
		elseif case=="threat" then opts.avoid={[{Position=point(30)}]=4}
		elseif case=="pass" then state.checkFarmPass=function() error("return",0) end
		elseif case=="deadline" then opts.deadline=os.clock()
		elseif case=="generation" then state.farmEpoch+=1
		elseif case=="hang" then root.Position=point(10,18) end
	end
	local ok,done=pcall(function() return glider:DashTo(m.Position,opts) end)
	assert((not ok or not done) and not glider.active and not state.walkOwned(),case)
	assert(now<2.511 and (case~="hang" or now>=2.49),case)
	advance(0.17)
	assert(opened and closed and not root.SteeringVelocity and requests==2,case)
end
reset()
-- Late Space delivery after a cancellation must close once. A pending
-- close for an obsolete velocity must never toggle a later manual flight.
for _,replace in ipairs({false,true}) do
	reset()
	firesignal=function()
		task.delay(0.04,function() opened=now velocity(true) end)
		state.cancelWalk()
	end
	local ok=pcall(function() glider:DashTo(point(40),{kind="precise"}) end)
	assert(not ok and not state.walkOwned())
	firesignal=emit
	for _=1,8 do advance(0.01) end
	assert(root.SteeringVelocity)
	if replace then velocity(true) end
	for _=1,20 do advance(0.01) end
	assert((root.SteeringVelocity~=nil)==replace and requests==(replace and 0 or 1))
end
reset()
local toy=token(0,5)
toy.Position=point(0,7)
tick=function()
	if not opened and now>0.27 then
		opened=now
		velocity(true)
	end
	if closed then tracked.tokenCollected[toy]=true end
end
-- The accidental deploy is owned by Controls during a Stockings jump.
local request=state.beginMotion(char,human,root)
root.CFrame=CFrame.lookAt(point(0),point(1))
tryHighTokenJump(toy,{toyLoot=true},request,noop,noop)
request.close(true)
-- Even when lateral motion has already ended the toy attempt, the throttle-bound close survives.
for _=1,16 do advance(0.01) end
assert(closed and closed-opened<0.18 and requests==1 and not root.SteeringVelocity)
print("Cleanup: stop, unload, cancellation, round, target loss, hazard, pass, deadline, epoch, 2.5s and Stockings passed")
