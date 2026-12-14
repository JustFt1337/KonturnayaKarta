local Lifecycle = require("../src/Lifecycle")
local Scheduler = require("../src/Scheduler")

-- Composition stays outside the console view.
local function createDemo()
    local queue
    local app = Lifecycle.new(function(add)
        queue = Scheduler.new(8)
        assert(add("scheduler", queue.close))
        local count = 0
        queue.enqueue("count", 1, nil, function()
            count += 1
            if count < 2 then return "Pending" end
            return "Completed", tostring(count)
        end)
        queue.enqueue("expired", 0, 2, function() return "Completed" end)
        queue.enqueue("empty", 0, nil, function() return "Skipped", "empty input" end)
        queue.enqueue("broken", 0, nil, function() error("synthetic failure", 0) end)
        queue.enqueue("waiting", 0, nil, function() return "Pending" end)
    end)
    return {
        start = app.start, stop = app.stop, destroy = app.destroy,
        advance = function(time)
            if app.snapshot().state ~= "Running" then return false end
            queue.tick(time)
            return true
        end,
        read = function() return app.snapshot(), queue and queue.snapshot() end,
    }
end

local demo = createDemo()
local function render()
    local state, queue = demo.read()
    print("run", state.run, state.state, "resources", state.live)
    if queue then
        print("active", #queue.active)
        for _, event in ipairs(queue.log.events) do
            print(event.at, event.name, event.outcome, event.detail or "")
        end
    end
end

assert(demo.start())
render()
for time = 1, 5 do assert(demo.advance(time)) end
assert(demo.stop() and not demo.advance(6))
render()
local state, queue = demo.read()
assert(state.live == 0 and queue.closed and #queue.active == 0)
for _, n in pairs(queue.log.counts) do assert(n == 1) end
assert(demo.start() and demo.advance(1) and demo.destroy())
state, queue = demo.read()
assert(state.run == 2 and state.state == "Destroyed" and state.live == 0)
assert(queue.log.counts.Cancelled == 5 and not demo.advance(2))
render()
