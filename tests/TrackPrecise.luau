-- Runs the production tokenFilter.LocalFX precise handler (see trackprecise.py).
local now = 0
local os = {clock=function() return now end,time=function() return now end}
local task = {delay=function() end}
local tracked = {
	precise2 = {},
	precisegroup = {},
	preciseTouches = {},
	preciseCasts = {},
}
local localPlayer = {}
local cfg = {autofarm={},antilag={precise=false}}
local state = {}
local logger = {warn=function() end}
local workspace = {ServerTime={Value=0}}
local threadCount = 0
local timers = {}
local threads = {Launch=function(_,id,seconds,callback)
	timers[#timers+1] = {id=id,due=now+seconds,callback=callback}
end}
local tokenFilter
tokenFilter = {
-- INSERT LOCALFX
}

local position, otherPosition = {X=0,Y=0,Z=0}, {X=1,Y=0,Z=0}

local function reset()
	now = 0
	threadCount = 0
	timers = {}
	tracked.precise2 = {}
	tracked.precisegroup = {}
	tracked.preciseTouches = {}
	tracked.preciseCasts = {}
	tracked.preciseKeySerial = nil
end

local function advance(seconds)
	local target = now + seconds
	while true do
		local bestIndex, best
		for index, timer in ipairs(timers) do
			if timer.due <= target and (not best or timer.due < best.due) then
				bestIndex, best = index, timer
			end
		end
		if not best then break end
		table.remove(timers, bestIndex)
		now = best.due
		best.callback()
	end
	now = target
end

local function emit(name, data)
	return tokenFilter:LocalFX(name, data)
end

local function make(data)
	data.Action = "Make"
	data.Player = data.Player or localPlayer
	data.Pos = data.Pos or position
	emit("LocalTargetPracticeBeam", data)
end

local function touch(data)
	data.Action = "Touch"
	emit("LocalTargetPracticeBeam", data)
end

-- 1. Touch before Make must not be lost.
reset()
touch({ID=101,FEID=7})
assert(tracked.preciseTouches[101] and #tracked.preciseTouches[101] == 1)
make({ID=101,FEID=7})
assert(tracked.precise2[101] and tracked.precise2[101].Touched)
assert(not tracked.preciseTouches[101])
reset()
touch({ID=102})
make({ID=102,FEID=9})
assert(tracked.precise2[102] and tracked.precise2[102].Touched)

-- 2. Repeated Make must preserve Touched and keep one object.
reset()
make({ID=201,FEID=1,Pos=position})
local repeated = tracked.precise2[201]
assert(repeated)
touch({ID=201,FEID=1})
assert(repeated.Touched)
make({ID=201,FEID=1,Pos=otherPosition,Mark=true})
assert(tracked.precise2[201] == repeated)
assert(repeated.Touched and repeated.Mark and repeated.Position == otherPosition)
assert(tracked.preciseCasts[1].Count == 1)

-- 3. Reusing an ID from another bee keeps the old history and expiry separate.
reset()
make({ID=301,FEID=11,Pos=position})
local old = tracked.precise2[301]
local oldGroup = tracked.precisegroup[301]
touch({ID=301,FEID=11})
assert(old and old.Touched)
now = 2
make({ID=301,FEID=12,Pos=otherPosition})
local current = tracked.precise2[301]
assert(current and current ~= old and current.FEID == 12)
local oldKey
for key, item in pairs(tracked.precise2) do
	if item == old then oldKey = key break end
end
assert(oldKey and oldKey ~= 301)
assert(tracked.precisegroup[oldKey] == oldGroup)
assert(old.Touched and not current.Touched)
assert(current.Group ~= old.Group)
touch({ID=301,FEID=11})
touch({ID=301,FEID=12})
assert(old.Touched and current.Touched)
advance(0.5)
assert(tracked.precise2[301] == current)
local oldStillLive = false
for _, item in pairs(tracked.precise2) do
	if item == old then oldStillLive = true end
end
assert(not oldStillLive)
advance(2)
assert(not next(tracked.precise2) and not next(tracked.precisegroup))
reset()
make({ID=302,FEID=51})
local firstOwner = tracked.precise2[302]
touch({ID=302,FEID=51})
now = 1
make({ID=302,FEID=52})
local secondOwner = tracked.precise2[302]
now = 2
make({ID=302,FEID=51,Mark=true})
assert(tracked.precise2[302] == firstOwner and firstOwner.Touched and firstOwner.Mark)
local secondKey
for key, item in pairs(tracked.precise2) do
	if item == secondOwner then secondKey = key break end
end
assert(secondKey and secondKey ~= 302)
assert(tracked.precisegroup[secondKey] == secondOwner.Group)
assert(tracked.precisegroup[302] == firstOwner.Group)

-- 4. Two casts of the same bee must not share one group.
reset()
make({ID=401,FEID=21})
make({ID=402,FEID=21})
make({ID=403,FEID=21})
local firstGroup = tracked.precisegroup[401]
assert(tracked.precisegroup[402] == firstGroup and tracked.precisegroup[403] == firstGroup)
make({ID=404,FEID=21})
make({ID=405,FEID=21})
make({ID=406,FEID=21})
local secondGroup = tracked.precisegroup[404]
assert(secondGroup ~= firstGroup)
assert(tracked.precisegroup[405] == secondGroup and tracked.precisegroup[406] == secondGroup)
reset()
make({ID=411,FEID=22})
make({ID=412,FEID=22})
now = 2
make({ID=413,FEID=22})
assert(tracked.precisegroup[413] ~= tracked.precisegroup[411])

-- 4b. Four bees firing interleaved keep one group per FEID (one group per cast).
reset()
for round = 1, 3 do
	for bee = 1, 4 do
		make({ID=700 + (round - 1) * 4 + bee, FEID=30 + bee, Pos=position})
	end
end
local seenGroups = {}
local groupCount = 0
for bee = 1, 4 do
	local group = tracked.precisegroup[700 + bee]
	assert(group ~= nil)
	for round = 2, 3 do
		assert(tracked.precisegroup[700 + (round - 1) * 4 + bee] == group,
			"all three targets of one bee must share its FEID group")
	end
	if not seenGroups[group] then
		seenGroups[group] = true
		groupCount += 1
	end
end
assert(groupCount == 4, "four bees must produce four independent groups")
make({ID=720, FEID=31, Pos=position})
assert(tracked.precisegroup[720] ~= tracked.precisegroup[701],
	"a later cast of the same bee must start a new group")

-- 5. Precise targets inside __Batch must reach the same tracking state.
reset()
tokenFilter:LocalFX("__Batch", {
	{"LocalTargetPracticeBeam",{Action="Make",Player=localPlayer,ID=501,FEID=31,Pos=position}},
	{"LocalTargetPracticeBeam",{Action="Touch",ID=501}},
	{"LocalTargetPracticeBeam",{Action="Make",Player=localPlayer,ID=502,FEID=31,Pos=position}},
	{"Precise Shot",{Start=position,Goal=position}},
	{"OtherEffect",5},
})
assert(tracked.precise2[501] and tracked.precise2[501].Touched)
assert(tracked.precise2[502] and not tracked.precise2[502].Touched)
reset()
tokenFilter:LocalFX("__Batch", {
	{"LocalTargetPracticeBeam",{Action="Touch",ID=503,FEID=32}},
	{"LocalTargetPracticeBeam",{Action="Make",Player=localPlayer,ID=503,FEID=32,Pos=position}},
})
assert(tracked.precise2[503] and tracked.precise2[503].Touched)

-- 6. Malformed Make data must not throw.
reset()
assert(pcall(function()
	make({FEID=33})
end))
assert(not next(tracked.precise2))
assert(pcall(function()
	tokenFilter:LocalFX("LocalTargetPracticeBeam",nil)
	tokenFilter:LocalFX("__Batch",{{"Other",nil},{123,{}}})
end))

-- Make must reach the game's original effect; colour mode skips event tracking.
reset()
assert(emit("LocalTargetPracticeBeam",{Action="Make",Player=localPlayer,ID=601,FEID=1,Pos=position}) == true)
assert(tracked.precise2[601])
assert(emit("Precise Shot",{Start=position,Goal=position}) == true)
reset()
state.preciseColor = true
assert(emit("LocalTargetPracticeBeam",{Action="Make",Player=localPlayer,ID=602,FEID=1,Pos=position}) == true)
assert(not tracked.precise2[602])
state.preciseColor = nil
reset()
make({ID=603,FEID=61,Pos=position})
assert(tracked.precise2[603] and not tracked.precise2[603].Purple)
emit("LocalTargetPracticeBeam",{Action="TurnPurple",ID=603})
assert(tracked.precise2[603].Purple)

-- 8. The passed Dur controls retention; missing Dur keeps the 2.5 s fallback.
reset()
make({ID=801,FEID=41,Dur=7})
assert(tracked.precise2[801])
advance(2.5)
assert(tracked.precise2[801])
advance(4.5)
assert(not tracked.precise2[801])
reset()
make({ID=802,FEID=42})
advance(2.5)
assert(not tracked.precise2[802])

print("Track Precise handler regression cases passed")
