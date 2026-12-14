local Scheduler = require("../src/Scheduler")
local function done() return "Completed" end
local clock = 0
local q = Scheduler.new(6, {maxJobs=3, maxSteps=2, maxSeconds=0.005, clock=function() return clock end})
local calls = 0
local function slow()
    calls += 1
    clock += 0.006
    return "Completed"
end
local token = assert(q.enqueue("one", 3, nil, slow, {delay=1, group="test", coalesce=true}))
for i=1,100 do
    local h, reason = q.enqueue("one", 0, nil, done, {group="test", coalesce=true})
    assert(h == token and reason == "Coalesced")
end
assert(q.frame(0.5) == 0)
assert(q.enqueue("two", 2, nil, done))
assert(q.enqueue("three", 1, nil, done))
local h, why = q.enqueue("four", 1, nil, done)
assert(not h and why == "Full")
local count, limit = q.frame(1.25)
assert(count == 1 and limit == "Time" and calls == 1)
local event = q.snapshot().log.events[1]
assert(event.waitTime == 0.25 and event.duration == 0.006)
assert(not token() and q.frame(2) == 2 and q.snapshot().size == 0)
assert(q.snapshot().metrics.coalesced == 100 and q.snapshot().metrics.rejected == 1)

local n = 0
local periodic = q.enqueue("periodic", 2, nil, function()
    n += 1
    if n == 1 then error("temporary", 0) end
    return "Completed"
end, {delay=1, interval=1, group="page"})
assert(q.frame(2.9) == 0 and q.frame(3) == 1 and q.frame(12) == 1 and q.frame(12) == 0)
assert(n == 2 and q.snapshot().log.counts.Failed == 1)
assert(q.cancelGroup("page", "Hidden") == 1 and not periodic())
assert(q.snapshot().log.events[6].detail == "Hidden")
assert(q.enqueue("periodic", 2, 14, error, {delay=8}))
assert(q.frame(14) == 0 and q.snapshot().log.counts.Timeout == 1)

local fair = Scheduler.new(8, {maxSteps=1, fairEvery=4})
local seen = {}
for i=1,100 do
    fair.enqueue("low"..i, -1e9, nil, function(t) table.insert(seen, t) return "Completed" end)
end
for i=1,400 do
    assert(fair.enqueue("high"..i, 1e9, nil, done))
    assert(fair.frame(i) == 1)
end
assert(#seen == 100 and seen[100] == 400)
assert(fair.snapshot().metrics.stepStops == 400)
fair.close()

local many = Scheduler.new(10, {maxJobs=5000, maxSteps=32})
for i=1,5000 do
    assert(many.enqueue("item"..i, i%9, nil, done, {group=i%2==0 and "even" or "odd"}))
end
assert(many.cancelGroup("even") == 2500 and many.cancelGroup("even") == 0)
local steps = 0
for i=1,79 do
    local ran = many.frame(i)
    assert(ran <= 32)
    steps += ran
end
local snap = many.snapshot()
assert(steps == 2500 and snap.size == 0 and #snap.active == 0)
assert(snap.log.total == 5000 and #snap.log.events == 10 and snap.metrics.peak == 5000)

local nested = Scheduler.new(4, {fairEvery=1})
local old
nested.enqueue("parent", 1, nil, function()
    assert(not nested.frame(1))
    assert(old())
    assert(nested.enqueue("child", 2, nil, done))
    return "Pending"
end)
old = nested.enqueue("child", 2, nil, error)
assert(nested.frame(1) == 1 and nested.snapshot().size == 2)
assert(nested.cancelGroup("absent") == 0)
nested.close()
print("Frame: fairness, time, admission, periodic failure, cancellation and 5000 jobs OK")

local cost, units, poll = 0, 0, nil
local bounded = Scheduler.new(6, {maxSeconds=3, clock=function() return cost end})
bounded.enqueue("chunk", 1, 10, function(_, _, shouldYield)
    poll = shouldYield
    while units < 8 do
        if shouldYield() then return "Pending" end
        units += 1
        cost += 1
    end
    return "Completed"
end)
assert(bounded.frame(1) == 1 and units == 3 and poll())
assert(bounded.frame(2) == 1 and units == 6 and poll())
assert(bounded.frame(3) == 1 and units == 8 and poll())
assert(bounded.snapshot().metrics.overruns == 0)
bounded.enqueue("uncooperative", 2, nil, function() cost += 5 return "Completed" end)
bounded.enqueue("late", 1, 5, error)
assert(bounded.frame(4) == 1 and bounded.snapshot().metrics.overruns == 1)
assert(bounded.frame(5) == 0 and bounded.snapshot().log.counts.Timeout == 1)
print("Frame: cooperative chunks and synchronous overrun OK")
