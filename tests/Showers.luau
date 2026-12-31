-- Production queue, motion ownership and lane safety with synthetic field effects.
local now, ticks, tick = 10, 0
local os = {clock=function() return now end}
local game = {GetService=function(_,key)
	assert(key=="Stats")
	return {Network={ServerStatsItem={["Data Ping"]={GetValue=function() return 500 end}}}}
end}
local function point(x,y,z)
	return setmetatable({X=x,Y=y or 0,Z=z or 0},{__sub=function(a,b)
		return {Magnitude=math.sqrt((a.X-b.X)^2+(a.Y-b.Y)^2+(a.Z-b.Z)^2)}
	end})
end
local Vector3 = {new=point}
local currentField, other = {Name="A"}, {Name="B"}
local function getFieldAt(p) return math.abs(p.X)<100 and currentField or other end
local signal={Connect=function() return {Disconnect=function() end} end}
local char={FindFirstChild=function(self,name) return self[name] end}
local localPlayer={Character=char,CharacterRemoving=signal}
local root={Parent=char,Position=point(0),CFrame={Rotation=1}}
local walks, hops, cancels={}, {}, 0
local human={Health=100,WalkSpeed=20,Parent=char,Died=signal}
function human:MoveTo(p)
	if p~=root.Position then table.insert(walks,p.X) end
end
char.HumanoidRootPart,char.Humanoid=root,human
local task={}
local RunService={Heartbeat={Wait=function()
	ticks+=1
	assert(ticks<=20,"shower motion failed to release")
	now+=0.01
	tick(ticks)
	return true
end}}
local Enum={EasingStyle={Linear=true}}
local TweenInfo={new=function(time) return time end}
local CFrame={new=function(pos) return setmetatable({Position=pos},{__mul=function(a) return a end}) end}
local TweenService={Create=function(_,part,seconds,props)
	local p=props.CFrame.Position
	assert(part==root and math.abs(seconds-(root.Position-p).Magnitude/400)<1e-6)
	return {Play=function() table.insert(hops,p.X) end, Cancel=function() cancels+=1 end}
end}
local cfg={autofarm={enabled=true,farmshowers=true},detected={fastshowertween=true},vars={}}
local state={farmEpoch=1,checkFarmPass=function() end,
	outsideLineup=function(opts,p) return opts.range and math.abs(p.X)>opts.range end}
local tracked={showers={},showerClock={},cooling=function(s) return s.cool end,
	deferTarget=function(s) s.cool=true end}
-- INSERT REGISTRY
state.farmCore={Registry=Registry}
-- INSERT MOTION
local lanes, rbc={}
rbc={
	-- INSERT MOVING
	-- INSERT HAZARDS
	HazardSnapshot=function() return lanes end,
}
state.rbc=rbc
-- INSERT TIMING

local function reset(fast)
	assert(not state.walkOwned())
	table.clear(tracked.showers)
	table.clear(tracked.showerClock)
	table.clear(hops)
	table.clear(walks)
	ticks,cancels,lanes=0,0,{}
	human.WalkSpeed,root.Position=20,point(0)
	cfg.detected.fastshowertween=fast
end
local function star(x,remaining)
	local item={Name=true,Position=point(x)}
	tracked.showers[item],tracked.showerClock[item]=true,now+remaining-2
	return item
end
local function remove(item) tracked.showers[item],tracked.showerClock[item]=nil,nil end
local function queue(opts) return state.fastShowerQueue(root,currentField,opts or {}) end

-- Earlier remote impacts, including an overlapping pair, cannot pull us
-- away from a nearby drop. A disk and its LocalFX echo count only once.
assert(state.pingLead()==0.25)
human.WalkSpeed=28
local near=star(8,1.9)
local disk=star(8,1.92)
disk.Name,disk.Parent="WarningDisk",true
star(36,1.8)
star(42,1.85)
local q=queue()
assert(#q==4 and q[1].star==near and q[1].pair==disk and q[1].count==1)
local cluster=false
for _,stop in ipairs(q) do if stop.second and stop.count==2 then cluster=true end end
assert(cluster,"distant cluster should remain eligible")
reset(true)
near=star(6,1.9)
star(20,0.2)
assert(queue()[1].star==near,"earlier far star stole the first hop")

-- The real lead is capped at 250 ms. Only 120 ms remain, including a 50 ms hop.
reset(true)
star(20,0.12)
assert(queue()[1].mode=="hop" and state.showerAvailable(currentField))
tick=function() table.clear(tracked.showers) end
assert(state.takeFastShowers({}) and #hops==1 and hops[1]==20 and cancels==1)
-- A short approach plus the final legal hop beats either full walking
-- or trying to tween the entire 25 studs. Keep the chosen landing.
reset(true)
local approach=star(25,0.5)
assert(queue()[1].mode=="approach" and math.abs(queue()[1].travel-0.205)<1e-6)
tick=function(n)
	if n==1 then
		assert(#walks==1 and walks[1]==25 and #hops==0)
		star(6,0.3)
		root.Position=point(3)
	else
		assert(#hops==1 and hops[1]==25)
		table.clear(tracked.showers)
	end
end
assert(state.takeFastShowers({}) and ticks==2 and #hops==1)
reset(false)
local edge=star(22,0.97)
q=queue()
assert(q[1].mode=="walk" and math.abs(q[1].travel-0.9)<1e-6,"must use the disk edge")
tick=function() remove(edge) end
assert(state.takeFastShowers({}) and walks[1]==22 and #hops==0)

-- Keep the committed landing even if a new nearer and earlier drop
-- would win a fresh selection. Release on removal, then on a new hazard.
for _,fast in {false,true} do
	reset(fast)
	local goals=fast and hops or walks
	local first=star(18,1.85)
	local second,third
	tick=function(n)
		assert(state.walkOwned())
		if n==1 then
			second=star(6,0.8)
			assert(queue()[1].star==second,"control case must change the queue head")
		elseif n==3 then
			assert(#goals==1 and goals[1]==18,"new star interrupted a valid landing")
			remove(first)
		elseif n==4 then
			assert(#goals==2 and goals[2]==6,"removed star kept motion")
			third=star(-10,1.5)
			lanes={{point(6),0,0,2}}
		elseif n==5 then
			assert(#goals==3 and goals[3]==-10,"unsafe star kept motion")
			remove(third)
		end
	end
	assert(state.takeFastShowers({}) and ticks==5 and not state.walkOwned())
	if fast then assert(cancels==3) end
end

reset(false)
human.WalkSpeed=8
local far=star(45,1.2)
assert(not queue()[1],"unreachable on foot")
cfg.vars.smartgliderdash=true
local launched=false
state.glider={
	Estimate=function(_,kind,distance,speed,_,remaining)
		assert(kind=="showers" and distance==45 and speed==8 and remaining>1.1)
		return 0.94
	end,
	DashTo=function(_,p,opts)
		assert(opts.kind=="showers" and opts.live() and opts.deadline>now+1.1)
		launched,root.Position=true,p
		return true,nil,true
	end,
}
tick=function() remove(far) end
assert(queue()[1].mode=="glide" and state.takeFastShowers({}) and launched)
state.glider=nil

reset(true)
star(105,1.5)
star(8,0)
star(10,2.1)
star(14,1.5).cool=true
star(20,0.07)
star(65,0.35)
star(5,1.8).Name="RemovedDisk"
assert(not queue()[1] and not state.takeFastShowers({}))
star(10,1.5)
assert(not queue({ant=true})[1] and not queue({range=5})[1] and not queue({ignorefield=true})[1])
human.Health=0
assert(not queue()[1] and not state.takeFastShowers({}))
human.Health=100
cfg.autofarm.farmshowers=false
assert(not state.showerAvailable(currentField) and not state.takeFastShowers({}))
print("Showers: distance, clusters, ping, walking radius, glide, target hold, hazard handoff and filters passed")
