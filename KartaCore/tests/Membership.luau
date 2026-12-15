local Membership = require("../src/Membership")
local Scheduler = require("../src/Scheduler")
local send, failRead, failClose
local active = 0
local a, b = {}, {}
local seed = {a}
local tracker = Membership.new(function(emit)
    send = emit
    active += 1
    emit(seed[1], true)
    return function()
        active -= 1
        emit(b, true) -- synchronous event during close
        if failClose then error("disconnect") end
    end
end, function()
    if failRead then error("snapshot") end
    return seed
end)

assert(tracker.start())
assert(not tracker.start() and active == 1)
local initial = tracker.snapshot()
assert(initial.count == 1 and initial.members[a] and initial.redundant == 1)
assert(not pcall(function() initial.members[b] = true end))
send(a, true)
send(b, false)
assert(tracker.snapshot().revision == initial.revision)
send(a, false)
assert(tracker.snapshot().count == 0 and initial.members[a])
send(a, true)
local old = send
local q = Scheduler.new(8)
assert(q.enqueue("late", 1, nil, function()
    old(a, true)
    old(b, false)
    return "Completed"
end, {delay = 1}))
assert(tracker.stop() and active == 0)
assert(tracker.snapshot().count == 0)
seed = {b}
assert(tracker.start())
q.frame(1)
local now = tracker.snapshot()
assert(now.stale == 3 and now.run == 2 and now.members[b] and not now.members[a])
q.close()
failClose = true
local ok, reason, errors = tracker.stop()
assert(not ok and reason == "CleanupFailed" and errors[1].key == "subscription")
assert(tracker.snapshot().count == 0 and active == 0)
failClose, failRead = false, true
ok, reason = tracker.start()
assert(not ok and reason == "InitFailed" and active == 0)
assert(tracker.snapshot().count == 0 and tracker.snapshot().live == 0)
failRead = false
for _ = 1, 1000 do
    assert(tracker.start() and active == 1)
    assert(tracker.stop() and active == 0)
end
assert(tracker.start() and tracker.destroy())
send(a, true)
assert(active == 0 and tracker.snapshot().count == 0 and not tracker.start())
print("Membership: lifecycle, delayed events, duplicate updates and rollback passed")
