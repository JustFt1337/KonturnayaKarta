-- Manual Assist only. A recommendation never takes ownership of a farm task.
local Snapshot = require("./RedBoostSnapshot")

local phases = table.freeze({
    "Idle", "Prepare", "PreScorch", "Lineup", "ScorchGrowth", "ScorchHarvest",
    "Convert", "Refresh", "Complete", "Abort",
})

local defaults = table.freeze({
    requiredPrecision = 10,
    minMarks = 3,
    preScorchCharge = 15,
    stackTarget = 150,
    scoreTarget = 6000,
    minFlameHeat = 0,
    bagWarningPercent = 80,
    bagCriticalPercent = 95,
    bagRecoverPercent = 60,
    maxPingMs = 250,
    minConfidence = 0.5,
})

local function mergeProfile(source)
    local p = table.clone(defaults)
    for key, value in pairs(source or {}) do
        assert(defaults[key] ~= nil, "unknown Red Boost setting: " .. tostring(key))
        assert(type(value) == "number" and value >= 0 and value < math.huge, key)
        p[key] = value
    end
    for _, key in ipairs({"requiredPrecision", "minMarks", "preScorchCharge", "stackTarget"}) do
        assert(p[key] % 1 == 0, key)
    end
    assert(p.requiredPrecision <= 10 and p.preScorchCharge <= 30, "invalid preparation gates")
    assert(p.stackTarget >= 1 and p.stackTarget <= 250 and p.scoreTarget > 0, "invalid Scorch targets")
    assert(p.bagRecoverPercent < p.bagWarningPercent and p.bagWarningPercent <= p.bagCriticalPercent
        and p.bagCriticalPercent <= 100, "invalid bag thresholds")
    assert(p.minConfidence <= 1, "invalid confidence")
    return table.freeze(p)
end

local function conflict(s, p)
    local c = s.context
    if c.closed or c.cancelled then return "session closed or cancelled" end
    if c.convertRun then return "Convert owns the farm" end
    if c.rbcActive then return "RBC owns the farm" end
    if c.planterOnField then return "target field has a planter" end
    if c.serverStable == false then return "server is unstable" end
    if s.pingMs and s.pingMs > p.maxPingMs then return "ping exceeds profile limit" end
    if c.telemetryConfidence and c.telemetryConfidence < p.minConfidence then return "low telemetry confidence" end
    return nil
end

local function missing(s)
    local c = s.context
    if not s.field or not s.characterId then return "field or character is unknown" end
    if c.convertRun == nil or c.rbcActive == nil then return "farm ownership is unknown" end
    if c.planterOnField == nil then return "planter state is unknown" end
    if c.serverStable == nil or not s.pingMs then return "server state is unknown" end
    if not c.telemetryConfidence then return "telemetry confidence is unknown" end
    if not s.bag.percent then return "bag state is unknown" end
    return nil
end

-- Re-evaluate the live gates on every observation. An already active star
-- can be observed mid-cycle, with the charge tiles hidden or reset.
local function recommend(s, p)
    local star, targets, precision = s.star, s.targets, s.buffs.precision
    if star.active == nil then return "Prepare", "wait", "Scorch state is unknown" end
    if p.requiredPrecision > 0 then
        if not precision or not precision.stack or precision.stack > 10 then
            return "Prepare", "wait", "Precision is unknown"
        end
        local expired = precision.expiresAt and precision.expiresAt <= s.now
        if expired or precision.stack < p.requiredPrecision then
            return "Prepare", "collectPrecise", "restore Precision", if expired then nil else precision.expiresAt
        end
    end
    if p.minMarks > 0 then
        local phase = if star.active then "ScorchGrowth" else "PreScorch"
        if not targets.marks then return phase, "wait", "local mark coverage is unknown" end
        if targets.marks < p.minMarks then return phase, "collectMark", "restore local mark coverage" end
    end
    if not star.active then
        local charge = star.scorchCharge
        if not charge then return "PreScorch", "wait", "Scorch charge is unknown" end
        if charge < p.preScorchCharge then
            return "PreScorch", "collectRedBoost", "build Pre-Scorch charge"
        end
        -- xflameOffset describes an observed event, not the current aura.
        if star.xflameActive == nil then return "Lineup", "wait", "X-Flame state is unknown" end
        if not star.xflameActive then
            return "Lineup", "alignXFlame", "line up X-Flame with Scorch"
        end
        if charge < 30 then return "Lineup", "collectRedBoost", "finish Scorch charge during X-Flame" end
        return "Lineup", "wait", "await Scorch activation"
    end

    if (star.stack == nil) == (star.score == nil) then
        return "ScorchGrowth", "wait", "missing or ambiguous Scorch units"
    end
    local growing = if star.stack then star.stack < p.stackTarget else star.score < p.scoreTarget
    if growing then
        if p.minFlameHeat > 0 then
            if not star.flameHeat then return "ScorchGrowth", "wait", "Flame Heat is unknown" end
            if star.flameHeat < p.minFlameHeat then return "ScorchGrowth", "collectFlame", "build Flame Heat" end
        end
        return "ScorchGrowth", "stayCenter", "grow Scorch while preserving marks"
    end
    if (targets.smileys or 0) > 0 or (targets.duped or 0) > 0 or (targets.precise or 0) > 0 then
        return "ScorchHarvest", "collectLineup", "high-value targets are visible"
    end
    if not targets.smileys or not targets.duped or not targets.precise then
        return "ScorchHarvest", "wait", "target availability is unknown"
    end
    return "ScorchHarvest", "stayCenter", "hold harvest position"
end

local function new(options)
    local profile = mergeProfile(options and options.profile)
    local phase, sequence, events = "Idle", 0, {}
    local epoch, lastTime, field, characterId, lastReason, wasActive

    local function remember(nextPhase, reason, now)
        if phase == nextPhase and lastReason == reason then return end
        phase, lastReason = nextPhase, reason
        sequence += 1
        table.insert(events, table.freeze({
            id = sequence, phase = phase, reason = reason, at = now, epoch = epoch,
        }))
        if #events > 32 then table.remove(events, 1) end
    end

    local function observe(input)
        local s = Snapshot.new(input)
        local function decision(intent, reason, deadline)
            return table.freeze({
                phase = phase, intent = intent, reason = reason, deadline = deadline,
                confidence = s.context.telemetryConfidence, source = "RedBoostOrchestrator",
                safe = intent ~= "wait" and intent ~= "abort",
                epoch = epoch, observedEpoch = s.epoch, sequence = sequence,
            })
        end
        local function publish(nextPhase, intent, reason, deadline)
            remember(nextPhase, reason, s.now)
            return decision(intent, reason, deadline)
        end

        if not s.now or not s.epoch then return decision("wait", "missing clock or epoch") end
        if epoch and (s.epoch < epoch or (s.epoch == epoch and lastTime and s.now < lastTime)) then
            return decision("wait", "stale observation")
        end
        if phase == "Abort" or phase == "Complete" then return decision("wait", lastReason) end
        if epoch and s.epoch ~= epoch then return publish("Abort", "abort", "farm epoch changed") end
        epoch, lastTime = s.epoch, s.now
        if field and field ~= s.field then return publish("Abort", "abort", "field changed or lost") end
        if characterId and characterId ~= s.characterId then return publish("Abort", "abort", "character changed or lost") end
        local blocked = conflict(s, profile)
        if blocked then return publish("Abort", "abort", blocked) end
        if s.context.completed then return publish("Complete", "wait", "boost completed") end
        field, characterId = s.field, s.characterId
        local unknown = missing(s)
        if unknown then return publish(phase, "wait", unknown) end

        local bag = s.bag
        local deadline = bag.secondsToFull and s.now + bag.secondsToFull
        local ended = wasActive and s.star.active == false
        if s.star.active ~= nil then wasActive = s.star.active end
        if bag.percent >= profile.bagCriticalPercent then
            return publish("Convert", "convert", "prevent a full-bag stall", deadline)
        end
        if phase == "Convert" then
            if bag.percent > profile.bagRecoverPercent then
                return publish("Convert", "convert", "recover bag capacity", deadline)
            end
            return publish("Refresh", "refresh", "bag recovered")
        end
        if ended then return publish("Refresh", "refresh", "Scorch ended") end
        local nextPhase, intent, reason, due = recommend(s, profile)
        if bag.percent >= profile.bagWarningPercent and intent ~= "collectLineup" then
            return publish("Convert", "convert", "bag warning threshold reached", deadline)
        end
        return publish(nextPhase, intent, reason, due)
    end

    -- Bind the next session before accepting any delayed callbacks.
    local function reset(nextEpoch)
        assert(type(nextEpoch) == "number" and nextEpoch >= 0 and nextEpoch % 1 == 0, "expected epoch")
        assert(not epoch or nextEpoch > epoch, "epoch must increase")
        epoch, lastTime, field, characterId, wasActive = nextEpoch, nil, nil, nil, nil
        lastReason = nil
        remember("Idle", "new session", nil)
    end

    local function read()
        return table.freeze({
            phase = phase, epoch = epoch, sequence = sequence, reason = lastReason,
            events = table.freeze(table.clone(events)),
        })
    end

    return table.freeze({observe = observe, reset = reset, snapshot = read, profile = profile})
end

return table.freeze({new = new, phases = phases})
