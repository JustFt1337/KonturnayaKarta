-- One owner per key. A lease identifies a registration, never just a name.
-- Weak keys keep diagnostics from extending the lifetime of a scope.
local scopes = setmetatable({}, {__mode = "k"})
local function resources()
    local owners, leases, connections = 0, 0, 0
    for entries in pairs(scopes) do
        owners += 1
        for _, entry in pairs(entries) do
            leases += 1
            if entry.kind == "connection" then connections += 1 end
        end
    end
    return {owners = owners, leases = leases, connections = connections}
end

local function new()
    local live, count, closed, failures = {}, 0, false, 0
    local serial = 0

    -- Invalidate the lease before entering any external code, including a
    -- reentrant close(). Batch shutdown releases all owners before disposal.
    local function detach(key, id)
        local entry = live[key]
        if not entry or entry.id ~= id then return end
        live[key] = nil
        count -= 1
        if count == 0 then scopes[live] = nil end
        entry.token.retire = nil
        entry.token.open = nil
        return entry
    end

    local function dispose(entry, reason)
        local ok, err = pcall(entry.dispose, reason)
        if not ok then
            failures += 1
            return type(err) == "string" and err or "non-string cleanup error"
        end
    end

    local function retire(key, id, reason)
        local entry = detach(key, id)
        if not entry then return false end
        if reason then return true, dispose(entry, reason) end
        return true
    end

    local function isOpen() return not closed end

    local function add(key, dispose, kind)
        if closed then return nil, "Closed" end
        assert(type(key) == "string" and key ~= "" and type(dispose) == "function")
        if live[key] then return nil, "Duplicate" end
        serial += 1
        local id = serial
        -- A retired lease must not keep the owner or sibling disposers alive.
        local token = {retire = retire, open = isOpen}
        live[key] = {id = id, dispose = dispose, token = token, kind = kind}
        if count == 0 then scopes[live] = true end
        count += 1
        local function active()
            return token.open ~= nil and token.open()
        end
        return table.freeze({
            active = active,
            finish = function()
                if not active() then return false end
                return token.retire(key, id, nil)
            end,
            cancel = function()
                if not active() then return false end
                return token.retire(key, id, "Cancelled")
            end,
        })
    end

    local function close()
        local errors = {}
        if closed then return errors end
        closed = true
        local batch = {}
        for key, entry in pairs(live) do
            entry.key = key
            table.insert(batch, detach(key, entry.id))
        end
        table.sort(batch, function(a, b) return a.id > b.id end)
        for _, entry in ipairs(batch) do
            local err = dispose(entry, "Closed")
            if err then table.insert(errors, {key = entry.key, message = err}) end
        end
        return errors
    end

    return table.freeze({
        add = add, close = close,
        snapshot = function()
            return {closed = closed, live = count, failures = failures}
        end,
    })
end

return table.freeze({new = new, resources = resources})
