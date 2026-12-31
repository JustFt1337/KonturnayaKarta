-- Stage 1 orchestration with a deterministic transport and timer.
local Crypto = require("../KartaUI/account/Crypto")
local AntiTamper = require("../KartaUI/account/AntiTamper")
local Loader = require("../KartaUI/account/Loader")
local LoaderFlow = require("../KartaUI/account/LoaderFlow")

local BASE64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local function base64Encode(buf)
    local out, n = {}, buffer.len(buf)
    for i = 0, n - 1, 3 do
        local a = buffer.readu8(buf, i)
        local b = if i + 1 < n then buffer.readu8(buf, i + 1) else 0
        local c = if i + 2 < n then buffer.readu8(buf, i + 2) else 0
        local value = a * 65536 + b * 256 + c
        local p = {
            BASE64:sub(value // 262144 + 1, value // 262144 + 1),
            BASE64:sub((value // 4096) % 64 + 1, (value // 4096) % 64 + 1),
            if i + 1 < n then BASE64:sub((value // 64) % 64 + 1, (value // 64) % 64 + 1) else "=",
            if i + 2 < n then BASE64:sub(value % 64 + 1, value % 64 + 1) else "=",
        }
        out[#out + 1] = table.concat(p)
    end
    return table.concat(out)
end

local function cleanEnvironment()
    return {
        loadstring = loadstring,
        islclosure = islclosure,
        debug = debug,
        pcall = pcall,
        rawget = rawget,
        http_request = nil,
        request = nil,
        load = load,
        getgenv = nil,
        identifyexecutor = nil,
    }
end

local FUNCTION_KEY = string.rep("a", 64)
local WATERMARK = "KM-0123456789abcdef0123"
local SOURCE =
    "local kk, serverData, funcKey, watermarkId = ...\n"
    .. "serverData.probe = { kk = kk, funcKey = funcKey, watermarkId = watermarkId }\n"

local function buildFlow(options)
    options = options or {}
    local environment = options.environment or cleanEnvironment()
    local scan = options.scan or AntiTamper.detect(environment)
    local timers, reports, requests, messages = {}, {}, {}, {}
    local key = Crypto.hexToBytes(string.rep("11", 32))
    local nonce = Crypto.hexToBytes(string.rep("22", 12))
    local cipher = Crypto.chacha20Xor(SOURCE, key, nonce, 1)
    local delivery = {
        cipher = "chacha20", watermarkId = WATERMARK, funcKey = FUNCTION_KEY,
        key = Crypto.bytesToHex(key), nonce = Crypto.bytesToHex(nonce),
        payloadB64 = base64Encode(cipher),
        serverData = { schemaVersion = 1, marker = "flow" },
    }
    buffer.fill(key, 0, 0)
    buffer.fill(nonce, 0, 0)
    buffer.fill(cipher, 0, 0)
    local function transport(operation, data)
        requests[#requests + 1] = operation
        if operation == "challenge" then
            if options.challenge then return options.challenge(data) end
            return { cid = "flow-cid", nonce = string.rep("ab", 32), expiresIn = 20 }
        elseif operation == "payload" then
            if options.payload then return options.payload(data) end
            return delivery
        elseif operation == "report" then
            reports[#reports + 1] = data
            return { ok = true }
        end
        error("unexpected operation")
    end
    local function request(req)
        requests[#requests + 1] = "GET"
        assert(req.Method == "GET" and req.Redirect == false)
        return { StatusCode = 200, Body = "local source = 1\n" }
    end
    local kk = {
        status = function(text) messages[#messages + 1] = text end,
        loader = function(operation, data) return transport(operation, data) end,
        UI = {}, stage = function() end, attach = function() end,
        reveal = function() end, bindStatistics = function() end,
        finishStatistics = function() end,
    }
    local game = {
        PlaceId = 1537690962,
        GetService = function(_, name)
            assert(name == "Players")
            return { LocalPlayer = { UserId = 42 } }
        end,
    }
    local task = { delay = function(seconds, callback)
        timers[#timers + 1] = { seconds = seconds, callback = callback }
    end }
    local flow = LoaderFlow({
        crypto = Crypto, loaderModule = Loader, autoTamper = AntiTamper,
        environment = environment, scan = scan, kk = kk, game = game,
        compile = loadstring, request = request, channel = "release", task = task,
    })
    return flow, {
        environment = environment, scan = scan, timers = timers, reports = reports,
        requests = requests, messages = messages, kk = kk, delivery = delivery,
    }
end

-- Clean delivery compiles once and passes the four Stage 2 arguments.
local flow, state = buildFlow()
assert(flow.run() == "started")
local probe = assert(state.delivery.serverData.probe)
assert(probe.kk == state.kk)
assert(state.delivery.serverData.marker == "flow")
assert(probe.funcKey == FUNCTION_KEY and probe.watermarkId == WATERMARK)
assert(#state.timers == 1 and state.timers[1].seconds == 180)
assert(#state.reports == 0)

-- A later Level 2 signal is reported once per session by the rare timer.
local httpWrapper = function() return nil end
state.environment.http_request = httpWrapper
state.environment.islclosure = function(value) return value == httpWrapper end
state.timers[1].callback()
assert(#state.reports == 1 and #state.reports[1].signals >= 1)
assert(#state.reports == 1 and state.reports[1].signals[1].level == 2)
assert(#state.reports[1].signals == 1 and state.reports[1].signals[1].code == "http_hook")
local timersAfterFirst = #state.timers
state.timers[timersAfterFirst].callback()
assert(#state.reports == 1, "a duplicate Level 2 code must not be reported again")

-- Level 1 is terminal: signal goes to payload, Stage 2 never compiles.
local blockedEnv = cleanEnvironment()
local loadWrapper = function(source) return loadstring(source) end
blockedEnv.loadstring = loadWrapper
blockedEnv.islclosure = function(value) return value == loadWrapper end
local blocked, blockedState = buildFlow({
    environment = blockedEnv,
    payload = function(data)
        for _, signal in data.signals do
            if signal.code == "loadstring_lclosure" then return nil, "session_expired", 403 end
        end
        error("missing blocking signal")
    end,
})
assert(blocked.run() == "blocked")
assert(blockedState.messages[#blockedState.messages] == "Session expired · try again")
assert(blockedState.delivery.serverData.probe == nil)
assert(#blockedState.timers == 0)

-- 409 update_required is shown without a Stage 2 launch.
local update, updateState = buildFlow({
    challenge = function() return nil, "update_required", 409 end,
})
assert(update.run() == "update_required")
assert(updateState.messages[#updateState.messages] == "Loader updated · please re-run script")
assert(#updateState.timers == 0)

-- Initial Level 2 signals are delivered in the payload and not re-reported.
local initialEnv = cleanEnvironment()
local initialWrapper = function() return nil end
initialEnv.http_request = initialWrapper
initialEnv.islclosure = function(value) return value == initialWrapper end
local initialScan = AntiTamper.detect(initialEnv)
assert(initialScan.codes.http_hook == 2 and not initialScan.blocked)
local initial, initialState = buildFlow({ environment = initialEnv, scan = initialScan })
assert(initial.run() == "started")
for _, signal in initialScan.signals do
    assert(initialState.scan.codes[signal.code] ~= nil)
end
initialState.timers[1].callback()
assert(#initialState.reports == 0, "initial payload signals are already reported")

print("LoaderFlow OK")
