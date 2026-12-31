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

-- A toy's reward window must survive the conversion recheck too.
do
	local now, due, onProbe = 1, false, nil
	local os = {clock=function() return now end}
	local cfg = {autofarm={autopopstar=true},rbc={},combat={},convert={convertHoney=true}}
	local state = {farmEpoch=1,passEpoch=1,passOwner=coroutine.running(),config={},checkFarmPass=function() end}
	local pass = {profile=state.config,nextProbe=0,toyLoot=true}
	state.farmPass = pass
	local buffs = {["Pop Star Aura"]=true}
	local function shouldConvert()
		if onProbe then onProbe() end
		return due
	end
	-- INSERT SIDE TASK ADMISSION
	assert(state.admitSideTask("Toys"),"conversion probe cancelled active toy loot on Pop Star")
	now,due=2,true
	eq(select(2,state.admitSideTask("Toys")), "Convert due", "conversion preempts toy loot")
	now,due=3,false
	onProbe=function() state.rewardOpen=true end
	eq(select(2,state.admitSideTask("Toys")), "Reward", "reward appeared during conversion probe")
	state.rewardOpen,pass.toyLoot=nil,nil
	eq(select(2,state.admitSideTask("Toys")), "Pop Star", "new toy visits wait for star")
	state.stickBugLootUntil = math.huge
	assert(state.inStickBugLoot(), "loot guard timestamp must be active")
	assert(state.admitSideTask("Bosses"), "Stick Bug loot must keep the boss dispatcher alive")
	assert(state.admitSideTask("stickbug"), "Stick Bug loot must keep the Stick Bug worker alive")
	assert(not state.admitSideTask("Toys"), "Stick Bug loot must block optional tasks")
	state.stickBugLootUntil = nil
end

-- Feed a real AutoQuest parse and its ordinary (non-RBC) material handler.
do
	local now, sent = 100, 0
	local os = {clock=function() return now end,time=function() return now end}
	local cfg = {
		autoquest={enabled=true,goo=true,blackbear=true,goomethod="Gumdrops",bestbluefield="Bamboo Field"},
		autofarm={},toys={},misc={},planters={},beesmas={gummybeacon=true},
	}
	local quest = {Name="Goo",NPC="Black Bear",Tasks={}}
	local stats = {Quests={Active={{Name=quest.Name}}},Eggs={Gumdrops=4},PlayerActiveTimes={}}
	local workspace = {GetServerTimeNow=function() return now end}
	local progress = 0
	local gameApi = {Quests={Get=function() return quest end,Progress=function() return {{progress,0,10}} end}}
	function gameApi:Cache(key) return key and stats[key] or stats end
	function gameApi:Event(event,payload)
		eq(event,"PlayerActivesCommand")
		eq(payload.Name,"Gumdrops")
		sent+=1
	end
	local function secureCall(fn,...) return fn(...) end
	local availableFields = {["Rose Field"]=true,["Bamboo Field"]=true}
	local state, tracked, buffs = {}, {}, {}
	local planterInfo, questData = {}, {Status=function() end}
	local inventory = {time={},Fetch=function() return stats.Eggs end}
	local cache, logger = {Materials={}}, {log=function() end}
	local function saveConfig() end
	local currentFieldName, farmState = nil, {}
	function state.baseField() return "Bamboo Field" end
	function state.checkFarmPass() end
	local function setField(name) currentFieldName=name end
	local v129, useItems
	-- INSERT QUEST SETTINGS
	-- INSERT QUEST FILTER
	-- INSERT AUTOQUEST
	-- INSERT CHOOSE FIELD
	-- INSERT INVENTORY
	-- INSERT MATERIAL TIME
	-- INSERT MATERIALS
	local function run(zone,color)
		quest.Tasks[1]={Type="Collect Goo",Description="Collect 10 Goo",Zone=zone,Color=color}
		questData.data,questData.Current=nil,nil
		local opts=state.chooseFarmField()
		if opts.gooquest then useItems({Gumdrops=opts.gooquest}) end
		return currentFieldName,opts.gooquest
	end
	eq(run("Rose Field"),"Rose Field")
	eq(sent,1)
	eq(run(nil,"Blue"),"Bamboo Field")
	eq(sent,1,"ordinary cooldown")
	now+=3
	assert(select(2,run()),"any-field Goo was absent from AutoQuest")
	eq(sent,2,"any-field Goo")
	now+=3
	run("Locked Field")
	eq(sent,2,"locked field")
	cfg.autoquest.goomethod="Passive"
	run("Rose Field")
	eq(sent,2,"passive")
	cfg.autoquest.goomethod="Gumdrops"
	cache.Materials.Gumdrops={time=now-2}
	run("Rose Field")
	eq(sent,2,"table-shaped local timer")
	now+=1
	stats.PlayerActiveTimes.Gumdrops=now-2.5
	run("Rose Field")
	eq(sent,2,"server cooldown is still active at 2.5 seconds")
	now+=2
	stats.Eggs.Gumdrops=0
	run("Rose Field")
	eq(sent,2,"empty inventory")
	inventory.time.Gumdrops,stats.Eggs.Gumdrops=now,1
	run("Rose Field")
	eq(sent,3,"fresh Gumdrops stock preempts a cached negative bulk check")
	now+=3
	progress=1
	run("Rose Field")
	eq(sent,3,"completed Goo task")
	progress=0
	cfg.autoquest.goo=false
	run("Rose Field")
	eq(sent,3,"Farm Goo disabled")
	cfg.autoquest.goo=true
	tracked.gummybeacon="Bamboo Field"
	eq(run("Rose Field"),"Bamboo Field")
	eq(sent,3,"Beacon overrides a field-specific Goo quest")
	tracked.gummybeacon="Rose Field"
	eq(run(nil,"Blue"),"Rose Field")
	eq(sent,3,"Beacon overrides the selected color field")
	run("Rose Field")
	eq(sent,4,"matching Beacon field still permits Goo")
	now+=3
	run()
	eq(sent,5,"any-field Goo remains valid at Beacon")
	stats.Eggs.Enzymes=1
	cache.Materials.Enzymes={time=now-10}
	useItems({Enzymes=true})
	eq(sent,5,"legacy timers protect other materials too")
end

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

-- Sticker tokens use the game's sticker artwork. Cached Rainbow tokens and
-- physical tokens with those icons must both be recognized as stickers.
do
	local module = { GetTypes = function()
		return {
			["Walking Stick Nymph"] = { Image = "rbxassetid://15460473252" },
			["Smiley"] = { Image = "http://www.roblox.com/asset/?id=1212774" },
		}
	end }
	local stickers = { FindFirstChild = function(self, name)
		return name == "StickerTypes" and module or nil
	end }
	local ReplicatedStorage = { FindFirstChild = function(self, name)
		return name == "Stickers" and stickers or nil
	end }
	local function require(module) return module end
	local state = {}
	-- INSERT STICKER ICON
	assert(state.isStickerIcon("rbxassetid://15460473252"), "Walking Stick Nymph sticker icon")
	assert(state.isStickerIcon("http://www.roblox.com/asset/?id=1212774"), "legacy sticker URL")
	assert(not state.isStickerIcon("rbxassetid://1472135114"), "ordinary token icon")
	assert(not state.isStickerIcon(nil), "missing icon")
end

-- Auto Oil is explicit per challenge, but shares the normal material cooldown.
do
	local now, uses, saves = 1000, 0, 0
	local os = {time=function() return now end}
	local cfg = {stickbug={oil=true}}
	local cache = {Materials={}}
	local inventory = {Use=function(self, name, active)
		assert(name == "Oil" and active == true, "wrong Oil use")
		uses += 1
		return true
	end}
	local logger = {log=function() end}
	local function saveConfig() saves += 1 end
	-- INSERT STICK BUG OIL
	useStickBugOil()
	eq(uses, 1, "Auto Oil uses Oil once")
	eq(cache.Materials.Oil, now, "Auto Oil records its use")
	useStickBugOil()
	eq(uses, 1, "Auto Oil obeys the 10 minute cooldown")
	cache.Materials.Oil = {time=now - 601}
	useStickBugOil()
	eq(uses, 2, "Auto Oil reuses an expired timer")
	eq(cache.Materials.Oil, now, "Auto Oil normalizes a table-shaped timer")
	cfg.stickbug.oil = false
	cache.Materials.Oil = nil
	useStickBugOil()
	eq(uses, 2, "Auto Oil respects the switch")
end

print("P5 fixes: tween cleanup, AutoQuest Goo, quest/snail priority, toy cooldowns, protected loot and Stockings jump passed")
