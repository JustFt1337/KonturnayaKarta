-- Production boss dispatch, farm admission and v134 through field entry.
local clock, tick, step = 0, 0
local os={clock=function() return clock end,time=function() return math.floor(clock) end}
local dataPing=0
local game={GetService=function(_,key)
	assert(key=="Stats")
	return {Network={ServerStatsItem={["Data Ping"]={GetValue=function() return dataPing end}}}}
end}
local RunService={Heartbeat={Wait=function()
	tick+=1
	assert(tick<20,"stalled priority loop")
	clock+=1
	if step then step(tick) end
	return true
end}}
local function connect() return {Disconnect=function() end} end
RunService.Heartbeat.Connect=connect
local workspace={Monsters={ChildAdded={Connect=connect},ChildRemoved={Connect=connect}}}
local a,b,stump={Name="Rose Field"},{Name="Spider Field"},{Name="Stump Field"}
local zones={[a.Name]=a,[b.Name]=b,[stump.Name]=stump}
local availableFields={[a.Name]=true,[b.Name]=true,[stump.Name]=true}
local function getFieldAt(position) return position.field end
local function spawn(name, field, level)
	local m={Parent=true,Name=name,Humanoid={Health=100},Level=level and {Value=level}}
	m.HumanoidRootPart={Parent=m,Position={field=field}}
	function m:FindFirstChild(name) return self[name] end
	m.FindFirstChildOfClass=m.FindFirstChild
	return m
end
-- The live HUD stays Visible at X offset 0 while idle and slides to -220 when
-- a challenge is running. Position.X.Scale stays 1 in both states.
local stick={Visible=false,Position={X={Scale=1,Offset=-220}}}
local localPlayer={Character=spawn("me",a),Name="me",PlayerGui={ScreenGui={ChallengeInfo={SBChallengeInfo=stick}}}}
for _,node in {localPlayer,localPlayer.PlayerGui,localPlayer.PlayerGui.ScreenGui,
	localPlayer.PlayerGui.ScreenGui.ChallengeInfo,stick} do
	function node:FindFirstChild(name) return self[name] end
end
local state={bees=35,config={},farmEpoch=1,rbcEpoch=1}
local cfg={combat={killwindy=true,windymin=3,windymax=15,snail=true,viciousmin=1,viciousmax=12,mondochicktime=15},
	autofarm={},convert={},beesmas={},rbc={},vars={movement="Tween"},autoquest={},stickbug={},sprouts={},puffshrooms={},
	toys={conversions=4},planters={},ant={},face={}}
local tracked={windy={},windymob={},avoid={},vicious={},giftedvicious={},stumpsnail={},mobs={}}
function tracked.refreshBossHazards() end
function state.stopIdleMove() end
function state.restoreWalkSpeed() end
local function disableJumpRequests() end
local function tokenStillPresent() return false end
local retry
local function setTimer(name,t) retry=t end
function state.showerAvailable() return false end
local reporting={stats={["Total Windy Kills"]=0,["Total Bug Kills"]=0}}
local tokenPriority={sprout={["3030569073"]=false}}
local logger={log=function() end}
local buffs, questData = {}, {}
local currentField, currentFieldName, path, picks, sprout
local function setField(name)
	state.checkFarmPass()
	currentFieldName,currentField=name,zones[name]
	table.insert(path,name)
end
local function goToField() state.checkFarmPass() end
local sweepAt
local function farmStep(opts)
	state.checkFarmPass()
	if opts.rewardJob then
		local job=opts.rewardJob
		assert(job.kind=="mob" and state.rewardOwner.job==job and state.mobBusy())
		assert(not state.admitSideTask("Toys") and not state.admitSideTask("Clock"))
		if clock-job.started>=4 and not job.wave then
			sweepAt=clock
			job.wave=true
			job.pending[{}]=true
		end
	end
	if state.combatRun then
		assert(opts.origin.field==currentField)
		if opts.ignoreflower then
			assert(tokenPriority.sprout["3030569073"])
			return
		end
		assert(not state.admitSideTask("Combat") and not state.admitSideTask("Snail"))
	end
	picks+=1
end
local function reset()
	state.passOwner,state.passEpoch=coroutine.running(),state.farmEpoch
	state.farmPass={profile=state.config,nextProbe=0}
	state.conversions=0
	currentField,currentFieldName,path,picks,tick,step=nil,nil,{},0,0,nil
end
local function reportStatus() end
local function findSprout() return sprout end
local function findPuffshroom() end
local function mobCooldown() return false end
local stickBugCalls=0
local function stickBugChallenge() stickBugCalls+=1 end
local function shouldConvert() return false end
local monsterSpawners={StumpSnail={},MushroomBush={instance={},timer={Visible=false},Name="MushroomBush",Position={field=a},MonsterType="Ladybug"}}
local function getRootPart() return {Position={field=currentField}} end
local function farmSprouts() end
-- INSERT PASS
-- INSERT PING
-- INSERT LOOT
-- INSERT OUTCOME
-- INSERT MONDO
-- INSERT DISPATCH
end -- boss and quest scope
-- INSERT FIELD
	end
end

local function fight()
	return state.runSideTask("Bosses",v127)
end
local function cancelled(fn)
	local ok,why=pcall(fn)
	assert(not ok and why=="return",tostring(why))
end

-- No NPC is required for a live monster. Verify flight, late replication and handoff to the new model after level-up.
reset()
local windy=spawn("Windy Bee",a,8)
tracked.windymob[windy]=true
cfg.stickbug.enabled,stick.Visible=true,true
stick.Position.X.Offset=0
assert(not state.stickBugChallengeActive(),"idle HUD must not look active")
stick.Position.X.Offset=-220
assert(state.stickBugChallengeActive(),"slid-in HUD must look active")
cfg.combat.killmondochick,cfg.combat.killvicious=true,true
tracked.mondo=spawn("Mondo Chick",b,8)
tracked.vicious[spawn("Vicious Bee (Lvl 8)",a,8)]=true
assert(not state.admitSideTask("Field mob") and not state.admitSideTask("Snail"))
assert(state.admitSideTask("Bosses") and state.admitSideTask("stickbug"))
assert(not state.admitSideTask("Quests"))
assert(fight() and stickBugCalls==1 and picks==0 and #path==0 and not state.combatRun)
stick.Visible=false
reset()
local windyOwner
step=function(n)
	windyOwner=windyOwner or state.combatRun
	assert(windyOwner and state.combatRun==windyOwner and windyOwner.windy)
	assert(not state.admitSideTask("Toys") and not state.admitSideTask("Clock"))
	if n==2 then windy.HumanoidRootPart.Position={field=nil} end
	if n==3 then
		assert(tokenPriority.sprout["3030569073"])
		windy.Parent,windy.HumanoidRootPart.Parent=nil,nil
		tracked.windymob[windy]=nil
	end
	if n==5 then windy=spawn("Windy Bee",b,9) tracked.windymob[windy]=true end
	if n==6 then windy.Humanoid.Health=0 end
end
assert(fight())
-- The new level stays in this pass. A final disappearance still times out.
assert(tick==11 and not state.combatRun)
assert(not state.combatRun and picks==2 and #path==2 and path[1]==a.Name and path[2]==b.Name)
assert(not tokenPriority.sprout["3030569073"] and reporting.stats["Total Windy Kills"]==1)
assert(not state.serverHopScanWindy())

-- Real Snail launch gates honor only active and configured events.
local function blocked(label)
	local ok,why=state.admitSideTask("Snail")
	assert(not ok and why==label,tostring(why))
end
stick.Visible=true
blocked("Stick Bug")
stick.Visible=false
blocked("Mondo")
cfg.combat.mondochicktime=1
blocked("Vicious")
cfg.combat.giftedvicious=true
assert(state.admitSideTask("Snail"))
cfg.sprouts.enabled,sprout=true,true
blocked("Sprout")
sprout=nil
cfg.rbc.enabled=true
state.rbc={frame={Visible=false},challenge={Visible=false},ChallengeSnapshot=function() return {RoundState="Running"} end}
blocked("RBC round")
cfg.rbc.enabled=false
cfg.autoquest.enabled=true
questData.data2={{Type="Mob"}}
blocked("AutoQuest")
questData.data2={}
cfg.combat.killmondochick,cfg.combat.killvicious,cfg.stickbug.enabled=false,false,false
cfg.sprouts.enabled=false
local snail=spawn("Stump Snail",stump,6)
snail.Target={Value=localPlayer}
tracked.stumpsnail[snail]=true
state.escapeSnail=function() return false end

-- Empty pre-pass quest cache, real v134 must wait for chooseFarmField to load tasks.
reset()
state.chooseFarmField=function()
	questData.data={{Type="Farm"}}
	setField(b.Name)
	return {}
end
v134()
assert(#path==1 and path[1]==b.Name and picks==0)
reset()
state.chooseFarmField=function()
	questData.data={}
	setField(a.Name)
	return {}
end
cancelled(v134)
assert(currentField==stump and picks==1)

-- An event spawning after admission must cancel a Snail walk as well.
for _,event in ipairs({"Mondo","Windy","Vicious","Stick Bug","Sprouts"}) do
	reset()
	cancelled(function()
		assert(state.runSideTask("Snail",function()
			if event=="Mondo" then cfg.combat.killmondochick,cfg.combat.mondochicktime=true,15
			elseif event=="Windy" then windy.Humanoid.Health=100
			elseif event=="Vicious" then cfg.combat.killvicious,cfg.combat.giftedvicious=true,false
			elseif event=="Stick Bug" then cfg.stickbug.enabled,stick.Visible=true,true
			else cfg.sprouts.enabled,sprout=true,true end
			state.checkFarmPass()
		end))
	end)
	assert(state.farmPass.cancelled,event)
	cfg.combat.killmondochick,cfg.combat.killvicious,cfg.stickbug.enabled,cfg.sprouts.enabled=false,false,false,false
	windy.Humanoid.Health,stick.Visible,sprout=0,false,nil
end

-- A spawn during an ordinary monster trip aborts it at the next production checkpoint.
reset()
cfg.combat.killLadybug=true
cfg.toys.interrupt=true
step=function()
	windy=spawn("Windy Bee",b,8)
	tracked.windymob[windy]=true
end
cancelled(function() state.runInterrupts(false) end)
assert(state.farmPass.cancelled and state.lastDeferred:find("Windy Bee",1,true))
reset()
windy.Level.Value=20
assert(state.admitSideTask("Snail"))
windy.Level.Value=8
availableFields[b.Name]=nil
assert(state.admitSideTask("Snail"))
availableFields[b.Name]=true
cfg.combat.killwindy=false
assert(state.admitSideTask("Snail"))
cfg.combat.killwindy=true
step=function(n)
	if n==2 then windy.HumanoidRootPart.Position={field=nil} end
	if n==3 then state.rbc.frame.Visible=true cfg.rbc.enabled=true end
end
cancelled(fight)
assert(not state.combatRun and not tokenPriority.sprout["3030569073"])
cfg.rbc.enabled=false
reset()
windy.HumanoidRootPart.Position={field=b}
step=function(n) if n==2 then windy.Parent=nil end end
assert(fight())
assert(tick<10 and state.admitSideTask("Snail") and reporting.stats["Total Windy Kills"]==1)
print("Priorities: Stick Bug ownership, Windy flight and handoff, ordinary combat cancellation, RBC, Snail and refreshed AutoQuest passed")

-- High ping: timer, fields of the owned model, health and rewards can
-- arrive separately. Hold control through both update gaps.
reset()
cfg.combat.killwindy=false
local source=monsterSpawners.MushroomBush
dataPing=5000
for _=1,30 do clock+=0.25 state.pingLead() end
assert(state.pingLead()==0.25 and state.mobGrace()>1.3 and state.mobGrace()<=1.5)
local bug=spawn("Ladybug",a)
bug.Target,bug.Home={Value=localPlayer},{Value=source.instance}
step=function(n)
	assert(state.fieldMobWatch and state.mobBusy())
	assert(not state.admitSideTask("Clock") and not state.admitSideTask("Toys"))
	if n==1 then source.timer.Visible=true end
	if n==4 then tracked.mobs[bug]=true end
	if n==5 then bug.Target.Value,bug.Home.Value=nil,nil end
	if n==6 then bug.Humanoid.Health=0 end
end
assert(state.runSideTask("Combat",v128))
assert(sweepAt and clock-sweepAt>=1.9 and reporting.stats["Total Bug Kills"]==1 and not retry)
assert(not state.rewardOwner and not state.fieldMobWatch and state.admitSideTask("Toys"))
-- A positive owner change must discard the previous claim.
reset()
source.timer.Visible=false
sweepAt=nil
local foreign=spawn("Ladybug",a)
foreign.Target,foreign.Home={Value=localPlayer},{Value=source.instance}
tracked.mobs={[foreign]=true}
step=function(n)
	if n==1 then foreign.Target.Value={} foreign.Humanoid.Health=0 end
end
assert(state.runSideTask("Combat",v128))
assert(retry==os.time()+60 and not sweepAt and reporting.stats["Total Bug Kills"]==1)
-- A live attacker blocks toys before its first field step, but a foreign
-- target, another field, unhandled species or expired lease must not.
cfg.combat.avoidmobs=true
foreign.Humanoid.Health=100
assert(state.admitSideTask("Toys"))
foreign.Target.Value=localPlayer
assert(not state.admitSideTask("Clock"))
foreign.Name="Unrelated"
assert(state.admitSideTask("Clock"))
cfg.combat.avoidmobs,cfg.combat.killAphid=false,true
local aphid=spawn("Aphid",b)
tracked.aphids={[aphid]=true}
assert(state.admitSideTask("Toys"))
aphid.HumanoidRootPart.Position={field=a}
assert(not state.admitSideTask("Toys"))
state.aphidHazards={[aphid]=true}
assert(state.admitSideTask("Clock"))
dataPing=0
for _=1,30 do clock+=0.25 state.pingLead() end
assert(state.mobGrace()==0)
print("Mob visits: high-ping spawn, delayed death and drops, ownership handoff, Toys and Clock protection passed")
