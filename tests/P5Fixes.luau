-- Executed only against production fragments extracted from release.
local function eq(a, b, msg) assert(a == b, (msg or "") .. ": " .. tostring(a) .. " != " .. tostring(b)) end
local function truthy(v, msg) assert(v, msg or "expected truthy") end

-- ===== tween termination: normal, cancel, adaptive and bad incoming states =====
local Enum = {
	HumanoidStateType = {
		Running = {Name="Running"}, GettingUp = {Name="GettingUp"}, Physics = {Name="Physics"},
		FallingDown = {Name="FallingDown"}, Ragdoll = {Name="Ragdoll"},
	},
	Material = {Grass={Name="Grass"}, Air={Name="Air"}},
}
local Vector3 = {new = function(x, y, z) return {X=x, Y=y, Z=z} end}
local active
local state = {farmEpoch=1, motionGeneration=1}
local localPlayer = {}
local halts, stops = 0, 0
local function haltHumanoid() halts += 1 end
local function stopHorizontal() stops += 1 end
local function airborne() return false end
local task = {delay=function() end}
local warn = function() end
-- INSERT TWEEN RETIRE

local function newRequest(tween, completed)
	local character = {}
	local humanoid = {
		Parent=character, Health=100, PlatformStand=true, Sit=true,
		FloorMaterial=Enum.Material.Grass, _state=Enum.HumanoidStateType.Physics,
	}
	function humanoid:GetState() return self._state end
	function humanoid:ChangeState(s) self._state = s end
	function humanoid:Move() self.moved = true end
	local root = {
		Parent=character, Anchored=true, CanCollide=true,
		AssemblyLinearVelocity=Vector3.new(11,22,33),
		AssemblyAngularVelocity=Vector3.new(44,55,66),
	}
	character.Humanoid, character.HumanoidRootPart = humanoid, root
	localPlayer.Character = character
	local destroyed = 0
	local constraint = {Parent=true}
	function constraint:Destroy() destroyed += 1 self.Parent=nil end
	local part = {Parent=character, CanCollide=false}
	local request = {
		scope={close=function() return {} end}, character=character, humanoid=humanoid, root=root,
		tween=tween, completed=completed, tweenConstraints={constraint}, tweenChanged={[part]=true},
	}
	active = request
	return request, humanoid, root, constraint, part, function() return destroyed end
end
local function checkTween(label, stateName, floor, completed)
	halts, stops = 0, 0
	local request, humanoid, root, constraint, part, destroyed = newRequest(true, completed)
	humanoid._state = stateName
	humanoid.FloorMaterial = floor
	local ok = retire(request, true)
	eq(ok, true, label)
	eq(active, nil, label.." active")
	eq(constraint.Parent, nil, label.." constraint")
	eq(destroyed(), 1, label.." constraint destroy count")
	eq(part.CanCollide, true, label.." collision")
	eq(root.Anchored, false, label.." anchored")
	eq(root.AssemblyLinearVelocity.X, 0, label.." velocity")
	eq(root.AssemblyLinearVelocity.Y, 0, label.." velocity y")
	eq(root.AssemblyAngularVelocity.Z, 0, label.." angular")
	eq(humanoid.PlatformStand, false, label.." platform")
	eq(humanoid.Sit, false, label.." sit")
	eq(humanoid.moved, true, label.." stop move")
	eq(halts, 0, label.." no anti-glide halt")
	eq(stops, 0, label.." no anti-glide stop")
	if floor == Enum.Material.Air then
		eq(humanoid._state, Enum.HumanoidStateType.GettingUp, label.." getting up")
	else
		eq(humanoid._state, Enum.HumanoidStateType.Running, label.." running")
	end
end
checkTween("tween normal flat", Enum.HumanoidStateType.Physics, Enum.Material.Grass, true)
checkTween("tween cancel adaptive", Enum.HumanoidStateType.Physics, Enum.Material.Grass, false)
checkTween("tween normal adaptive", Enum.HumanoidStateType.Ragdoll, Enum.Material.Grass, true)
checkTween("tween falling down", Enum.HumanoidStateType.FallingDown, Enum.Material.Grass, true)
checkTween("tween physics in air", Enum.HumanoidStateType.Physics, Enum.Material.Air, true)

-- A non-tween request keeps the existing AntiGlide handoff.
halts, stops = 0, 0
local ordinary = newRequest(false, false)
local human = ordinary.humanoid
local ok = retire(ordinary, true)
eq(ok, true, "ordinary retire")
eq(halts, 1, "ordinary halt")
eq(stops, 1, "ordinary stop horizontal")
eq(human._state, Enum.HumanoidStateType.Physics, "ordinary state untouched")

-- ===== AutoQuest owns the field while any task is active =====
-- INSERT SIDE TASK PRIORITY
local aq = {enabled=true}
eq(questHasActiveTasks(aq, {data={{}}, data2={}}), true, "quest field task")
eq(questHasActiveTasks(aq, {data={}, data2={{}}}), true, "quest side task")
eq(questHasActiveTasks(aq, {data={}, data2={}}), false, "quest idle")
eq(questHasActiveTasks({enabled=false}, {data={{}}, data2={{}}}), false, "quest disabled")
eq(questHasActiveTasks(aq, nil), false, "quest no data")

-- ===== live TimeString forms, including H:MM:SS Playtime =====
-- INSERT TOY COOLDOWN
eq(parseToyCooldown("1:54:28 Playtime"), 6868, "playtime duration")
eq(parseToyCooldown("1:28:09 playtime"), 5289, "playtime lower")
eq(parseToyCooldown("58:23"), 3503, "mm:ss")
eq(parseToyCooldown("3:28:59"), 12539, "h:mm:ss")
eq(parseToyCooldown("45"), 45, "seconds")
eq(parseToyCooldown("(100 Honey)"), nil, "price ignored")
eq(parseToyCooldown("1:02:03 extra"), nil, "unknown suffix")

-- ===== Unavailable toy records the real timer instead of a 30s spin =====
local now = 1000
local os = {time=function() return now end, clock=function() return now end}
local timers, warnings = {}, {}
local function setTimer(name, value) timers[name] = value end
local function findMatch() return nil end
local logger = {warn=function(...) warnings[#warnings+1] = ... end}
local controls = {}
local cfg = {boosters={allowed={}}}
local lockedBoosters, delays = {}, {}
-- INSERT TOY UNAVAILABLE
unavailable({messages={}, time={}}, "Gingerbread House", "Check inside the Gingerbread House (1:54:28 Playtime)")
eq(timers["Gingerbread House"], now + 6868, "gingerbread timer")
eq(#warnings, 0, "gingerbread no warning")
unavailable({messages={}, time={}}, "Beesmas Feast", "Dig in to the Beesmas Feast (58:23)")
eq(timers["Beesmas Feast"], now + 3503, "feast timer")
eq(#warnings, 0, "feast no warning")
unavailable({messages={}, time={}}, "Mystery", "Something odd happened")
eq(timers["Mystery"], now + 30, "fallback timer")
eq(#warnings, 1, "fallback warning")

-- ===== token spawn wait and bounded collection options =====
now = 0
local picked, farmCalls, farmCounts, farmOptions = 0, 0, {}, nil
local function pickTarget(opts)
	farmOptions = opts
	if now >= 2 then picked += 1 return "Token", {Position={X=0,Y=0,Z=0}} end
end
local function farmFor(opts, maxCount)
	farmCalls += 1
	farmCounts[farmCalls] = maxCount
	farmOptions = opts
end
local RunService = {Heartbeat={}}
function RunService.Heartbeat:Wait() now += 0.5 end
local function sprouts() return 0 end
local task = {wait=function() end}
local tokenPriority = {sprout={}, autofarm={}}
local state = {}
local gameGui = {}
local memoryMatch = {}
local function setField() end
local function goToField() end
local function farmStep() end
-- INSERT TOY LOOT
eq(lootTime["Gingerbread House"], nil, "gingerbread has no token loot")
eq(lootTime["Honeyday Candles"], 3, "candles collect window")
eq(lootSpawn["Beesmas Feast"], 3, "feast spawn window")
local current = function() return true end
local target = {X=0, Y=0, Z=0}
farmCalls = 0
rewards("Beesmas Feast", target, nil, current)
eq(farmCalls, 1, "feast farm called")
eq(farmCounts[1], 10, "feast collect window")
eq(farmOptions.range, 36, "feast loot radius")
eq(farmOptions.origin, target, "feast loot origin")
assert(now >= 2 and now <= 3.5, "feast waited for spawn: "..tostring(now))
now = 0
farmCalls = 0
local function noToken() return nil end
pickTarget = noToken
rewards("Samovar", target, nil, current)
eq(now, 7, "samovar spawn timeout")
eq(farmCalls, 1, "samovar bounded farm call")
eq(farmCounts[1], 16, "samovar collect window")

-- Stockings keeps retrying live tokens instead of leaving after one miss.
now = 0
farmCalls = 0
pickTarget = function(opts)
	farmOptions = opts
	return "Token", {Position={X=0,Y=3,Z=0}}
end
farmFor = function(opts, maxCount)
	farmCalls += 1
	farmCounts[farmCalls] = maxCount
	farmOptions = opts
	now += 2
end
rewards("Stockings", target, nil, current)
assert(farmCalls >= 2, "Stockings retries")
assert(farmOptions.toyLoot, "Stockings must opt into toy token jumps")
assert(now >= 20 and now <= 22, "Stockings hard timeout "..tostring(now))
-- No remaining token: wait briefly for a late wave, then leave bounded.
now = 0
farmCalls = 0
pickTarget = noToken
farmFor = function(opts, maxCount) farmCalls += 1 end
rewards("Stockings", target, nil, current)
eq(farmCalls, 0, "Stockings no target")
assert(now >= 3 and now <= 5, "Stockings no-target bound "..tostring(now))

-- ===== high Stockings token: jump until collected, with a bounded timeout =====
do
	local clock = 0
	local os = {clock=function() return clock end}
	local token = {Parent=true, Position={X=0,Y=7,Z=0}}
	local root = {Position={X=0,Y=4,Z=0}}
	local humanoid = {Jump=false, jumps=0}
	function humanoid:MoveTo() end
	function humanoid:ChangeState() self.jumps += 1 end
	local request = {root=root, humanoid=humanoid}
	local RunService = {Heartbeat={}}
	function RunService.Heartbeat:Wait()
		clock += 0.1
		if clock >= 0.5 then token.Parent = nil end
		return true
	end
	local function tokenStillPresent(t) return t.Parent ~= nil end
	local function distanceTo() return 0 end
	local Enum = {HumanoidStateType={Jumping={}}}
	local Vector3 = {new=function(x,y,z) return {X=x,Y=y,Z=z} end}
	-- INSERT TOKEN JUMP
	for _,opts in ipairs({{}, {loot=true}, {rbc=true}, {rbcPrep=true,toyLoot=true}}) do
		assert(not tryHighTokenJump(token,opts,request), "ordinary token entered toy jump")
		assert(humanoid.jumps == 0 and not humanoid.Jump and clock == 0)
	end
	local toy = {loot=true,toyLoot=true}
	local ok = tryHighTokenJump(token,toy,request,function() end,function() return false end)
	eq(ok,true,"high token jump collect")
	assert(humanoid.jumps >= 1, "high token jump issued")
	clock = 0
	local stuck = {Parent=true, Position={X=0,Y=7,Z=0}}
	RunService.Heartbeat.Wait = function() clock += 0.1 return true end
	local ok2 = tryHighTokenJump(stuck,toy,request,function() end,function() return false end)
	eq(ok2,false,"high token timeout")
	assert(clock <= 5, "high token timeout bounded "..tostring(clock))
end

print("P5 fixes: tween cleanup, quest/snail priority, toy cooldown/token waits, Stockings jump and RBC active state passed")
