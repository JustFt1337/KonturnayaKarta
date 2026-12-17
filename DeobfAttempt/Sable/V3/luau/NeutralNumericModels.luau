-- Pure numeric models over supplied records and coordinates.
local M = {}

-- Rules are already admitted and normalized. Order is part of the contract.
-- Null/unknown resolution is at the caller; this folds only explicit numeric rules.
function M.foldModifiers(rules, base, minimum, maximum)
    local chosen, start = nil, -math.huge
    local offset, scale = 0.0, 1.0
    for _, rule in ipairs(rules) do
        local v = rule.value
        if type(v) == "number" and v == v then
            if rule.op == "set" and (chosen == nil or rule.start > start) then
                chosen, start = v, rule.start
            elseif rule.op == "add" then
                offset = offset + v
            elseif rule.op == "multiply" then
                scale = scale * v
            end
        end
    end
    local result = ((chosen or base) + offset) * scale
    if result ~= result then
        return nil
    end
    if result < minimum then return minimum end
    if result > maximum then return maximum end
    return result
end

-- Stack value before the fold. resolution is an already-observed outcome, not a call.
-- "unattempted" allows stacking; "unchanged" means a preparer ran without a value.
-- A numeric replacement, including NaN, is passed through to the later fold.
function M.normalizeStackValue(raw, op, stacks, constant, increment, anchor, resolution, replacement)
    if resolution == "replace" then
        assert(type(replacement) == "number", "replacement must be a number")
        return replacement
    end
    assert(resolution == "unattempted" or resolution == "unchanged", "unknown preparation outcome")
    if resolution == "unchanged" or constant then return raw end
    if increment ~= nil then return (anchor or raw or 0) + (stacks - 1) * increment end
    if raw ~= nil and stacks > 1 then
        if op == "add" then return stacks * raw end
        if op == "multiply" then return 1 + stacks * (raw - 1) end
    end
    return raw
end

local function blendValue(a, b, t)
    if (a < 0) ~= (b < 0) then
        -- A finite delta can be unrepresentable across opposite extremes.
        return (1 - t) * a + t * b
    end
    return a + (b - a) * t
end

-- Animation envelope on already normalized time. Finite coordinates and controls;
-- the translated output height must be representable.
-- The phase value must be strictly between 0 and 1.
function M.twoPhasePoint(start, target, progress, phase, apex, low, shift, floor)
    local u = math.max(0, math.min(1, progress))
    local x, y, z
    if u < phase then
        local rest = 1 - u / phase
        local blend = 1 - rest * rest
        x = blendValue(start.x, target.x, blend)
        y = blendValue(start.y, apex, blend)
        z = blendValue(start.z, target.z, blend)
    else
        local blend = (u - phase) / (1 - phase)
        x, y, z = target.x, blendValue(apex, low, blend), target.z
    end
    return x, math.max(y - shift, floor), z
end

return M
