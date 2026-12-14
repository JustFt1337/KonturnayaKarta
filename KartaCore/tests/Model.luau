-- Reference model: insertion-ordered list, linear selection, no sorting.
local Scheduler = require("../src/Scheduler")
local function exercise(seed)
    local x = seed
    local function draw(n)
        x = x * 48271 % 2147483647
        return x % n
    end
    local q = Scheduler.new(7)
    local queue, stale, expected = {}, {}, {}
    local counts = {Completed=0, Cancelled=0, Skipped=0, Timeout=0, Failed=0}
    local now, accepted = 0, 0
    local function retire(i, outcome)
        local job = table.remove(queue, i)
        table.insert(stale, job.cancel)
        table.insert(expected, {name=job.name, at=now, outcome=outcome})
        counts[outcome] += 1
    end
    for i = 1, 6000 do
        local op = draw(10)
        if op < 5 then
            local name, priority = tostring(draw(13)), draw(5)-2
            local deadline = now + draw(10)
            local pending = draw(4)
            local kind = ({"Completed","Skipped","Failed"})[draw(3)+1]
            local present = false
            for _, item in ipairs(queue) do
                if item.name == name then present = true end
            end
            local remaining = pending
            local cancel, why = q.enqueue(name, priority, deadline, function()
                if remaining > 0 then remaining -= 1 return "Pending" end
                if kind == "Failed" then error("synthetic") end
                return kind
            end)
            if present then
                assert(not cancel and why == "Duplicate")
            else
                accepted += 1
                table.insert(queue, {name=name, priority=priority, deadline=deadline,
                    pending=pending, kind=kind, cancel=assert(cancel)})
            end
        elseif op == 5 and #queue > 0 then
            local index = draw(#queue)+1
            assert(queue[index].cancel())
            retire(index, "Cancelled")
        elseif op == 6 and #stale > 0 then
            assert(not stale[draw(#stale)+1]())
        else
            now += draw(3)
            local best
            for priority = 2, -2, -1 do
                local j = 1
                while j <= #queue do
                    local item = queue[j]
                    if item.priority == priority and item.deadline <= now then
                        retire(j, "Timeout")
                        if best and best > j then best -= 1 end
                    else
                        if item.priority == priority and not best then best = j end
                        j += 1
                    end
                end
            end
            local event, why = q.tick(now)
            if not best then
                assert(not event and why == "Idle")
            elseif queue[best].pending > 0 then
                local job = table.remove(queue, best)
                job.pending -= 1
                table.insert(queue, job)
                assert(not event and why == "Pending")
            else
                assert(event.name == queue[best].name and event.outcome == queue[best].kind)
                retire(best, event.outcome)
            end
        end
        local s = q.snapshot()
        assert(s.now == now and not s.running and #s.active == #queue)
        assert(s.log.total == #expected and accepted == #queue + #expected)
        assert(#s.log.events == math.min(7, #expected))
        for kind, count in pairs(counts) do assert(s.log.counts[kind] == count) end
        for j, event in ipairs(s.log.events) do
            local id = #expected - #s.log.events + j
            local e = expected[id]
            assert(event.id == id and event.at == e.at and event.name == e.name
                and event.outcome == e.outcome, string.format("seed=%d step=%d", seed, i))
        end
    end
    q.close()
    assert(q.snapshot().log.total == accepted and #q.snapshot().active == 0)
end
for _, seed in ipairs({1, 17, 1337, 2147483646}) do exercise(seed) end
print("Model OK")
