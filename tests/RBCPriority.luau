-- Exercise the production running-round branch, hunt and controller with no game client.
local now, live, nextTick = 0, true, nil
local os = {clock=function() return now end}
local RunService = {Heartbeat={Wait=function()
	now+=0.25
	assert(now<30, "round did not release its target")
	if nextTick then nextTick() end
	return true
end}}
local task = {wait=function() end}
local state = {farmEpoch=1,rbcEpoch=1,config={}}
local cfg = {rbc={enabled=true,goldcogmowers=true,goldwindows={Early=true}},convert={},autofarm={}}
local tracked = {goldcogs={},cogs={},mech={},megamech={}}
local a,b,base = {Name="Rose Field"},{Name="Spider Field"},{Name="Pine Tree Forest"}
local availableFields = {[a.Name]=true,[b.Name]=true,[base.Name]=true}
local function getFieldAt(p) return p.field end
local function distanceTo(p) return p.distance end
local function spawn(field, distance)
	local model = {Parent=true,Humanoid={Health=100}}
	function model:FindFirstChild(name) return self[name] end
	model.Body = {Parent=model,Position={field=field,distance=distance}}
	tracked.goldcogs[model]=true
	return model
end
local groups={remaining=2,convert={{remaining=1}},cogs={},mech={},mega={}}
local currentField, steps, resumes = base,0,0
local logger={log=function() end}
local function setField(name)
	currentField = name==a.Name and a or name==b.Name and b or base
end
local function goToField() end
local function reportStatus() end
local function watchRbcMobs() end
local rbc
local function farmStep(opts)
	assert(not rbc.TakeShower(), "fast shower detour away from gold")
	assert(opts.goldenCog and opts.mob.Position.field==currentField)
	steps+=1
end
local localPlayer={CoreStats={Pollen={Value=1}}}
local function convertHoney()
	resumes+=1
	assert(now>=12, "planner interrupted live gold")
	live=false
end
local rewardsPopUp={}
function state.takeFastShowers()
	assert(now>=12, "shower interrupted hunt")
	return false
end
rbc={
	frame={},RoundActive=function() return live end,
	RunningSnapshot=function() if live then return {},{},3 end end,
	ReadTaskGroups=function() return groups end,
	RoundAction=function() return "play" end,
	RoundOptions=function(_,_,body) return {mob=body} end,
	EscapeOnField=function() return false end,UseMaterials=function() end,
	-- INSERT FAST
	-- INSERT KEY
	-- INSERT WINDOW
	-- INSERT BODY
	-- INSERT HUNT
}
local function rbcStep()
	assert(rbc.controller==coroutine.running())
	local epoch, farm, profile = state.rbcEpoch, state.farmEpoch, state.config
	local function activeSession() return cfg.rbc.enabled end
	-- INSERT ROUND
end
-- INSERT CONTROLLER
local gold=spawn(a,40)
local part=gold.Body
local closer
nextTick=function()
	if now==1 then closer=spawn(b,1) end
	if now==3 then gold.Body=nil end
	if now==4 then gold.Body=part end
	if now==7 then part.Position.field=nil end
	if now==7.75 then part.Position.field=b end
	if now>1 and now<12 then
		assert(rbc.cogFocus.gold==gold and currentField~=base,"changed focus")
	end
	if now==12 then
		assert(steps>24 and currentField==b, "did not follow the original model")
		gold.Humanoid.Health,closer.Parent=0,nil
	end
end
local ok,why=pcall(rbcAmuletCheck)
assert(not ok and why=="return",tostring(why))
assert(resumes==1 and not rbc.cogFocus.gold and not rbc.controller)
local focus={}
gold=spawn(a,10)
assert(not rbc.GoldTarget(5,focus),"disabled window")
assert(rbc.GoldTarget(3,focus)==gold.Body)
gold.Parent=nil
assert(not rbc:HandleGold(3,focus) and not focus.gold,"despawn")
gold=spawn(a,10)
assert(rbc.GoldTarget(3,focus)==gold.Body)
gold.Body=nil
assert(rbc:HandleGold(3,focus),"short replication gap")
now+=2
assert(not rbc:HandleGold(3,focus) and not focus.gold,"permanently missing body")
gold=spawn(a,10)
assert(rbc.GoldTarget(3,focus)==gold.Body)
cfg.rbc.goldcogmowers=false
assert(not rbc:HandleGold(3,focus) and not focus.gold,"switch off")
state.combatRun={stickbug=true,owner=coroutine.running()}
rbcStep=function() error("RBC took control before Stick Bug cleanup") end
rbcAmuletCheck()
print("RBC: golden target held through 12s, replacement body, closer mob and field change. Handoff passed")
