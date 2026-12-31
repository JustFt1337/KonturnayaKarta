-- Run directly with luau tests/W2Readings.luau. No game, GUI, or network required.
local Readings = require("../KartaUI/account/Readings")
local function label(text)
    return {Parent=true, Visible=true, Text=text}
end
local function tile(id, text, color, fraction)
    local bg = {
        Visible=true, FindFirstChild=function(self, k) return self[k] end,
        Text=text and label(text),
        Icon={Visible=true, Image="rbxassetid://"..id, ImageTransparency=0, ImageColor3={ToHex=function() return color end}},
        Bar=fraction and {Visible=true, Size={Y={Scale=fraction}}},
    }
    return {Visible=true, BG=bg, FindFirstChild=bg.FindFirstChild}
end
local white = tile("3877732821", "x11")
local tiles = {
    white, tile("4097473201", "x3.0", "FADB09"), tile("4097473201", "x7", "e30000"),
    tile("79506050397237", "x17", "f92222", 0.25), tile("79506050397237", "0", "FF82C9", 0),
    tile("79506050397237", "42", "daa81c", 1),
}
local grid = {Parent=true, GetChildren=function() return tiles end}
local graph = {clock=label("x4"), bloat=label("6.0x"), blessing=label("×71"), precisemark=label("2/3"),
    precision=label("10"), reindeerfetch=label("8"), scorchingstar=label("170"), tideblessing=label("x9")}
local buffs = {
    Graph=graph, Fields={["Rose Field"]={Text=label("3x")}, ["Spider Field"]={Text=label("7x")}},
    Materials={Oil=true, Glue=true, BlueExtract=true, RedExtract=true, Enzymes=true, Stinger=true,
        TropicalDrink=true, PurplePotion=true, SuperSmoothie=true},
    Bear=true, BabyLove=true, ["Pop Star Aura"]=true, ["Gummy Star Aura"]=true,
}
for _, key in {"haste","focus","inspire","bombcombo","redboost","blueboost","balloonaura",
    "melody","jbshare","guiding","honeymark","pollenmark","festivemark"} do graph[key]=label("x10") end
for _, key in {"tabby","whiteboost","tidepower","darkflame","gummyball","purplepotion",
    "supersmoothie","glitter","marshmallow","loadeddice","cloudvial"} do graph[key]=label("x99") end
local stats = {
    ["Total Bug Kills"]=15, ["Total Boss Kills"]=1, ["Total Vicious Kills"]=4, ["Total Windy Kills"]=0,
    ["Total Planters"]=20, ["Total Sprouts"]=19, ["Quests Done"]=999, ["Collected Tickets"]=450, Disconnects=12,
}
local function signal()
    local s = {}
    function s:Connect(fn)
        assert(not self.fn)
        self.fn = fn
        return {Disconnect=function() self.fn = nil end}
    end
    return s
end
local function folder()
    return {ChildAdded=signal(),ChildRemoved=signal()}
end
local alerts = folder()
local live = {farmPass={task="Field"}, farmEpoch=2, passEpoch=2}
local f = {honey=1e20, pollen=0, capacity="9007199254740993", field="Rose Field"}
local input = {
    state=function() return live end,
    core=function(bag)
        f.bag = bag
        return f.honey, f.pollen, f.capacity
    end,
    counters=function() return stats end,
    field=function() return f.field end,
    buffs=function() return buffs,grid end,
    alerts=function() return alerts end,
}
local authorized = {stats=true, history=true, bag=true, counters=true, petals=true, extendedBuffs=true}
local function count(t)
    local n = 0
    for _ in pairs(t) do n += 1 end
    return n
end
do
    local reads = 0
    local function forbidden()
        reads+=1
        error("access")
    end
    local source = {core=forbidden, field=forbidden, counters=forbidden, buffs=forbidden, alerts=forbidden, state=forbidden}
    local disabled = Readings.new(source, {history=true, bag=true, counters=true})
    assert(disabled:phase()==nil and disabled:sample(0)==nil and reads==0)
    source.core = input.core
    local current = Readings.new(source, {stats=true, counters=true})
    local p, e, c = current:sample(0)
    assert(reads==0 and not f.bag and p.honey=="100000000000000000000" and count(p)==2 and not e and not c)
    source.buffs, source.state = input.buffs, input.state
    local legacy = Readings.new(source, {stats=true, history=true, bag=true})
    p,e,c = legacy:sample(0)
    assert(reads==0 and p.phase=="gather" and count(p.buffs)==16 and not e and not c)
    live.fieldReason = "Quests"
    assert(legacy:phase()=="other")
    live.fieldReason = nil
    f.honey = nil
    p,e,c = Readings.new(input, authorized):sample(0)
    assert(count(p)==1 and p.t==0 and not e and not c and not alerts.ChildAdded.fn)
    for _, value in {"00","NaN","-1","1e20",string.rep("9",31),-1,1e30,0/0,math.huge,1.5} do
        f.honey = value
        assert(legacy:sample(0).honey==nil)
    end
end
f.honey = string.rep("9",30)
local r = Readings.new(input, authorized)
local point, sample, counters = r:sample(0)
assert(f.bag and point.t==0 and point.honey==f.honey and point.pollen=="0" and point.capacity==f.capacity)
assert(point.phase=="gather" and count(point.buffs)==16 and point.buffs.whiteboost==11)
assert(point.buffs.bear==1 and point.buffs.babylove==1 and point.buffs.focus==10)
assert(sample.t==0 and sample.field=="Rose Field" and count(sample.buffsExt)==18)
local ext = sample.buffsExt
assert(ext.precisemark==2 and ext.flameheat==3 and ext.precision==10 and ext.fieldboost==3)
assert(ext.popstar==1 and ext.gummystar==1 and ext.scorchingstar==170 and ext.reindeerfetch==8)
assert(ext.wealthclock==4 and ext.bubblebloat==6 and ext.blessing==71)
for _, key in {"blueextract","redextract","oil","glue","enzymes","stinger","tropicaldrink"} do assert(ext[key]==1) end
assert(count(sample.petals)==2 and sample.petals.Red.level==17 and sample.petals.Red.remainingSec==3)
assert(sample.petals.Pink.level==0 and sample.petals.Pink.remainingSec==0 and sample.petals.Pink.collected==nil)
assert(counters.epoch==0 and counters.t==0 and count(counters.values)==8)
for _, n in pairs(counters.values) do assert(n==0) end

live.fieldReason = "Quests"
assert(r:phase()=="quest")
live.convertRun = {}
assert(r:phase()=="convert")
live.convertRun, live.fieldReason, live.farmPass.task = nil, nil, "Quests"
local changed = signal()
local entry = {Text="Delayed", Parent=alerts, IsA=function(_, kind) return kind=="TextLabel" end,
    GetPropertyChangedSignal=function(_, name)
        assert(name=="Text")
        return changed
    end}
alerts.ChildAdded.fn(entry)
for _, text in {"+10 Honey (from Ticket)", "-99 Tickets", "+1 Ticket", "<b>+3 Tickets</b> (from Quest)"} do
    entry.Text=text
    changed.fn()
end
stats["Collected Tickets"] += 300
stats["Total Bug Kills"] += 3
stats["Total Planters"] += 1
point,sample,counters = r:sample(6)
assert(point.phase=="other" and sample.phaseExt=="quest" and sample.t==6)
assert(counters.values.tickets==3 and counters.values.bug_kills==3 and counters.values.planters==1)
alerts.ChildRemoved.fn(entry)
assert(not changed.fn)

stats["Total Bug Kills"] = 1
stats["Total Planters"] += 2
stats["Quests Done"] = nil
live.stop = true
white.BG.Text.Text = ""
graph.haste.Text, graph.focus.Text, graph.bloat.Text = "?", "x0", "x1.25"
f.field = "<private>"
point,sample,counters = r:sample(12)
assert(point.phase=="other" and not sample.phaseExt and not sample.field)
assert(not point.buffs.whiteboost and not point.buffs.haste and point.buffs.focus==0)
assert(not sample.buffsExt.bubblebloat and not sample.buffsExt.fieldboost)
assert(counters.epoch==1 and counters.values.bug_kills==1 and counters.values.planters==2)
assert(not counters.values.quests and counters.values.tickets==0)
white.BG.Text.Text = "x0"
assert(r:sample(13).buffs.whiteboost==0)
white.Visible = false
assert(not r:sample(14).buffs.whiteboost)
local old = alerts
alerts = folder()
stats["Quests Done"] = 1001
stats["Total Sprouts"] = 2^53
grid.Parent = nil
point,sample,counters = r:sample(18)
assert(not point.buffs and not sample and counters.epoch==1 and counters.values.quests==2 and not counters.values.sprouts)
assert(not old.ChildAdded.fn and alerts.ChildAdded.fn)
r:close()
r:close()
assert(not alerts.ChildAdded.fn and not alerts.ChildRemoved.fn and not r:sample(19))
local missing = Readings.new({core=function() error("unavailable") end}, authorized)
point,sample,counters = missing:sample(24)
assert(count(point)==1 and not sample and not counters)
print("W2Readings passed: scoped observations, phases, 16+18 effects, Petals, epoch resets and ticket listener lifetime.")
