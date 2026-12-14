local Scheduler = require("../src/Scheduler")
local q = Scheduler.new(10)
local calls = {}
local function flaky(t, _, _, ctx)
    table.insert(calls, {t, ctx.execution.seen, ctx.registration.last})
    ctx.execution.seen, ctx.registration.last = true, t
    if t ~= 4 then error("broken", 0) end
    return "Completed"
end
local off = q.enqueue("flaky", 1, nil, flaky,
    {interval=1, retryDelay=2, maxRetries=2, resources={"db"}, context=true})
for i=0,10 do
    q.frame(i)
    assert(not q.snapshot().owners.db)
end
local snap = q.snapshot()
assert(#calls==6 and snap.size==0 and not off())
for i,t in ipairs({0,2,4,5,7,9}) do
    assert(calls[i][1]==t and not calls[i][2] and calls[i][3]==(calls[i-1] or {})[1])
end
assert(snap.metrics.retries==4 and snap.metrics.exhausted==1 and snap.metrics.lastExhausted=="flaky")
assert(q.enqueue("flaky", 1, nil, function() return "Completed" end))
assert(q.frame(11)==1 and q.snapshot().size==0)
q.enqueue("off", 0, nil, error, {interval=1, maxRetries=0})
assert(q.frame(11)==1 and q.snapshot().size==0)
q.enqueue("limited", 0, 12, error, {maxRetries=1, retryDelay=3})
q.frame(11)
assert(q.frame(12)==0 and q.snapshot().log.counts.Timeout==1)
q.enqueue("default", 1, nil, error, {interval=1})
for i=13,18 do q.frame(i) end
assert(q.snapshot().size==0 and q.snapshot().metrics.exhausted==3)
print("Retries: delay, cap, reset, deadline and manual recovery OK")
