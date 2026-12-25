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
        duration = 0, maxWait = 0, timeStops = 0, stepStops = 0, overruns = 0}

    -- Keep ready jobs in two indexed heaps. Cancelling removes both references.
    local function older(a, b) return a.turn < b.turn end
    local function earlier(a, b)
        if a.priority ~= b.priority then return a.priority > b.priority end
        return a.turn < b.turn
    end

    local function heap(key, before)
        local list = {}
        local function place(i, job)
            list[i], job[key] = job, i
        end
        local function insertAt(i, job)
            while i > 1 do
                local parent = math.floor(i / 2)
                if not before(job, list[parent]) then break end
                place(i, list[parent])
                i = parent
            end
            place(i, job)
        end
        local function remove(job)
            local i = job[key]
            if not i then return end
            job[key] = nil
            local tail = table.remove(list)
            if job == tail then return end
            while i * 2 <= #list do
                local child = i * 2
                if list[child+1] and before(list[child+1], list[child]) then child += 1 end
                if not before(list[child], tail) then break end
                place(i, list[child])
                i = child
            end
            insertAt(i, tail)
        end
        return {
            add = function(job) insertAt(#list + 1, job) end,
            remove = remove, first = function() return list[1] end,
        }
    end

    local maxTimers = opts.maxTimers or 64
    assert(finite(maxTimers) and maxTimers >= 2 and maxTimers % 1 == 0)
    local timers = heap("timerIndex", function(a, b)
        if a.due ~= b.due then return a.due < b.due end
        return older(a, b)
    end)
    local deadlines = heap("expiryIndex", function(a, b)
        if a.deadline ~= b.deadline then return a.deadline < b.deadline end
        return earlier(a, b)
    end)
    metrics.timerStops, metrics.serviced = 0, 0
    local priority, age = heap("rank", earlier), heap("age", older)
    local function admit(job)
        priority.add(job)
        age.add(job)
    end
    local function detach(job)
        priority.remove(job)
        age.remove(job)
    end

    -- Per-queue FIFO reservations. No handler can extend its set while holding it.
    local tails, events = {}, {}
    metrics.conflicts, metrics.maxBlocked = 0, 0
    metrics.retries, metrics.exhausted = 0, 0
    local function woke(job)
        if job.blockedAt then
            metrics.maxBlocked = math.max(metrics.maxBlocked, now - job.blockedAt)
            job.blockedAt = nil
        end
    end

    local function activate(job)
        if job.event or (job.deadline and job.deadline <= now) then return end
        if job.keys and not job.links then
            job.links, job.blockers = {}, 0
            for _, key in ipairs(job.keys) do
                local prev = tails[key]
                local link = {job=job, prev=prev}
                job.links[key], tails[key] = link, link
                if prev then
                    prev.next = link
                    job.blockers += 1
                end
            end
            if job.blockers > 0 then
                metrics.conflicts += 1
                job.blockedAt = now
                return
            end
        end
        admit(job)
    end

    local function release(job)
        woke(job)
        if job.event then
            local set = events[job.event]
            set[job] = nil
            if not next(set) then events[job.event] = nil end
            job.event = nil
        end
        if not job.links then return end
        for key, link in pairs(job.links) do
            local prev, after = link.prev, link.next
            if prev then prev.next = after end
            if not after then
                tails[key] = prev
            else
                after.prev = prev
                if not prev then
                    local waiter = after.job
                    waiter.blockers -= 1
                    if waiter.blockers == 0 and not closed and (not waiter.deadline or waiter.deadline > now) then
                        woke(waiter)
                        admit(waiter)
                    end
                end
            end
        end
        job.links, job.blockers = nil, nil
    end

    -- One-shot broadcast to existing registrations only. No polling and no buffered signals.
    local function signal(name)
        assert(type(name) == "string" and name ~= "")
        local set = events[name]
        if closed or not set then return 0 end
        local list = {}
        for job in pairs(set) do
            -- A bounded frame can leave expired subscriptions awaiting cleanup.
            if not job.deadline or job.deadline > now then
                set[job] = nil
                table.insert(list, job)
            end
        end
        if not next(set) then events[name] = nil end
        table.sort(list, older)
        for _, job in ipairs(list) do
            job.event = nil
            woke(job)
            if not job.timerIndex then
                if running then timers.add(job) else activate(job) end
            end
        end
        return #list
    end

    local function report(job, outcome, detail)
        return log.record(job.name, outcome, now, detail, math.max(0, now - job.due), job.duration)
    end

    local function finish(job, outcome, detail)
        if job.timerIndex then timers.remove(job) end
        if job.deadline then deadlines.remove(job) end
        detach(job)
        if job.keys or job.event then release(job) end
        job.registration, job.execution, job.keys = nil, nil, nil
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
        assert(p.waitFor == nil or (type(p.waitFor) == "string" and p.waitFor ~= ""))
        assert(p.context == nil or type(p.context) == "boolean")
        if p.maxRetries ~= nil then
            assert(finite(p.maxRetries) and p.maxRetries >= 0 and p.maxRetries % 1 == 0)
        end
        assert(p.retryDelay == nil or (finite(p.retryDelay) and p.retryDelay > 0))
        local keys
        if p.resources then
            assert(type(p.resources) == "table")
            local seen = {}
            keys = {}
            for i, key in pairs(p.resources) do
                assert(type(i) == "number" and i >= 1 and i % 1 == 0)
                assert(type(key) == "string" and key ~= "" and not seen[key])
                seen[key] = true
                table.insert(keys, key)
            end
            for i=1,#keys do assert(p.resources[i] ~= nil) end
            assert(#keys > 0)
        end
        local old = jobs[name]
        if old then
            if p.coalesce and old.merge and old.group == p.group and not old.cancelled
                and (not old.deadline or old.deadline > now) then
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
        if interval or p.maxRetries then
            job.maxRetries = p.maxRetries or 2
            job.retryDelay = p.retryDelay or interval or 1
        end
        if p.context then job.registration = {} end
        if keys then job.keys = keys end
        if p.waitFor then
            local set = events[p.waitFor] or {}
            events[p.waitFor], set[job] = set, true
            job.event, job.blockedAt = p.waitFor, now
        end
        if not running and delay == 0 then activate(job) else timers.add(job) end
        if deadline then deadlines.add(job) end
        job.handle = function(reason)
            if not job.cancel then return false end
            return job.cancel(job, reason)
        end
        return job.handle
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

    local function run(job, stopAt)
        detach(job)
        running = job
        local started = clock()
        local function cancelled() return job.cancelled end
        local ok, status, detail
        local context
        if job.registration then
            job.execution = job.execution or {}
            context = table.freeze({registration=job.registration, execution=job.execution, step={}})
        end
        if stopAt then
            local open = true
            local function shouldYield()
                return not open or job.cancelled or clock() >= stopAt
            end
            if context then
                ok, status, detail = pcall(job.step, now, cancelled, shouldYield, context)
            else
                ok, status, detail = pcall(job.step, now, cancelled, shouldYield)
            end
            open = false
        elseif context then
            ok, status, detail = pcall(job.step, now, cancelled, nil, context)
        else
            ok, status, detail = pcall(job.step, now, cancelled)
        end
        local ended = clock()
        job.duration = ended - started
        if stopAt and ended > stopAt then metrics.overruns += 1 end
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
            timers.add(job)
            return nil, "Pending"
        elseif (status ~= "Completed" and status ~= "Skipped")
            or (detail ~= nil and type(detail) ~= "string") then
            status, detail = "Failed", "invalid step result"
        end
        local nextDelay = job.interval
        if status == "Failed" and not job.cancelled then
            if not job.maxRetries then return finish(job, status, detail) end
            job.failures = (job.failures or 0) + 1
            if job.failures > job.maxRetries then
                metrics.exhausted += 1
                metrics.lastExhausted = job.name
                return finish(job, status, detail)
            end
            metrics.retries += 1
            nextDelay = job.retryDelay
        elseif job.failures then
            job.failures = nil
        end
        if not job.cancelled and (nextDelay or job.again) then
            if job.keys then release(job) end
            if job.registration then job.execution = nil end
            local event = report(job, status, detail)
            order += 1
            job.turn, job.due = order, now + (nextDelay or 0)
            job.again, job.duration = nil, nil
            timers.add(job)
            return event
        end
        return finish(job, status, detail)
    end

    -- Only promote at the boundary. Pending, recurring and nested jobs wait for the next call.
    local function ready(time, start)
        assert(finite(time) and time >= now, "expected monotonic time")
        now = time
        local expired = {}
        local count = 0
        -- Alternate expiry and promotion. Legacy tick still settles all timeouts first.
        while true do
            local d, t = deadlines.first(), timers.first()
            if (not d or d.deadline > now) and (not t or t.due > now) then break end
            if start and (count + 2 > maxTimers or (count > 0 and clock() - start >= seconds / 4)) then
                metrics.timerStops += 1
                break
            end
            if d and d.deadline <= now then
                deadlines.remove(d)
                if d.timerIndex then timers.remove(d) end
                detach(d)
                table.insert(expired, d)
                count += 1
            end
            t = timers.first()
            if t and t.due <= now then
                timers.remove(t)
                if not t.deadline or t.deadline > now then activate(t) end
                count += 1
            end
        end
        metrics.serviced += count
        if not start then table.sort(expired, earlier) end
        for _, job in ipairs(expired) do finish(job, "Timeout") end
    end

    local function tick(time)
        if running then return nil, "Busy" end
        if closed then return nil, "Closed" end
        ready(time)
        local job = priority.first()
        if not job then return nil, "Idle" end
        return run(job)
    end

    local function frame(time)
        if running then return nil, "Busy" end
        if closed then return nil, "Closed" end
        local start = clock()
        ready(time, start)
        local count = 0
        while not closed do
            local job = if (turns + 1) % fairEvery == 0 then age.first() else priority.first()
            if not job then break end
            if job.deadline and job.deadline <= now then return count, "Timers" end
            if count >= steps then
                metrics.stepStops += 1
                return count, "Steps"
            end
            if clock() - start >= seconds then
                metrics.timeStops += 1
                return count, "Time"
            end
            turns += 1
            count += 1
            run(job, start + seconds)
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
        local names, owners, waiting = {}, {}, {}
        local delayed, expiring = 0, 0
        for _, job in ipairs(ordered()) do
            table.insert(names, job.name)
            if job.timerIndex then delayed += 1 end
            if job.expiryIndex then expiring += 1 end
            if job.links and job.blockers == 0 then
                for key in pairs(job.links) do owners[key] = job.name end
            end
            if job.blockedAt then
                local behind = {}
                for key, link in pairs(job.links or {}) do
                    if link.prev then behind[key] = link.prev.job.name end
                end
                waiting[job.name] = {seconds=now-job.blockedAt, event=job.event, behind=behind}
            end
        end
        return {
            owners = owners, waiting = waiting, timers = delayed, deadlines = expiring,
            closed = closed, now = now, active = names, size = size, metrics = table.clone(metrics),
            running = running and running.name, log = log.snapshot(),
        }
    end

    return table.freeze({enqueue = enqueue, tick = tick, frame = frame, signal = signal, cancelGroup = cancelGroup,
        available = function() return closed and 0 or limit - size end,
        close = close, snapshot = snapshot})
end

return table.freeze({new = new})
