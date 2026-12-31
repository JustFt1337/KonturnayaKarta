-- Loader anti-tamper. Every check stays inside pcall and never prints or
-- returns key material. Level 1 blocks; levels 2 and 3 only report.
local M = {}

local function call(pcallFn, fn, ...)
    local ok, a, b = pcallFn(fn, ...)
    if ok then return true, a, b end
    return false
end

function M.detect(env)
    env = type(env) == "table" and env or {}
    local pcallFn = type(env.pcall) == "function" and env.pcall or pcall
    local islclosure = env.islclosure
    local hasIslclosure = type(islclosure) == "function"
    local debugLib = env.debug

    local signals, codes = {}, {}
    local function add(code, level, detail)
        if codes[code] then return end
        codes[code] = level
        signals[#signals + 1] = { code = code, level = level, detail = detail }
    end

    local function isLuauFunction(value)
        if type(value) ~= "function" then return false end
        if hasIslclosure then
            local ok, result = pcallFn(islclosure, value)
            return ok and result == true
        end
        -- Without islclosure only accept a function whose source is confirmed
        -- not to be a C closure. Debug wrappers are reported separately.
        if type(debugLib) == "table" and type(debugLib.info) == "function" then
            local ok, source = pcallFn(debugLib.info, value, "s")
            if ok and type(source) == "string" and source ~= "[C]" and source ~= "=[C]" then
                return true
            end
        end
        return false
    end

    local loadstringFn = env.loadstring
    local missingLoader = type(loadstringFn) ~= "function"
    local luauLoader = (not missingLoader) and isLuauFunction(loadstringFn)
    if missingLoader or luauLoader then
        add("loadstring_lclosure", 1)
    end

    -- Level 2: a Luau wrapper around the host HTTP entry points.
    if isLuauFunction(env.http_request) or isLuauFunction(env.request) then
        add("http_hook", 2)
    end
    -- Level 2: base functions replaced by Luau functions.
    if isLuauFunction(env.pcall) or isLuauFunction(env.rawget) then
        add("env_tamper", 2)
    end
    if type(debugLib) == "table"
        and (isLuauFunction(debugLib.info) or isLuauFunction(debugLib.getinfo)) then
        add("clonefunction_hook", 2)
    end

    -- Level 2: non-invasive loadstring behaviour and environment substitution.
    if not missingLoader and not luauLoader then
        local compiled, chunk = pcallFn(loadstringFn, "")
        if not compiled or type(chunk) ~= "function" then
            add("stack_anomaly", 2)
        end
        local validCall, invalidChunk = pcallFn(loadstringFn, "@")
        if not validCall or type(invalidChunk) == "function" then
            add("stack_anomaly", 2)
        end
        if type(env.load) == "function" and env.load ~= loadstringFn and isLuauFunction(env.load) then
            add("stack_anomaly", 2)
        end
    end
    if type(env.getgenv) == "function" then
        local ok, globals = call(pcallFn, env.getgenv)
        if ok and type(globals) == "table" then
            if type(globals.loadstring) == "function" and type(loadstringFn) == "function"
                and globals.loadstring ~= loadstringFn then
                add("stack_anomaly", 2)
            end
            if type(globals.load) == "function" and type(env.load) == "function"
                and globals.load ~= env.load then
                add("env_tamper", 2)
            end
        end
    end

    local executor = "unknown"
    if type(env.identifyexecutor) == "function" then
        local ok, name = call(pcallFn, env.identifyexecutor)
        if ok and type(name) == "string" then
            name = name:gsub("[^%w_%.%- ]", "")
            name = name:match("^%s*(.-)%s*$") or ""
            name = name:sub(1, 32)
            if name ~= "" then executor = name end
        end
    end
    -- Level 3: calibration metadata only, bounded by the signal limit.
    add("executor_env", 3, { executor = executor })

    while #signals > 12 do
        table.remove(signals)
    end
    return {
        signals = signals,
        codes = codes,
        executor = executor,
        blocked = codes.loadstring_lclosure ~= nil,
    }
end

return M
