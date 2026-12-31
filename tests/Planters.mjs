import {readFileSync} from "node:fs";
import assert from "node:assert/strict";
import {LuauState} from "luau-web";

const read = path => readFileSync(path, "utf8").replace(/\r\n/g, "\n");
const src = read(process.argv[2] || "release");
const views = read("KartaUI/integration/Views.luau");
const home = read("KartaUI/src/Home.luau").trimEnd();
assert(src.includes(views));
assert(src.includes(home.replaceAll("\n","\n\t")));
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
${between("function planterInfo.hours(name)","local pathNodes = nil")}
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
local state={nectarGridReady=function() return true end}
${between("function state.nectarHours(label, ready)", "local pendingPlanters = {}")}
${between("function planterInfo.rankNectars(nectar)", "function planterInfo.nextNectar(")}
local function rank() return planterInfo.rankNectars(nectar) end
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
local function noop() end
local UDim2={
    fromOffset=function(x,y) return {X={Offset=x},Y={Offset=y}} end,
    fromScale=function(x,y) return {X={Scale=x},Y={Scale=y}} end,
}
local Vector2,Path2DControlPoint={new=noop},{new=noop}
local Enum={Font={},ScaleType={}}
local Instance={new=function() return {SetControlPoints=noop} end}
local V=(function() ${views} end)()
local Home=(function() ${home} end)()
for _,layout in {
    {width=320,height=480,stacked=true,cardH=168},
    {width=680,height=240,cardH=236},
    {width=760,height=160,low=true,cardH=186},
    {width=1024,height=540,cardH=281},
} do
    local width=layout.width
    local panels,labels,binds={},{},0
    local bound,buttons,images={},{},{}
    local w={assets={manifest={
        nectarRefreshing={tint="green"},
        ["planter/Petal Planter"]={id="default"},
        ["planter/Hydroponic Planter"]={id="hydro"},
        ["planter/Ticket Planter"]={id="ticket"},
    },Bind=function(_,img,key,alt,tint)
        if key=="nectarRefreshing" then assert(tint=="green") end
        bound[img]=key
        binds+=1
    end}}
    w.low=layout.low
    local api={env={image=function(k,n) return n~="" and k..n or nil end},
        editors={cardFinish=function() return {connect=noop,recolor=noop} end}}
    local function viewport()
        return {width=width,height=layout.height,host={Parent={}},rows={}}
    end
    local function visible(node)
        while node do
            if node.Visible==false then return false end
            node=node.Parent
        end
        return true
    end
    local function hasText(text)
        for _,l in labels do if visible(l) and l.Text==text then return true end end
        return false
    end
    local function has(key)
        for img,value in bound do if visible(img) and value==key then return true end end
        return false
    end
    local scroll
    function w:Scroll(parent,x,y,a,h,total)
        assert(a==width and h==layout.height)
        scroll={Parent=parent,total=total}
        return scroll
    end
    function w:glass(parent,x,y,a,h)
        assert(x>=0 and x+a<=width and y>=0 and y+h<=parent.total and h==layout.cardH)
        local panel={Parent=parent,x=x,y=y,w=a,h=h}
        table.insert(panels,panel)
        return panel
    end
    function w:Thumbnail(parent) return {Parent=parent},{} end
    function w:label(parent,text)
        local l={Parent=parent,Text=text}
        table.insert(labels,l)
        return l
    end
    function w:box(parent,x,y,a,h,r,color,transparency,class)
        local box={Parent=parent,MouseEnter={Connect=noop},MouseLeave={Connect=noop}}
        if class=="ImageLabel" then table.insert(images,box) end
        return box
    end
    w.icon,w.FloatArt,w.setTextSize,w.cancel=noop,noop,noop,noop
    function w:animate(target,props)
        for key,value in props do target[key]=value end
    end
    local cards={}
    for i=1,3 do
        cards[i]={track={Visible=false},title={Text=pot.name},detail={Text="Coconut Field"},
            nectarName={Text="Refreshing"},remaining=time,goal=label,percentText="50%",fill={Size=UDim2.fromScale(.5,1)}}
    end
    local v=viewport()
    V.page(api,w,v,{timerCards=cards})
    assert(#panels==3 and hasText("No active planter") and binds==0)
    for i,panel in panels do
        assert(hasText("Slot "..i))
        if i>1 then
            local prev=panels[i-1]
            if layout.stacked then
                assert(panel.x==prev.x and panel.y>=prev.y+prev.h)
            else
                assert(panel.y==prev.y and panel.x>=prev.x+prev.w)
            end
        end
    end
    if layout.low then
        assert(v.host.Parent.CanvasSize.Y.Offset==scroll.total and scroll.ScrollingEnabled==false)
    end
    local compact=layout.stacked or layout.low
    cards[1].track.Visible=true
    v.resume()
    assert(not hasText("Slot 1") and hasText("Slot 2") and hasText(pot.name))
    assert(hasText(compact and "Coconut" or "Coconut Field") and hasText("Refreshing"))
    assert(hasText("50%") and hasText(time) and hasText(label))
    assert(has("planter"..pot.name) and has("fieldCoconut Field") and has("nectarRefreshing"))
    local count=binds
    v.refreshLocal()
    assert(binds==count)
    cards[1].detail.Text="Rose Field"
    cards[1].nectarName.Text="Motivating"
    v.refreshLocal()
    assert(binds==count+2 and has("fieldRose Field") and has("nectarMotivating"))
    assert(hasText(compact and "Rose" or "Rose Field") and hasText("Motivating"))
    cards[1].track.Visible=false
    v.refreshLocal()
    assert(hasText("Slot 1") and not hasText("50%") and not hasText("Motivating"))
    assert(not has("fieldRose Field") and not has("nectarMotivating"))

    -- The overview delegates to SessionHome and summarizes the most advanced planter.
    table.clear(labels)
    w.SessionHome=Home
    w.appearance={Performance=true}
    w.pages={[5]={name="Planters",sections={{name="Settings"},{name="Planter Timers"}}}}
    w.registry={Get=function() return false end}
    w.bind,w.gradient,w.color,w.Watch,w.feedback,w.Sparkle,w.Sheen=noop,noop,noop,noop,noop,noop,noop
    function w:rim() return {} end
    function w:switchTrack() return {},noop,noop end
    function w:button(parent,x,y,a,h,fn) buttons[parent.Name]=fn return {} end
    local opened=false
    function w:Show(tab,section) assert(tab==5 and section==2) opened=true end
    local stats={}
    for i=1,4 do stats[i]={value={Text=tostring(i)}} end
    v=viewport()
    V.page(api,w,v,{rows={{stats=stats},{cards=cards},{d={id="stop",name="Stop Everything"}}}})
    buttons.Planters()
    assert(opened and hasText("No active planters"))
    local picture
    for _,img in images do
        if img.Image=="default" then picture=img end
    end
    assert(picture)
    cards[1].track.Visible=true
    v.resume()
    assert(hasText("1 active  ·  01:00:00") and picture.Image=="hydro")
    cards[2].title.Text="Ticket Planter"
    cards[2].track.Visible=true
    cards[2].fill.Size=UDim2.fromScale(.8,1)
    cards[2].remaining="Ready"
    v.refreshLocal()
    assert(hasText("2 active  ·  Ready") and picture.Image=="ticket")
    cards[1].track.Visible,cards[2].track.Visible=false,false
    v.refreshLocal()
    assert(hasText("No active planters") and picture.Image=="default")
end
`,"planters",true);
    await test();
    console.log("Planters OK: release compile, assets, harvest goals, nectar selection, card refresh and four widths");
} finally { vm.destroy(); }
