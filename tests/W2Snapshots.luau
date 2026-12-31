-- Run from the repository root with luau tests/W2Snapshots.luau.
local Snapshots = require("../KartaUI/account/Snapshots")
local utc = 1800000000
local function packet(t, schema)
    return {schema=schema or 2, points={{t=t, honey="105"}}}
end
local function fits() return true end
local grants = {history=true, inventory=true, itemDeltas=true}
local cache = {
    Eggs={Ticket=100, Oil=0, ["Unknown key"]=7, Negative=-1, Fraction=2.5, Big="999999999999999999999999999999"},
    Amulets={
        Star={Type="Supreme Star Amulet", Description="+20% Pollen\n-2% Time\r\n×1.3 Blue\nPassive: Pop Star\nPassive: Unlisted\nPassive: Star Saw"},
        Moon={Type="Moon Amulet"}, Other={Type="Unrelated"},
    },
    Totals={QuestPoolCounts={["Polar Bear"]=0, ["Brown Bear 2"]=32}, DBQuests=5},
    Quests={Completed={"Example A", "Example B"}},
    BlenderState={Recipe="Jelly Beans", StartTime=30, Count=4},
    PlaytimeAtLoad=50, OfflineProgressTime=10, LoadTime=utc-10,
}
local offers = {
    Slot1={DisplayName="Pine Cone", Packs={{Quality=0.865}}, CycleCount=1, CycleLimit=3,
        NextUpdate=utc+100, Requirements={{Amount=12},{Amount=13}}, Cost={{Category="Honey",Amount=300}}},
    Slot2={DisplayName="Toy Horn", CycleCount=1, CycleLimit=3, Cost={{Category="Eggs"}}},
}
local env = {
    gameApi={
        Cache=function() return cache end,
        Amulets=function(amulet) return assert(amulet.Description) end,
        Blender=function(recipe) return recipe == "Jelly Beans" and {Time=15} end,
        CyclingShopTools={GetCache=function() return offers end},
        ItemPackages={PlayerHas=function() return false end},
        StatReqs=function(_, requirement) return requirement.Amount <= 13 end,
    },
    secureCall=function(fn, ...) return fn(...) end,
    field=function() return "Bamboo Field" end,
    nectar=function()
        return {Comforting={Size={Y={Scale=0.5}}}, Satisfying={Size={Y={Scale=0}}},
            Motivating={Size={Y={Scale=1.5}}}, Hidden={Size={Y={Scale=0.5}}}}
    end,
    planterInfo={comforting={"Bamboo Field"}},
    planters=function() return {{name="Tacky Planter", field="Bamboo Field", percent={Value=0.75}}} end,
    planterTimeLeft=function(_, _, _, display)
        assert(display)
        return 0.94, "remaining", "Goal", 476
    end,
    questData=function() return {blackbear={"Example A","Example B","Example C"}} end,
    serverTime=function() return utc end,
    honey=function() return 400 end,
}
local readSnapshot = Snapshots.reader(env)
local all = Snapshots.new(readSnapshot, utc, grants, 2)
local base = packet(0)
all:observe(0)
local receipt = assert(all:attach(base, fits))
local native = assert(base.native)
local overview, gear, stock = native.overview, native.gear, native.stock
assert(not base.sync and not base.extra)
assert(overview.field == "Bamboo Field" and overview.nectar.Comforting == 43200)
assert(overview.nectar.Satisfying == 0 and not overview.nectar.Hidden and not overview.nectar.Motivating)
local plant = overview.planters[1]
assert(plant.growth == 75 and plant.remaining == 476 and plant.nectar == "Comforting")
assert(overview.blender.estimate == 2 and overview.blender.remaining == 20 and overview.blender.start == 30)
assert(gear.quests["Polar Bear"] == 0 and gear.quests["Dapper Bear"] == 5)
assert(gear.quests["Black Bear"] == 2 and gear.quests["Brown Bear 2"] == 32)
assert(#gear.shop == 2 and gear.shop[1].quality == 8650 and gear.shop[1].nextUpdate == utc+100)
assert(gear.shop[1].requirements[2] == 13 and gear.shop[1].eligible == true and gear.shop[2].eligible == false)
local star = gear.amulets.Star
assert(star.mods[2] == "-2% Time" and star.mods[3] == "×1.3 Blue" and star.mods[5] == "Passive: Unlisted")
assert(star.passives[1] == "Pop Star" and star.passives[2] == "Star Saw")
assert(gear.amulets.Moon.name == "Moon Amulet" and not gear.amulets.Moon.mods and not gear.amulets.Other)
assert(not stock["Unknown key"] and not stock.Negative and not stock.Fraction and #stock.Big == 30)
assert(stock.Oil == "0" and stock.Ticket == "100")
all:ack(receipt)

-- No additions in schema 1, even if the device's permissions were negotiated earlier.
local old = Snapshots.new(readSnapshot, utc, grants, 1)
local first = packet(0, 1)
old:observe(0)
old:observe(60)
old:ack(old:attach(first, fits))
assert(first.native.overview.planters[1].remaining == nil)
assert(first.native.gear.amulets.Star.mods[4] == "Passive: Pop Star")
assert(not first.native.gear.amulets.Star.passives and not first.extra)
local same = packet(24, 1)
assert(not old:attach(same, fits) and not same.native and not same.sync)
env.field = function() return nil end
cache.Eggs = {Ticket=90, Oil=0, Glue=2}
local update = packet(48, 1)
local inFlight = assert(old:attach(update, fits))
assert(not update.native and update.sync.overview.base == 0 and update.sync.overview.drop[1] == "field")
local patch = update.sync.stock
assert(patch.base == 0 and patch.drop[1] == "Big" and patch.put.Ticket == "90" and patch.put.Glue == "2")
assert(not patch.put.Oil and patch.checksum == 1408566957) -- zlib.adler32("Glue:2\nOil:0\nTicket:90\n")
cache.Eggs.Ticket = 80
-- 412 converts the frozen patch without sampling the game again. An old ACK cannot commit it.
local replaced = assert(old:resync(update, inFlight, fits))
assert(not update.sync and update.native.stock.Ticket == "90" and update.points[1].t == 48)
old:ack(inFlight)
assert(not old:attach(packet(72, 1), fits))
old:ack(replaced)
local later = packet(72, 1)
old:ack(old:attach(later, fits)) -- gear lost its base, needs a full refresh first
assert(later.native.gear and not later.sync)
local newer = packet(96, 1)
old:ack(old:attach(newer, fits))
assert(newer.sync.stock.base == 48 and newer.sync.stock.put.Ticket == "80")
local refresh = packet(336, 1)
old:ack(old:attach(refresh, fits))
assert(refresh.sync.stock.base == 96 and not refresh.sync.stock.put and refresh.sync.stock.checksum)
assert(refresh.sync.gear.base == 72 and refresh.sync.overview.base == 48)

local disabledReads = 0
for _, channels in ipairs({{}, {history=true}, {inventory=true}, {stats=false,history=true,inventory=true}}) do
    local off = Snapshots.new(function() disabledReads += 1 end, utc, channels, 2)
    off:observe(0)
    off:observe(60)
    assert(not off:attach(packet(60), fits))
end
assert(disabledReads == 0)
all:clear()
assert(not all:attach(packet(96), fits))

-- A byte budget may allow only one kind. Rotate without repeating the old point.
local split = Snapshots.new(readSnapshot, utc, grants, 2)
local function single(batch)
    if not batch.native then return true end
    return next(batch.native, next(batch.native)) == nil
end
for i, kind in ipairs({"overview", "gear", "stock"}) do
    local batch = packet((i-1)*24)
    split:ack(split:attach(batch, single))
    assert(batch.native[kind] and not batch.sync)
end
cache.Eggs.Oil = 1
env.field = function() return "Rose Field" end
local plants = packet(72)
split:ack(split:attach(plants, fits))
assert(plants.native.overview.planters[1].remaining == 476 and not plants.sync)
local inventory = packet(96)
split:ack(split:attach(inventory, fits))
assert(inventory.sync.stock.put.Oil == "1" and not inventory.native)

-- A closed minute only compares known quantities present at both boundaries.
local items = Snapshots.new(readSnapshot, utc-1, grants, 2)
items:observe(0)
cache.Eggs = {Oil="999999999999999999999999999999", Ticket=7, Glue=4, Other=1, JellyBeans=5}
items:observe(6)
cache.Eggs = {Oil="1", Ticket=7, Glue=0, Other=10, JellyBeans=19, BlueExtract=8}
items:observe(60)
local open = packet(60)
items:ack(items:attach(open, fits))
assert(not open.extra)
items:observe(66)
items:observe(66)
local closed = packet(72)
closed.extra = {samples={{t=72, field="Rose Field"}}}
local saved = assert(items:attach(closed, fits))
assert(closed.extra.samples[1].field == "Rose Field" and #closed.extra.items == 3)
local changed = {}
for _, row in ipairs(closed.extra.items) do
    assert(row.minute == utc and row.source == "snapshot" and not row.gained and not row.spent)
    changed[row.item] = row.net
end
assert(changed.Oil == "-999999999999999999999999999998" and changed.Glue == "-4")
assert(changed.Ticket == nil and changed["Jelly Beans"] == "14")
items:ack(saved)
items:ack(saved)
local duplicate = packet(96)
items:ack(items:attach(duplicate, fits))
assert(not duplicate.extra)
items:observe(186)
local gap = packet(192)
items:ack(items:attach(gap, fits))
assert(not gap.extra)

-- Slow transport, item cap, and deferred entries when the serialized body is too large.
local backlog = Snapshots.new(readSnapshot, utc, grants, 2)
cache.Eggs = {Oil=9,Glue=20}
for i = 0, 70 do
    cache.Eggs.Oil, cache.Eggs.Glue = i, i+20
    backlog:observe(i*60)
end
local crowded = packet(4200)
backlog:ack(backlog:attach(crowded, function(batch) return not batch.extra end))
assert(not crowded.extra)
local page = packet(4224)
backlog:ack(backlog:attach(page, fits))
assert(#page.extra.items == 128 and page.extra.items[1].minute == utc)
local tail = packet(4248)
backlog:ack(backlog:attach(tail, fits))
assert(#tail.extra.items == 12 and tail.extra.items[1].minute == utc + 64*60)

local noDeltas = Snapshots.new(readSnapshot, utc, {history=true, inventory=true}, 2)
noDeltas:observe(0)
noDeltas:observe(60)
local denied = packet(60)
noDeltas:ack(noDeltas:attach(denied, fits))
assert(denied.native.stock and not denied.extra)
cache.Eggs = {}
for i = 1, 512 do cache.Eggs["X"..i] = i end
assert(readSnapshot("stock",2).X512 == "512")
cache.Eggs.extra = 0
assert(not readSnapshot("stock", 2))
env.gameApi.Cache = function() error("cache unavailable") end
assert(not readSnapshot("stock", 2) and readSnapshot("overview", 2).field == "Rose Field")
print("W2Snapshots OK")
