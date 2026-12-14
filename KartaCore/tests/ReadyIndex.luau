local Scheduler = require("../src/Scheduler")
-- Independent linear reference. Mutate the ready set between frames, including
-- non-root removals, same-name replacement and delayed admission.
for _, seed in ipairs({1, 123, 3571}) do
    local q = Scheduler.new(8, {maxSteps=5, fairEvery=3})
    local function random(n)
        seed = seed * 16807 % 2147483647
        return seed % n
    end
    local live, actual = {}, {}
    local order, turns, now = 0, 0, 0
    for frame=1,300 do
        for _=1,20 do
            local name = tostring(random(200))
            local old = live[name]
            if old then
                assert(old.cancel() and not old.cancel())
                live[name] = nil
            end
            if random(3) > 0 then
                local priority, delay = random(7), random(5)
                local deadline = now + 1 + random(20)
                order += 1
                local cancel = assert(q.enqueue(name, priority, deadline, function()
                    table.insert(actual, name)
                    return "Completed"
                end, {delay=delay}))
                live[name] = {priority=priority, turn=order, due=now+delay, deadline=deadline, cancel=cancel}
            end
        end
        now = frame
        for k, item in pairs(live) do if item.deadline <= now then live[k] = nil end end
        table.clear(actual)
        local count = q.frame(now)
        for i=1,5 do
            local pick, best
            local fair = (turns+1)%3 == 0
            for k, item in pairs(live) do
                if item.due > now then continue end
                if not best or (not fair and item.priority > best.priority)
                    or ((fair or item.priority == best.priority) and item.turn < best.turn) then
                    pick, best = k, item
                end
            end
            assert(actual[i] == pick, "incorrect dispatch at frame "..frame)
            if not best then assert(count == i-1) break end
            live[pick] = nil
            turns += 1
        end
        local size = 0
        for _ in pairs(live) do size += 1 end
        assert(q.snapshot().size == size)
    end
    q.close()
    assert(q.snapshot().size == 0)
end
print("Ready index: 900 frames matched linear reference")
