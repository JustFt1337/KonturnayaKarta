local Scheduler = require("../src/Scheduler")
local Registry = require("../src/Registry")
local weak = setmetatable({}, {__mode = "v"})
local function probe()
    local marker = {}
    weak[1] = marker
    local q = Scheduler.new(2)
    local poll
    q.enqueue("one", 0, nil, function(_, cancelled)
        poll = cancelled
        return "Completed", marker.text
    end)
    assert(q.tick(1).outcome == "Completed")
    return poll
end
local function registry()
    local marker = {}
    weak[2] = marker
    local r = Registry.new()
    local lease = r.add("old", function() end)
    assert(lease.finish())
    r.add("other", function() return marker end)
    return lease
end
local function scheduler()
    local marker = {}
    weak[3] = marker
    local q = Scheduler.new(1)
    local old = q.enqueue("old", 0, nil, function() return "Completed" end)
    q.tick(1)
    q.enqueue("other", 0, nil, function() return marker end)
    return old
end
local poll, lease, cancel = probe(), registry(), scheduler()
collectgarbage("collect")
collectgarbage("collect")
assert(weak[1] == nil, "poll retained completed step")
assert(weak[2] == nil, "lease retained sibling")
assert(weak[3] == nil, "cancel retained sibling")
assert(not poll() and not lease.active() and not cancel())
print("Retention OK")
