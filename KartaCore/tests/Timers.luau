local Scheduler = require("../src/Scheduler")
local q = Scheduler.new(6, {maxTimers=4, maxSteps=1})
local fired = 0
for i = 1, 2000 do
    assert(q.enqueue("timer"..i, 0, nil, function() fired += 1 return "Completed" end, {delay=1}))
    assert(q.enqueue("deadline"..i, 2, 1, error, {delay=2}))
end
local seen = 0
q.enqueue("ready", 5, nil, function() seen += 1 return "Completed" end)
assert(q.frame(1) == 1 and seen == 1)
assert(q.snapshot().metrics.serviced == 4 and q.snapshot().metrics.timerStops == 1)
for _ = 1, 2000 do q.frame(1) end
local snapshot = q.snapshot()
assert(snapshot.size == 0 and snapshot.log.counts.Timeout == 2000 and fired == 2000)
local time = 0
local timed = Scheduler.new(5, {maxSeconds=1, clock=function() time += 0.1 return time end})
for i=1,100 do timed.enqueue(tostring(i), 0, nil, function() return "Completed" end, {delay=1}) end
assert(timed.frame(1) > 0 and timed.snapshot().metrics.serviced < 10)
print("Timers: bounded expiry, admission and ready progress OK")
