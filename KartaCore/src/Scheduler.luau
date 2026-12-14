local Diagnostics = require("./Diagnostics")

local function finite(n)
    return type(n) == "number" and math.abs(n) < math.huge
end

local function new(capacity, options)
    local opts = options or {}
    local limit, steps = opts.maxJobs or math.huge, opts.maxSteps or 8
    local seconds, fairEvery = opts.maxSeconds or math.huge, opts.fairEvery or 4
    local clock = opts.clock or os.clock
    assert(not opts.maxJobs or (finite(limit) and limit >= 1 and limit % 1 == 0))
    assert(finite(steps) and steps >= 1 and steps % 1 == 0)
    assert(finite(fairEvery) and fairEvery >= 1 and fairEvery % 1 == 0)
    assert(type(clock) == "function" and seconds > 0)
    local log = Diagnostics.new(capacity)
    local jobs, order, now = {}, 0, 0
    local running, closed = nil, false

    local size, turns = 0, 0
    local metrics = {steps = 0, coalesced = 0, rejected = 0, peak = 0,
        duration = 0, maxWait = 0, timeStops = 0, stepStops = 0}

    local function report(job, outcome, detail)
        return log.record(job.name, outcome, now, detail, math.max(0, now - job.due), job.duration)
    end

    local function finish(job, outcome, detail)
        size -= 1
        jobs[job.name] = nil
        job.step, job.cancel, job.handle = nil, nil, nil
        local event = report(job, outcome, detail)
        if job.releases then
            for _, release in ipairs(job.releases) do release() end
            job.releases = nil
        end
        return event
    end

    local function cancel(job, reason)
        if job.cancelled then return false end
        job.cancelled = true
        job.reason = type(reason) == "string" and reason or "Requested"
        if running ~= job then finish(job, "Cancelled", job.reason) end
        return true
    end

    local function reject(reason)
        metrics.rejected += 1
        metrics.lastRejection = reason
        return nil, reason
    end

    local function enqueue(name, priority, deadline, step, policy)
        if closed then return reject("Closed") end
        assert(type(name) == "string" and name ~= "" and type(step) == "function")
        assert(finite(priority) and (deadline == nil or finite(deadline)))
        local p = policy or {}
        local delay, interval = p.delay or 0, p.interval
        assert(p.coalesce == nil or type(p.coalesce) == "boolean")
        assert(finite(delay) and delay >= 0 and finite(now + delay))
        assert(interval == nil or (finite(interval) and interval > 0))
        assert(p.group == nil or type(p.group) == "string")
        local old = jobs[name]
        if old then
            if p.coalesce and old.merge and old.group == p.group and not old.cancelled then
                metrics.coalesced += 1
                if old == running then old.again = true end
                return old.handle, "Coalesced"
            end
            return reject("Duplicate")
        end
        if size >= limit then return reject("Full") end
        order += 1
        size += 1
        metrics.peak = math.max(metrics.peak, size)
        local job = {
            name = name, turn = order, priority = priority, due = now + delay,
            group = p.group, interval = interval, merge = p.coalesce == true,
            deadline = deadline, step = step, cancelled = false, cancel = cancel,
        }
        jobs[name] = job
        job.handle = function(reason)
            if not job.cancel then return false end
            return job.cancel(job, reason)
        end
        return job.handle
    end

    local function earlier(a, b)
        if a.priority ~= b.priority then return a.priority > b.priority end
        return a.turn < b.turn
    end

    local function ordered()
        local queue = {}
        for _, job in pairs(jobs) do table.insert(queue, job) end
        table.sort(queue, earlier)
        return queue
    end

    local function cancelGroup(group, reason)
        assert(type(group) == "string")
        local count = 0
        for _, job in ipairs(ordered()) do
            if job.group == group and cancel(job, reason or "Group") then count += 1 end
        end
        return count
    end

    local function run(job)
        running = job
        local started = clock()
        local ok, status, detail = pcall(job.step, now, function() return job.cancelled end)
        job.duration = clock() - started
        running = nil
        metrics.steps += 1
        metrics.duration += job.duration
        metrics.maxWait = math.max(metrics.maxWait, now - job.due)
        if not ok then
            detail = type(status) == "string" and status or "non-string exception"
            status = "Failed"
        elseif job.cancelled then
            return finish(job, "Cancelled", job.reason)
        elseif status == "Pending" and detail == nil then
            order += 1
            job.turn, job.due, job.again, job.duration = order, now, nil, nil
            return nil, "Pending"
        elseif (status ~= "Completed" and status ~= "Skipped")
            or (detail ~= nil and type(detail) ~= "string") then
            status, detail = "Failed", "invalid step result"
        end
        if not job.cancelled and (job.interval or job.again) then
            local event = report(job, status, detail)
            order += 1
            job.turn, job.due = order, now + (job.interval or 0)
            job.again, job.duration = nil, nil
            return event
        end
        return finish(job, status, detail)
    end

    -- One snapshot per frame. A callback can cancel a sibling or reuse its name.
    local function ready(time)
        assert(finite(time) and time >= now, "expected monotonic time")
        now = time
        local list, expired = {}, {}
        for _, job in pairs(jobs) do
            if job.deadline and now >= job.deadline then
                table.insert(expired, job)
            elseif job.due <= now then
                table.insert(list, job)
            end
        end
        table.sort(expired, earlier)
        for _, job in ipairs(expired) do finish(job, "Timeout") end
        table.sort(list, earlier)
        return list
    end

    local function tick(time)
        if running then return nil, "Busy" end
        if closed then return nil, "Closed" end
        local job = ready(time)[1]
        if not job then return nil, "Idle" end
        return run(job)
    end

    local function frame(time)
        if running then return nil, "Busy" end
        if closed then return nil, "Closed" end
        local start = clock()
        local list = ready(time)
        local cutoff = order
        local count, index = 0, 1
        while not closed do
            while list[index] and (not list[index].step or list[index].turn > cutoff) do index += 1 end
            local job = list[index]
            if not job then break end
            if count >= steps then
                metrics.stepStops += 1
                return count, "Steps"
            end
            -- Every Nth dispatch takes the oldest ready turn, regardless of priority.
            if (turns + 1) % fairEvery == 0 then
                for i = index + 1, #list do
                    local other = list[i]
                    if other.step and other.turn <= cutoff and other.turn < job.turn then job = other end
                end
            end
            if clock() - start >= seconds then
                metrics.timeStops += 1
                return count, "Time"
            end
            if job == list[index] then index += 1 end
            turns += 1
            count += 1
            run(job)
        end
        return count, closed and "Closed" or "Idle"
    end

    local function close(_, hold)
        -- Even a manually closed queue can still be unwinding its last step.
        if running and hold then
            running.releases = running.releases or {}
            table.insert(running.releases, hold())
        end
        if closed then return false end
        closed = true
        for _, job in ipairs(ordered()) do cancel(job, "Closed") end
        return true
    end

    local function snapshot()
        local names = {}
        for _, job in ipairs(ordered()) do table.insert(names, job.name) end
        return {
            closed = closed, now = now, active = names, size = size, metrics = table.clone(metrics),
            running = running and running.name, log = log.snapshot(),
        }
    end

    return table.freeze({enqueue = enqueue, tick = tick, frame = frame, cancelGroup = cancelGroup,
        close = close, snapshot = snapshot})
end

return table.freeze({new = new})
