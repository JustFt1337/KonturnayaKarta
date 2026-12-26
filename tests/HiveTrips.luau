-- Run the release conversion loop and movement dispatcher on a simulated round.
local now, distance, round, trips, sent, landed, mode
local os = {time=function() return now end,clock=function() return now end}
local noop = function() end
local task = {wait=function(t) now+=t end}
local RunService = {Heartbeat={}}
local workspace = {GetServerTimeNow=os.time}
local cfg = {autofarm={enabled=true},vars={},rbc={enabled=true},beesmas={},toys={},combat={},autoquest={},
	convert={resetWhenConverting=true,instantToggle=true,instantType={Whirligig=true}}}
local state = {farmEpoch=1,rbcEpoch=1,conversions=0,releaseFace=function() return true end}
local cache, buffs, logger = {Materials={}}, {}, {warn=noop,log=noop}
local hum, root = {Health=100}, {Position={}}
local function getHumanoid() return hum end
local function getRootPart() return root end
local character = {FindFirstChild=function(_,key) return if key=="Humanoid" then hum else root end}
local pollen = {Value=37}
local hive = {Platform={Value=true},FindFirstChild=function() return {Value="Idle"} end}
local gui = {ActivateButton={Visible=true,Position={Y={Offset=0}}}}
function gui:FindFirstChild() return self.ActivateButton end
function gui.ActivateButton:FindFirstChild() return {Text="Make Honey"} end
local spawn = setmetatable({},{__add=function(_,v) return v end})
local localPlayer = {Character=character,SpawnPos={Value={Position=spawn}},Honeycomb={Value=hive},
	CoreStats={Pollen=pollen},PlayerGui={FindFirstChild=function() return gui end}}
local gameGui = {RBChallenge={Visible=true,Position={X={Scale=1.25}}}}
local rbc
rbc = {
	challenge=gameGui.RBChallenge,
	ChallengeSnapshot=function() return {RoundState="Running"}, {}, round end,
	-- INSERT ROUND
}
state.rbc=rbc
local gameApi = {}
function gameApi:Cache(key)
	assert(key=="PlayerActiveTimes")
	if mode=="unavailable" then error("cache unavailable") end
	if mode=="disabled" then cfg.rbc.whirligig=false end
	if mode=="stale" then round+=1 end
	return if mode=="server cooldown" then {Whirligig=now-179} else {}
end
local inventory={}
function inventory:Has(request)
	assert(request.Whirligig==1)
	return mode~="empty"
end
function inventory:Use(name)
	assert(name=="Whirligig" and pollen.Value==37)
	if mode=="refused" then return false end
	sent+=1
	return true
end
function RunService.Heartbeat:Wait()
	now+=1
	assert(now<1030 and hum.Health==100)
	if sent==1 and mode=="success" then distance=0 end
	return true
end
local function distanceTo() return distance end
local function getFieldAt() return nil end
local function arrive(method)
	assert(cfg.vars.movement==method and hum.Health==100 and pollen.Value==37)
	assert(state.convertRun.phase=="Travelling")
	if mode=="timeout" then assert(now>=1004) end
	trips+=1
	distance=0
end
local Vector3 = {new=function(x,y,z) return {X=x,Y=y,Z=z} end}
local function tweenTo(goal)
	assert(goal.Y==7 and goal.Z==0)
	arrive("Tween")
end
local function travelTo(target,label)
	assert(target==spawn and label=="Hive")
	arrive("Walk")
end
local goTo
-- INSERT TRAVEL
function gameApi.Hives()
	assert(distance<=9 and pollen.Value==37 and hum.Health==100)
	landed=true
	pollen.Value=0
end
local function secureCall(fn,...) return fn(...) end
local stopMovement, reportStatus, closePopups = noop, noop, noop
local bagPercent, shouldConvert, convertHoney
-- INSERT CONVERT
for _,movement in {"Tween","Walk"} do
	cfg.vars.movement=movement
	for _,scenario in {"off","empty","local cooldown","server cooldown","unavailable","refused",
		"disabled","timeout","success","nearby","stale"} do
		now,distance,round,trips,sent,landed,mode=1000,9.5,7,0,0,false,scenario
		if mode=="nearby" then distance=8 end
		cfg.rbc.whirligig=mode~="off"
		cache.Materials.whirligig=if mode=="local cooldown" then now-120 else nil
		pollen.Value=37
		convertHoney(true,round)
		assert(hum.Health==100 and not state.convertRun,mode)
		if mode=="stale" then
			assert(not landed and trips==0 and sent==0 and pollen.Value==37)
			continue
		end
		assert(landed and state.lastConvert.finish=="drained",mode)
		assert(sent==(if mode=="timeout" or mode=="success" then 1 else 0),mode)
		assert(trips==(if mode=="nearby" or mode=="success" then 0 else 1),mode)
	end
end

-- Force two identical watchdog samples, both during a trip and between retries.
local watchdog, ticks, restarted, running
local threads = {
	Add=function(_,name,fn) if name=="antistuck" then watchdog=fn else restarted+=1 running=true end end,
	Get=function() return running end,
	Cancel=function() running=false end,
}
function task.wait() ticks+=1 return ticks<=2 end
-- INSERT RECOVERY
for _,active in {true,false} do
	pollen.Value,distance,ticks,restarted,running=37,50,0,0,true
	state.convertRun=active and {} or nil
	local distanceFn=distanceTo
	distanceTo=function(p) return if p==root.Position then 0 else 50 end
	watchdog()
	assert(hum.Health==100 and pollen.Value==37 and restarted==(if active then 0 else 1))
	distanceTo=distanceFn
end
print("Hive trips: Tween/Walk, RBC bag safety, Whirligig, both cooldowns, timeout, cancellation and stuck recovery passed")
