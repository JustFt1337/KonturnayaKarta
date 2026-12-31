-- Run the production reward controller against a small GUI and the game's click delays.
local now, queued, calls = 0, {}, {}
local os = {clock=function() return now end}
local task = {}
function task.delay(delay, fn) table.insert(queued,{now+delay, fn}) end
local function advance(dt)
	now += dt
	for i=#queued,1,-1 do
		if queued[i][1] <= now then table.remove(queued,i)[2]() end
	end
end
task.wait=advance
local RunService={Heartbeat={Wait=function() advance(.05) return true end}}
local function signal()
	local listeners={}
	return {
		Connect=function(_,fn)
			listeners[fn]=true
			return {Disconnect=function() listeners[fn]=nil end}
		end,
		fire=function(_,...) for fn in pairs(table.clone(listeners)) do fn(...) end end,
	}
end
local function node(name)
	local item={Name=name,ChildAdded=signal(),ChildRemoved=signal(),changed=signal(),Visible=false}
	function item:FindFirstChild(key) return self[key] end
	function item:GetChildren()
		local list={}
		for key,part in pairs(self) do
			if type(part)=="table" and part.Name==key then table.insert(list,part) end
		end
		return list
	end
	function item:GetPropertyChangedSignal(key) assert(key=="Visible" or key=="Text") return self.changed end
	function item:show(v) self.Visible=v self.changed:fire() end
	return item
end
local function button(name,x)
	local b=node(name)
	b.AbsolutePosition,b.AbsoluteSize=vector.create(x,0,0),vector.create(20,12,0)
	b.Visible,b.Active,b.Interactable=true,true,true
	function b:IsDescendantOf() return false end
	return b
end
local function labelNode(text) local label=node("Label") label.Text=text return label end
local playerGui,screen=node("PlayerGui"),node("ScreenGui")
local popup,question,frame,box=node("RewardsPopUp"),node("QuestionBox"),node("AmuletFrame"),node("Box")
playerGui.ScreenGui,screen.RewardsPopUp,screen.QuestionBox=screen,popup,question
local dialog,minigameLayer=node("Dialog"),node("MinigameLayer")
screen.BeeStats,screen.BeePopUp,screen.WindShrineGui,screen.QuantityBox=node("BeeStats"),node("BeePopUp"),node("WindShrineGui"),node("QuantityBox")
local npc=node("NPC")
npc.NameTag=labelNode("Other NPC")
local optionFrame,option2=node("OptionFrame"),node("Option2")
option2.Text="Pay 50 Tickets to start the challenge."
optionFrame.Option2=option2
npc.OptionFrame=optionFrame
screen.NPC=npc
dialog.NameTag=npc.NameTag
popup.AmuletFrame,question.Box=frame,box
screen.Enabled=true
frame.Title,frame.InfoNew,frame.InfoOld=labelNode("Diamond Cog Amulet"),labelNode("+8% Pollen"),labelNode("+7% Pollen")
local keep,replace,yes,no=button("keep",10),button("replace",40),button("yes",70),button("no",100)
popup.NoButton,popup.YesButton=keep,replace
box.YesButton,box.NoButton,box.TextBox=yes,no,labelNode("")
local localPlayer={PlayerGui=playerGui, CoreStats={Honey={Value=9e11}}}
local ScreenGui={Enabled=true}
local state={farmEpoch=1, config="A",stop=true}
local cfg={autofarm={enabled=true},amulet={rbc2=true},rbc={preset="Blue"},misc={},
	vars={movement="Tween"},stickbug={enabled=true,spawn=true,tickets=true}}
local connections,threads={list={}},{list={}}
-- INSERT OWNERS
local function getService(name)
	assert(name=="GuiService")
	return {GetGuiInset=function() return vector.create(0,36,0) end}
end
local blocked, busy, pending, stopOnAsk, ignore, foreign, hideOffer
local byX={[20]=keep,[50]=replace,[80]=yes,[110]=no}
function playerGui:GetGuiObjectsAtPosition(x,y)
	assert(y==6)
	if blocked then return {{IsDescendantOf=function() return false end,Active=true}} end
	return {byX[x]}
end
local nativeClicks=0
local function press(b)
	assert(not ScreenGui.Enabled and screen.Enabled, "modal overlaps game")
	nativeClicks+=1
	if b==keep then
		assert(not busy)
		busy=true
		popup:show(false)
		task.delay(.2,function() busy=false end)
	elseif b==replace then
		assert(not question.Visible)
		if hideOffer then popup:show(false) end
		box.TextBox.Text=foreign and "Spend tickets?" or "Equip the new amulet?"
		question:show(true)
		if stopOnAsk then state.stop=true end
	elseif b==yes or b==no then
		assert(question.Visible)
		question:show(false)
		if b==yes then popup:show(false) end
	end
end
local VirtualInputManager={}
function VirtualInputManager:SendMouseButtonEvent(x,y,index,down)
	assert(y==42 and index==0)
	if down then assert(not pending) pending=x return end
	assert(pending==x) pending=nil
	local b=byX[x]
	table.insert(calls,b.Name)
	if not ignore then press(b) end
end
local game,gameApi={},{}
function gameApi:Cache(path)
	assert(path[1]=="Eggs" and path[2]=="Ticket")
	return 50
end
local ui={editors={},env={amulets=function() error("unnecessary load") end},Notify=function() end}
local function secureCall(fn,...) return fn(...) end
local changeOffer
gameApi.AmuletDefinition=function(title)
	if changeOffer then frame.InfoNew.Text="+9% Pollen" end
	return {Mods={{Select=1},{Select=2},{Select=function() error("must not reroll") end}}}
end
local handleAmuletPopup,autoStarAmulet,autoMoonAmulet
local logger={warn=function(_,e) error(e) end}
local closures, generatorCalls = 0,0
local gameGui={ActivateButton={BackgroundColor3=1},Dialog=dialog,MinigameLayer=minigameLayer}
local Color3={fromRGB=function() return 1 end}
local workspace={Toys=setmetatable({},{__index=function(_,name) return {Name=name,Platform={Position=5}} end})}
local input={pressActivateButton=function() return "Use" end}
local questionBoxCalls,lastQuestionBox=0,nil
function input:questionBox(answerYes,timeout,active)
	questionBoxCalls+=1
	lastQuestionBox={answerYes=answerYes,timeout=timeout,active=active}
	return true
end
local buffs,memoryMatch={},{}
local dialogSkips=0
local function skipDialog(d) assert(d==dialog) dialogSkips+=1 d.Visible=false end
local function goTo() end
local controls=setmetatable({},{__index=function() return {Set=function(on) assert(not on) closures+=1 end} end})
local function show(title,text)
	frame.Title.Text,frame.InfoNew.Text=title,text or "+8% Pollen"
	popup:show(true)
end
gameApi.Toys=function(_,gen)
	generatorCalls+=1
	show(gen.Name:gsub(" Generator$",""),if generatorCalls==1 then "+3% Pollen" else "+11% Pollen")
	if generatorCalls==2 then task.delay(1,function() press(replace) press(yes) end) end
end
popup.Visible=true
-- INSERT OFFERS
local closePopups
-- INSERT CLOSE

-- Already open on startup, Stop Everything, player can click either choice.
advance(1)
handleAmuletPopup()
assert(#calls==0 and state.rewardOpen and not ScreenGui.Enabled and state.isRbcReward(popup))
press(keep)
assert(not state.rewardOpen and ScreenGui.Enabled)
advance(.3)
show("King Beetle Amulet")
advance(.6)
press(replace)
advance(.3)
press(yes)
assert(#calls==0 and nativeClicks==3)
state.stop=false
local rule={P1={["+% Pollen"]={true,true,.075}}}
for key,title in pairs({rbc="Diamond Cog Amulet", ant="Diamond Ant Amulet", kb="King Beetle Amulet",
	sb="Diamond Stick Bug Amulet",snail="Diamond Shell Amulet"}) do
	local before=#calls
	cfg.amulet={[key.."2"]=true}
	show("<b>"..title.."</b>")
	advance(.49)
	handleAmuletPopup()
	assert(#calls==before)
	advance(.12)
	assert(#calls==before+1 and calls[#calls]=="keep" and not popup.Visible,key)
	advance(.3)
	cfg.amulet={[key]=true,[key.."3"]=key=="kb" and "Bronze" or "Diamond",[key.."4"]=rule,
		cogtiers={Diamond=true},cogpools={Diamond=rule}}
	show(title)
	advance(.65)
	assert(#calls==before+3 and calls[#calls-1]=="replace" and calls[#calls]=="yes",key)
	assert(not popup.Visible and not question.Visible)
	show(title,"+5% Pollen")
	advance(.65)
	assert(#calls==before+4 and calls[#calls]=="keep" and not popup.Visible)
	advance(.25)
end
-- RBC Auto Cog policy is explicit. Missing tier/rules safely keeps the old
-- amulet. With both switches off, the popup stays manual.
do
	local before=#calls
	cfg.amulet={rbc=true,rbc2=false,cogtiers={},cogpools={}}
	show("Diamond Cog Amulet")
	advance(.7)
	assert(#calls==before+1 and calls[#calls]=="keep" and not popup.Visible,
		"missing RBC rules must Keep Old")
	cfg.amulet={rbc=false,rbc2=false}
	show("Diamond Cog Amulet")
	advance(.7)
	assert(#calls==before+1 and popup.Visible and state.rewardOpen,
		"disabled RBC amulet must remain manual")
	press(keep)
	advance(.3)
end

assert(amuletMatches({P1={["+% Pollen"]={true,true,.05},["+% Capacity"]={true,false,.01}}},"Moon Amulet","+8% Capacity")==false)
assert(amuletMatches({P2={["+ Capacity"]={true,false,1200},["x Pollen"]={true,false,1.1}}},"Moon Amulet","+1,200 Capacity\nx1.10 Pollen"))
assert(amuletMatches({P3={["+Passive: Star Saw"]={true,true},["+Passive: Pop Star"]={true,true}}},
	"Supreme Star Amulet","+Passive: Pop Star\n+Passive: Star Saw"))
assert(amuletMatches(rule,"Moon Amulet","?")==nil)
local before=#calls
cfg.amulet={ant=true,ant3="Diamond",ant4=rule}
-- Unknown dialogs and the user's own questions must remain untouched.
show("Moon Amulet")
assert(not state.isRbcReward(popup))
advance(.7)
press(replace)
advance(.3)
handleAmuletPopup()
assert(#calls==before and question.Visible)
press(no)
press(keep)
advance(.3)
-- Same UI instance but different stats after a yielding lookup.
changeOffer=true
show("Diamond Ant Amulet")
advance(.7)
assert(#calls==before)
changeOffer=false
popup:show(false)
-- No click through another control. No duplicate while waiting for the game.
cfg.amulet.ant2=true
blocked=true
show("Diamond Ant Amulet")
advance(1)
assert(#calls==before)
blocked,ignore=false,true
state.robloxMenu=true
handleAmuletPopup()
assert(#calls==before)
state.robloxMenu=false
for i=1,8 do handleAmuletPopup() advance(.2) end
assert(#calls==before+1 and popup.Visible and calls[#calls]=="keep")
ignore=false
-- A second offer can replace the content of a still-mounted popup.
frame.InfoNew.Text="+11% Pollen"
handleAmuletPopup()
advance(.65)
handleAmuletPopup()
assert(#calls==before+2 and not popup.Visible)
advance(.3)
-- Stop in the middle of confirmation. A foreign question must not receive Yes.
cfg.amulet.ant2=false
for _,stop in {true,false} do
	stopOnAsk,foreign=stop,not stop
	show("Diamond Ant Amulet")
	advance(.7)
	assert(calls[#calls]=="replace" and question.Visible and not ScreenGui.Enabled)
	press(no)
	press(keep)
	state.stop=false
	advance(.3)
end
stopOnAsk,foreign=false,false
-- A plain item popup may retain the prior title. No use of stale rules.
frame.InfoOld.Text=""
popup.ItemFrame=node("ItemFrame")
popup.ItemFrame.Slot1={Visible=true}
show("Diamond Ant Amulet","")
advance(.7)
assert(calls[#calls]=="keep" and not popup.Visible)
advance(.3)
-- Compact GUI offers support decline without relying on a truncated stat list.
popup.AmuletFrame=nil
popup.NameBG=node("NameBG")
popup.NameBG.TextLabel=labelNode("Diamond Ant Amulet")
popup.ChooseFrame=node("ChooseFrame")
popup.ChooseFrame.KEEPBG=node("KEEPBG")
popup.ChooseFrame.KEEPBG.ClickButton=keep
popup.StatsFrame=node("StatsFrame")
local group=node("NewContainer")
popup.StatsFrame.NewContainer=group
group.Stats=node("Stats")
local stat=node("Stat1")
stat.Visible,stat.Title,stat.Value=true,labelNode("Pollen"),labelNode("+8%")
group.Stats.Stat1=stat
cfg.amulet.ant2=true
popup:show(true)
advance(.7)
assert(not popup.Visible)
advance(.3)
popup.AmuletFrame=frame
-- New compact offers may share a mount with a stale legacy frame. Read
-- real rows beyond Stat4 and keep manual decisions and other dialogs intact.
do
	local choose=popup.ChooseFrame
	choose.Visible=true
	choose.REPLACEBG=node("REPLACEBG")
	choose.REPLACEBG.ClickButton=replace
	local more=node("Stat5")
	more.Visible,more.Title,more.Value=true,labelNode("Capacity"),labelNode("+11%")
	group.Stats.Stat5=more
	local name=popup.NameBG.TextLabel
	name.Text="King Beetle Amulet"
	local before=#calls
	cfg.amulet={kb=false,kb2=false}
	stat.Visible,more.Visible=false,false
	popup:show(true)
	advance(.7)
	assert(popup.Visible and #calls==before, "stale item slot must not dismiss a manual choice")
	stat.Visible,more.Visible=true,true
	handleAmuletPopup()
	advance(.7)
	handleAmuletPopup()
	press(keep)
	advance(.3)
	popup:show(true)
	advance(.7)
	assert(popup.Visible and #calls==before, "manual King Beetle must wait for the user")
	press(keep)
	advance(.3)
	cfg.amulet={kb=true,kb4={P1={["+% Capacity"]={false,true,.1}}}}
	popup:show(true)
	advance(.7)
	assert(not popup.Visible and calls[#calls]=="keep","Auto with all rules disabled")
	advance(.3)
	cfg.amulet.kb4.P1["+% Capacity"][1]=true
	for _,disable in {true,false} do
		popup:show(true)
		task.delay(.8,function()
			if disable then cfg.amulet.kb=false
			else question:show(false) question:show(true) end
		end)
		advance(.7)
		assert(question.Visible and calls[#calls]=="replace","stale Yes after switch or question change")
		press(no)
		press(keep)
		advance(.3)
		cfg.amulet.kb=true
	end
	hideOffer=true
	popup:show(true)
	advance(.7)
	hideOffer=false
	assert(not state.rewardOpen and calls[#calls-1]=="replace" and calls[#calls]=="yes")
	more.Value.Text="+1%"
	popup:show(true)
	advance(.7)
	assert(calls[#calls]=="keep" and not popup.Visible)
	advance(.3)
	cfg.amulet={kb2=true}
	stat.Visible,more.Visible=false,false
	popup.ItemFrame.Slot1.Visible=false
	popup:show(true)
	advance(.7)
	assert(not popup.Visible and calls[#calls]=="keep","compact Keep Old without stats")
	advance(.3)
	stat.Visible=true
	for key,title in pairs({sb="Diamond Stick Bug Amulet",rbc="Diamond Cog Amulet"}) do
		name.Text=title
		cfg.amulet={[key]=true,[key.."3"]="Diamond",[key.."4"]=rule,cogtiers={Diamond=true},cogpools={Diamond=rule}}
		local oldStats=node("OldContainer")
		oldStats.Stats=node("Stats")
		oldStats.Stats.Stat1=node("Stat1")
		local row=oldStats.Stats.Stat1
		row.Visible,row.Title,row.Value=true,labelNode("Pollen"),labelNode("+7%")
		popup.StatsFrame.OldContainer=oldStats
		popup:show(true)
		advance(.7)
		assert(not popup.Visible and calls[#calls-1]=="replace" and calls[#calls]=="yes",key)
	end
	-- An input swallowed by the game gets a single delayed retry.
	cfg.amulet={kb2=true}
	name.Text="King Beetle Amulet"
	ignore=true
	popup:show(true)
	advance(.7)
	assert(popup.Visible)
	ignore=false
	advance(2.1)
	assert(not popup.Visible and not state.rewardOpen and ScreenGui.Enabled)
	advance(.3)
	choose.Visible=false
end
-- Only amulet/reward questions may open the reward flow. A player-owned
-- QuestionBox must stay interactive and must not stop closePopups.
question:show(false)
popup:show(false)
advance(0)
assert(not state.rewardOpen and ScreenGui.Enabled)
for _, text in ipairs({"Pay 50 Tickets?","Place Petal Planter?","Spend tickets?"}) do
	box.TextBox.Text=text
	question:show(true)
	assert(question.Visible and not state.rewardOpen and ScreenGui.Enabled,text)
	dialog.Visible=true
	local skips=dialogSkips
	local beforeClicks, beforeNative=#calls, nativeClicks
	closePopups()
	assert(question.Visible,text)
	assert(dialogSkips==skips+1 and not dialog.Visible,text)
	assert(#calls==beforeClicks and nativeClicks==beforeNative,text)
	question:show(false)
	assert(not state.rewardOpen and ScreenGui.Enabled,text)
end
-- A late prompt after a retired run must not spend tickets on a new profile.
-- The same prompt caused by a live, authorized click receives exactly one Yes.
npc.NameTag.Text="Stick Bug"
npc:show(false)
box.TextBox.Text="Pay 50 Tickets?"
local beforeQuestionBox=questionBoxCalls
question:show(true)
advance(.51)
assert(questionBoxCalls==beforeQuestionBox and not state.rewardOpen and ScreenGui.Enabled)
question:show(false)
state.combatRun={stickDialog=true,paying=true}
question:show(true)
assert(not state.rewardOpen and ScreenGui.Enabled)
screen.ChildAdded:fire(popup) -- rebinding to the same question must not double-submit
advance(.51)
assert(questionBoxCalls==beforeQuestionBox+1 and lastQuestionBox.answerYes
	and lastQuestionBox.timeout==2 and type(lastQuestionBox.active)=="function","Stick Bug ticket Yes")
assert(not state.rewardOpen and ScreenGui.Enabled)
question:show(false)
advance(.01)
cfg.stickbug.tickets=false
beforeQuestionBox=questionBoxCalls
state.combatRun=nil
question.Visible=true
observe(true) -- simulate the initial mount while a saved profile is loading
advance(.51)
assert(questionBoxCalls==beforeQuestionBox,"disabled ticket purchase was answered")
cfg.stickbug.tickets=true
advance(.26)
assert(questionBoxCalls==beforeQuestionBox+1 and lastQuestionBox.answerYes,
	"ticket prompt was not answered after settings loaded")
question:show(false)
state.stop=true
beforeQuestionBox=questionBoxCalls
state.combatRun={stickDialog=true,paying=true}
question:show(true)
advance(.51)
assert(questionBoxCalls==beforeQuestionBox,"Stopped Karta answered the ticket prompt")
state.combatRun=nil
question:show(false)
state.stop=false
npc.NameTag.Text="Other NPC"
advance(.01)
for _, text in ipairs({"Equip the new amulet?","Spend 500 billion honey to guarantee 2 passive abilities?"}) do
	box.TextBox.Text=text
	question:show(true)
	assert(question.Visible and state.rewardOpen and not ScreenGui.Enabled,text)
	dialog.Visible=true
	local skips=dialogSkips
	closePopups()
	assert(dialogSkips==skips and dialog.Visible,text)
	dialog.Visible=false
	question:show(false)
	assert(not state.rewardOpen and ScreenGui.Enabled,text)
end
-- Reusing the same visible box must not leave the previous decision in effect.
box.TextBox.Text="Equip the new amulet?"
question:show(true)
assert(state.rewardOpen and not ScreenGui.Enabled)
box.TextBox.Text="Place Petal Planter?"
box.TextBox.changed:fire()
assert(not state.rewardOpen and ScreenGui.Enabled)
box.TextBox.Text="Equip the new amulet?"
box.TextBox.changed:fire()
assert(state.rewardOpen and not ScreenGui.Enabled)
question:show(false)
-- Explicit Moon/Star workers pause Autofarm. Only decline known misses.
-- A successful roll remains for the player's own Replace and confirmation.
for _,star in {false,true} do
	state.stop=true
	cfg.amulet={moon4=rule,star4=rule,star3="Diamond"}
	local id=star and "Auto Star Amulet" or "Auto Moon Amulet"
	threads.list[id]=coroutine.running()
	generatorCalls=0
	before=#calls
	if star then autoStarAmulet() else autoMoonAmulet() end
	assert(#calls==before+1 and calls[#calls]=="keep" and generatorCalls==2 and not popup.Visible,id)
end
assert(closures==2)
-- Replaced reward frame, menu overlap, unmount and unload.
screen.RewardsPopUp=node("RewardsPopUp")
screen.ChildRemoved:fire(popup)
popup:show(true)
assert(not state.rewardOpen)
screen.RewardsPopUp:show(true)
assert(state.rewardOpen and not ScreenGui.Enabled)
state.robloxMenu=true
screen.RewardsPopUp:show(false)
assert(not ScreenGui.Enabled)
connections:CancelAll()
assert(not next(connections.list))
print("Amulets: native manual clicks, startup, seven kinds, item rewards, question filtering, Stick Bug tickets, Stop, confirmation, remount and cleanup passed")
