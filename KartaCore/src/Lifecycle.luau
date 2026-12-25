local Registry = require("./Registry")

local function new(init)
    assert(type(init) == "function")
    local state, run, scope = "Idle", 0, nil
    local depth, target = 0, nil

    -- A closing resource can still have a synchronous call on the stack.
    local function hold()
        depth += 1
        local released = false
        return function()
            if released then return end
            released = true
            depth -= 1
            if depth == 0 and target then
                state, target = target, nil
            end
        end
    end

    local function drain(destination)
        state, target = "Stopping", destination
        local release = hold()
        local errors = scope.close()
        scope = nil
        release()
        return errors
    end

    local function shutdown(destination)
        if state == "Starting" or state == "Stopping" then return false, "Busy" end
        if state == "Destroyed" then return destination == "Destroyed", "Destroyed" end
        if not scope then
            state = destination
            return true
        end
        local errors = drain(destination)
        if #errors > 0 then return false, "CleanupFailed", errors end
        return true
    end

    local function start()
        if state ~= "Idle" then return false, state end
        state = "Starting"
        run += 1
        scope = Registry.new()
        local register = scope.add
        local function add(key, dispose, kind)
            assert(type(dispose) == "function")
            return register(key, function(reason)
                local release = hold()
                local open = true
                local ok, err = pcall(dispose, reason, function()
                    assert(open, "outside cleanup")
                    return hold()
                end)
                open = false
                release()
                if not ok then error(err, 0) end
            end, kind)
        end
        local ok, err = pcall(init, add, run)
        if not ok then
            local errors = drain("Idle")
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
