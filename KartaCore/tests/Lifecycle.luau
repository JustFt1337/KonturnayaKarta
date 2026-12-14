local Lifecycle = require("../src/Lifecycle")
local app, previous, stale
local cleaned = 0
app = Lifecycle.new(function(add, run)
    assert(app.snapshot().state == "Starting" and not app.destroy())
    if previous then
        assert(not previous.finish() and not stale("late", function() end))
    end
    previous = add("session", function()
        assert(app.snapshot().state == "Stopping" and not app.start() and not app.stop())
        cleaned += 1
        if run <= 2 then error("cleanup", 0) end
    end)
    stale = add
    if run == 1 then error("init", 0) end
end)
assert(app.stop())
local ok, why, errors, cause = app.start()
assert(not ok and why == "InitFailed" and cause == "init" and errors[1].message == "cleanup")
assert(app.snapshot().state == "Idle" and app.start() and not app.start())
ok, why, errors = app.stop()
assert(not ok and why == "CleanupFailed" and #errors == 1)
for _ = 1, 1000 do
    assert(app.start() and app.snapshot().live == 1)
    assert(app.stop() and app.stop() and app.snapshot().live == 0)
end
assert(app.start() and app.destroy() and app.destroy() and cleaned == 1003)
assert(not app.stop() and not app.start() and not previous.active())
assert(app.snapshot().state == "Destroyed")
print("Lifecycle OK")
