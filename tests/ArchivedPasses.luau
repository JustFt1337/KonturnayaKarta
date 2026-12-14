    -- One KartaCore job per requested pass. Entries are ordered rules, not
    -- independently scheduled jobs. No driver, timers or active work at rest.
    local function newPasses(id, options)
        options = options or {}
        local key = "Pass:" .. id
        local log = Diagnostics.new(16)
        local ctx = {}
        local s = {queue={}, fallback={}, context=ctx, tasks={}, priority={}, lastpriority=0,
            diagnostics=log.snapshot}
        function s:Add(name, fn, auxiliary, gate, skip)
            local entries = auxiliary and self.fallback or self.queue
            self.lastpriority += 1
            self.priority[name] = self.lastpriority
            table.insert(entries, {name=name, fn=fn, priority=self.lastpriority,
                taskname=gate, skipconditions=skip})
            table.sort(entries, function(a,b) return a.priority < b.priority end)
        end
        function s:Cancel(name, enabled, current, flag, update)
            if update then self.tasks[name] = enabled or nil end
            if not current or ctx[flag] then return end
            local rank = self.priority[name]
            if (enabled and rank <= current.priority)
                or (not enabled and current.name == name and rank == current.priority) then
                ctx[flag] = true
            end
        end
        local function scan(aux, seed, alive)
            if not aux then
                s.status = nil
                if options.enabled and not options.enabled() then return end
            end
            table.clear(ctx)
            if aux and seed then
                for k,v in pairs(seed) do ctx[k] = v end
            end
            for _,entry in ipairs(aux and s.fallback or s.queue) do
                if not alive() or (options.available and not options.available()) then return end
                if entry.taskname and not s.tasks[entry.taskname] then continue end
                if not aux and options.frozen and options.frozen() and entry.name ~= "menus" then continue end
                if entry.skipconditions then
                    local skip = false
                    for _,flag in ipairs(entry.skipconditions) do
                        if ctx[flag] then skip = true break end
                    end
                    if skip then continue end
                end
                ctx.cancelled = nil
                if aux then
                    local threshold = s.priority[options.boundary or "combococonut"]
                    if threshold and threshold <= entry.priority then s.status = "farm" end
                    ctx.cancelled2, s.task2 = nil, entry
                else
                    s.task1, s.task2 = entry, nil
                end
                local ok, value = pcall(entry.fn, ctx)
                if aux then s.task2 = nil else s.status = nil end
                if not alive() then return end
                if not ok then
                    log.record(entry.name, "Failed", now(), type(value)=="string" and value or "Callback failed")
                elseif value then
                    if not aux and value == "farm" then scan(true, nil, alive) end
                    return true
                end
            end
        end
        -- Explicit nested fallback shares the current worker and context.
        function s:Fallback(seed)
            local token = workers[key]
            if not token or token.pass ~= self or token.thread ~= coroutine.running() or token.cancelled then return end
            return scan(true, seed, token.active)
        end
        function s:Request(done, auxiliary, seed)
            if closed then return nil, "Closed" end
            -- Hold the name across yields, including cancellation. The scheduler
            -- only admits the pass. There is no Pending step while it waits.
            local lease, reason = own(key, function()
                ctx.cancelled, ctx.cancelled2 = true, true
            end)
            if not lease then return nil, reason end
            local token = {pass=self}
            local function active() return lease.active() and not token.cancelled end
            token.active = active
            local function run()
                if active() then
                    local ok, err = pcall(function()
                        local result = scan(auxiliary, seed, active)
                        if active() and done then done(result) end
                    end)
                    if not ok then
                        log.record(key, "Failed", now(), type(err)=="string" and err or "Pass failed")
                    end
                end
                workers[key] = nil
                lease.finish()
            end
            local cancel, rejected = q.enqueue(key, 2, nil, function()
                workers[key] = token
                local ok, thread = pcall(tasks.defer, run)
                if not ok then
                    workers[key] = nil
                    lease.finish()
                    error(thread, 0)
                end
                token.thread = thread
                return "Completed"
            end, {group="passes"})
            if not cancel then lease.finish() return nil, rejected end
            return function()
                if not active() then return false end
                token.cancelled = true
                if token.thread then
                    ctx.cancelled, ctx.cancelled2 = true, true
                else
                    cancel("Stopped")
                    lease.finish()
                end
                return true
            end
        end
        return s
    end

