-- Run directly with Luau. Use the same Honey event parser as the real HUD.
local Stars = require("../KartaUI/account/Stars")
local Extra = require("../KartaUI/integration/BoostExtras")

local function fixture(bag)
    local channels = {stats=true, history=true, stars=true, bag=bag}
    local f = {now=0, reads=0, links=0, field="Rose Field", honey=100, pollen=90, channels=channels}
    local input = {
        read=function(withBag)
            f.reads += 1
            if f.missing then return end
            assert(withBag == (channels.bag == true))
            local frame = {active=f.active, field=f.field, character="local", honey=f.honey}
            if withBag then
                frame.pollen = f.pollen
                if f.pollen then frame.full = f.pollen >= 100 end
            end
            return frame
        end,
        score=function(raw) return tonumber(raw:match("^x(%d+)$")) end,
        listen=function(fn)
            f.links += 1
            f.receive, f.alert = Extra.honeyReceivers(nil, fn, function() return false end)
            return {Disconnect=function() f.links -= 1 end}
        end,
    }
    f.tracker = Stars.new(input, channels, function() return f.now end)
    function f:step(at, active)
        self.active, self.now = active or {}, at
        self.tracker:step()
    end
    return f
end

-- Two simultaneous stars have separate, signed deltas and stable IDs. A
-- previously active row from the same SID is allowed to cross a batch.
do
    local f = fixture(true)
    local s = f.tracker
    f:step(0)
    f.pollen = 100
    f:step(.25, {popstar="x9", scorchingstar="x6"})
    f.honey, f.pollen = 94, 40
    f:step(.75, {popstar="x4", scorchingstar="x18"})
    f.honey = 132
    f:step(1.5, {popstar="x5"})
    f:step(1.75)
    assert(#s:take(2, 32) == 0, "missing tile not yet confirmed")
    f:step(2.5)
    local first = s:take(1, 32)
    assert(#first == 1 and first[1].kind == "scorchingstar" and first[1].honeyDelta == "-6")
    assert(first[1].pollenDelta == "-60" and first[1].fullMs == 500 and first[1].peak == 18)
    local second = s:take(2, 32)
    assert(#second == 1 and first[1].id ~= second[1].id)
    local pop = second[1]
    assert(pop.complete and pop.t == 0 and pop.ms == 1250 and pop.field == "Rose Field")
    assert(pop.peak == 9 and pop.lastRaw == "x5" and pop.basis == "balance" and not pop.estimated)
    assert(pop.honeyDelta == "32" and pop.fullMs == 500 and #s:take(3, 32) == 0)
end

-- A Gummy end starts its own 10 s payout window, including credits inside
-- the disappearance debounce. Smileys, other sources and balance are ignored.
do
    local f = fixture(false)
    local s = f.tracker
    f:step(0)
    f:step(.25, {gummystar=true})
    assert(f.links == 1)
    f.receive("Give", {C="Honey", S="Gummy Star", A=10})
    f.honey = 1000000
    f:step(.75, {gummystar="x5"})
    f:step(1)
    f.receive("GiveBatch", {
        {C="Honey", S="Honey Token", A=4},
        {C="Honey", V="Gummy Star", A=17},
        {C="Pollen", S="Gummy Star", A=111},
        {C="Honey", S="Smiley", V="Honey Token", A=15},
        {C="Honey", S="Conversion", A=3123},
    })
    f:step(1.75)
    f.receive("Give", {Category="Honey", Source="Gummy Star Token", Amount=12})
    f:step(10.75)
    assert(#s:take(11, 32) == 0)
    f.now = 11.01
    f.receive("Give", {C="Honey", S="Gummy Star", A=404})
    f:step(11.25)
    local star = s:take(12, 32)[1]
    assert(star.kind == "gummystar" and star.complete and star.basis == "tagged_tokens")
    assert(not star.estimated and star.honeyDelta == "29" and star.ms == 500)
    assert(not star.fullMs and not star.pollenDelta and f.links == 0)
    -- Toast fallback never sends label text. Generic payouts are estimates.
    f:step(12, {gummystar="x8"})
    f:step(12.25, {gummystar="x9"})
    f:step(12.5)
    f.alert({Text="+1,234 Honey (from Honey Tokens)", IsA=function() return true end})
    f:step(22.5)
    local generic = s:take(23, 32)[1]
    assert(generic.id ~= star.id and generic.basis == "generic_tokens" and generic.estimated)
    assert(generic.honeyDelta == "1234" and f.links == 0)
end

do
    local f = fixture(true)
    f.field, f.honey, f.pollen = "a\nprivate", nil, nil
    f:step(.2, {popstar="not an observed score"})
    f:step(.6, {popstar=string.rep("9", 33)})
    f:step(.8)
    f:step(1.5)
    local row = f.tracker:take(2)[1]
    assert(not row.complete and row.reason == "incomplete" and not row.lastRaw and not row.field)
    assert(not row.fullMs and not row.pollenDelta and not row.honeyDelta and not row.peak)
end

-- The first disappearance can be a transient replacement. Its provisional
-- credits must not survive the reappearance. A real stop emits one partial.
do
    local f = fixture(true)
    local s = f.tracker
    f:step(0)
    f:step(.25, {gummystar="x3"})
    f:step(.5)
    f.receive("Give", {C="Honey", S="Gummy Star", A=12})
    f:step(.75, {gummystar="x4"})
    f:step(1)
    s:finish(1, "disconnect")
    assert(f.links == 0)
    local row = s:take(1)[1]
    assert(not row.complete and row.reason == "disconnect" and row.estimated and not row.honeyDelta)
    f.receive("Give", {C="Honey", S="Gummy Star", A=15})
    f:step(4, {gummystar=true})
    s:finish(4, "manual_stop")
    assert(#s:take(5) == 0)
    s:resume()
    f:step(5, {gummystar=true})
    assert(f.links == 0, "same activation on reconnect")
    f:step(5.25)
    f:step(5.5, {gummystar=true})
    f:step(6, {gummystar=true})
    f:step(6.25)
    f.receive("Give", {C="Honey", S="Gummy Star", A=70})
    s:finish(7, "manual_stop")
    local second = s:take(7)[1]
    assert(second.id > row.id and not second.complete and second.honeyDelta == "70")
    assert(second.reason == "manual_stop" and f.links == 0)
end

do
    local f = fixture(true)
    f:step(0)
    f:step(.25, {popstar=true})
    f:step(.5, {popstar=true})
    f.missing = true
    f:step(2)
    local lost = f.tracker:take(2)[1]
    assert(not lost.complete and lost.reason == "lost" and lost.honeyDelta == "0")
    f.missing = false
    f:step(2.25, {popstar=true})
    f:step(2.5)
    f:step(3.5)
    assert(#f.tracker:take(4) == 0, "do not re-log the old activation")
end

do
    local f = fixture(true)
    f:step(0)
    f:step(.1, {scorchingstar="x3"})
    f:step(.85, {scorchingstar="x6"})
    f.honey = 70
    f:step(1.75, {scorchingstar="x9"})
    f.tracker:finish(1, "teleport")
    local row = f.tracker:take(1)[1]
    assert(row.ms == 1000 and not row.complete and row.reason == "teleport")
    assert(not row.honeyDelta and not row.fullMs and not row.pollenDelta and not row.peak)
end

for _, key in {"stars", "stats", "history"} do
    local f = fixture(true)
    f:step(0)
    f:step(.25, {gummystar=true})
    f.channels[key] = false
    f:step(.5, {gummystar=true})
    f.tracker:finish(1, "disconnect")
    assert(#f.tracker:take(1) == 0 and f.reads == 2 and f.links == 0)
    f.tracker:clear()
    assert(f.links == 0)
end

do
    local f = fixture(false)
    for i = 0, 34 do
        f:step(2 * i)
        f:step(2 * i + .25, {popstar="x5"})
        f:step(2 * i + .5, {popstar="x6"})
        f:step(2 * i + .75)
        f:step(2 * i + 1.5)
    end
    local rows = f.tracker:take(71, 100)
    assert(#rows == 32 and rows[32].id == 32)
    assert(#f.tracker:take(71, 1) == 1 and #f.tracker:take(71, 32) == 2)
    assert(#f.tracker:take(71) == 0)
end
print("W2 stars: scoped real credits, three auras, intervals, interrupted payouts, consent and batch limits passed")
