local Orchestrator = require("../FarmingFoundation/RedBoostOrchestrator")

local function frame(now)
    return {
        now = now or 0, epoch = 1, field = "Pepper Patch", characterId = "life-1", pingMs = 30,
        bag = {percent = 20},
        buffs = {precision = {stack = 10, expiresAt = 60}},
        targets = {marks = 3, precise = 0, smileys = 0, duped = 0},
        star = {active = false, scorchCharge = 15, xCharge = 25, xflameActive = false},
        context = {
            serverStable = true, telemetryConfidence = 1, convertRun = false,
            rbcActive = false, planterOnField = false,
        },
    }
end

local function expect(q, s, phase, intent)
    local d = q.observe(s)
    assert(d.phase == phase and d.intent == intent, d.phase .. "/" .. d.intent .. " · " .. d.reason)
    assert(d.safe == (intent ~= "wait" and intent ~= "abort"))
    assert(d.source == "RedBoostOrchestrator" and table.isfrozen(d))
    return d
end

-- Replay the preparation, one entire star, recovery and a second star.
local function replay()
    local q = Orchestrator.new()
    local s = frame(1)
    s.buffs.precision.stack = 4
    assert(expect(q, s, "Prepare", "collectPrecise").deadline == 60)
    s.buffs.precision.stack, s.targets.marks = 10, 2
    expect(q, s, "PreScorch", "collectMark")
    s.targets.marks, s.star.scorchCharge = 3, 14
    expect(q, s, "PreScorch", "collectRedBoost")
    s.star.scorchCharge, s.star.xflameOffset = 15, -12
    local previous = expect(q, s, "Lineup", "alignXFlame")
    s.now, s.star.xflameOffset = 2, 8
    assert(expect(q, s, "Lineup", "alignXFlame").sequence == previous.sequence)
    s.star.xflameActive = true
    expect(q, s, "Lineup", "collectRedBoost")
    s.star.scorchCharge = 30
    expect(q, s, "Lineup", "wait")
    s.now, s.star = 3, {active = true, stack = 149}
    expect(q, s, "ScorchGrowth", "stayCenter")
    s.star.stack = 150
    expect(q, s, "ScorchHarvest", "stayCenter")
    s.targets.smileys, s.bag.percent = 1, 80
    expect(q, s, "ScorchHarvest", "collectLineup")
    s.now, s.bag = 10, {percent = 95, secondsToFull = 1.5}
    assert(expect(q, s, "Convert", "convert").deadline == 11.5)
    s.bag.percent = 61
    expect(q, s, "Convert", "convert")
    s.bag.percent = 60
    expect(q, s, "Refresh", "refresh")
    expect(q, s, "ScorchHarvest", "collectLineup")
    s.star = {active = false, scorchCharge = 1}
    expect(q, s, "Refresh", "refresh")
    expect(q, s, "PreScorch", "collectRedBoost")
    s.star = {active = true, score = 5999}
    expect(q, s, "ScorchGrowth", "stayCenter")
    s.star.score = 6000
    expect(q, s, "ScorchHarvest", "collectLineup")
    s.context.completed = true
    expect(q, s, "Complete", "wait")
    s.context.completed = false
    expect(q, s, "Complete", "wait")
    local history = {}
    local snapshot = q.snapshot()
    assert(table.isfrozen(snapshot.events) and table.isfrozen(snapshot.events[1]))
    for _, event in ipairs(snapshot.events) do table.insert(history, event.phase .. "/" .. event.reason) end
    return table.concat(history, "|")
end
assert(replay() == replay())

-- Every missing input stays unknown. Only explicitly disabled gates are skipped.
for _, key in ipairs({"serverStable", "telemetryConfidence", "convertRun", "rbcActive", "planterOnField"}) do
    local s = frame()
    s.context[key] = nil
    expect(Orchestrator.new(), s, "Idle", "wait")
end
for _, key in ipairs({"field", "characterId", "pingMs", "epoch", "now", "bag"}) do
    local s = frame()
    s[key] = nil
    expect(Orchestrator.new(), s, "Idle", "wait")
end
do
    local q, s = Orchestrator.new(), frame()
    s.star.xflameActive = nil
    expect(q, s, "Lineup", "wait")
    s.star = {active = true, stack = 200, score = 6000}
    expect(q, s, "ScorchGrowth", "wait")
    s.star = {active = true}
    expect(q, s, "ScorchGrowth", "wait")
    s.star = {active = true, stack = 250}
    s.targets.duped = nil
    expect(q, s, "ScorchHarvest", "wait")
    s.targets.duped = 1
    expect(q, s, "ScorchHarvest", "collectLineup")
    s.targets.marks = nil
    expect(q, s, "ScorchGrowth", "wait")
    s.buffs.precision = nil
    expect(q, s, "Prepare", "wait")
    local relaxed = Orchestrator.new({profile = {requiredPrecision = 0, minMarks = 0}})
    expect(relaxed, s, "ScorchHarvest", "collectLineup")
end

do
    local q, s = Orchestrator.new({profile = {minFlameHeat = 2, stackTarget = 200}}), frame()
    s.star = {active = true, stack = 150}
    expect(q, s, "ScorchGrowth", "wait")
    s.star.flameHeat = 1
    expect(q, s, "ScorchGrowth", "collectFlame")
    s.star.flameHeat = 2
    expect(q, s, "ScorchGrowth", "stayCenter")
    s.star.active = false
    expect(q, s, "Refresh", "refresh")
    s.now = 60
    assert(expect(q, s, "Prepare", "collectPrecise").deadline == nil)
    s.bag.percent = 80
    expect(q, s, "Convert", "convert")
    s.bag.percent = nil
    expect(q, s, "Convert", "wait")
    s.bag.percent = 70
    expect(q, s, "Convert", "convert")
end

for key, value in pairs({
    cancelled = true, closed = true, serverStable = false, telemetryConfidence = 0,
    convertRun = true, rbcActive = true, planterOnField = true,
}) do
    local q, s = Orchestrator.new(), frame()
    s.context[key] = value
    s.bag.percent = 100
    expect(q, s, "Abort", "abort")
    expect(q, frame(), "Abort", "wait")
end
for key, value in pairs({field = "Rose Field", characterId = "life-2", pingMs = 251}) do
    local q, s = Orchestrator.new(), frame()
    expect(q, s, "Lineup", "alignXFlame")
    s[key] = value
    expect(q, s, "Abort", "abort")
end

do
    local q, s = Orchestrator.new(), frame(10)
    local start = expect(q, s, "Lineup", "alignXFlame")
    local late = frame(9)
    late.context.closed = true
    assert(expect(q, late, "Lineup", "wait").sequence == start.sequence)
    s.epoch = 2
    local abort = expect(q, s, "Abort", "abort")
    assert(abort.epoch == 1 and abort.observedEpoch == 2 and q.snapshot().epoch == 1)
    expect(q, s, "Abort", "wait")
    assert(not pcall(q.reset, 1))
    q.reset(2)
    local resumed = expect(q, s, "Lineup", "alignXFlame")
    local old = frame(100)
    old.context.convertRun = true
    assert(expect(q, old, "Lineup", "wait").sequence == resumed.sequence)
    assert(q.snapshot().epoch == 2)
    for i = 3, 1002 do q.reset(i) end
    local history = q.snapshot().events
    assert(#history == 32 and history[1].epoch == 971 and history[32].epoch == 1002)
end
for _, profile in ipairs({
    {bagRecoverPercent = 80}, {bagCriticalPercent = 110}, {minConfidence = 2}, {scoreTarget = 0},
    {stackTarget = 251}, {maxPingMs = math.huge}, {minMarks = 2.5}, {preScorchCharge = 31},
}) do
    assert(not pcall(Orchestrator.new, {profile = profile}))
end
print("RedBoostOrchestrator OK")
