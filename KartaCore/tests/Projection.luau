-- Contract rehearsal only. No UI, external source, movement or real time.
local Membership = require("../src/Membership")
local Scheduler = require("../src/Scheduler")

local emit
local feed = Membership.new(function(push)
    emit = push
    return function() end
end, function() return {"A", "B"} end)

assert(feed.start())
local q = Scheduler.new(16, {maxJobs = 3, maxSteps = 1})
local hidden, result, reads = {}, {}, 0
local function refresh()
    return q.enqueue("projection", 1, nil, function()
        local snapshot = feed.snapshot()
        reads += 1
        table.clear(result)
        for id in pairs(snapshot.members) do
            if not hidden[id] then result[id] = true end
        end
        return "Completed"
    end, {coalesce = true})
end

assert(refresh())
hidden.A = true
emit("C", true)
for _ = 1, 100 do
    local _, reason = refresh()
    assert(reason == "Coalesced")
end
q.frame(0)
assert(reads == 1 and not result.A and result.B and result.C)
hidden.A = nil
assert(refresh())
q.frame(1)
assert(result.A and feed.snapshot().count == 3)

-- A job may outlive its input session even if the source itself is guarded.
local input = feed.snapshot()
local committed = false
assert(q.enqueue("publish", 1, 5, function()
    local current = feed.snapshot()
    if current.state ~= "Running" or current.run ~= input.run or current.revision ~= input.revision then
        return "Skipped", "stale input"
    end
    committed = true
    return "Completed"
end, {waitFor = "ready", resources = {"view"}}))
assert(feed.stop() and feed.start())
assert(q.signal("ready") == 1)
assert(q.frame(2) == 1)
assert(not committed and q.available() == 3)
local steps = 0
assert(q.enqueue("old", 1, 6, function()
    steps += 1
    return "Pending"
end, {group = "prior", resources = {"view"}}))
q.frame(3)
assert(q.enqueue("new", 1, 6, function()
    committed = true
    return "Completed"
end, {resources = {"view"}}))
assert(q.cancelGroup("prior") == 1)
q.frame(4)
assert(committed and steps == 1 and q.available() == 3)
assert(feed.destroy() and q.close())
print("Projection: coalescing, filter reversal, stale publish and ownership passed")
