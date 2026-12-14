local Diagnostics = require("./Diagnostics")

local function finite(n)
    return type(n) == "number" and math.abs(n) < math.huge
end

local function new(capacity)
    local log = Diagnostics.new(capacity)
    local jobs, order, now = {}, 0, 0
    local running, closed = nil, false

    local function finish(job, outcome, detail)
        jobs[job.name] = nil
        job.step, job.cancel = nil, nil
        local event = log.record(job.name, outcome, now, detail)
        if job.releases then
            for _, release in ipairs(job.releases) do release() end
            job.releases = nil
        end
        return event
    end

    local function cancel(job)
        if job.cancelled then return false end
        job.cancelled = true
        if running ~= job then finish(job, "Cancelled") end
        return true
    end

    local function enqueue(name, priority, deadline, step)
        if closed then return nil, "Closed" end
        assert(type(name) == "string" and name ~= "" and type(step) == "function")
        assert(finite(priority) and (deadline == nil or finite(deadline)))
        if jobs[name] then return nil, "Duplicate" end
        order += 1
        local job = {
            name = name, turn = order, priority = priority,
            deadline = deadline, step = step, cancelled = false, cancel = cancel,
        }
        jobs[name] = job
        return function()
            if not job.cancel then return false end
            return job.cancel(job)
        end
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

    local function tick(time)
        if running then return nil, "Busy" end
        if closed then return nil, "Closed" end
        assert(finite(time) and time >= now, "expected monotonic time")
        now = time
        local nextJob
        for _, job in ipairs(ordered()) do
            if job.deadline and now >= job.deadline then
                finish(job, "Timeout")
            elseif not nextJob then
                nextJob = job
            end
        end
        if not nextJob then return nil, "Idle" end

        local job = nextJob
        running = job
        local ok, status, detail = pcall(job.step, now, function() return job.cancelled end)
        running = nil
        if not ok then
            return finish(job, "Failed", type(status) == "string" and status or "non-string exception")
        end
        if job.cancelled then return finish(job, "Cancelled") end
        if status == "Pending" and detail == nil then
            order += 1
            job.turn = order
            return nil, "Pending"
        end
        if (status == "Completed" or status == "Skipped")
            and (detail == nil or type(detail) == "string") then
            return finish(job, status, detail)
        end
        return finish(job, "Failed", "invalid step result")
    end

    local function close(_, hold)
        -- Even a manually closed queue can still be unwinding its last step.
        if running and hold then
            running.releases = running.releases or {}
            table.insert(running.releases, hold())
        end
        if closed then return false end
        closed = true
        for _, job in ipairs(ordered()) do cancel(job) end
        return true
    end

    local function snapshot()
        local names = {}
        for _, job in ipairs(ordered()) do table.insert(names, job.name) end
        return {
            closed = closed, now = now, active = names,
            running = running and running.name, log = log.snapshot(),
        }
    end

    return table.freeze({enqueue = enqueue, tick = tick, close = close, snapshot = snapshot})
end

return table.freeze({new = new})
