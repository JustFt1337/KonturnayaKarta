import {readFileSync} from "node:fs";
import assert from "node:assert/strict";
import {LuauState} from "luau-web";

const read = path => readFileSync(path, "utf8").replace(/\r\n/g, "\n");
const src = read("release");
const views = read("KartaUI/integration/Views.luau");
assert(src.includes(views));
assert(src.includes("ui.planterCards = overviewPlanters"));
assert(src.includes("planterTimersFolder.timerCards = ui.planterCards"));
function between(a,b) {
    const start = src.indexOf(a), end = src.indexOf(b,start);
    assert(start >= 0 && end > start, a);
    return src.slice(start,end);
}
const info = between("local planterInfo = {","timers = {}");
for (const [,field] of info.slice(info.indexOf("comforting =")).matchAll(/"([^"]+)"(?!\])/g))
    assert(src.includes('["'+field+'"] = "rbxassetid://'),field);
assert.equal(src.match(/register\("nectar",/g).length,5);
const vm = await LuauState.createAsync();
try {
    vm.loadstring(src,"release",true);
    const test = vm.loadstring(`
${info}}
${between("local function formatTime(seconds)","local deepCopy")}
local settings = {method="Nectar",nectar={harvestaftertime=true,timetoharvest=2},rewards={}}
local cfg = {planters=settings,autoquest={}}
local os = {time=function() return 7200 end}
${between("function planterInfo.goal","local pathNodes = nil")}
local pot = {name="Hydroponic Planter",percent={Value=1/12}}
local function goal() return planterTimeLeft(pot,false,false,true) end
local progress,time,label=goal()
assert(progress==0.5 and time=="01:00:00 left" and label=="Goal · 2 h")
pot.percent.Value=0.25
assert(goal()==1 and select(2,goal())=="Ready")
assert(planterInfo.goal(pot,true)==0.25)
pot.name="Ticket Planter"
assert(goal()==0.25)
pot.name="Hydroponic Planter"
settings.nectar.harvestatpercentage=true
settings.nectar.harvestat=10
pot.percent.Value=0.05
assert(goal()==0.5 and select(3,goal())=="Goal · 10% growth")
settings.manual={planter1={},planter2={harvest=true,planter=pot.name,harvestaftertime=true,timetoharvest=3},planter3={}}
settings.method="Manual"
pot.percent.Value=0.125
assert(goal()==0.5)
settings.method="Cycles"
settings.cycles={started=3600,lastcycle=1,cycle1={harvestaftertime=true,timetoharvest=2}}
assert(goal()==0.5 and select(3,goal())=="Cycle · 2 h")
local tracked={planters={}}
local buffs={Nectar={}}
local nectar={}
local names={"Comforting","Motivating","Satisfying","Refreshing","Invigorating"}
for i,n in names do
    local k=n:lower()
    nectar[k],nectar[k.."min2"],nectar[k.."p"]=true,16,1
    buffs.Nectar[n]={Size={Y={Scale=({8,1,7,3,2})[i]/24}}}
end
local function rank()
    local attempts=0
    ${between("local nectarCandidates = {}","local exitTo2 = nil")}
    return nectarCandidates
end
assert(#rank()==5)
for _,expected in {"motivating","invigorating","refreshing"} do
    assert(rank()[1].name==expected)
    table.insert(tracked.planters,{field=planterInfo[expected][1]})
end
assert(rank()[1].name=="satisfying")
tracked.planters={}
nectar.motivatingp=2
assert(rank()[1].name=="invigorating")
nectar.invigorating=false
assert(rank()[1].name=="refreshing")
nectar.refreshingmin2=2
assert(rank()[1].name=="satisfying")
for _,n in names do buffs.Nectar[n].Size.Y.Scale=0 end
assert(rank()[1].name=="comforting")
local UDim2={fromOffset=function() return {} end,fromScale=function(x,y) return x end}
local V=(function() ${views} end)()
for _,width in {320,680,760,1024} do
    local panels,labels,binds={},{},0
    local bound={}
    local w={assets={manifest={nectarRefreshing={tint="green"}},Bind=function(_,img,key,alt,tint)
        if key=="nectarRefreshing" then assert(tint=="green") end
        bound[img]=key
        binds+=1
    end}}
    function w:Scroll() return {} end
    function w:glass(_,x,y,a,h)
        assert(x+a<=width)
        table.insert(panels,{x=x,y=y})
        return {}
    end
    function w:Thumbnail() return {},{} end
    function w:label()
        local l={}
        table.insert(labels,l)
        return l
    end
    function w:box() return {} end
    function w:gradient() end
    local cards={}
    for i=1,3 do
        cards[i]={track={Visible=false},title={Text=pot.name},detail={Text="Coconut Field"},
            nectarName={Text="Refreshing"},remaining=time,goal=label,percentText="50%",fill={Size=0.5}}
    end
    local v={width=width}
    V.page({env={image=function(k,n) return n~="" and k..n or nil end}},w,v,{timerCards=cards})
    assert(#panels==3 and labels[7].Visible)
    assert((panels[2].x>panels[1].x)==(width>=687))
    cards[1].track.Visible=true
    v.refreshLocal()
    assert(labels[2].Text=="Coconut Field" and labels[3].Text=="Refreshing" and labels[5].Text=="50%")
    local count=binds
    v.refreshLocal()
    assert(binds==count)
    cards[1].track.Visible=false
    v.refreshLocal()
    assert(labels[7].Visible and labels[2].Text=="" and labels[5].Text=="")

    table.clear(labels)
    table.clear(bound)
    w.mobile=width<700
    function w:button(_,x,y,a,h,fn) self.open=fn end
    function w:Show(tab,section) assert(tab==5 and section==2) end
    local nectars={}
    for _,n in names do nectars[n]={Text="—"} end
    cards[1].track.Visible=true
    V.page({env={image=function(k,n) return n~="" and k..n or nil end}},w,v,
        {rows={{stats={}},{cards=cards,nectars=nectars}}})
    v.resume()
    w.open()
    local function has(key)
        for _,value in bound do if value==key then return true end end
        return false
    end
    assert(has("fieldCoconut Field") and has("nectarRefreshing"))
    assert(labels[4].Text==(width==320 and "Coconut" or "Coconut Field"))
    assert(labels[6].Text=="50%")
    count=binds
    v.refreshLocal()
    assert(count==binds)
    cards[1].detail.Text="Rose Field"
    cards[1].nectarName.Text="Motivating"
    v.refreshLocal()
    assert(binds==count+2 and has("fieldRose Field") and has("nectarMotivating"))
    cards[1].track.Visible=false
    v.refreshLocal()
    assert(not has("fieldRose Field") and not has("nectarMotivating") and labels[6].Text=="")
end
`,"planters",true);
    await test();
    console.log("Planters OK: release compile, assets, harvest goals, nectar selection, card refresh and four widths");
} finally { vm.destroy(); }
