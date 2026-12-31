-- One instance per granted W2 session. The reader copies only protocol fields.
local Snapshots = {}
local kinds = {"overview", "gear", "stock"}
local nectars = {"Comforting", "Motivating", "Satisfying", "Refreshing", "Invigorating"}
local slots = {"King Beetle", "Moon", "Ant", "Shell", "Stick Bug", "Cog", "Star"}
local passives = {"Pop Star", "Scorching Star", "Gummy Star", "Star Shower", "Guiding Star", "Star Saw"}
local chains = {"Black Bear", "Mother Bear", "Panda Bear", "Science Bear", "Dapper Bear", "Spirit Bear"}
-- Graph Studio labels are NOT stock keys. Preserve the observed ID in stock.
local resources = {
    "Stinger", "Micro-Converter", "Gumdrops", "Super Smoothie", "Field Dice", "Loaded Dice",
    "Glitter", "Jelly Beans", "Red Extract", "Blue Extract", "Cloud Vial", "Ticket", "Oil",
    "Enzymes", "Glue", "Tropical Drink", "Purple Potion", "Smooth Dice",
}

local function read(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, value = pcall(fn, ...)
    if ok then return value end
    return nil
end

local function nonempty(data)
    if type(data) == "table" and next(data) ~= nil then return data end
    return nil -- HttpService encodes an empty table as an array, not a map.
end

local function keys(data)
    local list = {}
    for key in pairs(data) do
        if type(key) == "string" then table.insert(list, key) end
    end
    table.sort(list)
    return list
end

local function label(s)
    if type(s) == "string" and #s <= 64 and s:match("^[%w][%w .'()&%-]*$") then return s end
    return nil
end

local function count(n)
    if type(n) == "number" and n >= 0 and n < 2^31 and n % 1 == 0 then return n end
    return nil
end

local function quantity(n: any)
    if type(n) == "number" and n >= 0 and n < 1e30 and n % 1 == 0 then
        return n == 0 and "0" or string.format("%.0f", n)
    end
    if type(n) == "string" and #n <= 30 and (n == "0" or n:match("^[1-9]%d*$")) then return n end
    return nil
end

local function stock(eggs)
    if type(eggs) ~= "table" then return nil end
    local result, size = {}, 0
    for id, amount in pairs(eggs) do
        if type(id) == "string" and #id <= 48 and id:match("^[%w_%-]+$") then
            local value = quantity(amount)
            if value then
                size += 1
                if size > 512 then return nil end -- never truncate a base and infer drops
                result[id] = value
            end
        end
    end
    return nonempty(result)
end

local function nectar(bars)
    local result = {}
    for _, name in ipairs(nectars) do
        local scale = read(function() return bars[name].Size.Y.Scale end)
        if type(scale) == "number" and scale >= 0 and scale <= 1 then
            result[name] = math.floor(scale * 86400)
        end
    end
    return nonempty(result)
end

local function planters(env, schema)
    local plants = read(env.planters)
    if type(plants) ~= "table" or #plants > 3 then return nil end
    local rows = {}
    for _, plant in ipairs(plants) do
        if type(plant) ~= "table" or not label(plant.name) or not label(plant.field) then continue end
        local row = {name=plant.name, field=plant.field}
        local growth = read(function() return plant.percent.Value end)
        if type(growth) == "number" and growth >= 0 and growth <= 1 then
            row.growth = math.floor(growth * 100)
            if schema == 2 and env.planterTimeLeft then
                -- Seconds to the configured harvest target, not a growth percentage.
                local ok, _, _, _, seconds = pcall(env.planterTimeLeft, plant, false, false, true)
                if ok then row.remaining = count(seconds) end
            end
        end
        for _, name in ipairs(nectars) do
            local fields = env.planterInfo and env.planterInfo[name:lower()]
            if fields and table.find(fields, row.field) then
                if row.nectar then
                    row.nectar = nil
                    break
                end
                row.nectar = name
            end
        end
        table.insert(rows, row)
    end
    if #plants > 0 and #rows == 0 then return nil end
    return rows
end

local function blender(env, cache)
    local b = cache.BlenderState
    local amount: number? = b and count(b.Count)
    if not amount or amount == 0 or not label(b.Recipe) then return nil end
    local result = {name=b.Recipe, count=amount}
    if type(b.StartTime) ~= "number" or b.StartTime < 0 then return result end
    result.start = count(math.floor(b.StartTime)) -- game playtime, not Unix time
    local recipe = read(env.secureCall, env.gameApi.Blender, b.Recipe)
    local clock = read(env.serverTime)
    if recipe and type(recipe.Time) == "number" and recipe.Time > 0 and recipe.Time < math.huge
        and type(cache.LoadTime) == "number" and type(cache.PlaytimeAtLoad) == "number"
        and type(clock) == "number" and clock >= cache.LoadTime then
        local elapsed = cache.PlaytimeAtLoad + (cache.OfflineProgressTime or 0)
            + (clock - cache.LoadTime) - b.StartTime
        if elapsed >= 0 and elapsed < math.huge then
            result.estimate = math.min(amount, math.floor(elapsed / recipe.Time))
            result.remaining = count(math.max(0, math.ceil(amount * recipe.Time - elapsed)))
        end
    end
    return result
end

local function quests(env, cache)
    local totals = cache.Totals or {}
    local result, size = {}, 0
    if count(totals.DBQuests) then
        result["Dapper Bear"] = totals.DBQuests
        size += 1
    end
    local counts = totals.QuestPoolCounts or {}
    for _, name in ipairs(keys(counts)) do
        if size == 48 then break end
        if label(name) and not result[name] and count(counts[name]) then
            -- Keep raw pools, including Polar Bear and separate repeatable chains.
            result[name] = counts[name]
            size += 1
        end
    end
    local data = read(env.questData)
    if data and cache.Quests and cache.Quests.Completed then
        local completed = {}
        for _, name in ipairs(cache.Quests.Completed) do completed[name] = true end
        for _, npc in ipairs(chains) do
            if size == 48 then break end
            if result[npc] then continue end
            local chain = data[npc:lower():gsub(" ", "")] or {}
            for i = #chain, 1, -1 do
                if completed[chain[i]] then
                    result[npc] = i
                    size += 1
                    break
                end
            end
        end
    end
    return nonempty(result)
end

local function printable(text: string)
    local n = utf8.len(text)
    if not n or n == 0 or n > 100 or text:find("%c") then return false end
    for _, code in utf8.codes(text) do
        if code >= 127 and code <= 160 or code == 173 or code == 0xFEFF
            or code >= 0x2000 and code <= 0x200F or code >= 0x2028 and code <= 0x202F then
            return false
        end
    end
    return true
end

local function amulets(env, cache, schema)
    local result = {}
    for key, amulet in pairs(cache.Amulets or {}) do
        if type(amulet) ~= "table" or not label(amulet.Type) then continue end
        local slot
        for _, name in ipairs(slots) do
            if key == name or amulet.Type:match(name .. " Amulet$") then
                slot = name
                break
            end
        end
        if not slot then continue end
        local row = {name=amulet.Type}
        local description = read(env.secureCall, env.gameApi.Amulets, amulet)
        if type(description) == "string" then
            local mods, names = {}, {}
            for line in description:gmatch("[^\r\n]+") do
                if #mods == 16 then break end
                if not printable(line) then continue end
                table.insert(mods, line)
                local name = line:match("^%s*Passive:%s*(.-)%s*$")
                if schema == 2 and name and #names < 2 and table.find(passives, name)
                    and not table.find(names, name) then table.insert(names, name) end
            end
            row.mods, row.passives = nonempty(mods), nonempty(names)
        end
        result[slot] = row
    end
    return nonempty(result)
end

local function eligible(env, cache, offer)
    if not cache or not count(offer.CycleCount) or not count(offer.CycleLimit) then return nil end
    if offer.CycleCount >= offer.CycleLimit then return false end
    if type(offer.Cost) ~= "table" or #offer.Cost > 12 then return nil end
    for _, cost in ipairs(offer.Cost) do
        if cost.Category == "Honey" then
            local honey = read(env.honey)
            if type(honey) ~= "number" or type(cost.Amount) ~= "number" then return nil end
            if honey < cost.Amount then return false end
        else
            local allowed = read(env.secureCall, env.gameApi.ItemPackages.PlayerHas, cost, cache)
            if type(allowed) ~= "boolean" then return nil end
            if not allowed then return false end
        end
    end
    for _, requirement in ipairs(offer.Requirements or {}) do
        local allowed = read(env.secureCall, env.gameApi.StatReqs, cache, requirement)
        if type(allowed) ~= "boolean" then return nil end
        if not allowed then return false end
    end
    return true
end

local function shop(env, cache)
    local offers = read(env.secureCall, env.gameApi.CyclingShopTools.GetCache)
    if type(offers) ~= "table" then return nil end
    local rows = {}
    for _, id in ipairs(keys(offers)) do
        if #rows == 16 then break end
        local offer = offers[id]
        if type(offer) ~= "table" or not label(offer.DisplayName) then continue end
        local row = {name=offer.DisplayName, nextUpdate=count(offer.NextUpdate)}
        local pack = offer.Packs and offer.Packs[1]
        local quality = pack and pack.Quality
        if type(quality) == "number" and quality >= 0 and quality <= 1 then
            row.quality = math.round(quality * 10000)
        end
        local reqs = offer.Requirements or {}
        if #reqs <= 8 then
            local amounts = {}
            for _, req in ipairs(reqs) do
                if not count(req.Amount) then break end
                table.insert(amounts, req.Amount)
            end
            if #amounts == #reqs then row.requirements = nonempty(amounts) end
            row.eligible = read(eligible, env, cache, offer)
        end
        table.insert(rows, row)
    end
    return nonempty(rows)
end

function Snapshots.reader(env)
    return function(kind, schema)
        local cache = read(env.gameApi.Cache, env.gameApi)
        if kind == "stock" then return cache and stock(cache.Eggs) end
        if kind == "overview" then
            local bars = read(env.nectar)
            return nonempty({
                field=label(read(env.field)),
                nectar=bars and read(nectar, bars),
                planters=read(planters, env, schema),
                blender=cache and read(blender, env, cache),
            })
        end
        if kind == "gear" then
            return nonempty({
                quests=cache and read(quests, env, cache),
                amulets=cache and read(amulets, env, cache, schema),
                shop=read(shop, env, cache),
            })
        end
        return nil
    end
end

local function checksum(items)
    local a, b = 1, 0
    for _, key in ipairs(keys(items)) do
        local line = key .. ":" .. items[key] .. "\n"
        for i = 1, #line do
            a = (a + string.byte(line, i)) % 65521
            b = (b + a) % 65521
        end
    end
    return b * 65536 + a
end

local function equal(a, b)
    if a == b then return true end
    if type(a) ~= "table" or type(b) ~= "table" then return false end
    for k, v in pairs(a) do
        if not equal(v, b[k]) then return false end
    end
    for k in pairs(b) do
        if a[k] == nil then return false end
    end
    return true
end

local function patch(kind, base, data)
    local put, drop = {}, {}
    for key, value in pairs(data) do
        if not equal(base.data[key], value) then put[key] = value end
    end
    for key in pairs(base.data) do
        if data[key] == nil then table.insert(drop, key) end
    end
    table.sort(drop)
    return {
        base=base.t, put=nonempty(put), drop=nonempty(drop),
        checksum=kind == "stock" and checksum(data) or nil,
    }
end

-- Sync accepts only the schema 1 layout. A new native snapshot supersedes
-- both the base and optional additions atomically on the server.
local function hasAdditions(data)
    for _, row in ipairs(data.planters or {}) do
        if row.remaining ~= nil then return true end
    end
    for _, row in pairs(data.amulets or {}) do
        if row.passives then return true end
    end
    return false
end

-- A stock counter can exceed the range of exact double arithmetic.
local function net(after: string, before: string)
    if before == after then return "0" end
    local negative = #before > #after or #before == #after and before > after
    if negative then after, before = before, after end
    local out, borrow = "", 0
    for offset = 1, #after do
        local left = string.byte(after, #after - offset + 1) - 48
        local right = offset <= #before and string.byte(before, #before - offset + 1) - 48 or 0
        local digit = left - right - borrow
        borrow = digit < 0 and 1 or 0
        out = tostring(digit + 10 * borrow) .. out
    end
    return (negative and "-" or "") .. out:gsub("^0+", "")
end

local function include(batch, mode, kind, value, fits)
    local frame = batch[mode] or {}
    batch[mode] = frame
    frame[kind] = value
    if fits(batch) then return true end
    frame[kind] = nil
    batch[mode] = nonempty(frame)
    return false
end

function Snapshots.new(reader, started, channels, schema)
    local self = {}
    local active = channels.stats ~= false and channels.history == true and channels.inventory == true
    local deltas = schema == 2 and channels.itemDeltas == true
    local bases, pending = {}, {}
    local boundary, previous, current
    local nextGear = 0

    function self:observe(t)
        if not active or not deltas then return end
        local stamp = started + t
        local minute = stamp - stamp % 60
        -- First regular observation at/just after each UTC boundary. Never
        -- attribute a change across a missing boundary or another session.
        if stamp - minute > 6 or boundary and minute <= boundary then return end
        local items = read(reader, "stock", schema)
        if not active then return end
        local now = {}
        for _, name in ipairs(resources) do
            local key = name:gsub(" ", "")
            now[name] = items and quantity(items[key])
            if boundary and minute == boundary + 60 and now[name] and previous[name]
                and now[name] ~= previous[name] then
                table.insert(pending, {minute=boundary, item=name, source="snapshot",
                    net=net(now[name], previous[name])})
            end
        end
        while #pending > 512 do table.remove(pending, 1) end
        boundary, previous = minute, now
    end

    local function addItems(batch, t, fits)
        local rows = {}
        for _, row in ipairs(pending) do
            if row.minute + 60 > started + t or #rows == 128 then break end
            table.insert(rows, row)
        end
        if #rows == 0 then return nil end
        -- Keep a complete payload within the caller's actual UTF-8 byte budget.
        while #rows > 0 do
            if include(batch, "extra", "items", rows, fits) then return rows[#rows] end
            for i = #rows, math.floor(#rows / 2) + 1, -1 do rows[i] = nil end
        end
        return nil
    end

    function self:attach(batch, fits)
        if not active or current then return nil end
        local t = batch.points[#batch.points].t
        local token = {t=t, groups={}, lastItem=addItems(batch, t, fits)}
        local candidates = {}
        for i, kind in ipairs(kinds) do
            local base = bases[kind]
            if base and (t <= base.t or kind == "gear" and t < nextGear) then continue end
            local data = nonempty(read(reader, kind, schema))
            if not active then return nil end
            if not data then continue end
            if base and t - base.t < 240 and equal(data, base.data) then
                if kind == "gear" then nextGear = t + 60 end
                continue
            end
            local full = not base or kind ~= "stock" and hasAdditions(data)
            table.insert(candidates, {
                kind=kind, index=i, t=base and base.t or -1, data=data,
                mode=full and "native" or "sync",
            })
        end
        -- Oldest acknowledged group first. A large native group or a v2
        -- addition cannot starve the other groups' patches.
        table.sort(candidates, function(a, b)
            return a.t < b.t or a.t == b.t and a.index < b.index
        end)
        local mode
        for _, candidate in ipairs(candidates) do
            if mode and mode ~= candidate.mode then continue end
            local kind, data = candidate.kind, candidate.data
            local frame = candidate.mode == "native" and data or patch(kind, bases[kind], data)
            if include(batch, candidate.mode, kind, frame, fits) then
                mode = candidate.mode
                token.groups[kind] = data
            end
        end
        if token.lastItem or next(token.groups) then current = token end
        return current
    end

    function self:resync(batch, token, fits)
        if not active or not token or token ~= current then return nil end
        bases, current = {}, nil
        batch.sync, batch.native = nil, nil
        local retry = {t=token.t, groups={}, lastItem=token.lastItem}
        for _, kind in ipairs(kinds) do
            local data = token.groups[kind]
            if data and include(batch, "native", kind, data, fits) then
                retry.groups[kind] = data
            end
        end
        if retry.lastItem or next(retry.groups) then current = retry end
        return current
    end

    function self:ack(token)
        if not active or not token or token ~= current then return end
        for kind, data in pairs(token.groups) do
            bases[kind] = {t=token.t, data=data}
            if kind == "gear" then nextGear = token.t + 60 end
        end
        if token.lastItem then
            local last = table.find(pending, token.lastItem)
            if last then
                for _ = 1, last do table.remove(pending, 1) end
            end
        end
        current = nil
    end

    function self:clear()
        active = false
        table.clear(bases)
        table.clear(pending)
        previous, current, boundary = nil, nil, nil
    end
    return self
end

return Snapshots
