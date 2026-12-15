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
local function getFieldAt() return field end
local function distanceTo() return 0 end
local function noop() end
local logger={log=noop,warn=noop}
local closePopups,reportStatus=noop,noop
local input={pressActivateButton=function() return "To Make Honey, Collect Pollen From Flower Fields" end}
local gameGui={RBChallenge={Visible=false,Position={X={Scale=0}}}}
local balloon = {FindFirstChild=function() return root end}
local workspace={Balloons={HiveBalloons={GetChildren=function() return {balloon} end}}}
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
buffs.Balloon={Percent={Size={Y={Scale=0.5}}}}
assert(selectMode()=="blessing")
buffs.Balloon.Percent.Size.Y.Scale=0.501
field="A" c.convertHoney=false c.convert6xBubbleBloat=true
buffs.BubbleBloat={Size={Y={Scale=0.8}}}
assert(not shouldConvert())
buffs.BubbleBloat.Size.Y.Scale=0.801 assert(selectMode()=="balloon-bloat")
c.alwaysConvertBalloon=true assert(selectMode()=="balloon-bag")
buffs.FestiveBlessing=true assert(not shouldConvert()) buffs.FestiveBlessing=nil
c.autoHoneyMask=true
convertHoney()
assert(state.conversions==1 and equipped=="Fire Mask" and not state.convertRun and not state.maskOwner)
beat=function() c.convertHiveBalloon=false end
convertHoney()
assert(state.lastConvert.finish=="cancelled" and equipped=="Fire Mask" and state.conversions==1)
c.convertHiveBalloon=true
beat=function() state.farmEpoch+=1 end
convertHoney()
assert(equipped=="Diamond Mask" and not state.convertRun)
beat=function() hum.Health=0 end
convertHoney()
assert(state.lastConvert.finish=="cancelled" and not state.maskOwner)
hum.Health=10 beat=nil equipped="Fire Mask"
c.convertHiveBalloon=false c.convertHoney=true c.instantToggle=true
c.instantType={["Micro Converter"]=true}
assert(not shouldConvert(true) and uses==1)
assert(not shouldConvert(true) and uses==1)
now+=5 c.instantType={["Ticket Converters"]=true}
assert(not shouldConvert(true) and uses==2)
c.instantType={["Honey Wreath"]=true}
assert(shouldConvert(true) and uses==2)
state.beesmas=true cfg.beesmas.honeymaskforwreath=true
assert(not shouldConvert(true) and uses==3 and equipped=="Fire Mask")
gameGui.RBChallenge.Visible=true
pollen.Value=15 convertHoney(true)
assert(state.lastConvert.start=="rbc" and state.conversions==2)
print("Convert integrated decisions and lifecycle passed")
