-- Clean and tampered environments for the loader anti-tamper module.
local AntiTamper = require("../KartaUI/account/AntiTamper")

local function base()
    return {
        loadstring = loadstring,
        islclosure = islclosure,
        debug = debug,
        pcall = pcall,
        rawget = rawget,
        http_request = nil,
        request = nil,
        load = load,
        getgenv = getgenv,
        identifyexecutor = nil,
    }
end

local function hasSignal(result, code)
    for _, signal in result.signals do
        if signal.code == code then return signal end
    end
end

local clean = AntiTamper.detect(base())
assert(not clean.blocked)
assert(clean.executor == "unknown")
for _, code in { "loadstring_lclosure", "stack_anomaly", "http_hook", "clonefunction_hook", "env_tamper" } do
    assert(not hasSignal(clean, code), "clean environment raised " .. code)
end
local level3 = hasSignal(clean, "executor_env")
assert(level3 and level3.level == 3 and level3.detail.executor == "unknown")
assert(#clean.signals <= 12)

local missing = base()
missing.loadstring = nil
local missingResult = AntiTamper.detect(missing)
assert(missingResult.blocked and missingResult.codes.loadstring_lclosure == 1)

local function wrap(fn)
    return function(...) return fn(...) end
end

local loadWrapper = wrap(loadstring)
local loadEnv = base()
loadEnv.loadstring = loadWrapper
loadEnv.islclosure = function(value) return value == loadWrapper end
local loadResult = AntiTamper.detect(loadEnv)
assert(loadResult.blocked and loadResult.codes.loadstring_lclosure == 1)
assert(not loadResult.codes.http_hook and not loadResult.codes.stack_anomaly)

local httpWrapper = wrap(function() return nil end)
local httpEnv = base()
httpEnv.http_request = httpWrapper
httpEnv.islclosure = function(value) return value == httpWrapper end
local httpResult = AntiTamper.detect(httpEnv)
assert(not httpResult.blocked and httpResult.codes.http_hook == 2)

local pcallWrapper = wrap(pcall)
local pcallEnv = base()
pcallEnv.pcall = pcallWrapper
pcallEnv.islclosure = function(value) return value == pcallWrapper end
local pcallResult = AntiTamper.detect(pcallEnv)
assert(not pcallResult.blocked and pcallResult.codes.env_tamper == 2)

local debugWrapper = wrap(debug.info)
local debugEnv = base()
debugEnv.debug = table.clone(debug)
debugEnv.debug.info = debugWrapper
debugEnv.islclosure = function(value) return value == debugWrapper end
local debugResult = AntiTamper.detect(debugEnv)
assert(not debugResult.blocked and debugResult.codes.clonefunction_hook == 2)

-- A non-Luau-looking loadstring that behaves differently is a stack anomaly.
local oddLoader = function() return nil end
local oddEnv = base()
oddEnv.loadstring = oddLoader
oddEnv.islclosure = function() return false end
local oddResult = AntiTamper.detect(oddEnv)
assert(not oddResult.blocked and oddResult.codes.stack_anomaly == 2)

-- getgenv().loadstring replaced relative to the captured global.
local replaced = wrap(loadstring)
local genvEnv = base()
genvEnv.getgenv = function() return { loadstring = replaced } end
local genvResult = AntiTamper.detect(genvEnv)
assert(not genvResult.blocked and genvResult.codes.stack_anomaly == 2)

local named = base()
named.identifyexecutor = function() return "My Executor 1.2.3 extra-long-name-here!" end
local namedResult = AntiTamper.detect(named)
assert(namedResult.executor:sub(1, 11) == "My Executor")
assert(#namedResult.executor <= 32)
assert(namedResult.executor:find("!") == nil)

local emptyName = base()
emptyName.identifyexecutor = function() return "   " end
assert(AntiTamper.detect(emptyName).executor == "unknown")

print("AntiTamper OK")
