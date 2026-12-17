if package then package.path = "./?.luau;" .. package.path end
local G = require("./NeutralGeometryModels")

local function box(lo, hi)
    return { minX = 0, maxX = 1, minZ = 0, maxZ = 1, minY = lo, maxY = hi }
end
local high, low, tied = box(10, 12), box(8, 10), box(8, 11)
assert(G.firstLowestBox({high, low, tied}, 1, 0, 10, 10) == 2) -- closed boundaries and first tie
assert(G.firstLowestBox({high, low, tied}, 1, 0, 12, 12) == 1)
assert(G.firstLowestBox({high, low}, 1.1, 0, 10, 10) == nil)
assert(G.firstLowestBox({}, 0, 0, 0, 0) == nil)

local function disk(x, z, r)
    return { x = x, z = z, r = r }
end
local options = {disk(2, 1, 1), disk(1, 0, 1), disk(4, -0.5, 1), disk(4, 0.5, 1)}
local index, projection, lateral = G.firstForwardDisk(options, 1, 0, 10)
assert(index == 3 and projection == 4 and lateral == -0.5) -- tangent/on-origin excluded, first tie
assert(G.firstForwardDisk({disk(11, 0, 1)}, 1, 0, 10) == nil) -- strict lookahead end
assert(G.firstForwardDisk({disk(10.9, 0.9, 1)}, 1, 0, 10) == 1)
assert((10.9 - 10)^2 + (0.9)^2 > 1) -- accepted by strip, misses finite segment
assert(G.firstForwardDisk({disk(-3, 0, 1)}, 1, 0, 10) == nil)
for _, s in ipairs({1e-200, 1, 1e200}) do
    assert(G.firstForwardDisk({disk(2 * s, 0, s)}, 1, 0, 2 * s) == 1)
    assert(G.firstForwardDisk({disk(s, 0, s)}, 1, 0, 2 * s) == nil)
end
print("14 neutral geometry cases passed")
