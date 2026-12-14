local Registry = require("./Registry")

local function new(init)
    assert(type(init) == "function")
    local state, run, scope = "Idle", 0, nil

    local function shutdown(target)
        if state == "Starting" or state == "Stopping" then return false, "Busy" end
        if state == "Destroyed" then return target == "Destroyed", "Destroyed" end
        local errors = {}
        if scope then
            state = "Stopping"
            errors = scope.close()
            scope = nil
        end
        state = target
        if #errors > 0 then return false, "CleanupFailed", errors end
        return true
    end

    local function start()
        if state ~= "Idle" then return false, state end
        state = "Starting"
        run += 1
        scope = Registry.new()
        local ok, err = pcall(init, scope.add, run)
        if not ok then
            state = "Stopping"
            local errors = scope.close()
            scope = nil
            state = "Idle"
            return false, "InitFailed", errors, err
        end
        state = "Running"
        return true
    end

    return table.freeze({
        start = start,
        stop = function() return shutdown("Idle") end,
        destroy = function() return shutdown("Destroyed") end,
        snapshot = function()
            return {state = state, run = run, live = scope and scope.snapshot().live or 0}
        end,
    })
end

return table.freeze({new = new})
