local Progress = require("./ElapsedProgress")
local snapshot = Progress.snapshot
local function expect(e, s, n, fraction, completed, remaining)
    local p = assert(snapshot(e, s, n))
    assert(p.fraction == fraction and p.completed == completed and p.total == n and p.remaining == remaining)
end
expect(-2, 4, 3, 0, 0, 14)
expect(0, 4, 3, 0, 0, 12)
expect(3, 4, 3, 0.25, 0, 9)
expect(4, 4, 3, 1 / 3, 1, 8)
expect(12, 4, 3, 1, 3, 0)
expect(13, 4, 3, 1, 3, -1)
assert(snapshot(nil, 4, 3) == nil)
assert(snapshot(1, nil, 3) == nil)
assert(snapshot(1, 4, nil) == nil)
assert(snapshot("12", 4, 3) == nil)
assert(snapshot(2, false, 3) == nil)
assert(snapshot(2, 4, "3") == nil)
assert(snapshot(0 / 0, 4, 3) == nil)
assert(snapshot(0, math.huge, 3) == nil)
assert(snapshot(0, 4, -math.huge) == nil)
assert(snapshot(0, 0, 3) == nil and snapshot(0, -4, 3) == nil)
assert(snapshot(0, 4, 0) == nil and snapshot(0, 4, -1) == nil)
assert(snapshot(0, 4, 3.5) == nil)
assert(snapshot(0, 1, 9007199254740992) == nil)
assert(snapshot(0, 1e308, 2) == nil)
assert(snapshot(-1.7e308, 2e307, 1) == nil)
expect(9007199254740991, 1, 9007199254740991, 1, 9007199254740991, 0)
local duration = 0.1 * 3
expect(duration, 0.1, 3, 1, 3, 0)
local before = assert(snapshot(0.3, 0.1, 3))
assert(before.fraction < 1 and before.completed == 2 and before.remaining > 0)

local ninth = 9 * 0.001
assert(0.009 < ninth)
assert(assert(snapshot(0.009, 0.001, 20)).completed == 8)
assert(assert(snapshot(ninth, 0.001, 20)).completed == 9)
local tiny = 2 ^ -1074
assert(tiny > 0)
assert(assert(snapshot(2 * tiny, tiny, 5)).completed == 2)
local largest = 9007199254740991
assert(assert(snapshot(largest - 1, 1, largest)).completed == largest - 1)

local coincident = (largest - 2) * 0.1
assert(coincident == (largest - 1) * 0.1 and coincident < largest * 0.1)
assert(assert(snapshot(coincident, 0.1, largest)).completed == largest - 1)

local fixtures = 0
for units = 1, 9 do
    for seconds = 1, 8 do
        for elapsed = -3, units * seconds + 5 do
            local known = 0
            for i = 1, units do
                if elapsed >= i * seconds then known = known + 1 end
            end
            local p = assert(snapshot(elapsed, seconds, units))
            assert(p.completed == known and p.total == units)
            assert(p.remaining == units * seconds - elapsed and p.fraction >= 0 and p.fraction <= 1)
            assert((p.fraction == 1) == (elapsed >= units * seconds))
            fixtures = fixtures + 1
        end
    end
end
print("ElapsedProgress: 31 directed cases and " .. fixtures .. " exhaustive integer schedules")
