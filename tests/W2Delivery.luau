-- Pure Luau. Run with luau tests/W2Delivery.luau at the repository root.
local Telemetry = require("../KartaUI/account/Telemetry")
local startUtc = 1800000000

-- Deterministic JSON for this fixture's printable strings. Preserve the body
-- corresponding to each immutable wire even if the sender later splits it.
local function encode(data: any)
    if type(data) == "string" then return string.format("%q", data) end
    if type(data) ~= "table" then return tostring(data) end
    local items = {}
    if #data > 0 then
        for i, value in ipairs(data) do items[i] = encode(value) end
        return "[" .. table.concat(items, ",") .. "]"
    end
    for name, value in pairs(data) do table.insert(items, encode(name) .. ":" .. encode(value)) end
    table.sort(items)
    return "{" .. table.concat(items, ",") .. "}"
end
local function copy(t)
    if type(t) ~= "table" then return t end
    local result = {}
    for key, value in pairs(t) do result[key] = copy(value) end
    return result
end

local function setup(config)
    local f = {
        clock=0, allowed=true, calls={}, batches={}, ends={}, sessions={}, observed={}, acks={},
        cancelled=0, closed=0, detached=0, cleared=0, permissions=0, sampled=0, rev=8,
        phase="gather", honey="0", opened=0, starSent=false,
    }
    local replies = config.replies or {}
    local grants = config.grants or {stats=true, history=true, inventory=true, counters=true, bag=true}
    local docs, device = {}, {}
    function device.encode(data)
        local wire = encode(data)
        docs[wire] = copy(data)
        return wire
    end
    function device.capabilities()
        table.insert(f.calls, "capabilities")
        if config.legacy then return {schemas={1},legacy=true}, nil, 404 end
        return {rev=f.rev, schemas={1,2}, channels=copy(grants)}, nil, 200
    end
    function device.statistics(op, wire)
        table.insert(f.calls, op)
        local body = assert(docs[wire])
        if op == "permissions" then
            f.permissions += 1
            local prefs = copy(grants)
            prefs.rev = f.rev
            return prefs, nil, 200
        elseif op == "sessions" then
            table.insert(f.sessions, body)
            if config.lostSession and #f.sessions == 1 then return nil, "network", 0 end
            return {sid=string.format("%032x", #f.sessions), started=startUtc, rev=f.rev}, nil, 200
        elseif op == "end" then
            table.insert(f.ends, body)
            return {ok=true}, nil, 200
        end
        assert(op == "batches")
        table.insert(f.batches, {wire=wire, data=body, at=f.clock})
        local reply = table.remove(replies, 1)
        if reply == "hang" then
            f.waiting = coroutine.running()
            return coroutine.yield()
        end
        if reply == "throw" then error("simulated network error") end
        if type(reply) == "number" then return nil, "network", reply end
        if type(reply) == "string" then return nil, reply, 409 end
        return {ack=body.seq, duplicate=#f.batches>1}, nil, 200
    end

    local env = {
        clock=function() return f.clock end,
        guid=function() return string.format("%032x", #f.sessions+101) end,
        spawn=function(fn)
            local worker = coroutine.create(fn)
            local ok, err = coroutine.resume(worker)
            assert(ok, err)
            return worker
        end,
        cancel=function(worker)
            f.cancelled += 1
            -- A transport cancellation may not interrupt an in-progress OS call.
            if not config.late then coroutine.close(worker) end
        end,
        frames=function(fn)
            f.frame = fn
            return function() f.frame = nil end
        end,
        ping=function() return 0.025 end,
        watch=function(fn)
            f.event = fn
            return function()
                f.detached += 1
                f.event = nil
            end
        end,
    }
    local modules = {Readings={}, Snapshots={}, Stars={}}
    function modules.Readings.new()
        f.opened += 1
        f.anchor = f.clock
        return {
            phase=function() return f.phase end,
            sample=function(_, t)
                f.sampled += 1
                local point = {t=t, honey=f.honey, phase=f.phase, pollen="15", capacity="10", buffs={focus=1}}
                return point, {t=t, field=config.large or "Rose Field"}, {t=t, epoch=0, values={quests=t}}
            end,
            close=function() f.closed += 1 end,
        }
    end
    function modules.Snapshots.new()
        return {
            observe=function(_, t) table.insert(f.observed, t) end,
            clear=function() f.cleared += 1 end,
            attach=function(_, body, fits)
                local t = body.points[#body.points].t
                if config.patch and t > 24 then
                    body.sync = {stock={base=24, put={Oil="4"}, checksum=123}}
                else
                    body.native = {stock={Oil="3"}}
                end
                if config.fits then config.fits(body, fits) end
                return t
            end,
            resync=function(_, body, token)
                body.sync, body.native = nil, {stock={Oil="4"}}
                return token
            end,
            ack=function(_, token) table.insert(f.acks, token) end,
        }
    end
    function modules.Stars.new()
        return {
            take=function(_, t)
                if f.starSent then return {} end
                f.starSent = true
                return {{id=1, t=0, kind="pop", fullMs=1, ms=t*1000, pollenDelta="1"}}
            end,
            step=function() end, finish=function() end, clear=function() end,
        }
    end
    f.sender = Telemetry.new(modules, env, device, function() return f.allowed end)
    function f:tick()
        if self.frame then self.frame(0.25) end
        self.sender:step()
        self.clock += 0.25
    end
    function f:untilTime(t)
        while self.clock <= t do self:tick() end
    end
    function f:waitFor(predicate, seconds)
        local deadline = self.clock + (seconds or 35)
        while not predicate() and self.clock < deadline do self:tick() end
        assert(predicate(), "deadline reached at " .. self.clock .. "s, last operation " .. tostring(self.calls[#self.calls]))
    end
    function f:waitBatch(n, seconds)
        self:waitFor(function() return #self.batches >= n end, seconds)
        return self.batches[n].data
    end
    return f
end

-- Permission is a precondition to sampling. No runtime is started without stats.
do
    local f = setup({grants={stats=false}})
    f:untilTime(50)
    assert(#f.calls == 1 and f.opened == 0 and f.sampled == 0)
end

-- The real zero anchor survives. The last phase within the same second wins,
-- and the six-second system window stays associated with that point.
do
    local f = setup({grants={stats=true, history=true, bag=false, counters=true, system=true}})
    f:untilTime(1)
    assert(table.concat(f.calls,",") == "permissions,capabilities,sessions")
    f:untilTime(f.anchor + 6)
    f.phase = "other"
    f:tick()
    f.phase = "convert"
    f:tick()
    local body = f:waitBatch(1)
    assert(body.schema == 2 and body.points[1].honey == "0" and body.points[1].t == 0)
    assert(#body.points == 5 and body.points[2].t == 6 and body.points[2].phase == "convert")
    assert(#body.extra.samples == 5 and #body.extra.counters == 5)
    local sys = body.extra.samples[2].system
    assert(sys.frames == 24 and sys.ms == 6000 and sys.pingLastMs == 25)
    for _, point in ipairs(body.points) do assert(not point.pollen and not point.capacity) end
    assert(not body.native and not body.sync and #f.observed == 0)
    f.sender:finish()
    local last = f:waitBatch(2)
    assert(last.points[1].event == "manual_stop")
    f:waitFor(function() return f.sender:stopped() end)
    assert(#f.ends == 1 and f.ends[1].event == "manual_stop" and not f.frame and not f.event)
end

-- Missing honey closes the empty run without inventing t=0. Only a fresh
-- permissions/sessions cycle can supply the next actual first observation.
do
    local f = setup({})
    f.honey = nil
    f:untilTime(3)
    assert(#f.ends == 1 and not f.ends[1].event and #f.batches == 0 and #f.observed == 0)
    f.honey = "123456789012345678901234567890"
    local body = f:waitBatch(1, 45)
    assert(f.permissions == 2 and #f.sessions == 2 and f.sessions[1].run ~= f.sessions[2].run)
    assert(body.points[1].honey == f.honey and body.points[1].t == 0 and body.seq == 1)
end

-- An ambiguous session start is replayed with the same run. Its old start
-- cannot anchor a new reading. End that session and negotiate a fresh run.
do
    local f = setup({lostSession=true})
    local body = f:waitBatch(1, 45)
    assert(#f.sessions == 3 and f.opened == 1 and f.permissions == 2)
    assert(f.sessions[1].run == f.sessions[2].run and f.sessions[3].run ~= f.sessions[2].run)
    assert(#f.ends == 1 and not f.ends[1].event and body.sid ~= f.ends[1].sid)
    assert(body.points[1].t == 0 and body.seq == 1)
end

-- All uncertain failures must replay the same bytes and sequence, while
-- observations continue. A duplicate receipt is sufficient to move forward.
do
    local f = setup({replies={429, 503, "throw", 408, 0}})
    local body = f:waitBatch(6, 90)
    assert(body.seq == 1 and #f.acks == 0)
    for i = 2, 6 do
        assert(f.batches[i].wire == f.batches[1].wire)
        assert(f.batches[i].at > f.batches[i-1].at + 0.75)
    end
    local nextBody = f:waitBatch(7)
    assert(f.acks[1] == 24 and nextBody.seq == 2 and nextBody.points[1].t == 30)
    assert(#f.observed > 6)
end

do
    local f = setup({replies={"hang"}})
    f:waitBatch(1)
    f:untilTime(f.batches[1].at+12)
    assert(#f.batches == 1 and #f.acks == 0)
    f:waitBatch(2)
    assert(f.cancelled == 1 and f.batches[1].wire == f.batches[2].wire)
    f:tick()
    assert(f.acks[1] == 24)
end

-- A grant can disappear while a worker is stuck. No detached callback can
-- persist the old data, start a new run, or acknowledge the frozen snapshot.
do
    local f = setup({replies={"hang"}, late=true})
    f:waitBatch(1)
    f.allowed = false
    f:tick()
    assert(f.cancelled == 1 and f.cleared == 1 and f.closed == 1 and f.detached == 1 and not f.event)
    assert(coroutine.resume(f.waiting, {ack=1}, nil, 200))
    f.allowed = true
    f:untilTime(180)
    assert(f.sender:stopped() and #f.acks == 0 and #f.batches == 1 and f.permissions == 1)
end

-- 413 is a definitive rejection. Keep snapshots and star endings on the
-- right, and partition the point-scoped rows without replaying a stored t.
do
    local f = setup({replies={413}, grants={
        stats=true, history=true, inventory=true, counters=true, stars=true, bag=false,
    }})
    local large = f:waitBatch(1)
    local left, right = f:waitBatch(2), f:waitBatch(3)
    assert(#large.points == 5 and left.seq == 1 and right.seq == 2)
    assert(not left.native and right.native.stock.Oil == "3" and #f.acks == 0)
    assert(not left.extra.stars and #right.extra.stars == 1)
    assert(not right.extra.stars[1].pollenDelta and not right.extra.stars[1].fullMs)
    local index = 0
    for _, part in ipairs({left,right}) do
        assert(#part.points == #part.extra.samples and #part.points == #part.extra.counters)
        for i, point in ipairs(part.points) do
            index += 1
            assert(large.points[index].t == point.t)
            assert(point.t == part.extra.samples[i].t and point.t == part.extra.counters[i].t)
        end
    end
    f:tick()
    assert(index == 5 and #f.acks == 1 and f.acks[1] == 24)
end

-- Trigger byte-based splitting independently of the 24-point ceiling. Large
-- fixture strings stand in for encoded payloads; the wire counts UTF-8 bytes.
do
    local checked = false
    local f = setup({large=string.rep("🐝", 8200), fits=function(body, fits)
        if checked then return end
        local native = body.native
        assert(not fits(body))
        local probe = {native={gear={value=string.rep("X",120*1024)}}}
        assert(#encode(probe) < 128*1024 and not fits(probe))
        probe.native = native
        assert(fits(probe))
        checked = true
    end})
    local left, right = f:waitBatch(1), f:waitBatch(2)
    assert(checked and #left.points + #right.points == 5 and not left.native and right.native)
    for _, batch in ipairs(f.batches) do assert(#batch.wire <= 128*1024) end
end

-- On 412 only a rejected patch may be rebuilt. A timeout followed by a
-- different rejection may have committed; never mutate those bytes.
do
    local f = setup({patch=true, replies={true,412}})
    local patch = f:waitBatch(2, 60)
    local full = f:waitBatch(3)
    assert(patch.sync.stock.base == 24 and not full.sync and full.native.stock.Oil == "4")
    assert(patch.seq == full.seq and encode(patch.points) == encode(full.points))
    f:tick()
    assert(#f.acks == 2 and f.acks[2] == 48)
    local uncertain = setup({replies={0,413}})
    uncertain:waitBatch(2)
    uncertain:tick()
    assert(uncertain.sender:stopped() and #uncertain.acks == 0)
end

for _, reason in ipairs({"conflict", "sequence", 401, 403}) do
    local f = setup({replies={reason}})
    f:untilTime(100)
    assert(f.sender:stopped() and #f.batches == 1 and #f.acks == 0)
    assert(f.cleared == 1 and f.closed == 1 and f.detached == 1)
    assert(f.permissions == (if type(reason) == "string" then 2 else 1))
end

do
    local f = setup({replies={"revision"}})
    local old = f:waitBatch(1)
    f.rev += 1
    local new = f:waitBatch(2)
    assert(f.permissions == 2 and new.rev == f.rev and old.sid ~= new.sid)
    assert(new.seq == 1 and new.points[1].t == 0 and f.cleared == 1)
end

do
    local f = setup({legacy=true})
    local body = f:waitBatch(1)
    assert(body.schema == 1 and not body.extra and body.native and f.sessions[1].schema == 1)
end

-- The old worker returns after the timeout, just after the retry succeeded.
-- Its obsolete reply must not revoke the current attempt's receipt.
do
    local f = setup({replies={"hang"}, late=true})
    f:waitBatch(2, 50)
    assert(coroutine.resume(f.waiting, nil, "network", 0))
    f:tick()
    assert(#f.acks == 1 and f.acks[1] == 24, "late failure overwrote accepted retry")
end

-- Keep sampling during a long interrupted upload with sustained phase
-- changes. Each accepted point occurs once and no batch crosses 120s.
do
    local f = setup({replies={503,503,503,503,503,503,503,503,503,503}})
    f:waitBatch(1)
    while #f.batches <= 10 and f.clock < 500 do
        f.phase = if f.phase == "convert" then "gather" else "convert"
        f:tick()
    end
    assert(#f.batches == 11)
    f:untilTime(f.clock + 30)
    local prev, seq, total = -1, 0, 0
    for i = 11, #f.batches do
        local batch = f.batches[i].data
        seq += 1
        assert(seq == batch.seq and #batch.points <= 24)
        assert(batch.points[#batch.points].t - batch.points[1].t <= 120)
        for _, point in ipairs(batch.points) do
            assert(point.t > prev)
            prev = point.t
            total += 1
        end
    end
    assert(total <= 5 + 120 + 8 and total > 100)
end

-- Lifecycle signals are observed, never inferred from transport retries.
do
    local f = setup({grants={stats=true, history=true, system=true}})
    f:untilTime(4)
    f.event("reconnect")
    f.event("disconnect")
    assert(not f.frame)
    local first = f:waitBatch(1)
    assert(first.points[#first.points].event == "disconnect")
    local samples = f.sampled
    f:untilTime(12)
    assert(f.sampled == samples)
    f.event("reconnect")
    assert(f.frame)
    local restored = f:waitBatch(2)
    assert(restored.points[1].event == "reconnect")
    f:untilTime(17)
    f.event("server_hop")
    local last = f:waitBatch(3)
    assert(last.points[#last.points].event == "server_hop")
    f:untilTime(23)
    assert(f.sender:stopped() and not f.event)
    assert(#f.ends == 1 and not f.ends[1].event)
end
print("W2Delivery OK")
