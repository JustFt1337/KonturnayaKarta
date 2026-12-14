local Scheduler = require("../src/Scheduler")
local function complete() return "Completed" end
local function replay()
    local s = Scheduler.new(20)
    local old = s.enqueue("a", 0, nil, complete)
    assert(not s.enqueue("a", 9, nil, complete))
    assert(old() and not old())
    s.enqueue("a", 0, nil, complete)
    assert(not old())
    s.enqueue("expired", -1, 2, function() error("must not run") end)
    local n = 0
    s.enqueue("repeat", 2, nil, function(now)
        n += 1
        if n == 1 then return "Pending" end
        assert(now == 3)
        return "Skipped", "empty"
    end)
    local stop
    stop = s.enqueue("self", 2, nil, function(_, cancelled)
        local _, why = s.tick(99)
        assert(why == "Busy" and s.snapshot().running == "self")
        assert(not cancelled() and stop() and cancelled() and not stop())
        return "Completed"
    end)
    local _, why = s.tick(1)
    assert(why == "Pending")
    assert(s.tick(2).outcome == "Cancelled")
    assert(s.tick(3).detail == "empty")
    assert(s.tick(4).name == "a")
    assert(not pcall(s.tick, 3))
    s.enqueue("throw", 1, nil, function() error("return", 0) end)
    s.enqueue("invalid", 1, nil, function() return true end)
    s.enqueue("ok", 1, nil, complete)
    assert(s.tick(5).detail == "return")
    assert(s.tick(5).outcome == "Failed")
    assert(s.tick(6).outcome == "Completed")
    local results = {}
    for _, event in ipairs(s.snapshot().log.events) do
        table.insert(results, event.name .. "/" .. event.outcome)
    end
    return table.concat(results, " ")
end
local expected = "a/Cancelled expired/Timeout self/Cancelled repeat/Skipped a/Completed throw/Failed invalid/Failed ok/Completed"
assert(replay() == expected and replay() == expected)

local s = Scheduler.new(4)
for i = 1, 50000 do
    s.enqueue("work", 1, nil, complete)
    assert(s.tick(i).outcome == "Completed")
end
local snap = s.snapshot()
assert(#snap.active == 0 and #snap.log.events == 4 and snap.log.total == 50000)
s.enqueue("end", 2, nil, function()
    assert(s.close())
    error("during close", 0)
end)
s.enqueue("other", 0, nil, complete)
assert(s.tick(50001).detail == "during close")
assert(not s.close() and not s.enqueue("x", 1, nil, complete) and not s.tick(50002))
assert(#s.snapshot().active == 0 and s.snapshot().log.counts.Cancelled == 1)
print("Scheduler OK")
