local Snapshot = require("../FarmingFoundation/RedBoostSnapshot")

local raw = {
    now = 12, epoch = 4, field = "Pepper Patch", pingMs = 40,
    characterId = "life-1", character = {}, private = "ignore",
    bag = {percent = 42, secondsToFull = 8},
    buffs = {precision = {stack = 10, expiresAt = 60, source = "tile"}, other = {}},
    targets = {marks = 3, smileys = 0},
    star = {active = false, scorchCharge = 15, xCharge = 25, xflameActive = true, xflameOffset = -2},
    context = {serverStable = false, closed = false, telemetryConfidence = 0.9},
}

local s = Snapshot.new(raw)
assert(s.version == 1 and s.now == 12 and s.epoch == 4)
assert(s.field == "Pepper Patch" and s.pingMs == 40)
assert(s.characterId == "life-1" and not s.character and not s.private)
assert(s.buffs.precision.stack == 10 and s.buffs.precision.expiresAt == 60 and not s.buffs.other)
assert(s.targets.marks == 3 and s.targets.smileys == 0 and s.targets.duped == nil)
assert(s.star.scorchCharge == 15 and s.star.xCharge == 25 and s.star.xflameActive == true)
assert(s.star.active == false and s.star.xflameOffset == -2)
assert(s.context.serverStable == false and s.context.closed == false and s.context.cancelled == nil)
assert(s.context.telemetryConfidence == 0.9)
raw.buffs.precision.stack = 1
raw.targets.marks = 2
assert(s.buffs.precision.stack == 10 and s.targets.marks == 3)
assert(not pcall(function() s.bag.percent = 0 end))
assert(not pcall(function() s.buffs.precision.stack = 0 end))
assert(not pcall(function() s.targets = {} end))

local bad = Snapshot.new({
    now = math.huge, epoch = -1, characterId = {}, field = " ", pingMs = 0/0,
    star = {active = 0, xCharge = 26, scorchCharge = 31, stack = 251, score = -1},
    context = {telemetryConfidence = 1.1, serverStable = "false"},
    targets = {marks = 0.5}, bag = {percent = -2}, buffs = false,
})
assert(bad.epoch == nil and bad.now == nil and bad.pingMs == nil and bad.field == nil and bad.characterId == nil)
assert(next(bad.star) == nil and next(bad.context) == nil and next(bad.buffs) == nil)
assert(bad.targets.marks == nil and bad.bag.percent == nil)
local zero = Snapshot.new({epoch = 0, now = 0, star = {scorchCharge = 0}, context = {telemetryConfidence = 0}})
assert(zero.epoch == 0 and zero.now == 0 and zero.star.scorchCharge == 0 and zero.context.telemetryConfidence == 0)
print("RedBoostSnapshot OK")
