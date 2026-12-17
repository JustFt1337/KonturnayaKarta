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

-- Animation envelope on already normalized time. Coordinates and controls finite.
-- The phase value must be strictly between 0 and 1.
function M.twoPhasePoint(start, target, progress, phase, apex, low, shift, floor)
    local u = math.max(0, math.min(1, progress))
    local x, y, z
    if u < phase then
        local rest = 1 - u / phase
        local blend = 1 - rest * rest
        x = start.x + (target.x - start.x) * blend
        y = start.y + (apex - start.y) * blend
        z = start.z + (target.z - start.z) * blend
    else
        local blend = (u - phase) / (1 - phase)
        x, y, z = target.x, apex + (low - apex) * blend, target.z
    end
    return x, math.max(y - shift, floor), z
end

return M
