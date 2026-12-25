local realtype = type
local V = {}
V.__index = function(self, k)
    if k == "Magnitude" then
        return math.sqrt((self.X or 0) ^ 2 + (self.Y or 0) ^ 2 + (self.Z or 0) ^ 2)
    end
    return rawget(self, k)
end
V.__sub = function(a, b)
    return setmetatable({X = a.X - b.X, Y = a.Y - b.Y, Z = a.Z - b.Z}, V)
end
V.__add = function(a, b)
    return setmetatable({X = a.X + b.X, Y = a.Y + b.Y, Z = a.Z + b.Z}, V)
end
local function vec(x, y, z)
    return setmetatable({X = x or 0, Y = y or 0, Z = z or 0}, V)
end
local Vector3 = {new = function(x, y, z) return vec(x, y, z) end}
local C = {}
C.__index = C
local function cframe(a, b, c)
    local p
    if realtype(a) == "table" then p = vec(a.X, a.Y, a.Z) else p = vec(a, b, c) end
    return setmetatable({Position = p}, C)
end
local CFrame = {new = cframe}
local function typeof(v)
    if realtype(v) == "table" and getmetatable(v) == V then return "Vector3" end
    return realtype(v)
end

local now = 0
local os = {clock = function() return now end}
local task = {delay = function() end}
local Enum = {HumanoidStateType = {Jumping = "Jumping"}}
local hooks = {}
local function signal(name)
    return {Connect = function(self, fn)
        hooks[name] = fn
        return {Disconnect = function() end}
    end}
end
local RunService = {Heartbeat = signal("heartbeat"), Stepped = signal("stepped"), RenderStepped = signal("render")}
local connections = {Add = function(self, key, conn) return conn end}
local threads = {Get = function(self, name) return true end}
local state = {stop = false, stopdig = false, walkVersion = 0}
local cfg = {detected = {hubfield = true}, autofarm = {enabled = true}}
local gameApi = {LocalCollect = function() end}
local secureCall = function(fn, ...) return fn(...) end
local collectTarget = function(options) return false end
local originalGoToFieldCalls = 0
local originalFarmStepCalls = 0
local goToField = function(...) originalGoToFieldCalls += 1 end
local farmStep = function(...) originalFarmStepCalls += 1 end
local walkTo = function(...) end
local goTo = function(...) end
local tweenTo = function(...) end

local HUB_FIELD_NAME = "Hub Field"
local zone = {Name = HUB_FIELD_NAME, Position = vec(0, 0.565756321, -10000)}
local flowerZoneFolder = {}
function flowerZoneFolder:FindFirstChild(name)
    if name == HUB_FIELD_NAME then return zone end
end
zone.Parent = flowerZoneFolder
local flowerItems = {}
local function makeFlower(name, x, y, z)
    return {Name = name, Position = vec(x, y, z), Parent = nil, IsA = function(self, class) return class == "BasePart" end}
end
local flowers = {items = flowerItems}
function flowers:GetChildren() return self.items end
flowers.ChildAdded = {Connect = function(self, fn) return {Disconnect = function() end} end}
local f1 = makeFlower("FP19-15-15", 0, 2, -10000)
local f2 = makeFlower("FP19-16-15", 6, 2, -10000)
f1.Parent, f2.Parent = flowers, flowers
flowerItems[1], flowerItems[2] = f1, f2
local workspace = {FlowerZones = flowerZoneFolder, Flowers = flowers}
function workspace:FindFirstChild(name)
    if name == "Flowers" then return flowers end
    if name == "FlowerZones" then return flowerZoneFolder end
end
local currentFieldName = HUB_FIELD_NAME
local currentField = zone
local root = setmetatable({Position = vec(0, 0, 0)}, {
    __index = function(t, k) if k == "CFrame" then return rawget(t, "_cf") end return rawget(t, k) end,
    __newindex = function(t, k, v)
        if k == "CFrame" then rawset(t, "_cf", v); rawset(t, "Position", v.Position)
        else rawset(t, k, v) end
    end,
})
local hum = {WalkToPoint = vec(0, 0, 0), Jump = false}
function hum:ChangeState(value) self.state = value end
local getRootPart = function() return root end
local getHumanoid = function() return hum end
local collectCalls = 0
gameApi.LocalCollect = function() collectCalls += 1 end
-- INSERT HUB FIELD ADAPTER

assert(hubActive() == true, "hub should be active")
state.combatRun = {}
assert(not hubActive(), "combat owns movement")
state.combatRun, state.farmPass = nil, {task="Toys"}
assert(not hubActive(), "toy rewards own movement")
state.farmPass = nil
goToField()
assert(hubField.target ~= nil and hubField.flower ~= nil, "goToField must pick a flower")
assert((root.Position - hubField.target.Position).Magnitude < 0.01, "root must be at the picked flower")
assert(originalGoToFieldCalls == 0, "original goToField must not run for Hub")
assert(state.hubActive() == true)

-- Direct Humanoid:MoveTo used by tokens/objects is adopted through WalkToPoint.
hum.WalkToPoint = vec(20, 4, -10000)
hooks.render()
assert(hubField.manual == true, "WalkToPoint must become a manual target")
assert((root.Position - vec(20, 6, -10000)).Magnitude < 0.01, "manual target must teleport")
farmStep({})
assert(hubField.manual == false, "farmStep must return to a flower after a main target")

walkTo(vec(1, 2, 3))
assert(hubField.manual and (root.Position - vec(1, 4, 3)).Magnitude < 0.01, "walkTo wrapper")
farmStep({})
goTo(vec(2, 2, 2))
assert(hubField.manual and (root.Position - vec(2, 4, 2)).Magnitude < 0.01, "goTo wrapper")
farmStep({})
tweenTo(vec(3, 2, 3))
assert(hubField.manual and (root.Position - vec(3, 4, 3)).Magnitude < 0.01, "tweenTo wrapper")
farmStep({})

cfg.detected.hubfield = false
goToField()
assert(originalGoToFieldCalls == 1, "disabled toggle must pass through")
cfg.detected.hubfield = true

-- Simulate the server spawn snap, then a calibrated dig window.
now = 100
hubField.lastSwitch = 100
hubField.lastTargetChange = 100
hubField.lastDig = 0
hubField.lastSnap = 100
hubField.manual = false
goToField()
now = 100.5
root.Position = vec(-114, 8, 272)
hooks.heartbeat()
assert(hubField.lastSnap == 100.5, "spawn snap must be detected")
assert((root.Position - hubField.target.Position).Magnitude < 0.01, "snap must be hidden")
local before = collectCalls
now = 100.66
hooks.heartbeat()
assert(collectCalls == before + 1, "ToolCollect must run in the calibrated window")
local after = collectCalls
now = 100.70
hooks.heartbeat()
assert(collectCalls == after, "ToolCollect must not run outside the window")

print("HUB_FIELD_ADAPTER_TEST_OK")
