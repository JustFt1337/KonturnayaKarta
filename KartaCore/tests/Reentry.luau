local Lifecycle = require("../src/Lifecycle")
local Scheduler = require("../src/Scheduler")

for _, mode in ipairs({"stop", "destroy", "throw", "manual", "nested", "cleanup"}) do
    local app, q, inner
    app = Lifecycle.new(function(add, run)
        q = Scheduler.new(4)
        add("q", q.close)
        if run > 1 then return end
        if mode == "cleanup" then add("bad", function() error("bad", 0) end) end
        local function halt()
            if mode == "manual" then q.close() end
            local ok, why = (mode == "destroy" and app.destroy or app.stop)()
            assert(ok == (mode ~= "cleanup"))
            if not ok then assert(why == "CleanupFailed") end
            assert(app.snapshot().state == "Stopping" and app.snapshot().live == 0)
            assert(not app.start() and not app.stop() and not app.destroy())
            assert(not add("late", function() end))
            if mode == "throw" then error("after stop", 0) end
            return "Completed"
        end
        if mode == "nested" then
            inner = Scheduler.new(2)
            add("inner", inner.close)
            inner.enqueue("inner", 0, nil, halt)
        end
        q.enqueue("outer", 0, nil, function()
            if inner then
                assert(inner.tick(0).outcome == "Cancelled" and not app.start())
                return "Pending"
            end
            return halt()
        end)
    end)
    assert(app.start())
    local event = q.tick(0)
    if mode == "throw" then
        assert(event.outcome == "Failed" and event.detail == "after stop")
    else
        assert(event.outcome == "Cancelled", event.detail)
    end
    assert(app.snapshot().run == 1)
    if mode == "destroy" then
        assert(app.snapshot().state == "Destroyed" and not app.start())
    else
        assert(app.snapshot().state == "Idle" and app.start() and app.destroy())
    end
end

local app, lease, saved
app = Lifecycle.new(function(add)
    lease = add("x", function(_, hold)
        saved = hold
        assert(app.stop() and not app.start())
        error("dispose", 0)
    end)
end)
assert(app.start())
local changed, err = lease.cancel()
assert(changed and err == "dispose" and not pcall(saved))
assert(app.snapshot().state == "Idle" and app.start() and app.stop() == false)
print("Reentry OK")
