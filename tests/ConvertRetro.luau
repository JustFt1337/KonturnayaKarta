-- Appended to Convert.luau by farming.py when both controllers are present.
local threads={Get=noop,Cancel=noop}
local Instance={new=function() return {Destroy=noop} end}
local CFrame={new=function(v) return v end}
local detectedFolder={Group=noop,AddSwitch=noop,AddModal=noop,Inline=noop}
local stopMovement,watchFlowers=noop,noop
local empty=function() return {} end
local grid={Name="TileGrid",GetChildren=empty}
local screen={GetChildren=function() return {grid} end,ActivateButton=button}
node(localPlayer)
localPlayer.PlayerGui=node({ScreenGui=node(screen)})
workspace.Flowers={GetChildren=empty}
tracked.leaves={}
root.CFrame,root.Parent,root.FindFirstChildOfClass=0,localPlayer.Character,noop
cfg.detected,cfg.autoquest={autoRetro=true,retroBloxiade=true},{}
cfg.rbc.enabled=false
state.hive=true
gameApi.BuffInfo=noop
c.convertHiveBalloon=false
task.defer=function(fn) fn() end
-- INSERT ITEMS
-- INSERT CONTROLLER
local function tick()
	now+=2
	pulse()
	assert(not run.failure,run.failure)
	assert(not (state.convertRun and state.retroOwner))
end
tick()
state.passOwner,state.passEpoch=coroutine.running(),state.farmEpoch
tick()
assert(state.retroRequested and not state.retroOwner)
state.passOwner=nil
tick()
assert(state.retroOwner)
local last=state.lastConvert
convertHoney()
assert(state.lastConvert==last and not state.convertRun)
cfg.rbc.enabled=true
gameGui.RBChallenge.Visible=true
tick()
assert(not state.retroRequested and not state.retroOwner and not run.floor)
timeline(function(i)
	tick()
	assert(not state.retroOwner)
	if i==2 then gameGui.RBChallenge.Visible=false end
end)
convertHoney(true)
assert(state.lastConvert.start=="rbc" and state.lastConvert.finish=="cancelled")
cfg.rbc.enabled=false
for _,flag in {"fasttween","blenderMoving","serverHopActive"} do
	state[flag]=true
	tick()
	assert(not state.retroOwner)
	local previous=state.lastConvert
	convertHoney()
	assert(previous==state.lastConvert)
	state[flag]=nil
end
state.passOwner,state.passEpoch=coroutine.running(),state.farmEpoch
timeline(function(i,session)
	tick()
	assert(state.convertRun==session and not state.retroOwner)
	if i==1 then pollen.Value=0 end
	if i==2 then assert(session.phase=="Settling") state.farmEpoch+=1 end
end)
convertHoney()
assert(state.lastConvert.finish=="cancelled" and not state.convertRun)
state.passOwner=nil
tick()
assert(state.retroOwner)
cfg.detected.autoRetro=false
tick()
assert(not state.retroOwner and not state.retroRequested)
pollen.Value=100
timeline(function() pollen.Value=0 end)
convertHoney()
drained()
print("Convert + Retro + RBC ownership transitions passed")
end
mountRetro(detectedFolder)
end
