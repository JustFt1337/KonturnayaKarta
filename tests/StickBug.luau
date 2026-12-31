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
function task.wait(dt)
	local untilTime=now+(dt or 0)
	repeat coroutine.yield() until now>=untilTime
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
	function item:IsA(kind) return self.ClassName==kind end
	function item:FindFirstChildWhichIsA(kind) return self.Fallback end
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
	stickbug={}, autoquest={enabled=true}, beesmas={}, rbc={}, convert={}, face={}, ant={}, sprouts={}, puffshrooms={}}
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
local worn, platforms, moving, farmed, attacks, travel, failure, lastOptions, currentField, currentFieldName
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
local function distanceTo(p,flat)
	local d=playerRoot.Position-p
	return vector.magnitude(flat and vec(d.X,0,d.Z) or d)
end
local function isPathClear(p,avoid)
	for center,radius in pairs(avoid) do
		if vector.magnitude(p-center)<radius then return true end
	end
	return false
end
local function randomFieldPosition() return mountain.Position+vec(50,0,0) end
local function reportStatus() end
local function shouldConvert() return false end
local function farmStep(opts)
	state.checkFarmPass()
	assert(state.combatRun.stickbug and not state.admitSideTask("Field mob"), "Mantis admitted")
	assert(not state.admitSideTask("Quests"), "AutoQuest admitted")
	farmed+=1
	assert(not state.inStickBugLoot(),"normal farm selector ran during reward collection")
	moving, lastOptions = coroutine.running(), opts
	if failure=="farm" then error("injected farm",0) end
end
function state.stopIdleMove() state.idleMove=nil end
function state.showerAvailable() return false end
function state.clearFullBag() end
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
-- Use the actual ChildAdded + token index and real motion wrapper.
local items, walked, animator, routes = {}, {}, {}, {}
local slow, onMove, leaveVisible
workspace.Collectibles = node("Collectibles")
workspace.FindFirstChild = node("workspace").FindFirstChild
function workspace.Collectibles:GetChildren() return {} end
function state.tokenAnimatorMap() return animator end
state.tokenInfo = {["1442863423"]={category="ability"},["1472135114"]={category="resource"}}
tracked.tokenlink,tracked.tokenCollected={},{}
-- INSERT COOLDOWN
-- INSERT TOKEN SOURCE
-- INSERT PARTICLE EVENTS
-- INSERT TOKEN INDEX
tracked.syncTokens()

local function spawnDrop(p,id,cached)
	local item = node("Collectible")
	local icon = "rbxassetid://"..id
	item.Position,item.Transparency=p,0
	if cached then
		item.Name,item.Icon,item.SpawnedAt,item.ExpiresAt=true,icon,now,now+15
		tracked.tokens[item]=true
	else
		function item:IsA(kind) return kind=="BasePart" end
		item.FrontDecal={Texture=icon, Transparency=0}
		item.Parent=workspace.Collectibles
		workspace.Collectibles.ChildAdded:fire(item)
	end
	items[p]=item
	return item
end

local function drops(center,n,radius,cached)
	local expected={}
	for i=1,n do
		local angle=i*2*math.pi/n
		local p=center+vec(math.cos(angle)*radius,2,math.sin(angle)*radius)
		local id=if i==1 then "1472135114" elseif i==2 then "1952683491" else "2028574353"
		expected[spawnDrop(p,id,cached)]=true
	end
	return expected
end

local function verifyWalk(expected,count)
	for _,route in ipairs(routes) do
		for _,p in ipairs(route) do assert(expected[p.item],"selected an unrelated token") end
	end
	assert(#walked==count,"expected "..count.." rewards, walked to "..#walked)
	for _,item in ipairs(walked) do
		assert(expected[item],"walked to unrelated token or repeated pickup")
		expected[item]=nil
	end
	assert(not next(expected),"missed ring member")
end

local lease
function state.walkOwned() return lease~=nil end
function state.beginMotion(_,human,body)
	assert(not lease and state.inStickBugLoot() and platforms==0)
	local request={humanoid=human,root=body,owner=coroutine.running()}
	function request.current() return lease==request end
	function request.close() lease,moving=nil,nil end
	lease,moving=request,request.owner
	return request
end
function state.cancelOwnedMotion(owner)
	if lease and lease.owner==owner then lease.close() end
	if moving==owner then moving=nil end
end
-- INSERT MOTION
function state.gameSpeed() return state.legitWalkSpeed end
function state.preciseSpeedCap() end
-- INSERT ADAPTIVE
-- INSERT SPEED
char.Humanoid.Parent=char
state.speedActor=char.Humanoid
local moveTicks, lastTouch, motionTimes
local function simulateStep(self,unit,relative)
	assert(lease and state.inStickBugLoot() and not state.admitSideTask("Field mob"))
	assert(self.WalkSpeed==state.legitWalkSpeed and not state.speedApplied,"Walk Speed bonus during loot")
	assert(relative==false and math.abs(vector.magnitude(unit)-1)<1e-4)
	moveTicks+=1
	table.insert(motionTimes,now)
	if slow then
		if onMove then onMove() end
		return
	end
	local from=playerRoot.Position
	-- A walk can brush an unrelated pickup. Score only the selected
	-- route here. verifyWalk checks membership even if it wasn't touched.
	local selected={}
	for _,p in ipairs(routes[#routes]) do selected[p.item]=true end
	local to=from+unit*(self.WalkSpeed*.05)
	playerRoot.Position=vec(to.X,currentField.Position.Y+2,to.Z)
	for pos,item in pairs(items) do
		if not selected[item] or tracked.tokenCollected[item] or not (tracked.tokens[item] or tracked.tokenlink[item]) or item.Transparency>=.5 then continue end
		local rel=vec(pos.X-from.X,0,pos.Z-from.Z)
		local along=math.clamp(vector.dot(rel,unit),0,self.WalkSpeed*.05)
		if vector.magnitude(rel-unit*along)>1.55 then continue end
		if lastTouch[item] and now-lastTouch[item]<.45 then continue end
		if item.Name==true and lastTouch[item] then continue end
		lastTouch[item]=now
		table.insert(walked,item)
		if onMove then onMove(item) end
		if leaveVisible and leaveVisible(item) then continue end
		tracked.tokenCollected[item]=true
		if item.Name==true then tracked.tokens[item]=nil
		else
			item.Parent=nil
			workspace.Collectibles.ChildRemoved:fire(item)
		end
	end
end
function char.Humanoid:Move(unit,relative)
	assert(lease.steering)
	simulateStep(self,unit,relative)
end
function char.Humanoid:MoveTo(point)
	assert(not lease.steering)
	local delta=point-playerRoot.Position
	simulateStep(self,vector.normalize(vec(delta.X,0,delta.Z)),false)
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
	if cfg.vars.walkspeedenabled then
		state.applyWalkSpeed(cfg.vars.walkspeed)
		if state.stickBugLootUntil then
			assert(char.Humanoid.WalkSpeed==state.legitWalkSpeed and not state.speedApplied)
		end
	end
	assert(not threads:Get("stickbugfield"))
	if workerError and not failure then error(workerError) end
end
local function advance(count)
	for _=1,count do tick() end
end
local function clean()
	assert(not state.combatRun and not state.maskOwner and not state.stickBugLootUntil)
	assert(not next(threads.list) and frame.changed:empty() and platforms==0 and not moving and not lease)
	assert(not state.rewardOpen and ScreenGui.Enabled and ignored==0)
end
local function reset()
	clean()
	table.clear(queue)
	state.config,state.stop,state.stickBugRetryAt="A",nil,nil
	pauseRestore, restoring=nil,nil
	cfg.stickbug={enabled=true,spawn=true,circle=true,totem=true}
	buffs.NymphBlessing,freeEntry,timer,failure,workerError=nil,nil,nil,nil,nil
	items, walked, animator, slow, onMove, leaveVisible = {}, {}, {}, nil, nil, nil
	moveTicks, lastTouch, motionTimes, routes=0, {}, {}, {}
	state.legitWalkSpeed, char.Humanoid.WalkSpeed, state.speedApplied=24,24,nil
	cfg.vars.walkspeedenabled, cfg.vars.walkspeed, cfg.vars.walkspeedmethod=true,60,"Flat"
	cfg.autofarm.tokenhold=2
	tracked.tokens, tracked.tokenlink, tracked.tokenCollected = {}, {}, {}
	ticketCount,openCount,answers,choices,menu,response=50,0,0,{},false,nil
	free.Text,free.TextTransparency="Free",0
	paid.Text="Pay 50 Tickets to start the challenge."
	question:show(false)
	frame:show(false)
	npc:show(false)
	showHud(false)
	boss.Humanoid.Health,root.Position,playerRoot.Position=100,vec(0,1000,0),clover.Position
	worn,farmed,attacks,travel,lastOptions="Diamond Mask",0,0,0,nil
	tracked.totems,tracked.mondo={},nil
end
local function finish()
	showHud(false)
	-- A quiet field must release the mask and motion after the final scan.
	advance(600)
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

do
	local live
	local robot={frame={},challenge={},ChallengeSnapshot=function() return live end,
		PreparationRound=function() return 3,false end}
	cfg.rbc.enabled,state.rbc=true,robot
	-- Neither a live HUD nor an automatic NPC visit may start a second
	-- challenge during preparation, a menu, or an off-screen running round.
	for _,mode in {"preparing","menu","running","between"} do
		reset()
		robot.controller=mode=="preparing" and coroutine.running() or nil
		robot.frame.Visible=mode=="menu"
		live=mode=="running" and {RoundState="Running"} or mode=="between" and {RoundState="Ready"} or nil
		for _,visible in {true,false} do
			showHud(visible)
			assert(not state.stickBugWindowActive() and not state.admitSideTask("stickbug"),mode)
			start()
			advance(3)
			assert(travel==0 and openCount==0 and farmed==0 and attacks==0,mode)
			clean()
		end
	end
	reset()
	live=nil
	showHud(true)
	root.Position=clover.Position
	start()
	advance(5)
	assert(attacks>0 and state.combatRun.stickbug)
	local previous=attacks
	failure="RBC"
	live={RoundState="Running"}
	advance(4)
	assert(attacks==previous and workerError=="return" and not state.stickBugWindowActive())
	clean()
	reset()
	live=nil
	cfg.stickbug.tickets=true
	free.TextTransparency=.5
	start()
	advance(11)
	assert(question.Visible)
	failure="RBC"
	live={RoundState="Running"}
	advance(25)
	assert(answers==0 and workerError=="return","ticket clicked after RBC takeover")
	clean()
	cfg.rbc.enabled,state.rbc=false,nil
end
print("Stick Bug: RBC admission, handoff and ticket cancellation passed")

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
cfg.stickbug.loot=true
local finalDrops=drops(mountain.Position+vec(65,0,0),6,9)
showHud(false)
tick()
assert(moveTicks==1 and state.stickBugLootUntil)
advance(160)
verifyWalk(finalDrops,6)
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
			assert(not state.combatRun and platforms==0 and not moving and not lease)
			tick()
			assert(workerError=="return")
		else
			if mode=="loot" then
				cfg.stickbug.loot=true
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

-- Loot never asks the normal selector for a replacement target. These
-- distractors include both URL forms of Link and a starred ability on the ring.
local function challenge()
	reset()
	cfg.stickbug.loot=true
	cfg.autofarm.ignorehoneytokens=true
	cfg.autofarm.smarttokenpriority=true
	cfg.autofarm.farmlobs=true
	cfg.autofarm.lootRanks={Treat=1}
	root.Position=clover.Position
	showHud(true)
	start()
	advance(3)
	assert(platforms==1 and char.Humanoid.WalkSpeed==60)
end
-- A parked root and ordinary spawns used to stop the current walk for
-- four seconds at a time. Exercise the real picker against that same HUD.
do
	local tokenPriority, buffNames = {sprout={},autofarm={}}, {}
	local function getHumanoid() return char.Humanoid end
	-- INSERT GROUND PICKER
	challenge()
	root.Position = vec(0,1000,0)
	local nymph,bar = node("Stick Nymph (Lvl 4)"),node("PollenHealthBar")
	local patch = clover.Position+vec(22,0,0)
	bar.Position = patch+vec(0,9,0)
	nymph.HumanoidRootPart = {Parent=nymph,Position=patch+vec(-8,2,0)}
	tracked.stickbug[nymph],tracked.stickbugtext[bar]=true,true
	-- The loot picker ignores honey and 2028574353 before checking hazards.
	local safe = spawnDrop(patch+vec(10,2,0),"1442863423")
	spawnDrop(patch+vec(-8,2,0),"1442863423")
	spawnDrop(patch+vec(-22,2,0),"1629547638")
	local before, leg = farmed, {}
	state.idleMove = leg
	for i=1,24 do
		spawnDrop(mountain.Position+vec(i,2,0),"2028574353")
		tick()
		assert(state.idleMove==leg and not state.inStickBugLoot() and platforms==0)
	end
	assert(farmed-before==24 and lastOptions.origin==patch and lastOptions.range==20)
	assert(lastOptions.avoid[nymph.HumanoidRootPart.Position] and not next(tracked.avoid))
	local roam=lastOptions.stickRoam()
	assert(roam and vector.magnitude(roam-patch)<=20 and not isPathClear(roam,lastOptions.avoid))
	-- The mock has no gravity after the elevated combat platform is removed.
	playerRoot.Position=vec(playerRoot.Position.X,clover.Position.Y+2,playerRoot.Position.Z)
	local cooling=tracked.cooling
	tracked.cooling=function() return false end
	assert(select(2,chooseTokens(lastOptions))==safe,"ignored pollen radius or nymph")
	tracked.cooling=cooling
	local interrupt=lastOptions.stickGround
	nymph.HumanoidRootPart.Position=safe.Position
	advance(3)
	assert(interrupt(safe.Position),"did not break a walk when the nymph moved")
	tracked.stickbugtext[bar]=nil
	local prior=attacks
	advance(3)
	assert(platforms==1 and attacks==prior+3 and lastOptions.checkheight)
	cfg.stickbug.circle=false
	tick()
	assert(platforms==0 and lastOptions.avoid[safe.Position])
	tracked.stickbug[nymph]=nil
	finish()
	print("Stick Bug: uninterrupted digging, local token, nymph avoidance and circle passed")
end

local function distract(center)
	spawnDrop(center,"1629547638")
	spawnDrop(center+vec(0,2,5),"1472135114")
	spawnDrop(center+vec(7,2,1),"2028574353")
	spawnDrop(center+vec(24,2,24),"2028574353")
	spawnDrop(center+vec(6,2,8),"1442863423")
	local link=spawnDrop(center+vec(8,2,6),"1629547638",true)
	link.Icon="https://www.roblox.com/asset/?id=1629547638"
	drops(mountain.Position,10,10)
end
challenge()
drops(clover.Position,12,16) -- stale before the kill
advance(50)
local center=clover.Position+vec(3,0,-1)
distract(center)
local expected=drops(center,8,10)
local timed=drops(center,10,22)
for item in pairs(timed) do animator[item]={Body=item,SpawnTime=os.time()-18} end
local one=next(expected)
one.Transparency=1
task.delay(.1,function() one.Transparency=0 end)
target.Text="Lvl 5 at Mountain Top Field"
root.Position=vec(0,1000,0)
onMove=function(item)
	assert(expected[item] and currentField==clover)
	if #walked==1 then
		spawnDrop(center+vec(0,2,-2),"1629547638")
		spawnDrop(center+vec(-8,2,-6),"2028574353")
	end
end
advance(118)
verifyWalk(expected,8)
assert(cfg.autofarm.ignorehoneytokens and cfg.autofarm.lootRanks.Treat==1)
assert(char.Humanoid.WalkSpeed==60 and cfg.vars.walkspeedenabled and cfg.autofarm.tokenhold==2)
advance(90)
assert(currentField==mountain and not state.inStickBugLoot())
finish()

challenge()
local totem2=node("Totem")
totem2.Part={Parent=totem2,Position=mountain.Position}
tracked.totems[totem2]=true
advance(3)
assert(currentField==mountain and platforms==0)
tracked.totems[totem2]=nil
totem2.Part.Parent=nil
-- Also exclude a bigger, simultaneous ring elsewhere in this same field.
drops(mountain.Position+vec(38,0,0),9,7)
spawnDrop(mountain.Position+vec(1,2,1),"1629547638")
spawnDrop(mountain.Position+vec(2,2,1),"1472135114")
task.delay(.4,function() expected=drops(mountain.Position,5,8,true) end)
advance(90)
verifyWalk(expected,5)
assert(currentField==clover and platforms==1)
finish()

challenge()
root.Position=vec(0,1000,0)
distract(clover.Position)
expected=drops(clover.Position,6,10)
advance(100)
verifyWalk(expected,6)
assert(platforms==0)
finish()

challenge()
root.Position=vec(0,1000,0)
for i=-4,4 do spawnDrop(clover.Position+vec(i*3,2,i*3),"2028574353") end
spawnDrop(clover.Position,"1629547638")
target.Text="Lvl 5 at Mountain Top Field"
-- The extended late-spawn scan may hold the loot lease for four seconds.
advance(110)
assert(#walked==0 and platforms==0)
finish()

challenge()
cfg.stickbug.loot=false
drops(clover.Position,6,10)
showHud(false)
advance(55)
assert(#walked==0)
clean()
for _,mode in {"stop","error","profile","disabled"} do
	challenge()
	slow=true
	drops(clover.Position,5,10)
	target.Text="Lvl 5 at Clover Field"
	advance(10)
	assert(state.inStickBugLoot() and lease and moveTicks==10)
	if mode=="stop" then stop(true)
	elseif mode=="profile" then
		failure="profile"
		switchProfile()
		tick()
		assert(workerError=="return")
	elseif mode=="disabled" then
		cfg.stickbug.loot=false
		tick()
		assert(not lease and not state.inStickBugLoot() and moveTicks==10)
		stop(true)
	else
		failure="move"
		onMove=function() error("injected move",0) end
		advance(32)
		assert(workerError=="injected move")
	end
	clean()
end
print("Stick Bug: boss, parked root, totem, burst/geometry, honey, links, motion and cancellation passed")

-- An active bonus and a two-second Smart Wait must not delay any hop.
-- Simulate one missed pickup, and a live speed buff during the route.
challenge()
cfg.vars.walkspeedmethod="Recommended: Adaptive"
cfg.vars.walkspeedadaptivebonus=50
tick()
assert(char.Humanoid.WalkSpeed==36)
local batch=drops(clover.Position,8,10)
local started, missed=now,nil
leaveVisible=function(item)
	if not missed then missed=item return true end
	return false
end
onMove=function(item)
	assert(batch[item])
	if #walked==2 then state.legitWalkSpeed,char.Humanoid.WalkSpeed=32,32 end
	assert(now-started<5,"delayed reward hop")
end
target.Text="Lvl 5 at Clover Field"
advance(110)
for i,t in ipairs(motionTimes) do assert(math.abs(t-started-i*.05)<.001,"paused between rewards") end
assert(#walked==9 and walked[9]==missed and not state.inStickBugLoot())
for item in pairs(batch) do assert(tracked.tokenCollected[item]) end
assert(char.Humanoid.WalkSpeed==48 and cfg.autofarm.tokenhold==2 and cfg.autofarm.smarttokenpriority)
finish()

-- A delayed animation is not a new ring after a level change.
challenge()
root.Position=vec(0,1000,0)
expected=drops(clover.Position,5,8,true)
leaveVisible=function() return true end
advance(62)
target.Text="Lvl 5 at Clover Field"
advance(40)
verifyWalk(expected,5)
finish()

-- Totem removal can coincide with a final boss payout on another field.
challenge()
local last=node("Totem")
last.Part={Parent=last,Position=mountain.Position}
tracked.totems[last]=true
advance(3)
local both=drops(mountain.Position,5,8)
for item in pairs(drops(clover.Position,6,9)) do both[item]=true end
tracked.totems[last]=nil
showHud(false)
advance(195)
verifyWalk(both,11)
clean()

-- A narrow rectangle is concyclic, but is not a reward ring.
challenge()
for _,x in ipairs({-12,12}) do
	for _,z in ipairs({-1,1}) do spawnDrop(clover.Position+vec(x,2,z),"2028574353") end
end
showHud(false)
advance(300)
assert(#walked==0)
clean()
print("Stick Bug: native speeds, no Smart Wait, retry, duplicate suppression and concurrent drops passed")

-- A walk around a large totem ring at game speed takes longer than
-- the original six-second timeout. Simulate travel, not instant pickup.
challenge()
state.legitWalkSpeed=16
local wide=node("Totem")
wide.Part={Parent=wide,Position=clover.Position}
tracked.totems[wide]=true
advance(3)
playerRoot.Position=clover.Position
expected=drops(clover.Position,12,22)
tracked.totems[wide]=nil
advance(245)
verifyWalk(expected,12)
assert(not state.inStickBugLoot() and char.Humanoid.WalkSpeed==60)
finish()
print("Stick Bug: large totem ring at base game speed passed")

-- Join during a parked phase. Require stronger evidence without a kill
-- signal, then pick the burst on the unchanged HUD field.
reset()
cfg.stickbug.loot=true
showHud(true)
start()
advance(5)
drops(clover.Position,4,10)
advance(43)
assert(#walked==0)
expected=drops(clover.Position,7,9)
advance(86)
verifyWalk(expected,7)
assert(currentField==clover and state.combatRun.stickbug)
finish()
print("Stick Bug: parked for whole level, no valid root, unchanged HUD passed")

-- A real step takes time. Simulate 30 Hz motion and let the path itself
-- collect each reward, independent of the walker's current aim or target.
do
	local dt = 1/30
	local originalMove, originalMoveTo = char.Humanoid.Move, char.Humanoid.MoveTo
	local function runArc(totem, speed)
		challenge()
		local center = clover.Position
		local radius, count = if totem then 8 else 18, if totem then 20 else 18
		state.legitWalkSpeed = speed
		if totem then
			local model = node("Totem")
			model.Part = {Parent=model,Position=center}
			tracked.totems[model] = true
			advance(3)
			tracked.totems[model], model.Part.Parent = nil, nil
		else
			root.Position = vec(0,1000,0)
			target.Text = "Lvl 5 at Clover Field"
		end
		local tokens = drops(center,count,radius)
		local start = center+vec(radius+(if totem then 3 else 30),2,0)
		playerRoot.Position = start
		local owner, lastMove, heading
		local removed, picked, angle = 0,0,0
		local function retire(item)
			item.Parent = nil
			workspace.Collectibles.ChildRemoved:fire(item)
		end
		function char.Humanoid:MoveTo()
			error("point-to-point MoveTo during the reward lap")
		end
		function char.Humanoid:Move(unit,relative)
			assert(lease and lease.steering and state.inStickBugLoot() and platforms==0)
			owner = owner or lease
			assert(owner==lease and not state.admitSideTask("Field mob"))
			assert(self.WalkSpeed==speed and not state.speedApplied)
			assert(relative==false and math.abs(unit.Y)<1e-5 and math.abs(vector.magnitude(unit)-1)<1e-4,
				"expected uninterrupted full-speed horizontal steering")
			assert(not lastMove or math.abs(now-lastMove-dt)<1e-6,"missed or repeated a steering tick")
			lastMove = now
			local a = playerRoot.Position
			local step = unit*(self.WalkSpeed*dt)
			local b = a+step
			local function closest(p)
				local t = math.clamp(vector.dot(p-a,step)/vector.dot(step,step),0,1)
				return a+step*t
			end
			if picked>0 then
				local u,v = a-center,b-center
				local turn = math.atan2(u.X*v.Z-u.Z*v.X,u.X*v.X+u.Z*v.Z)
				if not heading and math.abs(turn)>0.01 then heading = math.sign(turn) end
				assert(not heading or turn*heading>=-0.001,"reversed around the ring")
				angle += turn
				local near = closest(center)-center
				assert(math.sqrt(near.X^2+near.Z^2)>=radius-1.8,"cut across the ring")
				assert(math.sqrt(v.X^2+v.Z^2)<=radius+1.8,"wandered off the ring")
			end
			playerRoot.Position = b
			for item in pairs(tokens) do
				if item.Parent and vector.magnitude(item.Position-closest(item.Position))<=1.65 then
					tracked.tokenCollected[item] = true
					picked += 1
					retire(item)
				end
			end
			if not totem and picked>=4 and removed==0 then
				-- Remove five consecutive rewards opposite the entry point.
				-- The two surviving neighbours span a 120-degree gap.
				for item in pairs(tokens) do
					if item.Parent and item.Position.X-center.X < -radius*0.7 then
						removed += 1
						retire(item)
					end
				end
				assert(removed==5)
			end
		end
		for _=1,360 do
			tick(dt)
			if owner and not state.inStickBugLoot() then break end
			if owner then assert(lease==owner and lastMove==now,"paused during the lap") end
		end
		assert(owner and not lease and not state.inStickBugLoot(),"lap did not release movement")
		assert(removed==(if totem then 0 else 5) and picked+removed==count,"missed a live reward")
		assert(math.abs(angle)>=2*math.pi*(1-1/count)-4/radius,"lap ended too early")
		assert(math.abs(angle)<2*math.pi+0.5,"unnecessary second lap")
		assert(char.Humanoid.WalkSpeed==60 and cfg.autofarm.tokenhold==2)
		char.Humanoid.Move, char.Humanoid.MoveTo = originalMove, originalMoveTo
		finish()
	end
	for _,speed in ipairs({24,50}) do
		runArc(true,speed)
		runArc(false,speed)
	end
	print("Stick Bug: continuous 30 Hz totem and boss laps, disappearing rewards and cleanup passed")
end

-- Successive kills without resetting the owner. Change both the level and
-- field, reuse the same physical bodies and mix in faster nymph drops.
do
	challenge()
	local recycled = {}
	local original = state.combatRun
	for level=4,11 do
		local field = if level%2==0 then clover else mountain
		local other = if field==clover then mountain else clover
		root.Position=field.Position
		boss.Name="Stick Bug (Lvl "..level..")"
		advance(4)
		assert(original==state.combatRun and currentField==field and platforms==1)
		items, walked, routes, lastTouch = {}, {}, {}, {}
		local where=field.Position+vec(65,0,9)
		local group={}
		local function spawn()
			for i=1,18 do
				local a = (i+level/20)*2*math.pi/18
				local pos=where+vec(18*math.cos(a),2,18*math.sin(a))
				local body=recycled[i]
				if body then
					assert(not body.Parent)
					body.Position,body.Parent=pos,workspace.Collectibles
					items[pos]=body
					workspace.Collectibles.ChildAdded:fire(body)
				else
					body=spawnDrop(pos,"1472135114")
					recycled[i]=body
				end
				group[body]=true
			end
			for i=1,10 do
				local at=field.Position+vec((i%5)*12-25,0,25*math.floor(i/6)-33)
				drops(at,5,5)
			end
			spawnDrop(where,"1629547638")
		end
		if level==8 then task.delay(2.3,spawn) else spawn() end
		root.Position=vec(0,1000,0)
		target.Text="Lvl "..(level+1).." at "..other.Name
		advance(305)
		assert(state.combatRun==original and currentField==other and not state.inStickBugLoot())
		assert(#routes==1,"lost boss ring or took nymph detour on level "..level.." routes="..#routes)
		verifyWalk(group,18)
	end
	finish()
	print("Stick Bug: 8 level changes, 144 recycled distant drops with 50 nymph tokens per level passed")
end

-- Some drops are snapped to the flower grid. Two tokens can occupy
-- adjacent spots on the same flower, and the totem can have a nested part.
do
	local function unevenTotem(partOnly)
		challenge()
		local where=clover.Position+vec(10,0,10)
		local model=node(if partOnly then "StickBugTotem" else "Stick Bug Defense Totem")
		local part=if partOnly then model else node("OtherPart")
		part.ClassName="BasePart"
		if not partOnly then model.Fallback=part end
		part.Position=where+vec(10,0,5)
		tracked.otherParticleAdded(model,{})
		advance(2)
		part.Position=where
		advance(2)
		assert(state.combatRun.totem and state.combatRun.totem.center==where)
		playerRoot.Position=where+vec(19,2,0)
		local group={}
		local function one(x,z) group[spawnDrop(where+vec(x,2,z),"2028574353")]=true end
		one(0,8) one(0,-8) one(8,0) one(-8,0)
		for _,x in ipairs({1,-1}) do
			for _,z in ipairs({1,-1}) do
				one(x*7.65,z*3.65) one(x*7.65,z*4.35)
				one(x*4.35,z*7.65) one(x*3.65,z*7.65)
			end
		end
		spawnDrop(where+vec(7,2,4),"1629547638") -- Token Link is excluded by rewardIcon
		spawnDrop(where+vec(0,2,1),"1472135114")
		advance(3)
		model.Parent=nil
		tracked.otherParticleRemoved(model,{disks={}})
		assert(state.combatRun.totem.removedAt==now)
		tick(5) -- the ongoing farm action hands control back late
		advance(100)
		verifyWalk(group,20)
		assert(not state.inStickBugLoot() and not lease)
		finish()
	end
	unevenTotem(true)
	unevenTotem(false)
	print("Stick Bug: uneven 20-token drops from a moving BasePart and nested totem passed")
end

-- The edge of the ring overhangs the field. The model was parked
-- long before this wave, and a nymph burst arrives first.
do
	challenge()
	local old=getFieldAt
	local where=clover.Position+vec(34,0,0)
	getFieldAt=function(p)
		if p.X>where.X+3 and p.X<250 then return end
		return old(p)
	end
	root.Position=vec(0,1000,0)
	drops(clover.Position+vec(-30,0,0),5,5)
	target.Text="Lvl 5 at Mountain Top Field"
	local group
	task.delay(.3,function() group=drops(where,16,16) end)
	advance(190)
	verifyWalk(group,16)
	getFieldAt=old
	finish()
	print("Stick Bug: early nymph ring and field-edge rewards passed")
end

-- Losing the worker in the middle of continuous steering must close the lease.
for _,action in ipairs({"stop","profile"}) do
	challenge()
	root.Position=vec(0,1000,0)
	local group=drops(clover.Position,16,16)
	advance(35)
	assert(lease and lease.steering and #walked>0 and #walked<16)
	local moves=moveTicks
	if action=="stop" then stop(true)
	else
		failure="profile"
		switchProfile()
	end
	advance(4)
	assert(moveTicks==moves)
	clean()
end
print("Stick Bug: stop and switch profile during a moving lap passed")
