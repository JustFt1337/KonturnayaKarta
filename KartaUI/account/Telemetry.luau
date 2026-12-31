-- Session-local statistics. No HTTP, serialization or game/UI lookup runs on Heartbeat.
-- The host advances step() on its own task. One immutable request may be outstanding.
local Telemetry = {}
local MAX_BYTES, MAX_POINTS, MAX_PENDING = 128 * 1024, 24, 120

local function uint(n)
    return type(n) == "number" and n >= 0 and n % 1 == 0 and n < 2^40
end

local function identifier(s)
    return type(s) == "string" and #s == 32 and s:match("^[0-9a-f]+$") ~= nil
end

local function negotiate(p, caps)
    if type(caps.schemas) ~= "table" then return end
    local schema = table.find(caps.schemas, 2) and 2 or table.find(caps.schemas, 1) and 1
    if not schema then return end
    local legacy = caps.legacy == true and schema == 1
    if not legacy and (caps.rev ~= p.rev or type(caps.channels) ~= "table") then return end
    local granted = legacy and p or caps.channels
    local c = {stats=true, history=p.history == true and granted.history == true,
        bag=p.bag == true and granted.bag == true}
    c.inventory = c.history and p.inventory == true and granted.inventory == true
    if schema == 2 and c.history then
        c.system = granted.system == true
        c.stars = granted.stars == true
        c.counters = granted.counters == true
        c.extendedBuffs = c.counters and granted.extendedBuffs == true
        c.petals = c.counters and granted.petals == true
        c.itemDeltas = c.inventory and granted.itemDeltas == true
    end
    return schema, c
end

local function system(env, now)
    local frames, peak, pingN, total, high, last = 0, 0, 0, 0, 0, nil
    local start, nextPing = now, now
    local disconnect = env.frames(function(dt)
        frames += 1
        if dt > peak then peak = dt end
    end)
    local function poll(at)
        if at < nextPing then return end
        nextPing = at + 3
        local ok, value = pcall(env.ping)
        if ok and type(value) == "number" and value >= 0 and value <= 120 then
            last = value * 1000
            pingN += 1
            total += last
            high = math.max(high, last)
        end
    end
    local function close(at)
        local ms = (at - start) * 1000
        local result
        -- All seven fields are mandatory. Never invent last/peak on a failed ping.
        if frames > 0 and ms >= 1 and ms <= 120000 and frames <= 2 * ms and pingN > 0
            and pingN <= 120 and peak * 1000 <= ms then
            result = {ms=ms, frames=frames, maxFrameMs=peak * 1000,
                pingN=pingN, pingSumMs=total, pingLastMs=last, pingPeakMs=high}
        end
        start, frames, peak, pingN, total, high, last = at, 0, 0, 0, 0, 0, nil
        return result
    end
    return {poll=poll, close=close, disconnect=disconnect}
end

local function append(body, group, row)
    body.extra = body.extra or {}
    local rows = body.extra[group] or {}
    body.extra[group] = rows
    table.insert(rows, row)
end

-- Only a definitive rejection may change a pending body. Keep snapshots, event
-- intervals and minute buckets with the right edge, even on repeated splits.
local function split(body)
    local half = math.floor(#body.points / 2)
    if half == 0 then return end
    local left, right = table.clone(body), table.clone(body)
    left.native, left.sync, left.extra, right.extra = nil, nil, nil, nil
    left.points = table.move(body.points, 1, half, 1, {})
    right.points = table.move(body.points, half+1, #body.points, 1, {})
    local cut = left.points[half].t
    for group, rows in pairs(body.extra or {}) do
        for _, row in ipairs(rows) do
            local early = (group == "samples" or group == "counters") and row.t <= cut
            append(early and left or right, group, row)
        end
    end
    return left, right
end

function Telemetry.new(modules, env, device, authorized)
    local self = {}
    local clock = env.clock
    local status, due = "permissions", 0
    local prefs, schema, channels, sid, start, run
    local readings, snapshots, stars, meter, unwatch
    local pending, parts, inflight = {}, {}, nil
    local nextSample, nextBatch, lastPhase, lastSent, seq
    local closing, deadline, restart, disconnected
    local function elapsed() return clock() - start end
    local function detach()
        if meter then pcall(meter.disconnect) end
        if unwatch then pcall(unwatch) end
        if readings then pcall(readings.close, readings) end
        meter, unwatch, readings = nil, nil, nil
    end
    local function reset(nextState, delay)
        status = nextState
        if inflight and inflight.worker and not inflight.reply and inflight.worker ~= coroutine.running() then
            pcall(env.cancel, inflight.worker)
        end
        inflight = nil
        detach()
        if stars then pcall(stars.clear, stars) end
        if snapshots then pcall(snapshots.clear, snapshots) end
        stars, snapshots, prefs, channels, sid, run = nil, nil, nil, nil, nil, nil
        closing, deadline, restart, disconnected = nil, nil, nil, nil
        table.clear(pending)
        table.clear(parts)
        due = clock() + (delay or 0)
    end
    function self:abort()
        reset("stopped")
    end
    function self:stopped()
        return status == "stopped"
    end
    local function fits(body)
        return #device.encode(body) <= MAX_BYTES
            and (not body.native or #device.encode(body.native) <= 120 * 1024)
    end
    local function sample(t, regular, event)
        local point, extra, counters = readings:sample(t)
        if t == 0 and not point.honey then return false end
        if t <= lastSent then return true end
        if not channels.bag then point.pollen, point.capacity = nil, nil end
        if not channels.history then point.buffs = nil end
        local old = pending[#pending]
        if old and old.point.t == t then
            event = event or old.point.event
            if old.sample and old.sample.system then
                extra = extra or {t=t}
                extra.system = old.sample.system
            end
            pending[#pending] = nil
        elseif #pending >= MAX_PENDING then
            -- Do not grow memory without bound or discard the t=0 anchor.
            table.remove(pending, 2)
        end
        point.event = event
        if regular and meter and t > 0 then
            local window = meter.close(clock())
            if window then
                extra = extra or {t=t}
                extra.system = window
            end
        end
        table.insert(pending, {point=point, sample=extra, counters=counters})
        if regular and snapshots then snapshots:observe(t) end
        return true
    end
    local function collect(body, row)
        table.insert(body.points, row.point)
        if schema ~= 2 then return end
        local s = row.sample
        if s then
            local scoped = {t=row.point.t}
            if channels.system then scoped.system = s.system end
            if channels.counters then scoped.field, scoped.phaseExt = s.field, s.phaseExt end
            if channels.extendedBuffs then scoped.buffsExt = s.buffsExt end
            if channels.petals then scoped.petals = s.petals end
            if scoped.system or scoped.field or scoped.phaseExt or scoped.buffsExt or scoped.petals then
                append(body, "samples", scoped)
            end
        end
        if channels.counters and row.counters then append(body, "counters", row.counters) end
    end
    local function pack(t)
        local body = {schema=schema, rev=prefs.rev, sid=sid, seq=seq, points={}}
        local first = pending[1].point.t
        while #pending > 0 and #body.points < MAX_POINTS do
            local row = pending[1]
            if row.point.t - first > 120 or (not closing and row.point.t >= t) then break end
            collect(body, table.remove(pending, 1))
        end
        if #body.points == 0 then return end
        local edge = body.points[#body.points].t
        if stars then
            for _, star in ipairs(stars:take(edge, 32)) do
                if not channels.bag then star.fullMs, star.pollenDelta = nil, nil end
                append(body, "stars", star)
            end
        end
        local token
        if snapshots and edge >= t - 1 then token = snapshots:attach(body, fits) end
        if #pending == 0 or edge >= t - 1 then nextBatch = edge + 24 end
        table.insert(parts, {body=body, token=token})
    end
    local function divide()
        local head = parts[1]
        local left, right = split(head.body)
        if not left then return false end
        head.body = right
        table.insert(parts, 1, {body=left})
        return true
    end
    local function prepare(op, body)
        local wire = device.encode(body)
        while #wire > MAX_BYTES and op == "batches" do
            if not divide() then
                self:abort()
                return
            end
            wire = device.encode(parts[1].body)
        end
        inflight = {op=op, wire=wire, failures=0}
    end
    local function begin(data, uncertain)
        if not identifier(data.sid) or data.rev ~= prefs.rev or not uint(data.started) then
            self:abort()
            return
        end
        sid, start, status = data.sid, clock(), "active"
        nextSample, nextBatch, seq, lastSent = 6, 24, 1, -1
        -- A replayed sessions request may return an old started timestamp.
        -- Never backdate a fresh reading to a lost or unobserved baseline.
        if not uncertain then
            readings = modules.Readings.new(env.readings, channels)
            lastPhase = readings:phase()
        end
        if uncertain or not sample(0, false) then
            detach()
            closing, restart, deadline = true, true, clock()+15
            return
        end
        if channels.inventory then
            snapshots = modules.Snapshots.new(env.readSnapshot, data.started, channels, schema)
            snapshots:observe(0)
        end
        if channels.stars then stars = modules.Stars.new(env.stars, channels, elapsed) end
        if channels.system then
            meter = system(env, clock())
            meter.poll(clock())
        end
        if env.watch then unwatch = env.watch(function(event) self:event(event) end) end
    end
    local function success(op, data, uncertain)
        if op == "permissions" then
            if data.stats ~= true or not uint(data.rev) then
                reset("permissions", 60)
                return
            end
            prefs, status = data, "capabilities"
        elseif op == "capabilities" then
            if not data.legacy and data.rev ~= prefs.rev then
                reset("permissions", 3)
                return
            end
            schema, channels = negotiate(prefs, data)
            if not schema then
                self:abort()
                return
            end
            run = env.guid():lower():gsub("-", "")
            if not identifier(run) then
                self:abort()
                return
            end
            status = "sessions"
        elseif op == "sessions" then
            begin(data, uncertain)
        elseif op == "batches" then
            if data.ack ~= seq then
                self:abort()
                return
            end
            local accepted = table.remove(parts, 1)
            if accepted.token then snapshots:ack(accepted.token) end
            seq += 1
        elseif op == "end" then
            reset(restart and "permissions" or "stopped", 6)
        end
    end
    local function respond(job, data, code, http)
        inflight = nil
        local op = job.op
        if status == "recheck" then
            -- Only permissions can be read by a device. No owner endpoint or
            -- speculative session write may be used to guess the remote seq.
            self:abort()
        elseif data then
            success(op, data, job.uncertain)
        elseif http == 401 or http == 403 or code == "unauthorized" or code == "disconnected" then
            self:abort()
        elseif http == 409 and code == "revision" and not closing then
            reset("permissions")
        elseif http == 409 then
            -- Close the conflicting stream immediately. Check its grant once,
            -- without starting another writer or trying a different sequence.
            if (code == "sequence" or code == "conflict") and not closing then
                reset("recheck")
            else
                self:abort()
            end
        elseif http == 412 and not job.uncertain and op == "batches" and parts[1].body.sync then
            local part = parts[1]
            part.token = snapshots:resync(part.body, part.token, fits)
            if part.body.sync then self:abort() end
        elseif http == 413 and not job.uncertain and op == "batches" then
            if not divide() then self:abort() end
        elseif http == 429 or http == 408 or http == 0 or http >= 500 or code == "invalid" then
            job.failures += 1
            if http ~= 429 then job.uncertain = true end
            inflight = job
            job.worker, job.reply, job.sent = nil, nil, nil
            due = clock() + math.min(60, 2^math.min(6, job.failures-1)) * (0.8 + math.random()*0.4)
        else
            self:abort()
        end
    end
    local function send(now)
        local job = inflight
        job.sent = now
        job.worker = env.spawn(function()
            local ok, data, code, http
            if job.op == "capabilities" then
                ok, data, code, http = pcall(device.capabilities)
            else
                ok, data, code, http = pcall(device.statistics, job.op, job.wire)
            end
            if job ~= inflight or job.sent ~= now then return end
            if not ok then data, code, http = nil, "network", 0 end
            if http == 401 or http == 403 then
                self:abort()
                return
            end
            job.reply = {data=data, code=code, status=http or 0}
        end)
    end
    function self:finish(event)
        if closing then
            restart = false
            return
        end
        if status ~= "active" or not authorized() then
            self:abort()
            return
        end
        local t = math.floor(elapsed())
        local reason = event or "manual_stop"
        closing, deadline = reason, clock()+15
        if stars then stars:finish(t, reason) end
        if t > lastSent then sample(t, false, reason) end
        if snapshots then snapshots:observe(t) end
        detach()
    end
    function self:event(event)
        if status ~= "active" or closing then return end
        if not authorized() then
            self:abort()
            return
        end
        if event == "teleport" or event == "server_hop" or event == "manual_stop" then
            self:finish(event)
        elseif (event == "disconnect" and not disconnected) or (event == "reconnect" and disconnected) then
            disconnected = event == "disconnect"
            local t = math.floor(elapsed())
            if disconnected then
                if stars then stars:finish(t, "disconnect") end
                if meter then meter.disconnect() end
                meter = nil
            else
                if stars then stars:resume() end
                if channels.system then meter = system(env, clock()) end
                nextSample = t + 6
            end
            sample(t, false, event)
            nextBatch = t
        end
    end
    local function tick()
        local now = clock()
        if status == "stopped" then return end
        if not authorized() or (deadline and now > deadline) then
            self:abort()
            return
        end
        local job = inflight
        if job and job.sent then
            local reply = job.reply
            if reply then
                respond(job, reply.data, reply.code, reply.status)
            elseif now-job.sent >= 13 then
                pcall(env.cancel, job.worker)
                respond(job, nil, "network", 0)
            end
        end
        if status == "stopped" then return end
        local t
        if status == "active" then
            t = math.floor(elapsed())
            if not closing and not disconnected then
                if meter then meter.poll(now) end
                if stars then stars:step() end
                local phase = readings:phase()
                local regular = t >= nextSample
                if regular or phase ~= lastPhase then
                    sample(t, regular)
                    lastPhase = phase
                    if regular then nextSample = t + 6 end
                end
            end
        end
        if now < due or (inflight and inflight.sent) then return end
        if not inflight then
            if status == "permissions" or status == "capabilities" or status == "recheck" then
                prepare(status == "recheck" and "permissions" or status, {schema=1})
            elseif status == "sessions" then
                prepare("sessions", {schema=1, rev=prefs.rev, run=run, history=channels.history, bag=channels.bag})
            elseif status == "active" then
                if #parts == 0 and #pending > 0 and (closing or t > nextBatch or #pending > MAX_POINTS) then
                    pack(t)
                end
                if #parts > 0 then
                    local body = parts[1].body
                    body.seq = seq
                    lastSent = body.points[#body.points].t
                    prepare("batches", body)
                elseif closing and #pending == 0 then
                    prepare("end", {schema=1, sid=sid, rev=prefs.rev, event=closing=="manual_stop" and "manual_stop" or nil})
                end
            end
        end
        if inflight then send(now) end
    end
    function self:step()
        -- Never send a host error or game object to a logger.
        if not pcall(tick) then self:abort() end
    end
    return self
end
return Telemetry
