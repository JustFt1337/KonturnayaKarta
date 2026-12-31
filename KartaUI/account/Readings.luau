-- One instance per accepted W2 session. All readers are synchronous and local.
local Readings = {}

local function read(fn, ...)
    if fn then
        local ok, a, b, c = pcall(fn, ...)
        if ok then return a, b, c end
    end
    return nil
end

local function integer(n, max)
    return type(n) == "number" and n >= 0 and n <= max and n % 1 == 0
end

local function decimal(n: any)
    if type(n) == "string" then
        if n == "0" or #n <= 30 and n:match("^[1-9]%d*$") then return n end
    elseif type(n) == "number" and n >= 0 and n < 1e30 and n % 1 == 0 then
        -- Preserve the integer actually present in CoreStats, even above
        -- 2^53. tostring may shorten it or use scientific notation.
        local text = n == 0 and "0" or string.format("%.0f", n)
        if #text <= 30 then return text end
    end
    return nil
end

local function phaseOf(state, quests)
    if not state or state.unloading or state.disconnect then return end
    if state.stop or state.serverHopActive then return "other" end
    if state.convertRun then return "convert" end
    local pass = state.farmPass
    if not pass or pass.cancelled or state.passEpoch ~= state.farmEpoch then return "other" end
    local name = pass.task
    if name == "Quests" or name == "Quest tool" or (name == "Field" and state.fieldReason == "Quests") then
        return quests and "quest" or "other"
    end
    if name == "Field" or name == "Meteors" then return "gather" end
    return "other"
end

-- buffKeys in the live tracker owns these labels, including replacement
-- tiles. Only integer stack counts / multipliers fit the wire format.
local classic = {"haste", "focus", "inspire", "bombcombo", "redboost", "blueboost", "balloonaura",
    "melody", "jbshare", "guiding", "honeymark", "pollenmark", "festivemark"}
local extended = {
    clock="wealthclock", bloat="bubblebloat", blessing="blessing", reindeerfetch="reindeerfetch",
    precision="precision", precisemark="precisemark", scorchingstar="scorchingstar",
}
local materials = {
    Oil="oil", Enzymes="enzymes", RedExtract="redextract", BlueExtract="blueextract",
    TropicalDrink="tropicaldrink", Glue="glue", Stinger="stinger",
}
local tint = { f92222="Red", ff82c9="Pink" }

local function level(label, mark)
    if not label or not label.Parent or not label.Visible then return end
    local text = label.Text
    if type(text) ~= "string" or #text > 32 then return end
    text = text:match("^%s*(.-)%s*$")
    if mark then text = text:match("^(%d+)/3$") or text end
    text = text:gsub("×", "x")
    local token = text:match("^[xX]%s*([%d%.]+)$") or text:match("^([%d%.]+)%s*[xX]?$")
    if not token or not (token:match("^%d+$") or token:match("^%d+%.0+$")) then return nil end
    local n = token and tonumber(token)
    if integer(n, 10000) then return n end
    return nil
end

local function visibleEffect(tile, levels, extra, petals)
    local bg = tile:FindFirstChild("BG")
    local icon = bg and bg:FindFirstChild("Icon")
    if not icon or not tile.Visible or not bg.Visible or not icon.Visible or icon.ImageTransparency >= 1 then return end
    local image = icon.Image
    local id = image:match("^rbxassetid://(%d+)$") or image:match("[?&]id=(%d+)%f[%D]")
    if id == "3877732821" then
        -- White Boost has a known icon but no buffs.Graph mapping. Its
        -- presence alone (including lob/token art) is not a stack count.
        local n = level(bg:FindFirstChild("Text"))
        if n then levels.whiteboost = n end
    elseif extra and id == "4097473201" and icon.ImageColor3:ToHex():lower() == "fadb09" then
        -- Dark Heat shares the asset. Do not mix in fuel or a percentage.
        local n = level(bg:FindFirstChild("Text"))
        if n then extra.flameheat = n end
    elseif petals and id == "79506050397237" then
        local color = tint[icon.ImageColor3:ToHex():lower()]
        if not color then return end
        local n = level(bg:FindFirstChild("Text"))
        local bar = bg:FindFirstChild("Bar")
        local fraction = bar and bar.Visible and bar.Size.Y.Scale
        -- Both verified definitions in BoostExtras have a ten-second bar.
        local left = if type(fraction)=="number" and fraction >= 0 and fraction <= 1
            then math.ceil(fraction * 10) else nil
        if n or left then petals[color] = {level=n, remainingSec=left} end
    end
end

local function nonempty(data)
    if data and next(data) then return data end
    return nil
end

local function effects(input, field, includeBuffs, includePetals)
    local buffs, grid = input.buffs()
    if not buffs or not grid or not grid.Parent then return end
    local graph, levels = buffs.Graph or {}, {}
    for _, name in classic do
        levels[name] = level(graph[name])
    end
    -- These are explicit presence bits in the live tracker, independent
    -- of stack labels. Missing tiles never imply a zero.
    if buffs.Bear == true then levels.bear = 1 end
    if buffs.BabyLove == true then levels.babylove = 1 end
    local extra = includeBuffs and {} or nil
    if extra then
        for key, name in extended do
            extra[name] = level(graph[key], key == "precisemark")
        end
        if buffs["Pop Star Aura"] == true then extra.popstar = 1 end
        if buffs["Gummy Star Aura"] == true then extra.gummystar = 1 end
        for key, name in materials do
            if buffs.Materials and buffs.Materials[key] == true then extra[name] = 1 end
        end
        local active = field and buffs.Fields and buffs.Fields[field]
        if active then extra.fieldboost = level(active.Text) end
    end
    local petals = includePetals and {} or nil
    -- One pass over the existing small buff grid per sample, not per frame.
    for _, tile in grid:GetChildren() do
        read(visibleEffect, tile, levels, extra, petals)
    end
    return nonempty(levels), nonempty(extra), nonempty(petals)
end

local counters = {
    ["Total Bug Kills"]="bug_kills", ["Total Boss Kills"]="boss_kills",
    ["Total Vicious Kills"]="vicious_kills", ["Total Windy Kills"]="windy_kills",
    ["Total Planters"]="planters", ["Total Sprouts"]="sprouts", ["Quests Done"]="quests",
}
local maximum = 9007199254740991
local function allowed(channels)
    return channels.stats == true and channels.history == true and channels.counters == true
end

-- The old "Collected Tickets" value only advances when Dashboard is on.
-- Read new local gain notifications instead. A label can grow from +1 to
-- +3 as the game coalesces awards. Keep its amount, never the message.
local function watchTickets(session, folder)
    if folder == session.folder and (folder or not next(session.links)) then return end
    session.folder = nil
    for _, connection in session.links do pcall(function() connection:Disconnect() end) end
    table.clear(session.links)
    if not folder then return end
    local links = session.links
    local function removed(child)
        if links[child] then
            links[child]:Disconnect()
            links[child] = nil
        end
    end
    local function added(child)
        if not allowed(session.channels) or session.folder ~= folder or links[child] or not child:IsA("TextLabel") then return end
        local seen = 0
        local function update()
            if not allowed(session.channels) or session.folder ~= folder or child.Parent ~= folder or not links[child] then return end
            local raw = child.Text:gsub("<[^>]*>", ""):match("^%s*%+%s*([%d,]+)%s+Tickets?%f[%A]")
            local n = raw and tonumber((raw:gsub(",", "")))
            if integer(n, maximum) and n > seen then
                session.tickets += n - seen
                seen = n
            end
        end
        links[child] = child:GetPropertyChangedSignal("Text"):Connect(update)
        update()
    end
    links.removed = folder.ChildRemoved:Connect(removed)
    links.added = folder.ChildAdded:Connect(added)
    session.folder = folder
end

local function observed(session, t)
    local input = session.input
    local stats = read(input.counters)
    local values = {}
    if stats then
        for name, key in counters do
            local n = stats[name]
            if integer(n, maximum) then values[key] = n end
        end
    end
    local folder = read(input.alerts)
    read(watchTickets, session, folder)
    if session.folder and integer(session.tickets, maximum) then values.tickets = session.tickets end
    if not next(values) then return end
    -- Source totals can predate W2 consent. Baseline every key when first
    -- observed. On a drop, start a new epoch for the whole sparse vector
    -- and rebase unchanged counters to avoid counting their prior totals.
    for key, n in values do
        if session.last[key] and n < session.last[key] then
            session.epoch += 1
            session.base = table.clone(session.last)
            break
        end
    end
    for key, n in values do
        if not session.last[key] then session.base[key] = n
        elseif n < session.last[key] then session.base[key] = 0 end
        session.last[key] = n
        values[key] = n - session.base[key]
    end
    return {t=t, epoch=session.epoch, values=values}
end

function Readings.new(input, channels)
    local session = {input=input, channels=channels, links={}, tickets=0, epoch=0, base={}, last={}}
    function session:phase()
        if not self.closed and channels.stats == true and channels.history == true then
            return phaseOf(read(input.state), allowed(channels))
        end
        return nil
    end
    function session:sample(t)
        if self.closed then return end
        if not allowed(channels) then watchTickets(self, nil) end
        if channels.stats ~= true then return end
        local honey, pollen, capacity = read(input.core, channels.bag == true)
        local point = {t=t, honey=decimal(honey)}
        if t == 0 and not point.honey then return point end
        if channels.bag == true then point.pollen, point.capacity = decimal(pollen), decimal(capacity) end
        if channels.history ~= true then return point end
        local phase = self:phase()
        point.phase = if phase == "quest" then "other" else phase
        local field = allowed(channels) and read(input.field)
        if type(field) ~= "string" or #field > 64 or not field:match("^[A-Za-z0-9][A-Za-z0-9 _.'()&%-]*$") then
            field = nil
        end
        local levels, extra, petals = read(effects, input, field,
            allowed(channels) and channels.extendedBuffs == true, allowed(channels) and channels.petals == true)
        point.buffs = levels
        if not allowed(channels) then return point end
        local sample
        if field or extra or petals or phase == "quest" then
            sample = {t=t, field=field, buffsExt=extra, petals=petals, phaseExt=phase == "quest" and "quest" or nil}
        end
        return point, sample, observed(self, t)
    end
    function session:close()
        self.closed = true
        watchTickets(self, nil)
        table.clear(self.base)
        table.clear(self.last)
        self.tickets = 0
    end
    return session
end

return Readings
