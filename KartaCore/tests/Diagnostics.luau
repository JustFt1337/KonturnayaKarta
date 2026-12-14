local Diagnostics = require("../src/Diagnostics")
assert(not pcall(Diagnostics.new, 0))
local log = Diagnostics.new(3)
assert(not pcall(log.record, "x", "Unknown", 0))
for i = 1, 10000 do
    for _, outcome in ipairs({"Skipped", "Completed", "Cancelled", "Timeout", "Failed"}) do
        log.record("job", outcome, i, "return")
    end
end
local s = log.snapshot()
assert(s.total == 50000 and #s.events == 3 and s.events[1].id == 49998)
assert(s.events[3].outcome == "Failed" and s.events[3].detail == "return")
for _, n in pairs(s.counts) do assert(n == 10000) end
assert(not pcall(function() s.events[1].name = "edit" end))
s.counts.Failed = 0
table.clear(s.events)
assert(log.snapshot().counts.Failed == 10000 and #log.snapshot().events == 3)
print("Diagnostics OK")
