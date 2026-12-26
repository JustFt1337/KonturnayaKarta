-- Production flower, character and Ant startup handlers on a deterministic clock.
local function noop() end
local function object(t)
	function t:FindFirstChild(name) return self[name] end
	return t
end
local function signal()
	return {Connect=function(_,fn) return {fire=fn,Disconnect=noop} end}
end
local connections = {}
function connections:Get(k) return self[k] end
function connections:Add(k,c) self[k]=c end
function connections:Cancel(k) self[k]=nil end
local now, step = 100, noop
local os = {clock=function() return now end}
local task = {wait=function(dt) now+=dt step() end}
local RunService = {Heartbeat=signal()}
local player = {UserId=7}
local localPlayer = player
local cfg = {ant={enabled=true,waitforbees=true},autoquest={},autofarm={},combat={}}
local state = {fightCheck=function() return noop end,tweenVelocity=function() return 100 end,bees=50}
local farmState, tracked, buffs = {}, {leaves={},antfire={}}, {}
local challenge = object{Busy={Value=false},Platform={Position=0}}
local fire = {}
local function particles(parent)
	return {Name="FireParticles",Parent=parent,IsDescendantOf=function() return true end}
end
local flowers = {DescendantAdded=signal(), DescendantRemoving=signal(),
	GetDescendants=function() return {particles(fire)} end}
local workspace = object{Flowers=flowers,Toys=object{["Ant Challenge"]=challenge}}
local watchFlowers, doAntChallenge
local function typeof(v) return type(v)=="table" and v.kind or type(v) end
local function pos(x)
	return setmetatable({kind="Vector3",x=x},{__sub=function(a,b) return {Magnitude=math.abs(a.x-b.x)} end})
end
local bed = object{BeeCFrame={IsA=function(_,name) return name=="CFrameValue" end,Value={kind="CFrame",Position=pos(21)}}}
state.hive = object{Cells={GetChildren=function() return {bed} end}}
local hive = {Cell={},AnimState={Anim="Sleep"}}
local parked = {File={Type="Fire"},Body={Position=pos(21)},AnimState={Anim="Sleep"}}
local bees = {hive,parked,
	{File={Type="Fire"},Body={Position=pos(91)},AnimState={Anim="Sleep"}},
	{File={Type="Demon"},AnimState={Anim="Sleep"}},
	{Temporary=true,Body={Position=pos(21)},AnimState={Anim="Sleep"}}}
local ReplicatedStorage = object{LocalAnimation=object{LocalBees={}}}
local unavailable = false
local function require(module)
	assert(module==ReplicatedStorage.LocalAnimation.LocalBees)
	if unavailable then error("module unavailable") end
	return {GetOwnerBeeArrays=function()
		return {[7]=bees,[9]={{Cell={},AnimState={Anim="Sleep"}}}}
	end}
end
local logger, reportStatus, goTo = {log=noop}, noop, noop
local inventory = {Has=function() return true end}
local function secureCall(fn,_,...) return fn(...) end
local quest = {questID="ID",Title="Test",taskIndex=1}
local objective = {Type="Defeat Monsters",MonsterType="Army Ant"}
local active, fraction = true, 0
local planterInfo = {questEnabled=function() return true end}
local gameApi = {
	Cache=function() return {Quests={Active=active and {{Name="ID"}} or {}}} end,
	Quests={
		Get=function(name) assert(name=="ID") return {Tasks={objective}} end,
		Progress=function(name) assert(name=="Test") return {{fraction}} end,
	},
	Toys=function(toy) assert(toy==challenge) error("spent",0) end,
}

-- INSERT FLOWERS
-- INSERT CHARACTER
-- INSERT CHALLENGE

watchFlowers(true)
local added, removed = connections.flowers, connections.flowers2
assert(tracked.antfire[fire]==1)
cfg.ant.enabled, challenge.Busy.Value = false, true
watchFlowers(false)
assert(connections.flowers==added and connections.flowers2==removed and tracked.antfire[fire]==1)
local fresh = particles({})
added.fire(fresh)
assert(tracked.antfire[fresh.Parent]==1)
removed.fire(fresh)
assert(not tracked.antfire[fresh.Parent])
challenge.Busy.Value, buffs.AntChallenge = false, true
connections.antFireRetire.fire()
assert(connections.flowers==added and tracked.antfire[fire]==1)
buffs.AntChallenge=nil
connections.antFireRetire.fire()
assert(not next(tracked.antfire) and not connections.flowers and not connections.flowers2 and not connections.antFireRetire)

cfg.ant.enabled=true
local function wanted() return not state.stop and cfg.ant.enabled end
local function wait(duration,hook,expected)
	local start=now
	step=function() hook(now-start) end
	assert(state.waitForAntBees(noop,wanted)==expected)
	assert(now-start==duration,"unexpected wait "..(now-start))
	step=noop
end
assert(state.antSleepingBees()==2)
parked.AnimState.Anim="Fly"
assert(state.antSleepingBees()==1)
wait(3,function(t)
	unavailable = t>=1 and t<3
	if t==2 then hive.AnimState.Anim="Fly" end
end,true)
assert(state.antSleepingBees()==0)
wait(0,noop,true)
unavailable=true
wait(0,noop,true)
unavailable=false
local function spawn()
	local human={Died=signal(),WalkSpeed=16,GetPropertyChangedSignal=signal}
	player.Character={WaitForChild=function() return human end}
	bindCharacter(player.Character)
end
spawn()
connections.died.fire()
assert(state.antDeathAt==now)
now+=2.5
spawn()
assert(state.antRespawnAt==now)
state.passOwner,state.farmPass=coroutine.running(),{deadline=now+330}
local budget=state.farmPass.deadline
wait(35,function(t)
	if t==22 then hive.AnimState.Anim="Sleep" end
	if t==35 then hive.AnimState.Anim="Fly" end
end,true)
assert(state.farmPass.deadline==budget+35)
state.antDeathAt,state.antRespawnAt=now,nil
unavailable=true
wait(25,noop,true)
unavailable=false
hive.AnimState.Anim="Sleep"
wait(60,noop,true)
wait(0.25,function() state.stop=true end,false)
state.stop=false
wait(0.25,function() cfg.ant.enabled=false end,false)

-- The activation sentinel ends the test exactly at the Ant Pass spend.
local function start(source,hook,expected)
	step=hook
	local ok,err=pcall(doAntChallenge,source)
	assert(ok or err=="spent",tostring(err))
	assert((err=="spent")==expected)
	step=noop
end
cfg.ant.enabled=true
cfg.ant.waitforbees=false
start(nil,function() cfg.ant.enabled=false end,false)
cfg.ant.enabled,cfg.ant.waitforbees=true,true
start(nil,function() cfg.ant.enabled=false end,false)
cfg.ant.enabled=true
local ticks=0
start(nil,function()
	ticks+=1
	if ticks==2 then cfg.ant.enabled=false end
end,false)
assert(ticks==2)
cfg.ant.enabled,ticks=true,0
start(nil,function()
	ticks+=1
	if ticks==2 then state.stop=true end
end,false)
assert(ticks==2)
state.stop,cfg.ant.enabled=false,false
cfg.autoquest={enabled=true,ants=true,pollen=true}
start(quest,function() fraction=1 hive.AnimState.Anim="Fly" end,false)
fraction=0
start(quest,function() active=false end,false)
active=true
start(quest,noop,true)
objective={Type="Collect Pollen",Zone="Ant Field"}
start(quest,function() cfg.autoquest.pollen=false end,false)
cfg.autoquest.pollen=true
start(quest,noop,true)
print("Ant start: live fire subscriptions, hive sleep, respawn, timeout, cancellation and fresh quest checks passed")
