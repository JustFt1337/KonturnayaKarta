// Execute release's real tracker, picker and transactions with a deterministic clock.
import { readFileSync } from "node:fs";
import assert from "node:assert/strict";
import { LuauState } from "luau-web";

const source = readFileSync(process.argv[2] || "release", "utf8").replace(/\r\n/g, "\n");
function between(a, b) {
    const start = source.indexOf(a), end = source.indexOf(b, start);
    assert(start >= 0 && end > start, a);
    return source.slice(start, end);
}
const scenario = `
${between("local planterInfo = {", "local reporting = {")}
${between("local function formatTime(seconds)", "local deepCopy")}
local now, grid, interrupted = 100, true, false
local os = {clock=function() return now end, time=function() return 10000+now end}
local noop=function() end
local hydro, plastic, candy = "Hydroponic Planter", "Plastic Planter", "Candy Planter"
local pine, bamboo, rose = "Pine Tree Forest", "Bamboo Field", "Rose Field"
local nectar = {allowedplanters={[hydro]=true,[plastic]=true,[candy]=true}, farmfield=true,
    comforting=true, comfortingp=1, comfortingmin2=16, motivating=true, motivatingp=2, motivatingmin2=16,
    harvestaftertime=true, timetoharvest=2, blacklistedfields={}}
local settings = {enabled=true,method="Nectar",nectar=nectar,rewards={}}
local cfg = {planters=settings,autoquest={},toys={interrupt=true}}
local buffs = {Nectar={}}
local function hours(value)
    buffs.Nectar.Comforting = {Size={Y={Scale=value/24}}}
end
local state={farmEpoch=1,config="A",farmPass={},nectarGridReady=function() return grid end,
    checkFarmPass=function() if interrupted then error("return",0) end end}
local logger={log=noop,warn=noop}
local reporting={stats={["Total Planters"]=0}}
local saves, drops = 0,0
local function saveConfig() saves+=1 end
function state.collectReward(job) assert(job.valid()) drops+=1 return true end
local localPlayer={Character={}}
local actors, bulbs={},{}
local debug={getupvalue=function() return actors end}
local gameApi={LocalPlanters=noop}
${between("function gameApi.planterActors()", "gameApi.Setup = function(api)")}
local original=debug.getupvalue
debug.getupvalue=function() error("unknown upvalue") end
assert(not gameApi.planterActors())
debug.getupvalue=function() return nil end
assert(not gameApi.planterActors())
debug.getupvalue=function() return "planters",actors end
assert(gameApi.planterActors()==actors)
debug.getupvalue=original
local ReplicatedStorage={}
local function require() return {GetTypes=function()
    return {Hydro={DisplayName=hydro, MaxGrowth=8*3600}, Plastic={DisplayName=plastic, MaxGrowth=0}}
end} end
local function secureCall(fn) return fn() end
local availableFields = {[pine]=true,[bamboo]=true,[rose]=true,["Dandelion Field"]=true}
local root, currentField, position = {}, nil, nil
local workspace = {FlowerZones={},Planters={GetChildren=function() return bulbs end}}
local zones = {}
for name in pairs(availableFields) do zones[name]={Name=name, Parent=workspace.FlowerZones} end
local function getFieldAt(pos) return zones[pos.field] end
local function getRootPart() return root end
local function setField(name)
    currentField,position=zones[name],{field=name,X=1,Y=1,Z=1}
    root.Position=position
end
local function goToField() end
local onWalk
local function walkTo() if onWalk then onWalk() end end
local connections = {Add=noop,Cancel=noop}
local tracked = {planters={}}
local function signal()
    return {Connect=function(self,fn) self.fire=fn end}
end
workspace.Planters.ChildAdded,workspace.Planters.ChildRemoved=signal(),signal()
local function node(t) t.FindFirstChild=function(self,k) return self[k] end return t end
local function spawn(name, field, mine, delayed)
    local gui = node({Bar=node({TextLabel={Text=name.." (0%)"}})})
    local bulb = node({Name="PlanterBulb",Parent=workspace.Planters,Position={field=field,X=1,Y=1,Z=1},
        ["Gui Attach"]=node({["Planter Gui"]=gui}),GrowthPercent={Value=0},PuffshroomSpores={Enabled=false}})
    local actor={IsMine=mine,Pos=bulb.Position,PotModel={Name=name},Gui=gui,ActorID=#actors+1}
    if not delayed then table.insert(actors,actor) end
    table.insert(bulbs,bulb)
    workspace.Planters.ChildAdded.fire(bulb)
    if delayed then table.insert(actors,actor) end
    return actor,bulb
end
local function remove(index)
    actors[index].Active=false
    bulbs[index].Parent=nil
    workspace.Planters.ChildRemoved.fire(bulbs[index])
end
local input={pressActivateButton=noop}
local RunService={Heartbeat={Wait=function() now+=0.25 return true end}}
local harvests, plants, fetches=0,0,0
local ack=true
function gameApi:Event(event,id)
    assert(event=="PlanterModelCollect" and actors[id].IsMine)
    harvests+=1
    if ack then remove(id) end
end
local onInventory
local inventory={planters=table.clone(nectar.allowedplanters),time={}}
function inventory:Fetch() fetches+=1 return {[hydro]=1,[plastic]=1,[candy]=1} end
function inventory:Use(name,_,valid)
    if onInventory then onInventory() end
    if not valid() then return false end
    plants+=1
    if ack then spawn(name,currentField.Name,true) end
    return true
end
local reportStatus,findPlanter,planterRewards=noop
${between("function planterInfo.loadTypes()", "local pathNodes = nil")}
planterInfo.loadTypes()
assert(planterInfo.hours(hydro)==8 and planterInfo.hours(plastic)==2)
${between("do\n\t\tlocal incomplete = {}\n\t\tlocal function release(child)", "local bossMobKeys = {")}
end
${between("findPlanter = function(planterName)", "useItems = function(useOptions)")}
local function farmOverride()
    currentField=nil
    ${between('if cfg.planters.enabled and cfg.planters.method == "Nectar" and cfg.planters.nectar.farmfield then', 'if not (not cfg.planters.enabled or cfg.planters.method ~= "Manual"')}
    return currentField and currentField.Name
end

-- Replicated foreign bulbs, zero-bonus pairs, field order, degradation and exclusions.
spawn(hydro,bamboo,false)
assert(#tracked.planters==0 and not tracked.nextBulbCheck)
assert(not planterInfo.nectarPair("comforting",{[candy]=true},nectar))
local function choose(field)
    local name,f=planterInfo.nextNectar(nectar)
    assert(name==hydro and field==f)
end
hours(12)
choose(pine)
nectar.comfortinglastfield=pine
choose(bamboo)
nectar.ignorefielddeg=true
choose(pine)
nectar.blacklistedfields[pine]=true
choose(bamboo)
nectar.blacklistedfields[pine]=nil
nectar.ignorefielddeg=false
nectar.comfortinglastfield=nil

-- Travel and inventory checks must re-rank, including the first slot.
local function plant() return plantMonthly(hydro,pine,nil,{nectar="Comforting"}) end
onWalk=function() hours(16) end
assert(not plant() and plants==0)
onWalk=nil
hours(12)
onInventory=function() nectar.comfortingp=3 end
assert(not plant() and plants==0)
nectar.comfortingp=1
onInventory=function() interrupted=true end
local ok,why=pcall(plant)
assert(not ok and why=="return" and not next(pendingPlanters) and plants==0)
interrupted=false
onInventory=nil
assert(plant() and plants==1 and #tracked.planters==1)
local first=tracked.planters[1]
assert(farmOverride()==pine)
local allowed=nectar.allowedplanters
nectar.allowedplanters=false
assert(not farmOverride())
nectar.allowedplanters=allowed
nectar.blacklistedfields[pine]=true
assert(not farmOverride())
nectar.blacklistedfields[pine]=nil
hours(16)
assert(#planterInfo.rankNectars(nectar)==1)
hours(15.99)
assert(#planterInfo.rankNectars(nectar)==2 and planterInfo.rankNectars(nectar)[1].name=="comforting")
nectar.motivatingp=1
assert(planterInfo.rankNectars(nectar)[1].name=="motivating")
nectar.motivatingp=2
grid=false
assert(#planterInfo.rankNectars(nectar)==1)
grid=true
first.percent.Value=0.25
assert(planterInfo.ready(first,false) and not farmOverride())
first.puffshrooms.Enabled=true
nectar.ignoresmoking=true
assert(not harvestPlanter(first) and harvests==0)
first.puffshrooms.Enabled=false
actors[first.actorID].ActorID=99
assert(not harvestPlanter(first) and harvests==0)
actors[first.actorID].ActorID=first.actorID
ack=false
ok,why=pcall(harvestPlanter,first)
assert(not ok and why=="return" and harvests==1 and saves==0 and not nectar.comfortinglastfield)
assert(not harvestPlanter(first) and harvests==1)
remove(first.actorID)
reconcilePlanters()
reconcilePlanters()
state.finishPlanterDrop()
assert(drops==1 and saves==1 and reporting.stats["Total Planters"]==1 and nectar.comfortinglastfield==pine)
assert(not plantMonthly(hydro,bamboo,nil,{nectar="Comforting"}))
assert(state.countPendingPlanters(now)==1 and not planterInfo.nectarPair("comforting",nectar.allowedplanters,nectar))
spawn(hydro,bamboo,true,true)
assert(tracked.nextBulbCheck==now+5 and #tracked.planters==0)
ack=true
hours(8)
planterRewards()
assert(#tracked.planters==3 and state.countPendingPlanters(now)==0)
assert(findPlanter(plastic).field=="Dandelion Field" and findPlanter(candy).field==rose)
assert(#planterInfo.rankNectars(nectar)==1)
remove(findPlanter(candy).actorID)
local scans=fetches
planterRewards()
assert(fetches==scans and #tracked.planters==2)
now+=1
planterRewards()
assert(fetches>scans and #tracked.planters==3)
local sample={name=hydro,percent={Value=.29}}
nectar.harvestatpercentage,nectar.harvestat=true,29
nectar.harvestaftertime=false
assert(planterInfo.ready(sample,false))
for _,name in {"Festive Planter","Ticket Planter","Sticker Planter"} do
    sample.name=name
    assert(not planterInfo.ready(sample,false))
end
assert(planterInfo.manualField({field1=pine,field2=bamboo,lastfield=pine})==bamboo)

-- An unrelated immature planter cannot block a completed cycle's replacement.
local function cycle(name,field)
    return {harvestatpercentage=true,harvestat=50,planter1={planter=name,field=field},
        planter2={planter="None"},planter3={planter="None"}}
end
settings.method="Cycles"
settings.cycles={lastcycle=1,started=os.time()-60,cycle1=cycle(hydro,bamboo),cycle2=cycle(hydro,pine)}
findPlanter(hydro).percent.Value=.5
now+=2
planterRewards()
assert(settings.cycles.lastcycle==2 and findPlanter(hydro).field==pine and harvests==2 and drops==2)
assert(findPlanter(candy).field==rose and #tracked.planters==3)
state.clearPlanterWork()
assert(not state.nextPlanterScan)
`;
const vm = await LuauState.createAsync();
try {
    await vm.loadstring(scenario, "Nectar", true)();
    console.log("Nectar OK: ownership, field selection, thresholds, rotation, late receipts and farm preemption");
} finally { vm.destroy(); }
