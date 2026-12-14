local m = create(UI, Lifecycle, Scheduler)
local r = m.registry
assert(not m.advance(true) and not m.restore("A") and not m.save("Z"))
assert(m.save("A") and m.preset("Quick"))
assert(r:Get("size") == 5 and not r:Get("Summarize"))
local copy = m.export()
copy.values.low = 99
assert(not m.apply(copy) and r:Get("low") == 30)
for _, bad in ipairs({{version=2}, {version=1, values={}}, 7, false}) do
    assert(not m.apply(bad))
end
for key, value in {size=1.5, rule="?", low=-1, unknown=true, Validate=0} do
    local record = m.export()
    record.values[key] = value
    record.values.Index = false
    assert(not m.apply(record) and r:Get("Index"))
end
assert(m.restore("A") and m.start() and not m.start())
local before = m.read()
assert(before.app.live == 1 and #before.queue.active == 3)
assert(r:Set("SummarizeWeight", 9, "user"))
assert(m.read().revision ~= m.read().current)
assert(m.advance(false) and m.read().queue.log.events[1].name == "Validate")
assert(m.stop() and m.read().queue.log.counts.Cancelled == 2)
assert(m.start() and m.advance(true))
local log = m.read().queue.log
assert(log.events[1].name == "Summarize" and log.counts.Completed == 3)
assert(m.stop() and r:Batch({budget=1}) and m.start() and m.advance(true))
assert(m.read().queue.log.counts.Timeout == 3 and m.stop())
assert(r:Batch({budget=5,low=0,high=0}) and m.start() and m.advance(true))
assert(m.read().queue.log.counts.Skipped == 3 and m.stop())
assert(r:Batch({Validate=false,Index=false,Summarize=false}))
assert(not m.start() and m.read().app.state == "Idle")
assert(m.preset("Audit") and m.start() and m.advance(true))
assert(m.read().accepted > 0 and m.read().size == 40)
m.destroy()
assert(not m.start())
print("Workbench contracts OK")
