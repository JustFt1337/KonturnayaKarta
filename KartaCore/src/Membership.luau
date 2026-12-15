-- One source per instance. subscribe(emit) returns a disconnect function.
-- read() returns a fresh dense array of current identities after subscription.
-- Source callbacks must be synchronous, non-yielding and ordered. Acquisition
-- that throws must undo its own partial work. No consumer writes to the set.
local Lifecycle = require("./Lifecycle")

local function new(subscribe, read)
    local members, count, revision = {}, 0, 0
    local frozen
    local stale, redundant = 0, 0
    local lifecycle = Lifecycle.new(function(add)
        -- Clear last, even if the source cannot disconnect.
        assert(add("members", function()
            if count > 0 then revision += 1 end
            frozen = nil
            table.clear(members)
            count = 0
        end))
        local disconnect
        local lease = assert(add("subscription", function()
            if disconnect then disconnect() end
        end))
        local function emit(key, present)
            if not lease.active() then
                stale += 1
                return
            end
            assert(key ~= nil and type(present) == "boolean")
            if (members[key] == true) == present then
                redundant += 1
                return
            end
            frozen = nil
            members[key] = present or nil
            count += (if present then 1 else -1)
            revision += 1
        end
        disconnect = subscribe(emit)
        assert(type(disconnect) == "function")
        for _, key in ipairs(read()) do emit(key, true) end
    end)
    return table.freeze({
        start = lifecycle.start, stop = lifecycle.stop, destroy = lifecycle.destroy,
        snapshot = function()
            local info = lifecycle.snapshot()
            info.count, info.revision = count, revision
            info.stale, info.redundant = stale, redundant
            frozen = frozen or table.freeze(table.clone(members))
            info.members = frozen
            return table.freeze(info)
        end,
    })
end

return table.freeze({new = new})
