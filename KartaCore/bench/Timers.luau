-- Run the same script with the V0.3 and V0.4 source trees.
local Scheduler = require("../src/Scheduler")
local function done() return "Completed" end
local function median(samples) table.sort(samples) return samples[3] end
local idle, first, progress = {}, {}, {}
for trial=1,6 do
    local q = Scheduler.new(32, {maxJobs=5001, maxSteps=8, maxSeconds=0.002})
    for i=1,5000 do
        assert(q.enqueue(tostring(i), 0, nil, done, {delay=201}))
    end
    local start = os.clock()
    for i=1,200 do assert(q.frame(i)==0) end
    local elapsed = os.clock()-start
    assert(q.enqueue("ready", 2, nil, done))
    start = os.clock()
    local ran = q.frame(201)
    local burst = os.clock()-start
    if trial>1 then
        table.insert(idle, elapsed*1000)
        table.insert(first, burst*1000)
        table.insert(progress, ran)
    end
    q.close()
end
print(string.format("5000 timers: median 200 idle frames %.3f ms, first burst %.3f ms, %d steps",
    median(idle), median(first), median(progress)))
