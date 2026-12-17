-- Pure binary64 progress. Nil is unavailable or invalid; no clocks or time-grid snapping.
local M = {}
local MAX_UNITS = 9007199254740991
local function finite(x)
    return type(x) == "number" and x > -math.huge and x < math.huge
end

function M.snapshot(elapsed, secondsPerUnit, totalUnits)
    if not finite(elapsed) or not finite(secondsPerUnit) or secondsPerUnit <= 0
        or not finite(totalUnits) or totalUnits < 1 or totalUnits > MAX_UNITS
        or totalUnits ~= math.floor(totalUnits) then
        return nil
    end
    elapsed = 0.0 + elapsed
    local duration = secondsPerUnit * (0.0 + totalUnits)
    local remaining = duration - elapsed
    if not finite(duration) or not finite(remaining) then return nil end
    local fraction, completed = 0, 0
    if elapsed >= duration then
        fraction, completed = 1, totalUnits
    elseif elapsed > 0 then
        fraction = elapsed / duration
        -- Match the same computed thresholds used for total duration.
        -- Dividing first can round up to a unit whose threshold is still ahead.
        local lo, hi = 0, totalUnits
        while hi - lo > 1 do
            local mid = lo + math.floor((hi - lo) / 2)
            if secondsPerUnit * (0.0 + mid) <= elapsed then
                lo = mid
            else
                hi = mid
            end
        end
        completed = lo
    end
    return { fraction = fraction, completed = completed, total = totalUnits, remaining = remaining }
end
return M
