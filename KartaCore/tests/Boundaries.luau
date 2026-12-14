local Registry = require("../src/Registry")
local Lifecycle = require("../src/Lifecycle")
local Diagnostics = require("../src/Diagnostics")
local Scheduler = require("../src/Scheduler")
local function noop() end
local odd = setmetatable({}, {__tostring=function() error("unsafe") end})
local log = Diagnostics.new(1)
local q = Scheduler.new(4)
local r = Registry.new()
for _, n in ipairs({0/0, math.huge, -math.huge, false, "1"}) do
    assert(not pcall(Diagnostics.new, n))
    assert(not pcall(log.record, "n", "Failed", n))
    assert(not pcall(q.enqueue, "n", n, nil, noop))
    assert(not pcall(q.enqueue, "n", 0, n, noop))
    assert(not pcall(q.tick, n))
end
assert(not pcall(Diagnostics.new, 0.5) and not pcall(Diagnostics.new, -1))
assert(not pcall(q.tick, -1) and not pcall(q.enqueue, "", 1, nil, noop))
assert(not pcall(r.add, "", noop) and not pcall(r.add, "k", 123))
assert(not pcall(log.record, "n", "Completed", 1, odd) and log.snapshot().total == 0)
assert(log.record("n", "Completed", 0).id == 1)
assert(log.record("n", "Failed", 0).id == 2 and log.snapshot().events[1].id == 2)

local nextLease
local old = r.add("same", function()
    nextLease = assert(r.add("same", function() error(odd) end))
    error("outer", 0)
end)
local _, detail = old.cancel()
assert(detail == "outer" and not old.finish() and nextLease.active())
assert(r.snapshot().live == 1 and r.snapshot().failures == 1)
assert(r.close()[1].message == "non-string cleanup error" and r.snapshot().failures == 2)

q.enqueue("expired", 9, 0, noop)
q.enqueue("mutate", 3, nil, function()
    assert(q.enqueue("expired", 20, nil, function() error(odd) end))
    assert(not q.enqueue("mutate", 0, nil, noop))
    return "Pending", "bad"
end)
local s = q.snapshot()
table.clear(s.active)
s.closed = true
assert(#q.snapshot().active == 2 and not q.snapshot().closed)
assert(q.tick(0).detail == "invalid step result")
assert(q.tick(0).detail == "non-string exception")
assert(q.snapshot().log.counts.Timeout == 1 and q.snapshot().log.counts.Failed == 2)

local cleaned = 0
local app = Lifecycle.new(function(add, run)
    add("a", function() cleaned += 1 end)
    add("b", function() if run % 5 == 0 then error(odd) end end)
    if run % 3 == 0 then error(odd) end
end)
for i = 1, 12000 do
    local ok, why, errors, err = app.start()
    if i % 3 == 0 then
        assert(not ok and why == "InitFailed" and err == odd)
        assert(#errors == (i % 5 == 0 and 1 or 0))
    else
        assert(ok)
        local stopped, reason = app.stop()
        assert(stopped == (i % 5 ~= 0))
        if not stopped then assert(reason == "CleanupFailed") end
    end
    assert(cleaned == i and app.snapshot().state == "Idle" and app.snapshot().live == 0)
end
assert(app.destroy())
print("Boundaries OK")
