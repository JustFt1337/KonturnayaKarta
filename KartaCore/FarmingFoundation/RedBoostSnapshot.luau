-- Pure input boundary for Red Boost policy.
-- This module copies only the fields the policy is allowed to read. It does
-- not touch Roblox Instances, services, tasks, files, or network APIs.

local function finite(value)
    return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function number(value, minimum, maximum)
    if not finite(value) then return nil end
    if minimum and value < minimum then return nil end
    if maximum and value > maximum then return nil end
    return value
end

local function integer(value, minimum, maximum)
    value = number(value, minimum, maximum)
    if value == nil or value % 1 ~= 0 then return nil end
    return value
end

local function stringValue(value)
    return type(value) == "string" and value:find("%S") and value or nil
end

local function booleanValue(value)
    if type(value) == "boolean" then return value end
    return nil
end

local function copyBuff(value)
    if type(value) ~= "table" then return nil end
    return table.freeze({
        stack = integer(value.stack, 0),
        expiresAt = number(value.expiresAt, 0),
        source = stringValue(value.source),
    })
end

local function copyBuffs(value)
    value = type(value) == "table" and value or {}
    local result = {}
    for _, name in ipairs({
        "precision", "redBoost", "fieldBoost", "winds", "stickerStack", "smoothie", "glitter",
    }) do
        result[name] = copyBuff(value[name])
    end
    return table.freeze(result)
end

local function copyCounts(value, names)
    value = type(value) == "table" and value or {}
    local result = {}
    for _, name in ipairs(names) do
        result[name] = integer(value[name], 0)
    end
    return table.freeze(result)
end

local function copyContext(value)
    value = type(value) == "table" and value or {}
    return table.freeze({
        planterOnField = booleanValue(value.planterOnField),
        convertRun = booleanValue(value.convertRun),
        rbcActive = booleanValue(value.rbcActive),
        serverStable = booleanValue(value.serverStable),
        cancelled = booleanValue(value.cancelled),
        closed = booleanValue(value.closed),
        completed = booleanValue(value.completed),
        telemetryConfidence = number(value.telemetryConfidence, 0, 1),
    })
end

local function new(input)
    assert(type(input) == "table", "RedBoostSnapshot.new expects a table")
    local bag = type(input.bag) == "table" and input.bag or {}
    local star = type(input.star) == "table" and input.star or {}
    return table.freeze({
        version = 1,
        now = number(input.now, 0),
        epoch = integer(input.epoch, 0),
        field = stringValue(input.field),
        characterId = stringValue(input.characterId),
        pingMs = number(input.pingMs, 0),
        bag = table.freeze({
            pollen = number(bag.pollen, 0),
            capacity = number(bag.capacity, 0),
            percent = number(bag.percent, 0),
            secondsToFull = number(bag.secondsToFull, 0),
        }),
        buffs = copyBuffs(input.buffs),
        targets = copyCounts(input.targets, {"precise", "marks", "duped", "smileys", "blooms"}),
        star = table.freeze({
            active = booleanValue(star.active),
            phase = stringValue(star.phase),
            xCharge = integer(star.xCharge, 0, 25),
            scorchCharge = integer(star.scorchCharge, 0, 30),
            -- A live xN reading and a confirmed numeric score have different units.
            stack = integer(star.stack, 1, 250),
            score = number(star.score, 0),
            flameHeat = number(star.flameHeat, 0),
            xflameOffset = finite(star.xflameOffset) and star.xflameOffset or nil,
            xflameActive = booleanValue(star.xflameActive),
            darkFlameAge = number(star.darkFlameAge, 0),
        }),
        consumables = copyCounts(input.consumables, {"glitter", "smoothie", "loadedDice", "jellyBeans", "stingers", "coconuts"}),
        context = copyContext(input.context),
    })
end

return table.freeze({new = new})
