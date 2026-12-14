local Registry = require("../src/Registry")
local Lifecycle = require("../src/Lifecycle")
local Diagnostics = require("../src/Diagnostics")
local Scheduler = require("../src/Scheduler")

local function measure(label, n, action)
    local times = {}
    local function batch()
        local start = os.clock()
        for i = 1, n do action(i) end
        return (os.clock() - start) * 1000
    end
    batch()
    for i = 1, 5 do
        collectgarbage("collect")
        times[i] = batch()
    end
    table.sort(times)
    print(string.format("%s n=%d median=%.3f ms range=%.3f..%.3f", label,n,times[3],times[1],times[5]))
end

local function noop() end
local function done() return "Completed" end
local r = Registry.new()
local log = Diagnostics.new(64)
local app = Lifecycle.new(function(add) add("x", noop) end)
local q = Scheduler.new(64)
measure("registry", 50000, function() r.add("x", noop).finish() end)
measure("log", 50000, function(i) log.record("x", "Completed", i) end)
measure("lifecycle", 50000, function() app.start() app.stop() end)
measure("submit+tick", 50000, function() q.enqueue("x", 1, nil, done) q.tick(0) end)
for _, size in ipairs({1, 16, 64}) do
    local busy = Scheduler.new(64)
    for i = 1, size do
        busy.enqueue(tostring(i), 0, nil, function() return "Pending" end)
    end
    measure("pending-"..size, 5000, function() busy.tick(0) end)
end

local function sample(i)
    collectgarbage("collect")
    print("operations", i, "heap KiB", gcinfo())
end
sample(0)
for i = 1, 500000 do
    local name = tostring(i)
    r.add(name, noop).finish()
    q.enqueue(name, 0, nil, done)
    q.tick(i)
    if i % 100000 == 0 then sample(i) end
end
assert(r.snapshot().live == 0 and #q.snapshot().active == 0 and #q.snapshot().log.events == 64)
