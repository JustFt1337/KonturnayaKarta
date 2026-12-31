-- Run the real selectors, motion owner and token handoff on a single simulated clock.
local now, ms, fallback = 0, nil, nil
local os = {clock=function() return now end}
local workspace = {GetServerTimeNow=os.clock}
local ping = {GetValue=function() return ms end}
local game = {GetService=function() return {Network={ServerStatsItem={["Data Ping"]=ping}}} end}
local function point(x)
	return setmetatable({X=x,Y=0,Z=0},{__sub=function(a,b) return {Magnitude=math.abs(a.X-b.X)} end})
end
local signal={Connect=function() return {Disconnect=function() end} end}
local char={FindFirstChild=function(self,k) return self[k] end}
local localPlayer={UserId=321,Character=char,CharacterRemoving=signal,GetNetworkPing=function() return fallback end}
local root = {Parent=char,Position=point(0),CFrame={Rotation=1}}
local goal, plays, cancels, waits = nil, {}, 0, 0
local human = {Parent=char,Health=100,WalkSpeed=20,Died=signal,MoveTo=function(_,p) goal=p end}
char.HumanoidRootPart,char.Humanoid=root,human
local function distanceTo(p) return (root.Position-p).Magnitude end
local currentField = {}
local function getFieldAt(p) return p.X>=0 and currentField or nil end
local function isPathClear() return false end
local task = {}
local Enum = {EasingStyle={Linear=true},PlaybackState={Playing=true}}
local TweenInfo = {new=function(t) return t end}
local CFrame = {new=function(p) return setmetatable({Position=p},{__mul=function(a) return a end}) end}
local TweenService={Create=function(_,_,duration,props)
	local p=props.CFrame.Position
	assert(math.abs(duration-distanceTo(p)/400)<1e-6)
	return {Play=function() table.insert(plays,p) goal=p end,Cancel=function() cancels+=1 end}
end}
local tick
local RunService={Heartbeat={Wait=function()
	waits+=1
	assert(waits<500,"stuck in motion")
	now+=0.01
	tick()
	return true
end}}
local cfg={autofarm={enabled=true,farmlobs=true,farmshowers=true,prioritytokens={}},
	detected={fastlobtween=true,fastloballowed={Focus=true},fastshowertween=true}}
local tracked={showers={},showerClock={},tokenCollected={},cooling=function()return false end,
	deferTarget=function(tok) tok.done=true end}
local state={checkFarmPass=function() end,outsideLineup=function() return false end,farmEpoch=1}
-- INSERT REGISTRY
state.farmCore={Registry=Registry}
-- INSERT MOTION
local tracker=(function()
-- INSERT TRACKER
end)()
local path={Reach=function()return 4 end,CanCatchAt=function()return true end,CatchSpotAt=function(f)return f.p end}
state.lobs=tracker(path,{"Focus","Inspire"})
state.rbc={
	-- INSERT PAIR
	HazardSnapshot=function() return {} end,
	TargetBlocked=function(star) return star.blocked end,
	ShowerBlocked=function() return false end,
}
-- INSERT TIMING
-- INSERT TOKENS

-- EMA samples once per interval. Fallback is seconds, Stats is milliseconds.
assert(state.pingLead()==0.02)
fallback=0.1
now+=0.21
assert(math.abs(state.pingLead()-(0.01+1/60))<1e-6)
ms=100000
local old=state.pingLead()
now+=0.21
local spike=state.pingLead()
assert(spike>old and spike-old<0.05 and state.pingLead()==spike)
for _=1,30 do now+=0.21 state.pingLead() end
assert(state.pingLead()==0.25)
ms=0
for _=1,30 do now+=0.21 state.pingLead() end
assert(state.pingLead()==0.02)

local function lob(id,x,duration)
	local it={id=id,name="Focus",start=now,deadline=now+duration,flight={TimeUp=duration*0.8,TimeFloor=duration,p=point(x)}}
	state.lobs.live[id]=it
	return it
end
-- A walking target can leave the field near the end of its arc. The
-- out-of-field point's future departure must not hide an earlier valid one.
do
	local walk=tracker({
		Reach=path.Reach, CanCatchAt=path.CanCatchAt,
		CatchSpotAt=function(_,t) return point(9.1+t) end,
	},{"Focus"})
	local item={start=now,flight={TimeUp=0.1,TimeFloor=1}}
	local aim,t,depart=walk.intercept(item,now,point(0),20,false,function(p) return p.X<=9.7 end,0)
	assert(aim and aim.X<=9.7 and t>=0.1 and t<1 and depart<=now+0.12)
end
local l=lob(1,40,1)
assert(not state.lobTarget({}) and not state.collectLob(l,{}) and waits==0 and not state.walkOwned())
localPlayer.Character=nil
assert(not state.lobTarget({}) and not state.collectLob(l,{}))
localPlayer.Character=char
local function tokenAt(x)
	return {Position=point(x),Parent=true,Transparency=0,FindFirstChild=function(self,k) return self[k] end}
end
local first=tokenAt(6)
tick=function() root.Position=point(root.Position.X+1) end
assert(collectToken(first,{}) and first.done and not state.walkOwned() and #plays==0)
-- The next token is still in flight when the departure window opens.
local second=tokenAt(80)
local caught=false
tick=function()
	if #plays==0 then
		assert(goal==second.Position)
		root.Position=point(root.Position.X+0.2)
	else
		assert(plays[1]==l.Position and state.lobMove and not second.done)
		assert(now>=l.departAt-0.12 and now<=l.departAt-0.09)
		root.Position=l.Position
		state.lobs.observe({Caught=1,By=localPlayer.UserId},now)
		caught=true
	end
end
assert(collectToken(second,{}) and caught and cancels==1 and not state.walkOwned() and not state.lobMove)
local soon=lob(2,40,0.3)
local later=lob(3,40,1)
assert(not state.lobTarget({}))
root.Position=point(100)
assert(select(2,state.lobTarget({}))==soon)
root.Position=point(40)
assert(not state.lobTarget({}))
assert(state.lobs.select(now,root.Position,20,cfg.autofarm,cfg.detected,function()return true end,0.15)==soon)
later.name="Inspire"
cfg.autofarm.prioritytokens.Inspire=true
assert(state.lobs.select(now,root.Position,20,cfg.autofarm,cfg.detected,function()return true end,0.15)==soon)

root.Position=point(0)
local function star(x,age)
	local s={Name=true,Position=point(x)}
	tracked.showers[s],tracked.showerClock[s]=true,now-age
	return s
end
local a,b,c=star(20,1),star(10,1),star(40,1.3)
local disk=star(40,1.28)
disk.Name,disk.Parent="Disk",true
star(30,2)
star(400,0.99) -- reachable without lead only
star(-1,1.5)
star(5,1.6).blocked=true
local function queue() return state.fastShowerQueue(root,currentField,{}) end
local q=queue()
assert(#q==3 and q[1].star==c and q[1].pair==disk and q[2].star==b and q[3].star==a)
local other=coroutine.create(function() coroutine.yield(state.beginMotion(char,human,root)) end)
local ok,lease=coroutine.resume(other)
assert(ok and not state.takeFastShowers({}) and lease.current())
lease.close(false)
table.clear(plays)
local extra
tick=function()
	if #plays==1 then
		assert(plays[1]==c.Position)
		tracked.showers[disk]=nil
	elseif #plays==2 then
		assert(plays[2]==b.Position)
		b.blocked=true
		extra=star(12,1.2)
	elseif #plays==3 then
		assert(plays[3]==extra.Position)
		tracked.showers[extra]=nil
	else
		assert(#plays==4 and plays[4]==a.Position)
		state.farmEpoch+=1
	end
end
assert(state.takeFastShowers({}) and #plays==4 and cancels==5 and not state.walkOwned())
assert(#queue()==1 and queue()[1].star==a)
tick=function() state.cancelWalk() end
assert(state.takeFastShowers({}) and #plays==5 and cancels==6 and not state.walkOwned())
tick=function() now+=2 end
assert(state.takeFastShowers({}) and not state.walkOwned() and #queue()==0)
print("Flights: token handoff, dynamic Lob window, ping EMA, shower order, pairing, hazard and motion cancellation passed")

-- Reproduce the live PopupStack layout, with the challenge panel visible
-- off-screen. Drive the real FX subscription, field dispatcher and token handoff.
do
	local function getHumanoid() return human end
	local function getRootPart() return root end
	local function typeof(item) return type(item)=="table" and item.X and "Vector3" or type(item) end
	local threadCount,timers=0,{}
	local threads={Launch=function(_,i,seconds,fn) assert(seconds==2) timers[i]=fn end}
	local tokenFilter
	tokenFilter={
		-- INSERT LOCALFX
	}
	local listener
	local fx={IsA=function(_,name) return name=="RemoteEvent" end,OnClientEvent={Connect=function(_,fn)
		listener=fn
		return {Disconnect=function() listener=nil end}
	end}}
	local function child(t,k) return t[k] end
	local ReplicatedStorage={FindFirstChild=child, Events={FindFirstChild=child,LocalFX=fx}}
	local connections={Get=child,Add=function(t,k,c) t[k]=c end,
		Cancel=function(t,k) if t[k] then t[k]:Disconnect() t[k]=nil end end}
	state.effects={signal=function(source) return source end}
	function tracked.clearDisk(item) tracked.showers[item],tracked.showerClock[item]=nil,nil end
	cfg.rbc,cfg.puffshrooms,cfg.vars={enabled=true},{},{movement="Walk"}
	cfg.autofarm.farmlobs,cfg.autofarm.enabled=false,false
	-- INSERT FEED
	state.syncFlightFeed(false)
	assert(listener and state.flightFeed)
	local live={Round=5,RoundState="Running"}
	local gameApi={Cache=function() return {RoboChallenges={ActiveChallenge=live}} end}
	local rbc=state.rbc
	local position,vector=point(0),{X=120,Z=100}
	local Vector3={new=function(x) return point(x) end}
	local options={
		-- INSERT PURSUE
		-- INSERT ROUNDKEY
		-- INSERT RUNNING
		-- INSERT CACHE
		-- INSERT TAKE
	}
	for name,fn in pairs(options) do rbc[name]=fn end
	rbc.challenge={Visible=true,Position={X={Scale=1.1}}}
	rbc.frame={Visible=false}
	rbc.FieldLanes=function() end
	rbc.Escape=function() return false end
	rbc.PriorityToken=function() end
	state.passOwner,state.passEpoch,state.rbcEpoch=coroutine.running(),state.farmEpoch,3
	-- INSERT PASS
	-- INSERT SHOWERS
	state.specialTarget=showers
	local walked
	local function collectObject(target,kind)
		assert(kind=="showers" and not cfg.detected.fastshowertween)
		walked=target
		return true -- A completed pickup consumes the step, including in RBC.
	end
	local pickTarget,collectTarget,farmStep
	-- INSERT PICK
	-- INSERT DISPATCH
	table.clear(tracked.showers)
	table.clear(plays)
	listener("__Batch",{{"FallingStar",{Target={},Pos=point(12)}},{"FallingStar",{Target=localPlayer}}})
	assert(next(tracked.showers).Position.X==12 and threadCount==1)
	timers[1]()
	listener("BeesmasLightsFallingStar",{Pos=point(10)})
	assert(next(tracked.showers).Position.X==10)
	timers[2]()
	cfg.autofarm.farmshowers=false
	listener("FallingStar",{Pos=point(8)})
	assert(not next(tracked.showers) and threadCount==2)
	cfg.autofarm.farmshowers=true
	threadCount=0
	for i,mode in ipairs({"Walk","Tween"}) do
		cfg.vars.movement=mode
		listener(i==1 and "FallingStar" or "BeesmasLightsFallingStar",{Target=localPlayer,Pos=point(25)})
		local fxStar=assert(next(tracked.showers))
		local marker=star(25,0)
		marker.Name,marker.Parent="WarningDisk",true
		tick=function()
			assert(#plays==i and plays[i].X==25 and state.walkOwned())
			tracked.clearDisk(marker)
		end
		farmStep({rbc=true,mob=i==2 and {Parent=true,Position=point(45)} or nil})
		assert(#plays==i and not walked and not state.walkOwned() and not tracked.showerClock[fxStar])
		timers[i]()
		assert(not next(tracked.showers))
	end
	local falling=star(18,1)
	local token=tokenAt(40)
	tick=function() tracked.clearDisk(falling) end
	assert(collectToken(token,{rbc=true}) and #plays==3 and plays[3].X==18 and not state.walkOwned())
	local marker=star(8,0.5)
	rbc.frame.Visible=true
	assert(not rbc.TakeShower())
	rbc.frame.Visible=false
	live.RoundState="Menu"
	assert(not rbc.TakeShower())
	rbc.challenge.Position.X.Scale=0.1
	assert(rbc.RoundActive() and not rbc.RoundActive(true))
	assert(not rbc.TakeShower() and #plays==3, "a stale challenge panel launched a tween")
	rbc.challenge.Position.X.Scale=1.1
	live.RoundState="Running"
	marker.blocked=true
	assert(not rbc.TakeShower())
	marker.blocked=false
	state.passEpoch-=1
	assert(not pcall(rbc.TakeShower) and #plays==3 and not state.walkOwned())
	state.passEpoch=state.farmEpoch
	tick=function() rbc.challenge.Visible=false end
	assert(rbc.TakeShower() and #plays==4 and not state.walkOwned())
	rbc.challenge.Visible=true
	cfg.detected.fastshowertween=false
	farmStep({rbc=true})
	assert(walked==marker and #plays==4)
	-- A fresh star interrupts the owned approach inside Pursue, before the next field pass.
	cfg.detected.fastshowertween=true
	tracked.clearDisk(marker)
	function state.segmentBlocked() return false end
	function state.walk(_,_,_,cancel)
		state.withFieldMotion(function(request)
			local late=star(17,0.2)
			tick=function() tracked.clearDisk(late) end
			assert(cancel() and not request.current())
		end)
	end
	farmStep({rbc=true,mob={Parent=true,Position=point(45)}})
	assert(#plays==5 and plays[5].X==17 and not state.walkOwned())
	cfg.autofarm.farmshowers=false
	state.syncFlightFeed(false)
	assert(not listener)
	print("RBC Fast Shower: off-screen round, FX and disk, Walk/Tween, mob and token handoff, safety and stop passed")
end
