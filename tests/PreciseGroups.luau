-- Production LocalFX -> world reconciliation -> selector -> dispatch, with a fake clock and movement.
local now, x = 0, 0
local os = {clock=function() return now end}
local function point(n) return {X=n,Y=0,Z=0} end
local function distanceTo(p) return math.abs(p.X-x) end
local human = {WalkSpeed=30,Health=100}
function human:MoveTo(p) x=p.X end
local function getHumanoid() return human end
local function getRootPart() return {Position=point(x)} end
local currentField, other = {Name="A"}, {Name="B"}
local function getFieldAt(p) return p.X < 100 and currentField or other end
local localPlayer = {UserId=7,Name="Me",Character={}}
function localPlayer.Character:FindFirstChild(name)
	return name=="Humanoid" and human or getRootPart()
end
local function skip() end
local RunService = {Heartbeat={Wait=function() now += 1/60 return true end}}
local task = {delay=skip}
local state = {
	precise=true, flightFeed=true, farmEpoch=1, pacePreciseTarget=skip,
	startPreciseChase=skip, finishPreciseChase=skip, outsideLineup=skip, preciseStandReady=skip,
	segmentBlocked=skip, canUsePreciseMark=skip, preciseRefreshSkip=skip,
	rbc={Escape=skip,TakeShower=skip,PriorityToken=skip,RoundActive=function() return true end},
	cancelWalk=skip,beginMotion=function() return {current=function() return true end,close=skip} end,
	walk=function(p) human:MoveTo(p) return true end,
}
local event = skip
-- INSERT CONVERT
-- INSERT PASS
local cfg = {rbc={enabled=true},autofarm={trackprecise=true,precisegroup=true,farmprecise=true}}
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
local workspace = {GetServerTimeNow=function() return now end}
local function flightParts() return getRootPart(),human end
-- INSERT LOB
local showers, petals, puppy, coconuts, bloom = skip, skip, skip, skip, skip
-- INSERT SPECIAL
local pickTarget
-- INSERT PICK
local holdPrecise = skip
local visits = {}
local token = {Position=point(21)}
function state.commonTarget() return "Token",token end
local function collectToken(item)
	assert(item==token)
	table.insert(visits,"token")
	return true
end
local collectObject
-- INSERT COLLECT
local collect = collectObject
collectObject = function(record, key, reach, ...)
	assert(reach==3)
	local done,reason=collect(record,key,reach,...)
	if done and reason=="arrived" then table.insert(visits,record.ID) end
	return done,reason
end
local function waitConvertMark(record)
	if record then table.insert(visits,record.ID) end
	return true
end
-- INSERT FOLLOW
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

-- Starting at -8 minimizes the full route (28 studs vs 32), but skips
-- the closest pickup at +5. Arrival order inside one frame must not matter.
do
	for _,mode in {"walk","rbc","stand","air","no clock"} do
		reset()
		beam("Make",2,100,-8)
		advance(0.01)
		beam("Make",3,100,12)
		beam("Make",1,100,5)
		local opts={stepOwned=true,rbc=mode=="rbc"}
		if mode=="no clock" then
			for _,record in pairs(tracked.precise2) do record.ExpiresAt=nil end
		elseif mode=="air" then
			state.glider={CanPlanCast=function() return true end,
				PlanCast=function(_,order) return order[1].ID==2 and 0.6 or 0.8 end}
		elseif mode=="stand" then
			state.preciseStandReady=function() return true end
		end
		local kind,first=pickTarget(opts)
		assert(kind==(mode=="stand" and "Precise2Convert" or "Precise2"),mode)
		assert(first.ID==1 and opts.preciseChain[1]==first,"wrong starting mark: "..mode)
		if mode=="walk" or mode=="rbc" then
			for _=1,3 do dispatchTarget(opts) end
			assert(visits[1]==1 and visits[2]==3 and visits[3]==2,"wrong order: "..mode)
		end
		state.preciseStandReady,state.glider=skip,nil
	end
	reset()
	for i,v in ipairs({-20,4,10}) do beam("Make",i,100,v) end
	tracked.precise2[1].ExpiresAt=2
	assert(select(2,precise({})).ID==1,"earlier deadline must outrank the nearest start")
	state.segmentBlocked=function(from,to) return from.X==0 and to.X==-20 end
	assert(select(2,precise({avoid={}})).ID==2,"blocked start must yield to a safe route")
	state.segmentBlocked=skip
	-- A missing third leg must not discard a reachable, almost expired first.
	tracked.precise2[1].ExpiresAt=0.1
	tracked.precise2[2].ExpiresAt=0.09
	assert(select(2,precise({})).ID==2,"only the pickup edge was reachable")
	tracked.precise2[1].Gone=true
	tracked.precise2[2].ExpiresAt=3
	assert(select(2,precise({})).ID==2,"late scan lost the two surviving targets")
	reset()
	cfg.autofarm.trackprecise=false
	local a,b=cross(10,1),cross(-10,2)
	a.BrickColor,b.BrickColor={Name="Red"},{Name="Red"}
	assert(select(2,precise({}))==a,"physical tie ignored spawn order")
	cfg.autofarm.trackprecise=true
	print("Precise: nearest feasible start, timer, partial route, physical tie and mixed flight passed")
end

-- A live, due Lob must wait even while the selector is between two beams.
-- Probe the production gate from inside collectObject and followMarks.
do
	local ball = {starRank=1}
	cfg.detected, cfg.autofarm.farmlobs = {}, true
	state.lobs = {live={ball},select=function() return ball end}
	assert(state.lobTarget({})=="Lob")
	local wait = RunService.Heartbeat.Wait
	local begin, finish = state.startPreciseChase, state.finishPreciseChase
	function state.startPreciseChase()
		-- A due Lob wins an idle field. Make it live during the chase
		-- so this scenario exercises interruption and the group lock.
		state.lobs.live={ball}
		state.preciseChase={character=localPlayer.Character,epoch=state.farmEpoch}
		return state.preciseChase
	end
	function state.finishPreciseChase() state.preciseChase=nil end
	for _,stand in {false,true} do
		reset()
		state.lobs.live={}
		for i=1,3 do beam("Make",i,100,i*10) end
		state.preciseStandReady = function() return stand end
		local ticks = 0
		function RunService.Heartbeat:Wait()
			if state.preciseChase then
				local lock = state.preciseGroupLock
				state.preciseGroupLock=nil
				assert(not state.lobTarget({}),"Lob interrupted an active Precise chase")
				state.preciseGroupLock=lock
				ticks+=1
			end
			return wait()
		end
		dispatchTarget({})
		assert(ticks>0 and not state.preciseChase)
		if not stand then
			assert(not state.lobTarget({}),"Lob interrupted an unfinished group")
			local af=cfg.autofarm
			local collect, mark = af.farmprecise, af.farmprecisemark
			af.farmprecise, af.farmprecisemark = false, true
			assert(not state.lobTarget({}),"Lob interrupted Precise Mark")
			af.farmprecise, af.farmprecisemark = collect, mark
			dispatchTarget({})
			dispatchTarget({})
		end
		assert(state.lobTarget({})=="Lob","finished group retained the field")
	end
	RunService.Heartbeat.Wait=wait
	state.startPreciseChase,state.finishPreciseChase,state.preciseStandReady=begin,finish,skip
	state.lobs,cfg.autofarm.farmlobs,cfg.detected=nil,nil,nil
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

-- Reach the last crosshair before it expires. The first two particles may
-- already have disappeared. A token one stud away must wait for that pickup.
for _, mode in ipairs({"tight", "boundary", "lineup", "rbc", "stand", "long", "death", "convert", "expired", "blocked", "unreachable"}) do
	reset()
	local opts = {rbc=mode=="rbc"}
	for i=1,3 do beam("Make",i,100,i*10) end
	dispatchTarget(opts)
	dispatchTarget(opts)
	assert(visits[1]==1 and visits[2]==2)
	assert(pickTarget({loot=true})=="Token", "a field lock escaped into loot collection")
	for i=1,2 do tracked.precise2[i].Gone = true end
	if mode=="tight" or mode=="unreachable" then
		-- 7 studs to the edge of the pickup at 30/s. The centre is 10 studs away.
		tracked.precise2[3].ExpiresAt = now + (mode=="tight" and 0.26 or 0.2)
	elseif mode=="boundary" then
		x = 27
	elseif mode=="death" then
		human.Health = 0
		local ok,reason = pcall(dispatchTarget,opts)
		assert(not ok and reason=="return" and #visits==2, "death failed to cancel Precise")
		human.Health = 100
	elseif mode=="convert" then
		state.convertRun = {owner={},denied={}}
		local ok,reason = pcall(dispatchTarget,opts)
		assert(not ok and reason=="return" and #visits==2 and state.convertRun.denied["state.checkFarmPass"])
		state.convertRun = nil
	elseif mode=="lineup" then
		cfg.autofarm.autoxflame, state.passivesgrid = true, {}
		state.lineupRange = function() return 5 end
		state.precisionMaintainTarget = skip
		state.outsideLineup = function(options) return options.xflame end
	elseif mode=="rbc" then
		state.rbc.PriorityToken = function() return token end
	elseif mode=="stand" then
		state.preciseStandReady = function() return true end
	elseif mode=="long" then
		advance(5.1)
	elseif mode=="expired" then
		advance(6.1)
	elseif mode=="blocked" then
		opts.avoid = {hazard=10}
		state.segmentBlocked = function() return true end
	end
	local start = now
	dispatchTarget(opts)
	if mode=="boundary" then assert(now-start<0.1, "waited at the exact pickup radius") end
	local skipLast = mode=="blocked" or mode=="expired" or mode=="unreachable"
	assert(visits[3]==(skipLast and "token" or 3), "wrong final Precise priority: "..mode)
	if not skipLast then
		dispatchTarget(opts)
		assert(visits[4]=="token", "completed triple blocked a normal pickup")
	end
	assert(not state.targetFailure,state.targetFailure)
	cfg.autofarm.autoxflame, state.passivesgrid = nil, nil
	state.outsideLineup, state.segmentBlocked, state.rbc.PriorityToken, state.preciseStandReady = skip, skip, skip, skip
end

-- A token at X=21 is closer than the last mark. After two real pickups, the
-- last leg needs 52/30 s even at the wider Stand radius, but only 0.28+58/70 s
-- by glider. The planner and both dispatch paths must agree on reachability.
for _,stand in ipairs({false,true}) do
	for _,outcome in ipairs({"available","unavailable","interrupted"}) do
		reset()
		local available=outcome~="unavailable"
		local opts={stepOwned=true}
		for i,p in ipairs({10,20,78}) do beam("Make",i,100,p) end
		dispatchTarget(opts)
		dispatchTarget(opts)
		assert(visits[1]==1 and visits[2]==2 and x==20)
		local last=tracked.precise2[3]
		assert(state.preciseGroupLock and state.preciseGroupLock.Ref==last.GroupRef)
		tracked.precise2[1].Gone,tracked.precise2[2].Gone=true,true
		last.ExpiresAt=now+1.35
		state.preciseStandReady=function() return stand end
		cfg.vars={smartgliderdash=true}
		local estimated,approaches,arrived,held=false,0,false,false
		local function flightTime(d) return 0.28+d/70 end
		state.glider={}
		function state.glider:Estimate(kind,distance,speed)
			assert(kind=="precise" and speed==human.WalkSpeed)
			estimated=true
			if available then return flightTime(distance) end
		end
		function state.glider:Approach(kind,item,options,live,deadline)
			assert(available and estimated and kind=="precise" and item==last)
			assert(type(live)=="function" and live(), "third mark must still be live")
			local duration=flightTime(distanceTo(item.Position))
			assert(deadline and deadline<=last.ExpiresAt and now+duration<deadline)
			approaches+=1
			if outcome=="interrupted" and approaches==1 then return false,"interrupted" end
			now+=duration
			x,arrived=item.Position.X,true
			return true
		end
		local hold=waitConvertMark
		waitConvertMark=function(record,...)
			assert(stand and record==last and arrived and x==78, "Stand began before arrival")
			held=true
			return hold(record,...)
		end
		dispatchTarget(opts)
		assert(not state.targetFailure,state.targetFailure)
		assert(estimated, "locked final mark was filtered by walking time alone")
		if outcome=="interrupted" then
			assert(approaches==1 and x==20 and #visits==2 and not held and not touchedMarks[last],
				"an interrupted dash must not fall through to a walk, hold or pickup")
			assert(state.preciseGroupLock and state.preciseGroupLock.Ref==last.GroupRef)
			RunService.Heartbeat:Wait()
			dispatchTarget(opts)
		end
		if available then
			local expected=outcome=="interrupted" and 2 or 1
			assert(approaches==expected and arrived and visits[3]==3 and touchedMarks[last] and held==stand)
			dispatchTarget(opts)
			assert(visits[4]=="token" and approaches==expected, "completed group blocked the nearby token")
		else
			assert(approaches==0 and visits[3]=="token" and not held and not touchedMarks[last])
		end
		waitConvertMark,state.preciseStandReady,state.glider,cfg.vars=hold,skip,nil,nil
	end
end

-- Stop both before moving and when the round ends on a collection heartbeat.
for _, checks in ipairs({0,1}) do
	reset()
	local opts = {rbc=true}
	for i=1,3 do beam("Make",i,100,i*10) end
	dispatchTarget(opts)
	dispatchTarget(opts)
	local active = state.rbc.RoundActive
	local remaining = checks
	state.rbc.RoundActive = function(requireRunning)
		assert(requireRunning, "the challenge panel can linger after a round")
		remaining-=1
		return remaining>=0
	end
	dispatchTarget(opts)
	assert(#visits==2 and not state.preciseGroupLock and not touchedMarks[tracked.precise2[3]])
	if checks==0 then assert(x==20) end
	state.rbc.RoundActive = active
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
