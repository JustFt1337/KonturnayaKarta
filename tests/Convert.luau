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
local function noop() end
local logger={log=noop,warn=noop}
local closePopups,reportStatus=noop,noop
local input={pressActivateButton=function() return "To Make Honey, Collect Pollen From Flower Fields" end}
local gameGui={RBChallenge={Visible=false,Position={X={Scale=0}}}}
local signal={Value="Idle"}
local comb={Platform={Value=true},FindFirstChild=function() return signal end}
localPlayer.Honeycomb={Value=comb}
local button={Visible=true,Position={Y={Offset=0}},TextBox={Text=input:pressActivateButton()}}
gameGui.ActivateButton=button
localPlayer.PlayerGui={FindFirstChild=function() return {FindFirstChild=function() return button end} end}
local amount,start=0,nil
local gameApi={
	Cache=function(_,key) if key=="Eggs" then return {} end return amount end,
	BuffInfo=function() return start end,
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
now+=16 assert(selectMode()=="blessing")
amount=nil
assert(not shouldConvert()) -- root alone is insufficient
amount={Pollen=0}
assert(not shouldConvert())
amount={Pollen=100}
assert(not shouldConvert()) now+=16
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
start=now-900 pollen.Value=0
timeline(function(i,run)
	if i==1 then amount=0 signal.Value="Busy" end
	if i==6 then assert(run.phase=="Converting") signal.Value="Idle" end
end)
local before=now
convertHoney()
drained()
assert(now-before>=13 and state.conversions==1 and equipped=="Fire Mask")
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
		if i==(stand and 7 or 4) then
			assert(run.phase==(stand and "Stand After Converting" or "Settling"))
			pollen.Value=30 returned=now
		elseif returned then pollen.Value=0 end
	end)
	convertHoney()
	drained()
	assert(state.baseField(now)==(stand and "A" or "C"))
	assert(trips==1 and now-returned>=(stand and 11 or 5))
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
	elseif i==3 then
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
state.retroOwner=true convertHoney() assert(not state.convertRun and state.lastConvert.finish=="cancelled")
state.retroOwner=nil
c.instantToggle=true
c.instantType={["Micro Converter"]=true}
assert(not shouldConvert(true) and uses==1)
assert(not shouldConvert(true) and uses==1)
now+=5 c.instantType={["Ticket Converters"]=true}
assert(not shouldConvert(true) and uses==2)
c.instantType={["Honey Wreath"]=true}
assert(shouldConvert(true) and uses==2)
state.beesmas=true cfg.beesmas.honeymaskforwreath=true
assert(not shouldConvert(true) and uses==3 and equipped=="Fire Mask")

c.instantType={Whirligig=true} c.convertHiveBalloon=true start=now-1000 away=40
timeline(function() away=0 amount=0 pollen.Value=0 end)
convertHoney() drained() assert(uses==4)
c.convertHiveBalloon=false
pollen.Value=100 c.coconut=true c.coconutAt=80
assert(not shouldConvert(true) and uses==5)
now+=11 c.coconut=false cfg.beesmas.snowflake=true cfg.beesmas.snowflakeAt=80
assert(not shouldConvert(true) and uses==6)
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
c.resetWhenConverting=true away=50
timeline(function(i,run)
	if i==1 then
		assert(run.phase=="Respawn" and hum.Health==0)
		localPlayer.Character=table.clone(character)
		hum.Health=10 away=0 pollen.Value=0
	end
end)
convertHoney()
drained()
c.resetWhenConverting=false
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
now+=500 assert(not shouldConvert())
state.farmEpoch+=1 assert(shouldConvert())
print("Convert integrated decisions and lifecycle passed")
