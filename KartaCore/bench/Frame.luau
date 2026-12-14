-- Run separately from deterministic tests. Separate registration from dispatch. The V0.2 fallback has no time cap.
local Scheduler = require("../src/Scheduler")
local function complete() return "Completed" end
local function median(samples)
    table.sort(samples)
    return samples[math.ceil(#samples / 2)]
end
local function measure(size, steps, seconds)
    local registration = {}
    local elapsed, frames, stopped, stalled, worst = {}, {}, 0, 0, 0
    for trial = 1, 6 do
        local queue = Scheduler.new(32, {maxJobs=size, maxSteps=steps, maxSeconds=seconds})
        local began = os.clock()
        for i = 1, size do assert(queue.enqueue(tostring(i), i % 9, nil, complete)) end
        local start, count, left, longest = os.clock(), 0, size, 0
        while left > 0 do
            count += 1
            local before = os.clock()
            local ran
            if queue.frame then
                ran = queue.frame(count)
            else
                ran = math.min(steps, left)
                for _ = 1, ran do assert(queue.tick(count)) end
            end
            longest = math.max(longest, os.clock() - before)
            left -= ran
            if count > size * 2 or (count >= 8 and left == size) then break end
        end
        local duration = os.clock() - start
        local snapshot = queue.snapshot()
        assert(snapshot.log.total == size - left and #snapshot.active == left)
        if trial > 1 then
            table.insert(registration, (start - began) * 1000)
            if left > 0 then stalled += 1 else
                table.insert(elapsed, duration * 1000)
                table.insert(frames, count)
            end
            worst = math.max(worst, longest * 1000)
            stopped += snapshot.metrics and snapshot.metrics.timeStops or 0
        end
    end
    print(string.format("%d jobs, %d steps: register %.3f ms, dispatch median %.3f ms, %.0f frames, worst %.3f ms, time stops %d, stalled %d/5",
        size, steps, median(registration), median(elapsed) or -1, median(frames) or -1, worst, stopped, stalled))
end
measure(256, 8, 0.002)
measure(1000, 8, 0.002)
if Scheduler.new(1).frame then
    measure(5000, 32, nil)
    measure(5000, 32, 0.002)
end
