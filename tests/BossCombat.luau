-- Production movement and boss ownership, with no Roblox client or remote calls.
local now, heartbeat = 0, nil
local os = {clock=function() return now end}
local function advance(dt)
	now += dt or 0.1
	assert(now < 400, "stalled boss dispatch")
	if heartbeat then heartbeat() end
	return true
end
local task = {wait=advance}
local RunService = {Heartbeat={Wait=function() return advance() end}}
local vec = {}
local function point(x,y,z) return setmetatable({X=x,Y=y,Z=z},vec) end
function vec.__add(a,b) return point(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function vec.__sub(a,b) return point(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function vec.__mul(a,n) return point(a.X*n,a.Y*n,a.Z*n) end
function vec:Dot(b) return self.X*b.X+self.Y*b.Y+self.Z*b.Z end
function vec:__index(key)
	if key == "Magnitude" then return math.sqrt(vec.Dot(self,self)) end
	return vec[key]
end
local Vector3 = {new=point}
local position,vector = point(0,0,0),point(150,0,90)
local currentField = {Name="Mountain Top Field",Position=position}
local function getFieldAt(p)
	if math.abs(p.X)<=75 and math.abs(p.Z)<=45 then return currentField end
end
local function spawn(x)
	local m = {Parent=true,Humanoid={Health=100,WalkSpeed=24}}
	m.HumanoidRootPart = {Parent=m,Position=point(x,0,0)}
	function m:FindFirstChild(key) return self[key] end
	m.FindFirstChildOfClass=m.FindFirstChild
	function m.Humanoid:MoveTo(p) self.goal=p end
	return m
end
local localPlayer = {Character=spawn(0)}
local function getRootPart() return localPlayer.Character.HumanoidRootPart end
local function getHumanoid() return localPlayer.Character.Humanoid end
local function distanceTo(p) return (getRootPart().Position-p).Magnitude end
local cfg = {combat={mondochicktime=15},vars={movement="Tween"},autofarm={},ant={},beesmas={},stickbug={},rbc={}}
local state = {config=cfg,farmEpoch=1,rbcEpoch=1,bees=25,passOwner=coroutine.running(),farmPass={task="Bosses"}}
local tracked = {avoid={},tunnelbear={}}
local buffs, toyUse, logger = {}, {time={}}, {log=function() end}
local monsterSpawners = {TunnelBear={timer={Visible=false}}}
local reporting = {stats={["Total Boss Kills"]=0}}
local function reportStatus() end
local function setField(name) assert(name == currentField.Name) end
local function mobCooldown() return monsterSpawners.TunnelBear.cooldown end
function state.checkFarmPass() if state.farmPass.cancelled then error("return",0) end end
function state.admitSideTask() return true end
function state.walkOwned() return false end
local options, picks, visits, loot, move, enter, platforms
local Instance = {new=function()
	platforms+=1
	return {Destroy=function() platforms-=1 end}
end}
local workspace = {}
local function collectTarget(opts) options=opts picks+=1 return true end
local function goTo(_,label)
	assert(label=="Tunnel Bear")
	visits+=1
	if enter then enter() end
end
local function walkTo(_,_,_,interrupt)
	assert(not interrupt())
	move()
end
function state.collectBossLoot()
	state.checkCombat()
	loot+=1
end
local farmStep, killMondo, isPathClear
-- INSERT PATH
-- INSERT STEP
-- INSERT OUTCOME
-- INSERT OWNER
-- INSERT MONDO
-- INSERT RUN
-- INSERT DISPATCH

local mob=spawn(58)
tracked.mondo, picks = mob, 0
local body=mob.HumanoidRootPart
local hazard={Position=point(-30,0,-10)}
tracked.avoid[hazard]=6
local base={avoid=tracked.avoid,range=18}
farmStep(base)
assert(picks==1 and options.avoid[body]==40 and options.avoid[hazard]==6 and not options.range)
assert(not tracked.avoid[body] and base.range==18 and not options.nowait)
local token=point(0,0,35)
assert(not state.mondoBlocked(options,token))
body.Position=point(5,0,47)
assert(state.mondoBlocked(options,token),"Mondo crossed the active pickup")
body.Position=point(58,0,0)
mob.Emote={Value="Hide"}
assert(state.mondoBlocked(options,token),"a new Hide did not interrupt the old wait")
farmStep(base)
assert(options.nowait and not state.mondoBlocked(options,token))
mob.Emote.Value="Walk"
body.Position=point(-11,0,0)
farmStep(base)
local goal=getHumanoid().goal
assert(picks==2 and goal.X>0 and getFieldAt(goal) and (goal-body.Position).Magnitude>=40)
body.Position=point(11,0,0)
farmStep(base)
assert(picks==2 and getHumanoid().goal.X<0,"continued walking into Mondo")
getRootPart().Position=point(75,0,0)
body.Position=point(55,0,0)
farmStep(base)
goal=getHumanoid().goal
assert(getFieldAt(goal) and goal.X>=75 and math.abs(goal.Z)>20,"no tangent along field edge")
getRootPart().Position=point(75,0,45)
body.Position=point(60,0,30)
farmStep(base)
goal=getHumanoid().goal
assert(getFieldAt(goal) and (goal-body.Position).Magnitude>=40,"pinned in a corner")
local entry=state.mondoEscape(body,tracked.avoid,point(55,0,30))
assert(entry and getFieldAt(entry) and (entry-body.Position).Magnitude>=40,"unsafe field entry")
getRootPart().Position=position
body.Position=point(62,0,0)
heartbeat=function()
	if picks>2 then mob.Humanoid.Health=0 end
end
killMondo()
assert(picks==3 and reporting.stats["Total Boss Kills"]==1)
print("Mondo: live hazard, Hide, interrupted pickup, reversal, edge escape, kill passed")

local bear, previous, diedAt
local function reset(mode)
	now, heartbeat, move, enter, visits, loot, platforms, diedAt = 0,nil,nil,nil,0,0,0,nil
	state.farmPass={task="Bosses"}
	state.stop,state.tunnelRetryAt,state.serverHopActive=nil,nil,nil
	cfg.vars.movement=mode or "Tween"
	cfg.combat.killtunnelbear=true
	monsterSpawners.TunnelBear={timer={Visible=false}}
	localPlayer.Character=spawn(0)
	bear=spawn(0)
	bear.Target={Value=localPlayer}
	tracked.tunnelbear={[bear]=true}
	toyUse.time={}
end
local function die()
	previous=state.combatRun
	getHumanoid().Health=0
	diedAt=now
	error("return",0)
end
local function cancelled()
	local ok,err=pcall(state.runBosses,false)
	assert(not ok and err=="return",tostring(err))
	assert(not state.combatRun and platforms==0)
end
reset()
move=function()
	if visits==1 then
		bear.Parent=nil
		die()
	end
	assert(state.combatRun.character==localPlayer.Character and previous~=state.combatRun)
	assert(state.combatRun.tunnel.deadline==previous.tunnel.deadline)
	bear.Humanoid.Health=0
end
heartbeat=function()
	if diedAt and visits==1 then
		assert(not state.combatRun)
		if now-diedAt>0.4 then
			localPlayer.Character=spawn(0)
			bear=spawn(0)
			bear.Target={Value=localPlayer}
			tracked.tunnelbear={[bear]=true}
		else
			localPlayer.Character=nil
		end
	end
end
state.runBosses(false)
assert(visits==2 and loot==1 and not toyUse.time.tunnelbear and not state.combatRun)
for _,reason in {"timer","cooldown","stop","cancelled","disabled","dead","target","hop","epoch","late","missing"} do
	reset()
	move=die
	heartbeat=function()
		if not diedAt then return end
		if reason=="timer" then monsterSpawners.TunnelBear.timer.Visible=true
		elseif reason=="cooldown" then monsterSpawners.TunnelBear.cooldown=true
		elseif reason=="stop" then state.stop=true
		elseif reason=="cancelled" then state.farmPass.cancelled=true
		elseif reason=="disabled" then cfg.combat.killtunnelbear=false
		elseif reason=="dead" then bear.Humanoid.Health=0
		elseif reason=="target" then bear.Target.Value={}
		elseif reason=="hop" then state.serverHopActive=true
		elseif reason=="epoch" then state.farmEpoch+=1
		elseif reason=="late" then now=151
		elseif reason=="missing" then return end
		localPlayer.Character=spawn(0)
	end
	if reason=="cooldown" then state.runBosses(false) else cancelled() end
	assert(visits==1 and loot==0 and not toyUse.time.tunnelbear,reason)
end
reset()
move=die
heartbeat=function() if diedAt and not state.combatRun then localPlayer.Character=spawn(0) end end
cancelled()
assert(visits==3 and loot==0 and state.tunnelRetryAt>now)
reset("Walk")
move=function()
	if visits==1 then die() end
	bear.Humanoid.Health=0
end
heartbeat=function()
	if diedAt and getHumanoid().Health==0 then localPlayer.Character=spawn(0) end
end
cancelled()
assert(visits==2 and loot==1 and not toyUse.time.tunnelbear,"intentional Walk exit restarted the fight")
print("Tunnel Bear: replacement, timer, cooldown, cancellation, deadline, retry cap and Walk exit passed")
