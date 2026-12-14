local Lifecycle = require("../src/Lifecycle")
local Scheduler = require("../src/Scheduler")
local app, queue, late, cancel
local hits = 0
app = Lifecycle.new(function(add, run)
    queue = Scheduler.new(3)
    add("queue", queue.close)
    local signal = add("signal", function() end)
    late = function()
        if signal.finish() then hits += 1 end
    end
    cancel = queue.enqueue("worker", 1, 10, function()
        if run == 2 then assert(app.stop()) end
        return "Pending"
    end)
end)
assert(app.start())
local stale, oldCancel, oldQueue = late, cancel, queue
assert(app.stop() and app.start())
stale()
assert(hits == 0 and not oldCancel() and not oldQueue.tick(1))
assert(queue.tick(1).outcome == "Cancelled")
assert(app.snapshot().state == "Idle" and #queue.snapshot().active == 0)
late()
assert(hits == 0 and app.start())
late()
late()
assert(hits == 1 and app.snapshot().live == 1)
for time = 1, 10 do queue.tick(time) end
assert(queue.snapshot().log.counts.Timeout == 1 and app.destroy())
print("Integration OK")
