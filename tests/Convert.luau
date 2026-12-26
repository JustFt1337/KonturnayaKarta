local now, beat, field, equipped = 0, nil, "A", "Fire Mask"
local os = {clock=function() return now end,time=function() return now end}
local task = {wait=function(t) now += t end,defer=function(fn,x) fn(x) end}
local RunService = {Heartbeat={Wait=function() now+=1 if beat then beat() end return true end}}
local hum,root = {Health=10},{Position={X=1}}
local character = {
	FindFirstChild=function(_,key)
		if key=="Humanoid" then return hum elseif key=="HumanoidRootPart" then return root end
		return key==equipped
	end,
	GetChildren=function() return {{Name=equipped}} end,
}
local pollen = {Value=99}
local localPlayer = {Character=character,SpawnPos={Value=root},CoreStats={Pollen=pollen,Capacity={Value=100}}}
local function node(t) t.FindFirstChild=function(self,k) return self[k] end return t end
node(localPlayer)
node(localPlayer.CoreStats)
local function getHumanoid() return hum end
local function equipAccessory(name,_,check) assert(check()) equipped=name end
local state={farmEpoch=1,conversions=0,bees=25,checkFarmPass=function() end}
local cache, buffs = {Materials={}}, {}
local c = {convertHoney=true,convertHoneyAt=100,convertHiveBalloonAt=30,timeToWait=3,defaultMask="Diamond Mask"}
local cfg={convert=c,autofarm={enabled=true},beesmas={},toys={},rbc={enabled=true}}
local currentField="A"
local target={Character={Parent=true,FindFirstChild=function() return {Position="Follow"} end}}
local followed={Name="B"}
local availableFields={A=true,B=true,C=true}
local function getService() return {FindFirstChild=function() return target end} end
local function getFieldAt(pos) if pos=="Follow" then return followed end return field end
local setField,currentFieldName,position,vector
cfg.misc={follow="P"}
cfg.autofarm.field1="A"
local away,trips,presses=0,0,0
local function distanceTo() return away end
local Vector3={new=function() return 0 end}
setmetatable(root.Position,{__add=function(p) return p end,__sub=function() return {magnitude=3} end})
local function goTo() assert(state.convertRun) trips+=1 away=0 end
local stops=0
local function stopMovement() stops+=1 end
local function noop() end
local logger={log=noop,warn=noop}
local closePopups,reportStatus=noop,noop
local input={pressActivateButton=function() return "To Make Honey, Collect Pollen From Flower Fields" end}
local gameGui={RBChallenge={Visible=false,Position={X={Scale=0}}}}
state.rbc={RoundActive=function() return gameGui.RBChallenge.Visible end}
local signal={Value="Idle"}
local comb={Platform={Value=true},FindFirstChild=function() return signal end}
localPlayer.Honeycomb={Value=comb}
local button={Visible=true,Position={Y={Offset=0}},TextBox={Text=input:pressActivateButton()}}
button.FindFirstChild=function(self,k) return self[k] end
gameGui.ActivateButton=button
localPlayer.PlayerGui={FindFirstChild=function() return {FindFirstChild=function() return button end} end}
local amount,start,healthy=0,nil,true
local gameApi={
	Cache=function(_,key) if key=="Eggs" or key=="PlayerActiveTimes" then return {} end return amount end,
	BuffInfo=function(name)
		if name~="Balloon Blessing" then return healthy and now-1 or nil end
		if start=="error" then error("unavailable") end
		return start
	end,
	Hives=function() presses+=1 signal.Value="Making" end,
}
local function secureCall(fn,...) return fn(...) end
local tracked={tokens={}}
local function farmFor(options)
	local run=state.convertRun
	assert(run.phase=="Festive Gift")
	options.checkPuff()
	now+=2 away=18 buffs.FestiveBlessing=true
	signal.Value="Idle" button.TextBox.Text="Make Honey"
	assert(state.convertRun==run)
end
cfg.vars={movement="Tween"}
local balloon = {FindFirstChild=function(_,key) if key=="BalloonRoot" then return root end end}
local workspace={Balloons={HiveBalloons={GetChildren=function() return {balloon} end}}}
workspace.FindFirstChild=function(_,key) return workspace[key] end
workspace.Balloons.FindFirstChild=function(_,key) return workspace.Balloons[key] end
local uses=0
local inventory={Use=function() uses+=1 return true end,Has=function() return true end}
local toyUse={Do=function(_,name,probe,check)
	assert(check())
	if name=="Instant Converter C" or name=="Honey Wreath" then
		if not probe then uses+=1 end
		return true
	end
end}
local bagPercent,shouldConvert,convertHoney
workspace.FlowerZones={FindFirstChild=function() return true end}
-- INSERT FOLLOW
-- INSERT RELEASE
for _,limit in {1,75,100} do
	c.convertHoneyAt=limit
	for _,delta in {-0.01,0,0.01} do
		pollen.Value=limit+delta
		assert(shouldConvert()==(delta>=0))
	end
end
pollen.Value=100
c.waitBeforeConverting=true
assert(not shouldConvert())
now=2.99 assert(not shouldConvert())
now=3 assert(shouldConvert())
state.farmEpoch+=1 assert(not shouldConvert())
now=7 assert(shouldConvert())
pollen.Value=90 assert(not shouldConvert())
pollen.Value=100 assert(not shouldConvert())
c.waitBeforeConverting=false
c.convertField=true field="B" assert(not shouldConvert())
c.convertHiveBalloon=true
now=10000 pollen.Value=0 c.convertHiveBalloonAt=47
assert(not shouldConvert())
amount=200
assert(not shouldConvert())
now+=8 assert(not shouldConvert()) now+=8 assert(selectMode()=="blessing")
amount=nil
assert(not shouldConvert()) -- root alone is insufficient
amount={Pollen=0}
assert(not shouldConvert())
amount={Pollen=100}
assert(not shouldConvert()) now+=8 assert(not shouldConvert()) now+=8
assert(selectMode()=="blessing")
start=now-779
buffs.Balloon={Percent={Parent=true,IsDescendantOf=function() return true end,Size={Y={Scale=0.1}}}}
assert(not shouldConvert())
local saved=start
start=nil buffs.Balloon=nil
assert(not shouldConvert())
start=saved now+=1 assert(selectMode()=="blessing")
now+=1 assert(shouldConvert())
amount=0 assert(not shouldConvert())
amount=200 start=now pollen.Value=100
field="A" c.convertHoney=false c.convert6xBubbleBloat=true
buffs.BubbleBloat={Parent=true,IsDescendantOf=function() return true end,Size={Y={Scale=0.8}}}
assert(not shouldConvert())
buffs.BubbleBloat.Size.Y.Scale=0.801 assert(selectMode()=="balloon-bloat")
c.alwaysConvertBalloon=true assert(selectMode()=="balloon-bag")
buffs.FestiveBlessing=true assert(not shouldConvert()) buffs.FestiveBlessing=nil
c.autoHoneyMask=true
local function timeline(fn)
	local i,session=0,nil
	beat=function()
		i+=1
		assert(i<180 and state.convertRun)
		session=session or state.convertRun
		assert(session==state.convertRun)
		fn(i,session)
	end
end
local function drained()
	assert(state.lastConvert.finish=="drained" and not state.convertRun and not state.maskOwner)
end
-- Empty bag, balloon disappears, hive still active even though text says empty.
now+=901 start=now-900 pollen.Value=0
timeline(function(i,run)
	if i==1 then amount=0 signal.Value="Busy" end
	if i==3 then assert(run.phase=="Settling") end
end)
local before=now
convertHoney()
drained()
assert(now-before>=5 and now-before<10 and state.conversions==1 and equipped=="Fire Mask")
signal.Value="Idle"
amount=200 pollen.Value=100
beat=function() c.convertHiveBalloon=false end
convertHoney()
assert(state.lastConvert.finish=="cancelled" and equipped=="Fire Mask" and state.conversions==1)
c.convertHiveBalloon=true
beat=function() state.farmEpoch+=1 end
convertHoney()
assert(equipped=="Diamond Mask" and not state.convertRun)
beat=function() hum.Health=0 end
convertHoney()
assert(state.lastConvert.finish=="respawn" and not state.maskOwner)
hum.Health=10 beat=nil equipped="Fire Mask"
c.convertHiveBalloon=false c.convertHoney=true
for _,stand in {false,true} do
	c.standAfterConverting=stand c.standTime=6
	pollen.Value=100 away=50 trips=0
	local returned
	target=target or {Character={Parent=true,FindFirstChild=function() return {Position="Follow"} end}}
	followed.Name="B"
	assert(state.baseField(now)=="B")
	timeline(function(i,run)
		assert(not shouldConvert())
		coroutine.wrap(function()
			assert(state.convertConflict("Follow"))
			assert(not pcall(state.checkFarmPass))
			assert(not pcall(shouldConvert,true))
			if stand then target=nil else followed.Name="C" end
			convertHoney()
			assert(state.convertRun==run)
		end)()
		if i==1 then pollen.Value=0 end
		if i==4 then
			assert(run.phase=="Settling")
			pollen.Value=30 returned=now
		elseif returned then pollen.Value=0 end
	end)
	convertHoney()
	drained()
	assert(state.baseField(now)==(stand and "A" or "C"))
	assert(trips==1 and now-returned>=(stand and 6 or 5) and now-returned<10)
end
c.standAfterConverting=false
c.festivegift=true pollen.Value=100 trips=0
tracked.tokens[{Name=true,Icon="rbxassetid://2652424740",Position=root.Position}]=true
signal.Value="Making"
cfg.autofarm.autopopstar=true cfg.autofarm.autoscorchingstar=true cfg.autofarm.autogummystar=true
timeline(function(i)
	if i==2 then
		assert(buffs.FestiveBlessing and trips==1)
		for _,key in {"Pop Star Aura","Tidal Surge","Gummy Star Aura","Scorching Star Aura"} do buffs[key]=true end
	elseif i==4 then
		assert(presses==1)
		signal.Value="Idle" pollen.Value=0
	end
end)
convertHoney()
drained()
table.clear(buffs)
table.clear(tracked.tokens)
pollen.Value=100
beat=function() cfg.autofarm.enabled=false end
convertHoney()
assert(not state.convertRun and state.lastConvert.finish=="cancelled")
cfg.autofarm.enabled=true beat=nil
c.instantToggle=true
c.instantType={["Micro Converter"]=true}
assert(shouldConvert() and uses==0, "probing must not spend")
assert(not state.tryConversion() and uses==1)
assert(not state.tryConversion() and uses==1)
now+=5 c.instantType={["Ticket Converters"]=true}
assert(not state.tryConversion() and uses==2)
c.instantType={["Honey Wreath"]=true}
assert(state.tryConversion() and uses==2)
state.beesmas=true cfg.beesmas.honeymaskforwreath=true
assert(not state.tryConversion() and uses==3 and equipped=="Fire Mask")

c.instantType={Whirligig=true} c.convertHiveBalloon=true start=now-1000 away=40
timeline(function() away=0 amount=0 pollen.Value=0 end)
convertHoney() drained() assert(uses==4)
c.convertHiveBalloon=false
pollen.Value=100 c.coconut=true c.coconutAt=80
assert(not state.tryConversion() and uses==5)
now+=11 c.coconut=false cfg.beesmas.snowflake=true cfg.beesmas.snowflakeAt=80
assert(not state.tryConversion() and uses==6)
gameGui.RBChallenge.Visible=true
pollen.Value=15
timeline(function(i) if i==3 then pollen.Value=0 signal.Value="Idle" end end)
convertHoney(true)
drained() assert(state.lastConvert.start=="rbc")
pollen.Value=10
beat=function() gameGui.RBChallenge.Visible=false end
convertHoney(true)
assert(state.lastConvert.finish=="cancelled")
pollen.Value=100 now+=20 beat=nil button.TextBox.Text=input:pressActivateButton()
c.resetWhenConverting=true
-- Loaded trips always deliver before draining, including a bag plus a balloon.
for _,withBalloon in {false,true} do
	c.convertHiveBalloon=withBalloon
	away,trips,pollen.Value,amount=50,0,100,200
	timeline(function(i,run)
		assert(hum.Health==10 and run.character==character and run.phase~="Respawn")
		if i==2 then
			assert(away==0 and trips==1 and pollen.Value==100)
			pollen.Value,amount=0,0
		end
	end)
	convertHoney()
	drained()
end
-- Explicit opt-in still works on a balloon-only trip outside RBC.
away,amount,start=50,200,now-1000
timeline(function(i,run)
	if i==1 then
		assert(run.phase=="Respawn" and hum.Health==0 and pollen.Value==0)
		amount=0
		localPlayer.Character=table.clone(character)
		hum.Health=10 away=0 pollen.Value=0
	end
end)
convertHoney()
drained()
c.resetWhenConverting=false c.convertHiveBalloon=false
pollen.Value=100
beat=function()
	state.retireConvert(coroutine.running())
end
convertHoney()
assert(state.lastConvert.finish=="retired" and not state.convertRun)
beat=nil
convertHoney()
assert(state.lastConvert.finish=="stalled" and not shouldConvert())
now+=31 assert(shouldConvert())
convertHoney()
now+=61 assert(shouldConvert())
convertHoney()
now+=299 assert(not shouldConvert())
now+=1 assert(shouldConvert())
state.farmEpoch+=1 assert(shouldConvert())
-- Cache, ownership, streaming and numeric formats.
local folder=workspace.Balloons.HiveBalloons
local model={PlayerName={Value="other"},BalloonRoot=root}
local label={Text="1.25M"}
model.BalloonBody=node({GuiAttach=node({Gui=node({Bar=node({TextLabel=label})})})})
node(model)
folder.GetChildren=function() return {model} end
localPlayer.Name="ours"
amount=nil
assert(select(2,getHiveBalloon())==nil)
model.PlayerName.Value="ours"
assert(getHiveBalloon()==1250000)
label.Text="2,500" assert(getHiveBalloon()==2500)
label.Text="?" assert(select(2,getHiveBalloon())==nil)
label.Text="0" assert(select(2,getHiveBalloon())==0)
amount={Pollen=15} assert(select(2,getHiveBalloon())==nil)
model.PlayerName=nil label.Text="2.5B" amount=0
assert(select(2,getHiveBalloon())==nil)
amount=nil assert(getHiveBalloon()==2500000000)
folder.GetChildren=function() return {} end
amount=false assert(select(2,getHiveBalloon())==0)
amount=true assert(select(2,getHiveBalloon())==nil)
amount=nil assert(select(2,getHiveBalloon())==nil)

pollen.Value=0 c.convertHiveBalloon=true amount=300
start=nil healthy=false
for i=1,6 do now+=10 assert(not shouldConvert()) end
healthy=true start="error"
for i=1,4 do now+=10 assert(not shouldConvert()) end
start=nil assert(not shouldConvert())
now+=10 assert(not shouldConvert())
state.farmEpoch+=1 now+=6 assert(not shouldConvert())
start=now-779 assert(not shouldConvert())
now+=1 assert(shouldConvert())
local stale=start
start=now assert(not shouldConvert())
start=stale assert(not shouldConvert())
start=nil
for i=1,6 do now+=10 assert(not shouldConvert()) end
now+=800 start=now-800
signal.Value="Idle" button.TextBox.Text="Make Honey"
local count=presses
timeline(function(i,run)
	if i==3 then assert(presses==count+1) amount=nil signal.Value="Idle" end
	if i==5 then assert(run.quiet) amount=true end
	if i==10 then assert(not run.quiet) amount=0 end
	if i==12 then amount=40 end
	if i==13 then assert(not run.quiet) amount=0 end
end)
convertHoney() drained()
assert(not state.maskOwner)
amount=200
assert(not shouldConvert())
now+=900 start=now-800
-- After a real conversion the cache key and model can disappear together.
local finishedAt
count=presses
timeline(function(i,run)
	if i==1 then signal.Value="Making" end
	if i==2 then amount=nil end
	if i==2 then finishedAt=now end
	if i==4 then assert(run.quiet) signal.Value="Idle" end
end)
convertHoney() drained()
assert(now-finishedAt>=5 and now-finishedAt<8 and presses==count)
-- Missing folder, cache errors and unreadable models are not proof of absence.
local readCache=gameApi.Cache
gameApi.Cache=function() error("cache unavailable") end
assert(not select(3,getHiveBalloon()))
gameApi.Cache=readCache
amount={}
assert(not select(3,getHiveBalloon()))
amount=nil
folder.GetChildren=function() return {model} end
label.Text="?"
assert(not select(3,getHiveBalloon()))
folder.GetChildren=function() return {} end
assert(select(3,getHiveBalloon()))
state.farmEpoch+=1 amount=200 start=now-800
timeline(function() amount=nil workspace.Balloons.HiveBalloons=nil end)
before=now
convertHoney()
workspace.Balloons.HiveBalloons=folder
assert(now-before<=18,"missing balloon held Convert")
assert(state.lastConvert.finish=="stalled" and not state.convertRun and not state.maskOwner)

-- Real balloon work may last much longer than the empty-bag grace period.
state.farmEpoch+=1 amount=400 start=now-800
timeline(function(i)
	signal.Value="Making"
	amount=400-20*i
	if i>=20 then amount=0 signal.Value="Idle" end
end)
convertHoney() drained()

-- A stale phase or prompt cannot force a retry once the resources stay empty.
c.convertHiveBalloon=false
for _,stalePhase in {true,false} do
	state.farmEpoch+=1 pollen.Value=100
	signal.Value=stalePhase and "Making" or "Idle"
	button.TextBox.Text=stalePhase and input:pressActivateButton() or "Stop Making Honey"
	local completed,initial=state.conversions,presses
	timeline(function(i) if i==2 then pollen.Value=0 end end)
	before=now
	convertHoney()
	assert(now-before>=5 and now-before<10 and not state.convertRun)
	assert(state.lastConvert.finish=="drained" and state.conversions==completed+1 and presses==initial)
end
signal.Value="Idle"
state.farmEpoch+=1 c.convertHiveBalloon=false pollen.Value=100
count=presses
local original=gameApi.Hives
gameApi.Hives=function() presses+=1 end
timeline(function(i)
	if i==1 then button.TextBox.Text="Stop Making Honey" end
	if i==3 then signal.Value="Busy" button.TextBox.Text="Make Honey" end
	if i==5 then assert(presses==count) signal.Value="Idle" button.Visible=false end
	if i==10 then assert(presses==count+1) button.Visible=true end
	if i==11 then assert(presses==count+1) signal.Value="Making" end
	if i==12 then signal.Value="Idle" pollen.Value=0 end
	if i==14 then pollen.Value=25 end
	if i==16 then assert(presses==count+2) pollen.Value=0 end
end)
convertHoney() drained()
gameApi.Hives=original
c.standAfterConverting=true c.standTime=60 pollen.Value=100
timeline(function(i,run)
	if i==1 then now+=1801 pollen.Value=0 end
end)
before=now convertHoney() drained() assert(now-before>=1861 and now-before<1866)
c.standAfterConverting=false
pollen.Value=100 signal.Value="Making"
local gifts=0
farmFor=function(opts)
	gifts+=1
	opts.checkPuff()
	away=20
	if gifts==1 then error("gone") end
	buffs.FestiveBlessing=true
end
for i=1,2 do tracked.tokens[{Name=true,Icon="rbxassetid://2652424740",Position=root.Position}]=true end
trips=0
timeline(function(i)
	if i==3 then assert(gifts==2 and trips==2) pollen.Value=0 signal.Value="Idle" end
end)
convertHoney() drained()
table.clear(tracked.tokens)
table.clear(buffs)
pollen.Value=100
timeline(function() state.serverHopActive=true end)
convertHoney()
assert(state.lastConvert.finish=="cancelled" and not state.convertRun)
state.serverHopActive=nil
local pending
task.defer=function(fn) pending=fn end
c.convertHiveBalloon=true amount=400 c.alwaysConvertBalloon=true
beat=function() state.retireConvert(coroutine.running()) state.retireConvert(coroutine.running()) end
convertHoney()
assert(pending and state.maskOwner==state.convertRun and state.convertRun.finishing)
pending() pending()
assert(not state.maskOwner and not state.convertRun and equipped=="Fire Mask")
-- Empty bag with a verified balloon and a stale empty prompt. Never toggle twice.
state.farmEpoch+=1
pollen.Value=0 amount=120 start=now-800
button.TextBox.Text=input:pressActivateButton()
count=presses
timeline(function(i)
	if i==5 then assert(presses==count+1) amount=0 signal.Value="Idle" end
end)
convertHoney() drained()
-- Three spaced requests, then back off. A late server response must not be toggled off.
c.convertHiveBalloon=false button.TextBox.Text="Make Honey" pollen.Value=100
assert(shouldConvert() and signal.Value=="Idle" and not buffs.FestiveBlessing)
local sent={}
gameApi.Hives=function() table.insert(sent,now) end
beat=nil
convertHoney()
assert(state.lastConvert.finish=="error" and #sent==3 and sent[2]-sent[1]>=8 and sent[3]-sent[2]>=8, state.lastConvert.finish.." sent="..#sent)
gameApi.Hives=original
now+=31
local cleaned=0
before=stops
timeline(function(i,session)
	if i==2 then
		session.cancelTween=function() cleaned+=1 end
		state.retireConvert(coroutine.running())
	end
end)
convertHoney()
assert(not state.convertRun and cleaned==1 and stops==before+1)
print("Convert integrated decisions and lifecycle passed")
