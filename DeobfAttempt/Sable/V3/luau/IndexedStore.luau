-- Independent dense indexed store. It deliberately does not preserve deletion order.
-- No engine services, callbacks, source V2 imports, or implicit clocks.
local function new()
    local keys = {}
    local values = {}
    local position = {}

    local function checkKey(key)
        assert(type(key) == "string" and #key > 0, "expected a nonempty string key")
    end

    local function set(key, value)
        checkKey(key)
        assert(value ~= nil, "nil is reserved for missing entries")
        local slot = position[key]
        if slot ~= nil then
            values[slot] = value
            return false
        end
        local nextSlot = #keys + 1
        keys[nextSlot] = key
        values[nextSlot] = value
        position[key] = nextSlot
        return true
    end

    local function get(key)
        checkKey(key)
        local slot = position[key]
        if slot ~= nil then
            return values[slot]
        end
        return nil
    end

    local function remove(key)
        checkKey(key)
        local slot = position[key]
        if slot == nil then
            return nil
        end
        local result = values[slot]
        local tail = #keys
        if slot < tail then
            local movedKey = keys[tail]
            keys[slot] = movedKey
            values[slot] = values[tail]
            position[movedKey] = slot
        end
        keys[tail] = nil
        values[tail] = nil
        position[key] = nil
        return result
    end

    return table.freeze({
        set = set,
        get = get,
        remove = remove,
        size = function()
            return #keys
        end,
        entryAt = function(index)
            assert(type(index) == "number" and index >= 1 and index % 1 == 0,
                "expected a positive integral slot")
            return keys[index], values[index]
        end,
        keys = function()
            return table.clone(keys)
        end,
    })
end

return table.freeze({ new = new })
