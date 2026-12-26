-- Production LocalFX -> world reconciliation -> selector -> dispatch, with a fake clock and movement.
local now, x = 0, 0
local os = {clock=function() return now end}
local function point(n) return {X=n,Y=0,Z=0} end
local function distanceTo(p) return math.abs(p.X-x) end
local function getHumanoid() return {WalkSpeed=30} end
local function getRootPart() return {Position=point(x)} end
local currentField, other = {Name="A"}, {Name="B"}
local function getFieldAt(p) return p.X < 100 and currentField or other end
local localPlayer = {UserId=7,Name="Me",Character={}}
local function skip() end
local state = {
	precise=true, flightFeed=true, farmEpoch=1, checkFarmPass=skip, pacePreciseTarget=skip,
	startPreciseChase=skip, finishPreciseChase=skip, outsideLineup=skip, preciseStandReady=skip,
	segmentBlocked=skip, canUsePreciseMark=skip, preciseRefreshSkip=skip,
	rbc={Escape=skip,TakeShower=skip},
}
local cfg = {autofarm={trackprecise=true,precisegroup=true,farmprecise=true}}
local buffs, touchedMarks, parts, slot = {}, {}, {}, {order={}}
local tracked = {precise2={},precisegroup={},preciseCasts={},preciseTouches={},cooling=skip,
	particles=function() return parts,slot end}
local threads, threadCount, timers = {}, 0, {}
function threads:Launch(id, seconds, fn) timers[id] = {now+seconds,fn} end
local tokenFilter
tokenFilter = {
-- INSERT LOCALFX
}
-- INSERT COLOR
-- INSERT PLANNER
-- INSERT ROUTE
-- INSERT SELECTOR
local pickTarget = precise
local holdPrecise = skip
local visits = {}
local function collectObject(record, _, reach)
	assert(reach <= 3)
	table.insert(visits,record.ID)
	touchedMarks[record] = true
	x = record.Position.X
	return true
end
-- INSERT DISPATCH

local function beam(action,id,feid,n,who)
	tokenFilter:LocalFX("LocalTargetPracticeBeam",{
		Action=action, ID=id, FEID=feid, Player=who or localPlayer, Pos=n and point(n), Dur=6,
	})
end
local function advance(delta)
	now += delta
	for i,timer in pairs(timers) do
		if timer[1] <= now then timer[2]() timers[i] = nil end
	end
	state.updatePreciseWorld()
end
local function reset()
	state.clearPreciseColor()
	now, x, visits, timers, parts, slot.order = 0,0,{},{},{},{}
	state.preciseRefreshSkip, state.canUsePreciseMark = skip, skip
	table.clear(touchedMarks)
end
local idle = {R=144/255,G=119/255,B=87/255}
local function cross(n,index,owner)
	local part = {Parent=true, Position=point(n), Name="Crosshair", Size={X=5}, Color=idle,
		GetAttribute=function(_,key) if key=="Owner" then return owner end end}
	parts[part], slot.order[part] = true, index
	return part
end
local function count()
	local n=0
	for _ in pairs(tracked.precise2) do n += 1 end
	return n
end

-- Dispatched casts stay together even when another full cast becomes cheaper,
-- the Precision bar switches to x10, or RBC gives control back after an escape.
for _, opts in ipairs({{}, {rbc=true}}) do
	reset()
	beam("Make",11,12,4)
	beam("Make",21,13,5)
	assert(not precise(opts), "a partial cast must wait for the other beams")
	advance(0.35)
	beam("Make",12,"12",14)
	beam("Make",22,13,6)
	advance(0.7)
	beam("Make",13,12,24)
	beam("Make",23,13,33)
	assert(precise(opts)=="Precise2" and not state.preciseGroupLock)
	dispatchTarget(opts)
	assert(visits[1]==11 and state.preciseGroupLock.Ref==tracked.precise2[11].GroupRef)
	if opts.rbc then
		state.rbc.Escape = function() return true end
		assert(dispatchTarget(opts)==true and #visits==1, "lock blocked an RBC escape")
		state.rbc.Escape = skip
	end
	state.preciseRefreshSkip, state.canUsePreciseMark = function() return true end, function() return true end
	dispatchTarget(opts)
	dispatchTarget(opts)
	assert(visits[2]==12 and visits[3]==13, "another cast stole a started triple")
	state.preciseRefreshSkip, state.canUsePreciseMark = skip, skip
	dispatchTarget(opts)
	dispatchTarget(opts)
	dispatchTarget(opts)
	assert(#visits==6 and visits[4]>=21 and visits[5]>=21 and visits[6]>=21)
	assert(not precise(opts) and not state.preciseGroupLock)
end

reset()
for i=1,6 do beam("Make",i,nil,i*5) end
assert(tracked.precisegroup[1]==tracked.precisegroup[3] and tracked.precisegroup[3]~=tracked.precisegroup[4])
assert(tracked.precise2[6].GroupRef.Count==3)
beam("TurnPurple",1,nil)
assert(select(2,precise({})).ID==4, "TurnPurple closed the wrong cast")
beam("TurnPurple",4,999)
assert(tracked.precise2[4].Purple and not precise({}), "wire ID must resolve a missing FEID")
reset()
beam("TurnPurple",31,41)
beam("Make",31,41,10)
assert(tracked.precise2[31].Purple and not state.preciseInField(tracked.precise2[31],{}))
beam("Make",31,42,12)
beam("TurnPurple",31,41)
beam("TurnPurple",31,999)
beam("Touch",31,42,nil,{})
assert(not tracked.precise2[31].Purple and not tracked.precise2[31].Touched)
beam("Make",32,42,22)
beam("Make",33,42,32)
beam("Touch",32,42)
state.canUsePreciseMark = function() return true end
assert(precise({})=="Precise2All")
dispatchTarget({})
assert(#visits==1, "Collect must not route around its own remaining targets")
local mark = tracked.precise2[31]
local _,avoid = state.preciseRoute(mark,{},true)
for _,item in pairs(tracked.precise2) do
	if item.Purple then assert(not avoid[item], "a closed cast obstructed the live route") end
end

-- An available event feed does not guarantee delivery of all three Makes.
reset()
local a,b,c = cross(5,1),cross(15,2),cross(25,3)
local foreign = cross(35,4,123)
local otherBeam = cross(45,5)
beam("Make",101,3,5)
beam("Make",102,3,15)
beam("Make",104,4,45,{})
advance(0.1)
assert(count()==3 and not tracked.precise2[otherBeam] and not tracked.precise2[foreign])
assert(tracked.precise2[101].Part==a and tracked.precise2[102].Part==b)
assert(tracked.precisegroup[c]==tracked.precisegroup[101])
beam("Make",103,3,25)
advance(0.1)
assert(count()==3 and tracked.precise2[103].Part==c and tracked.precisegroup[103]==tracked.precisegroup[101])
assert(tracked.precise2[103].GroupRef==tracked.precise2[101].GroupRef and precise({})=="Precise2")
b.Color={R=17/255,G=134/255,B=19/255}
advance(0.1)
assert(tracked.precise2[102].Touched)
parts[c], c.Parent = nil, nil
advance(0.1)
assert(tracked.precise2[103].Gone)
advance(6)
assert(not next(tracked.precise2) and not next(tracked.precisegroup), "fading parts resurrected an expired event")

reset()
for i=1,6 do
	beam("Make",200+i,30+i,i*5)
	cross(i*5,i)
end
advance(0.1)
assert(not precise({}), "do not steal from interleaved FEIDs")
advance(1.2)
assert(precise({})=="Precise2" and tracked.precise2[201].GroupRef==tracked.precise2[203].GroupRef)
assert(tracked.precise2[204].GroupRef==tracked.precise2[206].GroupRef and tracked.precisegroup[204]~=tracked.precisegroup[201])
dispatchTarget({})
state.farmEpoch += 1
assert(not precise({}) and not state.preciseGroupLock, "an old epoch retained a live lock")
reset()
local partsByBirth={}
for i=6,1,-1 do partsByBirth[i]=cross(i*5,i) end
advance(0.1)
assert(tracked.precisegroup[partsByBirth[1]]==tracked.precisegroup[partsByBirth[3]])
assert(tracked.precisegroup[partsByBirth[3]]~=tracked.precisegroup[partsByBirth[4]])
assert(tracked.precisegroup[partsByBirth[4]]==tracked.precisegroup[partsByBirth[6]])
-- A completed cast must absorb its own late Makes without stealing the next one.
reset()
beam("TurnPurple",1,100)
for i=1,4 do beam("Make",i,100,i*10) end
assert(tracked.precisegroup[1]==tracked.precisegroup[3] and tracked.precisegroup[3]~=tracked.precisegroup[4])
assert(not precise({}), "late members of a purple cast joined the next cast")
reset()
local turned=cross(10,1)
turned.Color={R=90/255,G=61/255,B=1}
cross(20,2)
cross(30,3)
cross(40,4)
advance(0.1)
assert(not precise({}), "a purple colour record did not close its own triple")

-- The first part in the feed belongs to another player, only one stud away.
reset()
for i=1,3 do beam("Make",i,100,i*10) end
beam("Make",4,110,11,{})
local alien=cross(11,1)
local mine=cross(10,2)
local unknown=cross(20,3)
unknown.Color={}
cross(30,4)
advance(0.1)
assert(tracked.precise2[1].Part==mine and not tracked.precise2[alien] and count()==3)
assert(tracked.precise2[2].Part==unknown, "local event with unknown crosshair colour was lost")
mine.Color, unknown.Size.X={},0.5
advance(0.1)
assert(precise({})=="Precise2" and not tracked.precise2[1].Gone and not tracked.precise2[2].Gone)
reset()
state.preciseColor=true
local outsider=cross(9,1)
beam("Make",9,100,9,{})
advance(0.1)
assert(not tracked.precise2[outsider], "colour mode discarded an explicit foreign owner")
state.preciseColor=nil

-- The first colour target was reached before its event arrived.
reset()
for i=1,3 do cross(i*10,i) end
advance(0.1)
dispatchTarget({})
for i=1,3 do beam("Make",i,100,i*10) end
advance(0.1)
assert(state.preciseGroupLock.Ref==tracked.precise2[1].GroupRef)
dispatchTarget({})
assert(visits[2]==2, "late Make repeated the first colour target")
print("Track Precise: triples, incomplete feed, foreign owners, purple, sequential dispatch and expiry passed")
