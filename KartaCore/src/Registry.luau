-- One owner per key. A lease identifies a registration, never just a name.
local function new()
    local live, count, closed, failures = {}, 0, false, 0
    local serial = 0

    local function retire(key, id, reason)
        local entry = live[key]
        if not entry or entry.id ~= id then return false end
        live[key] = nil
        count -= 1
        entry.token.retire = nil
        entry.token.open = nil
        if reason then
            local ok, err = pcall(entry.dispose, reason)
            if not ok then
                failures += 1
                return true, type(err) == "string" and err or "non-string cleanup error"
            end
        end
        return true
    end

    local function isOpen() return not closed end

    local function add(key, dispose)
        if closed then return nil, "Closed" end
        assert(type(key) == "string" and key ~= "" and type(dispose) == "function")
        if live[key] then return nil, "Duplicate" end
        serial += 1
        local id = serial
        -- A retired lease must not keep the owner or sibling disposers alive.
        local token = {retire = retire, open = isOpen}
        live[key] = {id = id, dispose = dispose, token = token}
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
        local keys = {}
        for key in pairs(live) do table.insert(keys, key) end
        table.sort(keys, function(a, b) return live[a].id > live[b].id end)
        for _, key in ipairs(keys) do
            local _, err = retire(key, live[key].id, "Closed")
            if err then table.insert(errors, {key = key, message = err}) end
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

return table.freeze({new = new})
