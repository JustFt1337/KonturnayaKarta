local adaptive = "Recommended: Adaptive"
local PRECISE_METHOD_PACE = "Pace Precise Targets"
local now = 0
local os = {clock=function() return now end}
local workspace = {GetServerTimeNow=function() return now end}
local root = {}
local character = {HumanoidRootPart=root, FindFirstChild=function(self,name) return self[name] end}
local human = {Parent=character, Health=100, WalkSpeed=20}
character.Humanoid = human
local localPlayer = {Character=character}
local v = {walkspeed=30, walkspeedmethod="Flat", movement="Tween", tweenmethod="Flat", tweenspeed=6}
local cfg = {vars=v, autofarm={enabled=true, precisemethod="Recommended: Precise Speed Limit", preciselimitenabled=true}}
local state = {farmEpoch=1, speedActor=human, legitWalkSpeed=20, boostsgrid={Parent=true}}

local function mod(op, value, start, disabled)
	return {Type="PlayerMovespeed", Op=op, Value=value, Start=start, RBCDisable=disabled}
end
local cache = {PlayerMovespeed={_=45}}
local data = {
	ModifierCaches={Value=cache}, RoboChallenges={},
	Modifiers={PlayerMovespeed={_={Mods={
		mod("Set",21,-2), mod("Set",24,-1), mod("Add",2), mod("Add",4,0,true), mod("Mul",1.25)
	}}}}
}
local tile = {Tag="Haste", TimerStart=0, TimerDur=1, Combo=3}
local gameApi = {Cache=function() return data end, BuffDisplay={TilesByTag={Haste=tile}, TileList={tile}}}
function state.boostBuffTypes() return {"Haste"} end
function state.boostBuffInfo() return {Mods={mod("Add",2)}} end
-- INSERT SPEED
-- INSERT OWNER
local function walk(expected)
	state.applyWalkSpeed(v.walkspeed)
	assert(math.abs(human.WalkSpeed-expected)<0.001, "WalkSpeed: "..human.WalkSpeed.." expected "..expected)
end

local speed, verified = state.gameSpeed()
assert(verified and speed == 45) -- (24 + 2 + 4 + 3*2) * 1.25, including Haste only once
walk(30)
assert(state.tweenVelocity()==60)
v.walkspeedmethod, v.tweenmethod = adaptive, adaptive
v.walkspeedadaptivebonus, v.tweenadaptivebonus = 50, 20
walk(67.5)
assert(state.tweenVelocity()==54)
v.movement = "Walk"
assert(state.tweenVelocity()==60)
v.movement = "Tween"
state.preciseChase = {character=character, at=now, epoch=1}
v.precisespeedbonus = 10
walk(49.5)
v.precisespeedbonus = 100
walk(67.5)
v.precisespeedbonus = 0
walk(45)
state.releasePreciseSpeed(state.preciseChase)
assert(human.WalkSpeed==67.5)
state.preciseChase = nil
state.restoreWalkSpeed(human)
assert(human.WalkSpeed==20)

-- Stick Bug and totem rewards temporarily release the WalkSpeed override.
-- Restoration may only undo a value this worker still owns.
do
	local function beginLoot()
		state.stickBugLootUntil=now+6
		state.restoreWalkSpeed(human)
		assert(not state.speedApplied and not state.speedWriting)
	end
	v.walkspeedmethod="Flat"
	walk(30)
	beginLoot()
	assert(human.WalkSpeed==20)
	v.walkspeed=42
	walk(20)
	state.stickBugLootUntil=nil
	walk(42)
	human.WalkSpeed=23 -- the game changed it before the property signal ran
	beginLoot()
	assert(human.WalkSpeed==23,"loot overwrote an external speed change")
	state.legitWalkSpeed=23
	v.walkspeedmethod=adaptive
	walk(23)
	state.stickBugLootUntil=nil
	walk(67.5)

	-- The reward window opens while the adaptive worker is reading stats.
	local read,reads=gameApi.Cache,0
	gameApi.Cache=function()
		reads+=1
		if reads==1 then coroutine.yield() end
		return data
	end
	local worker=coroutine.create(state.applyWalkSpeed)
	assert(coroutine.resume(worker,v.walkspeed))
	assert(coroutine.status(worker)=="suspended" and reads==1)
	beginLoot()
	assert(human.WalkSpeed==23)
	assert(coroutine.resume(worker))
	assert(coroutine.status(worker)=="dead" and human.WalkSpeed==23 and not state.speedApplied,
		"a pre-loot stat read reapplied the override")
	v.walkspeedadaptivebonus=20
	state.stickBugLootUntil=now -- only the reward finalizer releases ownership
	walk(23)
	assert(reads==1 and not state.speedApplied,"adaptive worker sampled stats during loot")
	gameApi.Cache=read
	state.stickBugLootUntil=nil
	walk(54)
	state.restoreWalkSpeed(human)
	assert(human.WalkSpeed==23 and not state.speedApplied)
	human.WalkSpeed,state.legitWalkSpeed=20,20
	v.walkspeed,v.walkspeedadaptivebonus=30,50
end
print("Stick Bug loot: Flat and Adaptive pause, external speed, suspended stat read and current settings passed")

-- A buff can change during a trip. Exercise the actual tween loop and its velocity update.
local function position(x)
	return setmetatable({x=x}, {__sub=function(a,b) return {Magnitude=math.abs(a.x-b.x)} end})
end
local stopMovement = function() end
local alignment, closed, tweenTo, lastRequest
function state.checkFarmPass() end
function state.beginMotion()
	lastRequest = {current=function() return not closed end, close=function() closed=true end}
	return lastRequest
end
function state.alignMotion(_, _, _, velocity)
	alignment = {MaxVelocity=velocity}
	return alignment
end
local RunService = {Heartbeat={}}
function RunService.Heartbeat:Wait()
	now += 0.25
	if now == 0.25 then
		assert(alignment.MaxVelocity==54)
		data.RoboChallenges.ActiveChallenge = {RoundState="Running"}
		cache.PlayerMovespeed._ = 40
	else
		assert(alignment.MaxVelocity==48, "RBCDisable did not affect the running tween")
		root.Position = position(50)
	end
end
-- INSERT TWEEN
root.Position = position(0)
root.Anchored, human.PlatformStand, human.Sit = true, true, true
tweenTo(position(50))
assert(closed)
assert(lastRequest and lastRequest.tween == true, "tweenTo must mark the motion request")
assert(root.Anchored == false and human.PlatformStand == false and human.Sit == false, "tween start must clear movement blockers")
walk(60)
now = 1
cache.PlayerMovespeed = nil -- expired Haste, rebuild from source even without a cached total
v.walkspeedadaptivebonus, v.tweenadaptivebonus = 0, 0
walk(32.5)
assert(state.tweenVelocity()==32.5)
data = {PlayerMovespeed={_=10}}
v.tweenadaptivebonus = 51
assert(state.tweenVelocity()==24, "16 stud floor before 50% bonus")
data = nil
v.walkspeedadaptivebonus, v.tweenadaptivebonus = 51, -1
walk(30)
walk(30) -- don't compound the override
assert(state.tweenVelocity()==20)
-- A live switch to slow adaptive travel can need longer than Flat's 30 s limit.
root.Position, closed, now = position(0), false, 0
v.tweenmethod = "Flat"
function RunService.Heartbeat:Wait()
	now += 0.25
	if now==0.25 then v.tweenmethod=adaptive end
	root.Position=position(root.Position.x + alignment.MaxVelocity * 0.25)
end
tweenTo(position(700))
assert(closed and now>30 and now<40)
print("Movement: Flat, Adaptive, live buffs, RBCDisable, Precise caps and restoration passed")
