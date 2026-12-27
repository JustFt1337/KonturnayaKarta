-- Deterministic heartbeats. Suspending Autofarm allows the real Stop callback
-- to cancel it without resuming the body or running its pcall epilogue.
local now, queue = 0, {}
local os = {clock=function() return now end, time=function() return 200000 + math.floor(now) end}
local function resume(co)
	local ok, err = coroutine.resume(co, true)
	assert(ok, tostring(err))
end
local task = {spawn=resume, cancel=coroutine.close, wait=coroutine.yield}
function task.delay(dt, fn)
	table.insert(queue, {at=now+dt, co=coroutine.create(fn)})
end
local RunService = {Heartbeat={Wait=coroutine.yield}}
local function signal()
	local listeners = {}
	return {
		Connect=function(_,fn)
			listeners[fn]=true
			return {Disconnect=function() listeners[fn]=nil end}
		end,
		fire=function(_,...) for fn in pairs(table.clone(listeners)) do fn(...) end end,
		empty=function() return not next(listeners) end,
	}
end
local function node(name)
	local item = {Name=name, Parent=true, Visible=false, Text="", ChildAdded=signal(), ChildRemoved=signal(), changed=signal()}
	function item:FindFirstChild(key) return self[key] end
	item.FindFirstChildOfClass = item.FindFirstChild
	function item:GetPropertyChangedSignal() return self.changed end
	function item:show(v) self.Visible=v self.changed:fire() end
	return item
end
local Vector3 = {new=vector.create}
local vec = Vector3.new
local localPlayer, char, gui, screen = node("Me"), node("Character"), node("PlayerGui"), node("ScreenGui")
localPlayer.Character, localPlayer.PlayerGui, gui.ScreenGui, screen.Enabled = char, gui, screen, true
local hud, target = node("SBChallengeInfo"), node("TargetValue")
screen.ChallengeInfo = node("ChallengeInfo")
screen.ChallengeInfo.SBChallengeInfo, hud.TargetValue = hud, target
hud.Position = {X={Scale=1, Offset=0}}
local function showHud(on)
	hud.Visible, hud.Position.X.Offset = true, if on then -220 else 0
	target.Text = "Lvl 4 at Clover Field"
end
local npc, frame, free, paid, cancel = node("NPC"), node("OptionFrame"), node("Option1"), node("Option2"), node("Option3")
screen.NPC, npc.OptionFrame, npc.ButtonOverlay, npc.NameTag = npc, frame, node("Overlay"), node("NameTag")
npc.NameTag.Text = "Stick Bug"
frame.Option1, frame.Option2, frame.Option3 = free, paid, cancel
paid.AbsolutePosition, paid.AbsoluteSize = vec(10,10,0), vec(20,20,0)
paid.Visible, paid.Interactable, paid.Active, free.Visible, cancel.Visible = true,true,true,true,true
local question, box, yes = node("QuestionBox"), node("Box"), node("YesButton")
screen.QuestionBox, question.Box, box.TextBox, box.YesButton, box.NoButton = question, box, node("TextBox"), yes, node("NoButton")
screen.RewardsPopUp = node("RewardsPopUp")
local ScreenGui, state = {Enabled=true}, {config="A", farmEpoch=1, rbcEpoch=1, bees=35}
local _G = {atlas=ScreenGui}
local cfg = {autofarm={enabled=true}, vars={movement="Tween"}, combat={demonmask=true,dmwhitelist={["Stick Bug"]=true}},
	stickbug={}, autoquest={enabled=true}, rbc={}, convert={}, face={}, ant={}, sprouts={}, puffshrooms={}}
local function warn(...) error(table.concat({...}, " ")) end
local logger = {log=function() end, warn=function() end}
local connections, threads = {list={}}, {list={}}
local ui, controls, buffs, cache = {}, {}, {}, {Materials={}}
local ticketCount, freeEntry, timer
local game, gameApi = {}, {}
function gameApi:Cache(path)
	if path[1]=="SystemTimes" then return freeEntry end
	assert(path[1]=="Eggs" and path[2]=="Ticket")
	return ticketCount
end
local function getTimer() return timer end
local function setTimer(_,t) timer=t end
local zones, clover, mountain = node("FlowerZones"), node("Clover Field"), node("Mountain Top Field")
zones[clover.Name], zones[mountain.Name] = clover, mountain
clover.Position, mountain.Position = vec(100,30,0), vec(400,200,0)
local availableFields = {[clover.Name]=true, [mountain.Name]=true}
local workspace = {GetServerTimeNow=os.time, FlowerZones=zones, NPCs={["Stick Bug"]={Platform={Position=vec(-100,0,0)}}}}
local tracked = {tokens={},stickbug={},stickbugtext={},totems={},avoid={},windymob={},mobs={}}
local playerRoot, boss, root = node("HumanoidRootPart"), node("Stick Bug (Lvl 4)"), node("HumanoidRootPart")
char.Humanoid, char.HumanoidRootPart = {Health=100}, playerRoot
boss.Humanoid, boss.HumanoidRootPart, root.Parent, tracked.stickbug[boss] = {Health=100}, root, boss, true
local worn, platforms, moving, farmed, attacks, looted, travel, failure, token, lastOptions, currentField, currentFieldName
function char:GetChildren() return {{Name=worn}} end
local pauseRestore, restoring
local function equipAccessory(name, _, valid)
	assert(valid() and not state.stop)
	if name=="Diamond Mask" and pauseRestore then
		restoring, moving = true, coroutine.running()
		RunService.Heartbeat:Wait()
		if not valid() then return false end
	end
	worn=name
	return true
end
local Instance = {}
function Instance.new(class)
	assert(class=="Part")
	platforms+=1
	return {Destroy=function() platforms-=1 end}
end
local function getFieldAt(p)
	-- Deliberately return a plausible field even for the parked model.
	if p.Y==1000 then return clover end
	return if p.X>250 then mountain else clover
end
local function setField(name, reason)
	state.checkFarmPass()
	assert(reason=="StickBug")
	currentFieldName,currentField=name,zones[name]
end
local function getRootPart() return playerRoot end
local function goTo(pos, name)
	assert(pos.Y<300,"tried to fly to the parked model")
	if name=="Stick Bug" then travel+=1 else attacks+=1 end
	playerRoot.Position, moving = pos, coroutine.running()
	if failure=="travel" then error("injected travel",0) end
end
local function goToField() playerRoot.Position=currentField.Position end
local function distanceTo(p) return vector.magnitude(playerRoot.Position-p) end
local function isPathClear(p,avoid)
	for center,radius in pairs(avoid) do
		if vector.magnitude(p-center)<radius then return true end
	end
	return false
end
local function randomFieldPosition() return mountain.Position+vec(50,0,0) end
local function reportStatus() end
local function shouldConvert() return false end
local function pickTarget() if token then return "Token" end end
local function farmStep(opts)
	state.checkFarmPass()
	assert(state.combatRun.stickbug and not state.admitSideTask("Field mob"), "Mantis admitted")
	assert(not state.admitSideTask("Quests"), "AutoQuest admitted")
	farmed+=1
	if opts.loot then looted+=1 end
	moving, lastOptions = coroutine.running(), opts
	if failure=="farm" then error("injected farm",0) end
end
function state.stopIdleMove() state.idleMove=nil end
function state.cancelOwnedMotion(owner) if moving==owner then moving=nil end end
local function stopMovement(owner) state.cancelOwnedMotion(owner) end

local shown, ignored, choices, answers, openCount, menu, response, swallow, stale
local function options()
	frame:show(true)
	shown=now
end
local function press(b)
	if b==npc.ButtonOverlay then
		if stale then
			stale=false
			npc:show(false)
			return
		end
		options()
	elseif b==yes then
		assert(question.Visible and box.TextBox.Text=="Pay 50 Tickets?" and not npc.Visible)
		assert(not state.rewardOpen and ScreenGui.Enabled)
		answers+=1
		question:show(false)
		showHud(true)
	else
		assert(frame.Visible and npc.Visible)
		if now-shown < 0.2 then ignored+=1 return end
		assert(now-shown>0.25, "missing debounce margin")
		table.insert(choices,b.Name)
		frame:show(false)
		if menu then
			assert(b==paid)
			menu=false
			paid.Text,free.Text="Pay 50 Tickets to start the challenge.","Free"
			options() -- hide and show again during one click
			return
		end
		npc:show(false)
		if b==free then
			if response=="late" then task.delay(12,function() showHud(true) end) else showHud(true) end
		elseif b==paid then
			if response=="delayed" then
				box.TextBox.Text="Pay 50 Tickets?"
				task.delay(.7,function() question:show(true) end)
			else
				box.TextBox.Text=response or "Pay 50 Tickets?"
				question:show(true)
			end
			assert(not state.rewardOpen and ScreenGui.Enabled)
		else
			assert(b==cancel)
		end
	end
end
function gameApi.NPCs()
	openCount+=1
	npc:show(true)
end
local function secureCall(fn,...) return fn(...) end
local function getService() return {GetGuiInset=function() return vec(0,0,0) end} end
function gui:GetGuiObjectsAtPosition() return {paid} end
local VirtualInputManager = {}
function VirtualInputManager:SendMouseButtonEvent(_,_,_,down)
	assert(ScreenGui.Enabled and not state.rewardOpen,"Karta hidden during click")
	if not down then
		if swallow then swallow=false return end
		press(paid)
	end
end
local input = {pressActivateButton=function() end}
function input:pressButton(button)
	press(button)
	RunService.Heartbeat:Wait()
end
local handleAmuletPopup
-- INSERT FARM OWNERS
-- INSERT RETIRE
-- INSERT FIND
-- INSERT PASS
-- INSERT CLICK
-- INSERT INPUT
-- INSERT ALIVE
-- INSERT MASK OWNERSHIP
do
	-- INSERT REWARD OFFERS
end
-- INSERT STICK BUG CHALLENGE
-- INSERT BOSSES
end
local stop = -- INSERT STOP
local function switchProfile()
	-- INSERT SWITCH
	state.config="B"
end

local workerError
local function start()
	threads:Add("Autofarm",function()
		state.passOwner,state.passEpoch=coroutine.running(),state.farmEpoch
		state.farmPass={profile=state.config,nextProbe=0}
		local ok,why=pcall(state.runSideTask,"Bosses",v127)
		if not ok then workerError=why end
	end)
end
local function tick(dt)
	now+=dt or .05
	for i=#queue,1,-1 do
		local item=queue[i]
		if now>=item.at then
			table.remove(queue,i)
			resume(item.co)
			if coroutine.status(item.co)=="suspended" then table.insert(queue,item) end
		end
	end
	local w=threads:Get("Autofarm")
	if w then resume(w) end
	assert(not threads:Get("stickbugfield"))
	if workerError and not failure then error(workerError) end
end
local function advance(count)
	for _=1,count do tick() end
end
local function clean()
	assert(not state.combatRun and not state.maskOwner and not state.stickBugLootUntil)
	assert(not next(threads.list) and frame.changed:empty() and platforms==0 and not moving)
	assert(not state.rewardOpen and ScreenGui.Enabled and ignored==0)
end
local function reset()
	clean()
	table.clear(queue)
	state.config,state.stop,state.stickBugRetryAt="A",nil,nil
	pauseRestore, restoring=nil,nil
	cfg.stickbug={enabled=true,spawn=true,circle=true,totem=true}
	buffs.NymphBlessing,freeEntry,timer,token,failure,workerError=nil,nil,nil,nil,nil,nil
	ticketCount,openCount,answers,choices,menu,response=50,0,0,{},false,nil
	free.Text,free.TextTransparency="Free",0
	paid.Text="Pay 50 Tickets to start the challenge."
	question:show(false)
	frame:show(false)
	npc:show(false)
	showHud(false)
	boss.Humanoid.Health,root.Position,playerRoot.Position=100,vec(0,1000,0),clover.Position
	worn,farmed,attacks,looted,travel,lastOptions="Diamond Mask",0,0,0,0,nil
	tracked.totems,tracked.mondo={},nil
end
local function finish()
	showHud(false)
	advance(90)
	clean()
	assert(worn=="Diamond Mask","mask not restored")
	assert(state.admitSideTask("Field mob") and state.admitSideTask("Quests"))
end

ignored,platforms=0,0
reset()
cfg.stickbug.maintain=true
buffs.NymphBlessing={Text={Text="x250"}, Percent={Size={Y={Scale=.1}}}}
start()
assert(travel==0)
buffs.NymphBlessing=nil
freeEntry=os.time()-100
start()
assert(travel==0 and timer==os.time()+129500)
cfg.stickbug.tickets,ticketCount=true,49
start()
assert(travel==0)
reset()
cfg.stickbug.tickets=true
menu,paid.Text,free.Text=true,"Start a challenge","Talk about quests"
response="late"
start()
advance(260)
assert(#choices==2 and choices[1]=="Option2" and choices[2]=="Option1" and openCount==1)
assert(answers==0 and farmed>0 and attacks==0 and currentField==clover)
finish()
reset()
free.Text,free.TextTransparency="Free (1:02:03:04)",.5
local before=os.time()
start()
advance(20)
assert(choices[1]=="Option3" and answers==0 and math.abs(timer-before-93784)<=1)
clean()
reset()
cfg.stickbug.tickets=true
free.TextTransparency=.5
swallow,stale=true,true
npc:show(true)
start()
advance(55)
assert(not stale and openCount==1 and not swallow)
assert(#choices==1 and choices[1]=="Option2" and answers==1 and farmed>0)
finish()
reset()
cfg.stickbug.tickets=true
free.TextTransparency=.5
response="Place Petal Planter?"
start()
advance(30)
assert(question.Visible and answers==0)
clean()
reset()
cfg.stickbug.tickets=true
free.TextTransparency=.5
start()
advance(11)
assert(question.Visible)
switchProfile()
failure="profile"
advance(20)
assert(answers==0 and workerError=="return")
clean()
reset()
cfg.stickbug.tickets=true
free.TextTransparency=.5
response="delayed"
start()
advance(11)
assert(not question.Visible and #choices==1)
failure="profile"
switchProfile()
advance(35)
assert(question.Visible and answers==0 and workerError=="return","new profile paid for a stale NPC request")
clean()
for _,reason in {"stop","balance","replacement","spawn"} do
	reset()
	cfg.stickbug.tickets=true
	free.TextTransparency=.5
	start()
	advance(11)
	assert(question.Visible)
	if reason=="stop" then stop(true)
	elseif reason=="balance" then ticketCount=49
	elseif reason=="spawn" then cfg.stickbug.spawn=false
	else box.TextBox.Text="Place Petal Planter?" box.TextBox.changed:fire() end
	advance(25)
	assert(answers==0 and question.Visible,reason)
	if threads:Get("Autofarm") then stop(true) end
	clean()
end
print("Stick Bug: blessing, cooldown, free, debounce on re-show, delayed HUD, tickets, planter and stale prompt passed")

reset()
cfg.stickbug.spawn=false
showHud(true)
start()
advance(260)
assert(farmed>200 and attacks==0 and currentField==clover and state.combatRun.stickbug)
target.Text=""
advance(3)
showHud(false)
advance(8)
showHud(true)
tick(350)
assert(state.combatRun and farmed>200)
root.Position=clover.Position
advance(3)
assert(platforms==1 and attacks==3 and worn=="Demon Mask")
root.Position=vec(0,1000,0)
advance(3)
assert(platforms==0 and attacks==3)
root.Position=clover.Position
boss.Humanoid.Health=0
advance(3)
assert(platforms==0 and attacks==3)
boss.Humanoid.Health=100
root.Position=mountain.Position
advance(3)
assert(platforms==0 and attacks==3)
root.Position=vec(0,1000,0)
local totem, mondo = node("Totem"), node("Mondo Chick")
totem.Part,mondo.HumanoidRootPart={Parent=totem,Position=mountain.Position},{Position=mountain.Position}
tracked.totems[totem],tracked.mondo=true,mondo
advance(3)
assert(currentField==mountain and lastOptions.avoid[mountain.Position]==40 and not next(tracked.avoid))
tracked.totems[totem]=nil
target.Text="Lvl 5 at Mountain Top Field"
advance(130)
assert(state.combatRun and currentField==mountain and lastOptions.avoid[mountain.Position]==40)
cfg.stickbug.loot,token=true,true
showHud(false)
advance(50)
assert(looted>0 and state.stickBugLootUntil)
token=false
advance(40)
clean()
assert(worn=="Diamond Mask")
print("Stick Bug: parked model, HUD >330s, missing target, circle, totem, Mondo, loot and normal exit passed")

reset()
showHud(true)
start()
advance(2)
worn="Gummy Mask"
showHud(false)
advance(50)
clean()
assert(worn=="Gummy Mask","manual mask change overwritten")

for _,mode in {"stop","profile"} do
	reset()
	pauseRestore=true
	showHud(true)
	start()
	advance(3)
	showHud(false)
	for _=1,50 do
		tick()
		if restoring then break end
	end
	assert(restoring and moving and state.maskOwner and state.combatRun)
	if mode=="stop" then
		stop(true)
	else
		failure="profile"
		switchProfile()
		tick()
	end
	assert(worn=="Demon Mask","cancelled restore equipped on the retired profile")
	clean()
end
for _,mode in {"travel","farm","stop","profile","loot","dialog"} do
	reset()
	root.Position=clover.Position
	cfg.stickbug.circle=false
	showHud(mode~="dialog")
	if mode=="travel" or mode=="farm" then failure=mode end
	start()
	advance(3)
	if failure then
		assert(workerError=="injected "..mode and worn=="Diamond Mask")
	else
		if mode=="dialog" then
			assert(not frame.changed:empty())
		else
			assert(state.maskOwner and platforms==1 and moving)
		end
		if mode=="profile" then
			failure="profile"
			switchProfile()
			assert(not state.combatRun and platforms==0 and not moving)
			tick()
			assert(workerError=="return")
		else
			if mode=="loot" then
				cfg.stickbug.loot,token=true,true
				showHud(false)
				advance(49)
				assert(state.stickBugLootUntil)
			end
			local worker = threads:Get("Autofarm")
			assert(coroutine.status(worker)=="suspended")
			stop(true)
			assert(state.stop and coroutine.status(worker)=="dead")
		end
	end
	clean()
end
print("Stick Bug: owner cleanup on travel/farm exceptions, Stop during NPC/combat/loot and profile switch passed")
