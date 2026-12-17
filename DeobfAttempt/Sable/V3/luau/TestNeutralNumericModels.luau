if package then package.path = "./?.luau;" .. package.path end
local M = require("./NeutralNumericModels")
local function r(op, value, start)
    return { op = op, value = value, start = start }
end
local fold = M.foldModifiers
assert(fold({r("set", 0, 5), r("set", 9, 5), r("add", 3), r("multiply", 2)}, 20, -40, 100) == 6)
assert(fold({r("set", 0, 5), r("set", 9, 6), r("add", 3), r("multiply", 2)}, 20, -40, 100) == 24)
assert(fold({r("add", math.huge)}, 20, -40, 100) == 100)
assert(fold({r("add", 0/0), r("add", 3)}, 20, -40, 100) == 23)
assert(fold({r("multiply", 1e308), r("multiply", 1e308), r("multiply", 0)}, 20, -40, 100) == nil)
assert(fold({r("multiply", 0), r("multiply", 1e308), r("multiply", 1e308)}, 20, -40, 100) == 0)

local function expect(at, x, y, z, fromY)
    local a, b, c = M.twoPhasePoint({x=0,y=fromY or 4,z=0}, {x=4,z=2}, at, 0.25, 9, -3, 2, 1)
    assert(math.abs(a-x)<1e-10 and math.abs(b-y)<1e-10 and math.abs(c-z)<1e-10)
end
expect(-1, 0, 2, 0)
expect(0.125, 3, 5.75, 1.5)
expect(0.25, 4, 7, 2)
expect(0.5, 4, 3, 2)
expect(0.8, 4, 1, 2)
expect(2, 4, 1, 2)
expect(0.125, 3, 7.5, 1.5, 11)
print("13 neutral numeric cases passed")
