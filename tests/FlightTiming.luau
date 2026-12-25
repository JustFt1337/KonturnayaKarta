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
local localPlayer={Character=char,CharacterRemoving=signal,GetNetworkPing=function() return fallback end}
local root = {Parent=char,Position=point(0),CFrame={Rotation=1}}
local goal, plays, cancels, waits = nil, {}, 0, 0
local human = {Parent=char,Health=100,WalkSpeed=20,Died=signal,MoveTo=function(_,p) goal=p end}
char.HumanoidRootPart,char.Humanoid=root,human
local function distanceTo(p) return (root.Position-p).Magnitude end
local currentField = {}
local function getFieldAt(p) return p.X>=0 and currentField or nil end
local function isPathClear() return false end
local task = {}
local Enum = {EasingStyle={Linear=true}}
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
	local it={id=id,name="Focus",start=now,deadline=now+duration,flight={TimeUp=0.1,TimeFloor=duration,p=point(x)}}
	state.lobs.live[id]=it
	return it
end
local l=lob(1,40,1)
assert(not state.lobTarget({}) and not state.collectLob(l,{}) and waits==0 and not state.walkOwned())
localPlayer.Character=nil
assert(not state.lobTarget({}) and not state.collectLob(l,{}))
localPlayer.Character=char
local first={Position=point(6),Parent=true}
tick=function() root.Position=point(root.Position.X+1) end
assert(collectToken(first,{}) and first.done and not state.walkOwned() and #plays==0)
-- The next token is still in flight when the departure window opens.
local second={Position=point(80),Parent=true}
local caught=false
tick=function()
	if #plays==0 then
		assert(goal==second.Position)
		root.Position=point(root.Position.X+0.2)
	else
		assert(plays[1]==l.Position and state.lobMove and not second.done)
		assert(now>=l.departAt-0.12 and now<=l.departAt-0.09)
		root.Position=l.Position
		state.lobs.live[1]=nil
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
