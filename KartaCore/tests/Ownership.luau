local Lifecycle = require("../src/Lifecycle")
local Scheduler = require("../src/Scheduler")
local app, queue, stale, inside
local function done() return "Completed" end
app = Lifecycle.new(function(add, generation)
    queue = Scheduler.new(6)
    assert(add("queue", queue.close))
    if generation == 1 then
        stale = assert(queue.enqueue("writer", 0, nil, function(_, cancelled)
            local success = app.stop()
            inside = success and cancelled() and app.snapshot().state == "Stopping"
                and queue.snapshot().owners.file == "writer" and not app.start()
            return "Completed"
        end, {resources={"file","log"}}))
        assert(queue.enqueue("waiting", 10, nil, error, {resources={"log"}}))
        assert(queue.enqueue("event", 10, nil, error, {waitFor="signal"}))
    else
        assert(queue.enqueue("writer", 1, nil, done, {resources={"file","log"}}))
    end
end)
assert(app.start())
local old = queue
assert(queue.frame(1)==1 and inside)
assert(app.snapshot().state=="Idle" and not next(queue.snapshot().owners))
assert(queue.snapshot().log.counts.Cancelled==3)
assert(app.start() and not stale() and old.signal("signal")==0)
assert(queue.snapshot().owners.file=="writer" and queue.frame(1)==1)
assert(app.destroy() and app.snapshot().live==0)

local q = Scheduler.new(8)
local fired = 0
for i=1,20 do
    assert(q.enqueue("item"..i, i, nil, function()
        fired += 1
        return "Completed"
    end, {resources={"file"}, waitFor="start"}))
end
assert(q.frame(100)==0 and q.signal("start")==20)
assert(q.snapshot().owners.file=="item1")
for _=1,3 do q.frame(101) end
assert(fired==20 and q.snapshot().size==0)
assert(q.enqueue("early", 0, nil, function()
    q.signal("next")
    return "Completed"
end))
assert(q.enqueue("listener", 0, nil, done, {waitFor="next"}))
assert(q.frame(102)==1 and q.frame(103)==1)
print("Ownership: stop inside owner, stale run and event handoff OK")
