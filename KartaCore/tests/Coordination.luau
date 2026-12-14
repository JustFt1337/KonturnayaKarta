local Scheduler = require("../src/Scheduler")
local function done() return "Completed" end
local function hold() return "Pending" end
local q = Scheduler.new(20, {maxSteps=2})
local keys = {"b","a"}
local cancel = assert(q.enqueue("owner", 0, nil, hold, {resources=keys}))
keys[1] = "changed"
q.enqueue("pair", 9, nil, done, {resources={"c","b"}})
q.enqueue("single", 90, nil, done, {resources={"c"}})
q.enqueue("other", 100, nil, done, {resources={"d"}})
assert(q.frame(1)==2)
local state = q.snapshot()
assert(state.owners.a=="owner" and state.owners.b=="owner" and not state.owners.c)
assert(state.waiting.pair.behind.b=="owner" and state.waiting.single.behind.c=="pair")
assert(q.frame(2)==1 and q.snapshot().waiting.pair.seconds==2)
assert(cancel() and q.snapshot().owners.c=="pair")
assert(q.tick(3).name=="pair")
assert(q.tick(4).name=="single" and not cancel())
assert(q.snapshot().metrics.conflicts==2 and q.snapshot().metrics.maxBlocked==3)
assert(not pcall(q.enqueue,"dup",1,nil,done,{resources={"a","a"}}))

local stale = q.enqueue("owner", 0, nil, hold, {resources={"a","b"}})
local waiter = q.enqueue("removed", 1, nil, error, {resources={"b","a"}})
q.enqueue("reverse", 9, nil, done, {resources={"b","a"}})
assert(waiter() and stale())
assert(q.snapshot().owners.a=="reverse" and q.tick(5).name=="reverse")
q.enqueue("owner", 0, nil, error, {resources={"a"}})
q.enqueue("after", 1, nil, done, {resources={"a"}})
assert(not stale() and q.snapshot().owners.a=="owner")
assert(q.tick(6).outcome=="Failed" and q.tick(6).name=="after")
q.enqueue("expiry", 0, 9, hold, {resources={"a"}})
q.enqueue("late", 1, 8, error, {resources={"a"}})
q.enqueue("live", 2, nil, done, {resources={"a"}})
q.tick(7)
assert(q.tick(9).name=="live" and q.snapshot().log.counts.Timeout==2)

local stop, inside
stop = q.enqueue("inStep", 0, nil, function(_, cancelled)
    stop()
    inside = cancelled() and q.snapshot().owners.a=="inStep"
    return "Pending"
end, {resources={"a"}})
q.enqueue("next", 5, nil, done, {resources={"a"}})
assert(q.tick(10).outcome=="Cancelled" and inside and q.snapshot().owners.a=="next")
q.tick(10)

local first = q.enqueue("waiting", 1, nil, done, {waitFor="open", resources={"a"}})
local before = q.snapshot().metrics.serviced
for i=11,10010 do assert(q.frame(i)==0) end
state=q.snapshot()
assert(state.metrics.serviced==before and not state.owners.a and state.waiting.waiting.seconds==10000)
assert(q.signal("open")==1 and q.signal("open")==0)
assert(q.frame(10011)==1 and not first())
local off = q.enqueue("off", 0, nil, done, {waitFor="go"})
assert(off() and q.signal("go")==0)
q.enqueue("delayed", 1, nil, done, {delay=2, waitFor="start"})
assert(q.signal("start")==1 and q.frame(10012)==0 and q.frame(10013)==1)

local results = {}
q.enqueue("repeat", 1, nil, function(_, _, _, ctx)
    local reg, run = ctx.registration, ctx.execution
    reg.n = (reg.n or 0)+1
    run.n = (run.n or 0)+1
    table.insert(results, tostring(reg.n)..run.n..tostring(ctx.step.old))
    ctx.step.old = true
    return if run.n==1 then "Pending" else "Completed"
end, {context=true,interval=2,resources={"a"}})
q.frame(10014)
assert(q.snapshot().owners.a=="repeat")
q.frame(10015)
assert(not q.snapshot().owners.a)
q.frame(10017)
q.frame(10018)
assert(table.concat(results,",")=="11nil,22nil,31nil,42nil")
q.close()

local busy = Scheduler.new(4)
local seen = {}
for i=1,1000 do
    busy.enqueue(tostring(i), i, nil, function()
        table.insert(seen, i)
        return "Completed"
    end, {resources=if i%2==0 then {"a","b"} else {"b","a"}})
end
for i=1,1000 do
    assert(busy.tick(i))
    assert(seen[i]==i)
end
assert(busy.snapshot().size==0 and not next(busy.snapshot().owners))
busy.enqueue("owner", 0, nil, hold, {resources={"a"}})
busy.enqueue("other", 0, nil, done, {resources={"a"}})
busy.enqueue("blocked", 0, nil, done, {waitFor="never"})
assert(busy.close() and not next(busy.snapshot().owners) and not next(busy.snapshot().waiting))
print("Coordination: atomic FIFO, owner lifetime, cancellation, expiry, events and context OK")
