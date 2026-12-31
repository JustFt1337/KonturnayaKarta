-- Session-local observations of the Boost Helper auras. Neither HUD presets
-- nor the separate diagnostic journal own the IDs or the payout window.
local Stars = {}
Stars.__index = Stars
local kinds = {"popstar", "scorchingstar", "gummystar"}
local ends = {disconnect=true, teleport=true, server_hop=true, manual_stop=true,
    shutdown=true, session_end=true, reset=true, stopped=true, timeout=true}

local function permitted(channels)
    return channels.stats == true and channels.history == true and channels.stars == true
end

local function number(n)
    return type(n) == "number" and n >= 0 and n < 1e30
end

local function decimal(n: number?)
    if type(n) == "number" and number(math.abs(n)) and n % 1 == 0 then
        local text = string.format("%.0f", n)
        if #text <= (n < 0 and 31 or 30) then return n == 0 and "0" or text end
    end
    return nil
end

local function delta(start, last)
    if number(start) and number(last) then return decimal(last - start) end
    return nil
end

function Stars.new(input, channels, epochClock)
    return setmetatable({
        input=input, channels=channels, clock=epochClock, serial=0,
        open={}, ready={}, idle={}, closed=not permitted(channels),
    }, Stars)
end

local function unbind(self)
    local link = self.link
    self.link = nil
    if link then pcall(function() link:Disconnect() end) end
end

local function watch(self)
    if self.link or not self.input.listen then return end
    local star = self.open.gummystar
    local ok, link = pcall(self.input.listen, function(amount, tagged)
        local payout = self.payout
        if not payout or self.open.gummystar ~= star or self.closed or not permitted(self.channels) then return end
        if not number(amount) or amount <= 0 then return end
        local at = self.clock()
        if at < payout.since or at > payout.since + 10 then return end
        local key = tagged and "tagged" or "generic"
        payout[key] = (payout[key] or 0) + amount
    end)
    if ok then self.link = link end
end

local function close(self, kind, reason, boundary)
    local r = self.open[kind]
    self.open[kind] = nil
    local payout
    if kind == "gummystar" then
        payout, self.payout = self.payout, nil
        unbind(self)
    end
    local start = math.floor(r.start :: number)
    local ms: number = math.round((r.last - r.start) * 1000)
    if boundary and boundary < start then return end
    -- A disconnect may leave the last batch point behind the observing
    -- clock. Keep a partial interval only, without totals from beyond it.
    local clipped = boundary and (boundary - start) * 1000 < ms
    if clipped then ms = (boundary - start) * 1000 end
    local complete = reason == "ended" and not r.partial and not clipped and ms > 0
    local event = {
        kind=kind, id=r.id, t=start, ms=ms, field=r.field, complete=complete,
        reason=if reason == "ended" and not complete then "incomplete" else reason,
        estimated=false, basis="balance",
    }
    if kind == "gummystar" then
        -- Missing credits do not establish a payout of zero. Generic Honey
        -- Tokens are an estimate even if the full ten seconds were observed.
        local tagged = payout and payout.tagged
        event.basis = if tagged then "tagged_tokens" else "generic_tokens"
        event.estimated = not tagged
        if not clipped and payout then event.honeyDelta = decimal(tagged or payout.generic) end
    elseif not clipped and ms > 0 then
        event.honeyDelta = delta(r.honey, r.lastHoney)
    end
    if not clipped then
        event.peak, event.lastRaw = r.peak, r.lastRaw
        if self.channels.bag == true then
            if r.fullTime then event.fullMs = math.min(ms, math.round(1000 * r.fullTime)) end
            if ms > 0 then event.pollenDelta = delta(r.pollen, r.lastPollen) end
        end
    end
    if #self.ready >= 128 then table.remove(self.ready, 1) end
    table.insert(self.ready, event)
end

local function observe(self, kind, frame, at, raw)
    local r = self.open[kind]
    if not r then
        self.serial += 1
        local field = frame.field
        if type(field) ~= "string" or #field > 64 or not field:match("^[A-Za-z0-9][A-Za-z0-9 _.'()&%-]*$") then
            field = nil
        end
        r = {id=self.serial, start=at, field=field, honey=frame.honey, partial=not self.idle[kind]}
        if self.channels.bag == true then
            r.pollen = frame.pollen
            if type(frame.full) == "boolean" then r.fullTime = 0 end
        end
        self.open[kind], self.idle[kind] = r, nil
    elseif r.missing or at - r.last > 1 then
        r.partial, r.missing, r.fullTime = true, nil, nil
        -- A transient missing tile never pays out.
        if kind == "gummystar" then self.payout = nil end
    elseif r.fullTime and r.full then
        r.fullTime += at - r.last
    end
    r.last, r.lastHoney = at, frame.honey
    if self.channels.bag == true then
        r.lastPollen, r.full = frame.pollen, frame.full
        if type(frame.full) ~= "boolean" then r.fullTime = nil end
    end
    -- Only a validated stack/score may cross the boundary, never arbitrary UI text.
    if self.input.score and type(raw) == "string" and #raw <= 32 and raw:match("^ *[xX]? *%d[%d,. ]*[kK]? *$") then
        local score = self.input.score(raw)
        if number(score) and score <= 2147483647 and score % 1 == 0 then
            r.lastRaw, r.peak = raw, math.max(r.peak or score, score)
        end
    end
end

function Stars:step()
    if self.closed then return end
    if not permitted(self.channels) then
        self:clear()
        return
    end
    local at = self.clock()
    if not number(at) or (self.last and at <= self.last) then return end
    local ok, frame = pcall(self.input.read, self.channels.bag == true)
    if not ok or not frame then
        if self.last and at - self.last > 1 then
            for _, kind in kinds do
                local r = self.open[kind]
                if r then
                    if kind == "gummystar" and r.missing and self.last - r.missing >= .6 then
                        -- The signal can still settle a confirmed payout while the HUD is unavailable.
                        if at >= r.missing + 10 then close(self, kind, "ended") end
                    else
                        close(self, kind, "lost")
                        self.idle[kind] = false -- ignore the same aura until an idle frame
                    end
                end
            end
        end
        return
    end
    local gap = self.last and (at - self.last > 1 or self.character ~= frame.character or self.field ~= frame.field)
    self.last, self.character, self.field = at, frame.character, frame.field
    for _, kind in kinds do
        local raw = frame.active[kind]
        local r = self.open[kind]
        if gap and self.idle[kind] then self.idle[kind] = nil end
        if r and gap and not r.missing then r.partial = true end
        if kind == "gummystar" and self.payout and (at >= self.payout.since + 10 or raw and at - self.payout.since >= .6) then
            close(self, kind, if at >= self.payout.since + 10 then "ended" else "replaced")
            self.idle[kind], r = true, nil
        end
        if raw and self.idle[kind] == false then continue end
        if raw then
            observe(self, kind, frame, at, raw)
        elseif r then
            -- Boost Helper waits 0.6s to confirm that the tile is gone.
            -- Credit Gummy from the first absence, even inside that debounce.
            r.missing = r.missing or at
            if kind == "gummystar" then
                self.payout = self.payout or {since=r.missing}
            elseif at - r.missing >= .6 then
                close(self, kind, "ended")
                self.idle[kind] = true
            end
        else
            self.idle[kind] = true
        end
    end
    if self.open.gummystar then watch(self) end
end

function Stars:take(t, limit)
    if not permitted(self.channels) then self:clear() end
    local rows, keep = {}, {}
    for _, event in self.ready do
        if t - event.t >= 48 * 3600 then continue end
        if #rows < math.min(limit or 32, 32) and 1000 * event.t + event.ms <= t * 1000 then
            if self.channels.bag ~= true then event.fullMs, event.pollenDelta = nil, nil end
            table.insert(rows, event)
        else
            table.insert(keep, event)
        end
    end
    self.ready = keep
    return rows
end

function Stars:finish(t, reason)
    if self.closed then return end
    if not permitted(self.channels) then
        self:clear()
        return
    end
    self.closed = true
    self.canResume = reason == "disconnect"
    for _, kind in kinds do
        if self.open[kind] then
            close(self, kind, if ends[reason] then reason else "session_end", t)
            self.idle[kind] = false
        else
            self.idle[kind] = nil
        end
    end
    self.last, self.character, self.field = nil, nil, nil
    unbind(self)
end

function Stars:resume()
    if self.canResume and permitted(self.channels) then
        -- Reconnect stays in the same SID. Keep queued rows and the serial.
        self.closed, self.canResume = false, false
    end
end

function Stars:clear()
    self.canResume = false
    self.closed, self.payout, self.character, self.field = true, nil, nil, nil
    unbind(self)
    table.clear(self.ready)
    table.clear(self.open)
    table.clear(self.idle)
end

return Stars
