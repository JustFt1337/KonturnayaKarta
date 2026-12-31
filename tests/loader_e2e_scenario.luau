-- Appended to the extracted, built Stage 1 modules by loader_e2e_host.mjs.
-- Host globals: send, take, encode, getToken, getMode, getPlace, getUser,
-- getExecutor, loadstring, identifyexecutor.
local MODE = getMode()
local PLACE = getPlace()
local USER = getUser()
local EXPECTED_EXECUTOR = getExecutor()
local TOKEN = getToken()

local capture = {}

Vector3 = { new = function(x, y, z)
    return { X = x, Y = y, Z = z, _vector = true }
end }
game = {
    PlaceId = PLACE,
    GetService = function(_, service)
        if service == "Players" then
            return { LocalPlayer = { UserId = USER } }
        elseif service == "StarterGui" then
            capture.started = true
            return { SetCore = function() end }
        end
        error("unexpected service", 0)
    end,
}

-- luau-web can only return moderately sized host strings. The harness delivers
-- response bodies in chunks; JSON is parsed here so large fields stay in Luau.
local function parseJson(text)
    local pos, length = 1, #text
    local function skip()
        while pos <= length do
            local byte = string.byte(text, pos)
            if byte == 32 or byte == 9 or byte == 10 or byte == 13 then
                pos += 1
            else
                break
            end
        end
    end
    local parseValue
    local function parseString()
        pos += 1
        local start = pos
        local parts
        while true do
            local quote = string.find(text, '"', pos, true)
            if not quote then error("unterminated JSON string", 0) end
            local slash = string.find(text, "\\", pos, true)
            if not slash or quote < slash then
                local value = string.sub(text, start, quote - 1)
                if parts then
                    parts[#parts + 1] = value
                    value = table.concat(parts)
                end
                pos = quote + 1
                return value
            end
            parts = parts or {}
            parts[#parts + 1] = string.sub(text, start, slash - 1)
            local escape = string.byte(text, slash + 1)
            pos = slash + 2
            if escape == 34 then parts[#parts + 1] = '"'
            elseif escape == 92 then parts[#parts + 1] = "\\"
            elseif escape == 47 then parts[#parts + 1] = "/"
            elseif escape == 98 then parts[#parts + 1] = "\b"
            elseif escape == 102 then parts[#parts + 1] = "\f"
            elseif escape == 110 then parts[#parts + 1] = "\n"
            elseif escape == 114 then parts[#parts + 1] = "\r"
            elseif escape == 116 then parts[#parts + 1] = "\t"
            elseif escape == 117 then
                local code = tonumber(string.sub(text, pos, pos + 3), 16)
                pos += 4
                if code and code >= 0xD800 and code <= 0xDBFF
                    and string.sub(text, pos, pos + 1) == "\\u" then
                    local low = tonumber(string.sub(text, pos + 2, pos + 5), 16)
                    if low and low >= 0xDC00 and low <= 0xDFFF then
                        code = 0x10000 + (code - 0xD800) * 0x400 + (low - 0xDC00)
                        pos += 6
                    end
                end
                if code then parts[#parts + 1] = utf8.char(code) end
            else
                parts[#parts + 1] = string.char(escape)
            end
            start = pos
        end
    end
    local function parseNumber()
        local start = pos
        while pos <= length do
            local byte = string.byte(text, pos)
            if (byte >= 48 and byte <= 57) or byte == 45 or byte == 43 or byte == 46
                or byte == 101 or byte == 69 then
                pos += 1
            else
                break
            end
        end
        return tonumber(string.sub(text, start, pos - 1))
    end
    local function parseObject()
        pos += 1
        local result = {}
        skip()
        if string.byte(text, pos) == 125 then
            pos += 1
            return result
        end
        while true do
            skip()
            local key = parseString()
            skip()
            pos += 1
            result[key] = parseValue()
            skip()
            local byte = string.byte(text, pos)
            if byte == 44 then
                pos += 1
            elseif byte == 125 then
                pos += 1
                return result
            else
                error("invalid JSON object", 0)
            end
        end
    end
    local function parseArray()
        pos += 1
        local result = {}
        skip()
        if string.byte(text, pos) == 93 then
            pos += 1
            return result
        end
        while true do
            result[#result + 1] = parseValue()
            skip()
            local byte = string.byte(text, pos)
            if byte == 44 then
                pos += 1
            elseif byte == 93 then
                pos += 1
                return result
            else
                error("invalid JSON array", 0)
            end
        end
    end
    function parseValue()
        skip()
        local byte = string.byte(text, pos)
        if byte == 34 then return parseString()
        elseif byte == 123 then return parseObject()
        elseif byte == 91 then return parseArray()
        elseif byte == 116 then pos += 4 return true
        elseif byte == 102 then pos += 5 return false
        elseif byte == 110 then pos += 4 return nil
        else return parseNumber() end
    end
    local value = parseValue()
    skip()
    return value
end

local function sendFull(url, method, authorization, contentType, accept, body)
    local descriptor = send(url, method, authorization, contentType, accept, body)
    local statusText, lengthText, response = tostring(descriptor):match("^(%-?%d+):(%d+):(%d+)$")
    if not statusText then error("invalid response descriptor", 0) end
    local status = tonumber(statusText) or 0
    local length = tonumber(lengthText) or 0
    local id = tonumber(response) or 0
    if length == 0 then return status, "" end
    local parts = {}
    local offset = 0
    while offset < length do
        local count = math.min(262144, length - offset)
        local chunk = take(id, offset, count)
        if chunk == "" then break end
        parts[#parts + 1] = chunk
        offset += count
    end
    return status, table.concat(parts)
end
local http = {
    JSONEncode = function(_, data) return encode(data) end,
    JSONDecode = function(_, raw) return parseJson(raw) end,
}
local function requestHost(req)
    local headers = req.Headers or {}
    local status, raw = sendFull(req.Url, req.Method, headers.Authorization, headers["Content-Type"],
        headers.Accept, req.Body)
    return { StatusCode = status, Body = raw }
end
local device = Device({ request = requestHost }, http)
assert(device.accept(TOKEN, false))

local MESSAGES = {}
local function makeKk(counter)
    return {
        status = function(text) MESSAGES[#MESSAGES + 1] = text end,
        loader = function(operation, data)
            if operation == "report" then counter.reports += 1 end
            return device.loader(operation, data)
        end,
        UI = {}, stage = function() end, attach = function() end,
        reveal = function() end, bindStatistics = function() end,
        finishStatistics = function() end,
    }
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
        identifyexecutor = identifyexecutor,
    }
end
local function makeFlow(env, scan, taskStub, kk)
    return _KKLoaderFlow({
        crypto = _KKCrypto,
        loaderModule = _KKLoaderModule,
        autoTamper = _KKAutoTamper,
        environment = env,
        scan = scan,
        kk = kk,
        game = game,
        compile = loadstring,
        request = requestHost,
        channel = "release",
        task = taskStub,
    })
end
local function expect(condition, message)
    if not condition then error(message or "expectation failed", 0) end
end
local function checkHydrated(h)
    expect(type(h.planterInfo) == "table" and type(h.planterInfo.planters) == "table")
    expect(h.planterInfo.planters["Paper Planter"] ~= nil)
    expect(next(h.planterInfo.timers) == nil, "timers must start empty")
    local shop = h.locations["Petal Shop"]
    expect(type(shop) == "table" and shop._vector == true, "locations must use Vector3")
    expect(h.locations.blender.RedExtract == true)
    expect(#h.Profiles.lobNames == 16 and h.Profiles.lobNames[1] == "Inspire")
    expect(#h.Profiles.speedMethods == 2)
    expect(#h.Profiles.rbcMasks == 6 and #h.Profiles.rbcTools == 4)
    expect(#h.Profiles.rbcComboBeeModes == 4)
end
local function expectStarted()
    expect(capture.started == true, "Stage 2 did not start")
end
local function makeLoader(scan)
    return _KKLoaderModule({
        crypto = _KKCrypto,
        loader = function(operation, data) return device.loader(operation, data) end,
        request = requestHost,
        channel = "release",
        placeId = PLACE,
        robloxUserId = USER,
        executor = scan.executor,
    })
end

local counter = { reports = 0 }
local function directCycle()
    local env = cleanEnvironment()
    local scan = _KKAutoTamper.detect(env)
    expect(not scan.blocked and scan.executor == EXPECTED_EXECUTOR)
    local loader = makeLoader(scan)
    local delivery, reason = loader.deliver(scan.signals)
    expect(delivery ~= nil, "delivery failed: " .. tostring(reason))
    expect(delivery.cipher == "chacha20" and type(delivery.watermarkId) == "string")
    local source, plain = loader.decrypt(delivery)
    expect(source ~= nil, "decrypt failed")
    local marker = "local _kkDecodeServerData = (function()\n"
    local start = string.find(source, marker, 1, true)
    local finish = start and string.find(source, "\nend)()\n", start, true)
    expect(start ~= nil and finish ~= nil, "Stage 2 decoder not found")
    local decoderSource = string.sub(source, start + #marker, finish - 1)
    local compiledDecoder, decoderFunction = pcall(loadstring, decoderSource)
    expect(compiledDecoder and type(decoderFunction) == "function", "decoder compile failed")
    local decoder = decoderFunction()
    local hydrated = decoder(delivery.serverData, Vector3.new)
    expect(hydrated ~= nil, "delivered serverData did not hydrate")
    checkHydrated(hydrated)
    local suffix = "\n-- " .. delivery.watermarkId .. "\n"
    expect(string.sub(source, -#suffix) == suffix, "watermark marker missing")
    local compiled, chunk = pcall(loadstring, source)
    buffer.fill(plain, 0, 0)
    source = nil
    expect(compiled and type(chunk) == "function", "Stage 2 compile failed")
    chunk(makeKk(counter), delivery.serverData, delivery.funcKey, delivery.watermarkId)
    expectStarted()
    delivery.payloadB64, delivery.key, delivery.nonce = nil, nil, nil
    return delivery.watermarkId, scan.executor
end

local timers = {}
local taskStub = { delay = function(seconds, callback)
    timers[#timers + 1] = callback
    return #timers
end }
local result = { "ok=true" }

if MODE == "full" or MODE == "retry" then
    local watermark, executor = directCycle()
    result[#result + 1] = "watermark=" .. watermark
    result[#result + 1] = "executor=" .. executor
elseif MODE == "tamper_http" then
    local wrapper = function() return nil end
    local env = cleanEnvironment()
    env.http_request = wrapper
    env.islclosure = function(value) return value == wrapper end
    local scan = _KKAutoTamper.detect(env)
    expect(not scan.blocked, "http wrapper must not block")
    expect(scan.codes.http_hook == 2, "http_hook not detected")
    local flow = makeFlow(env, scan, taskStub, makeKk(counter))
    expect(flow.run() == "started", "Level 2 must still deliver Stage 2")
    expectStarted()
    result[#result + 1] = "http_hook=true"
elseif MODE == "timer" then
    local env = cleanEnvironment()
    local scan = _KKAutoTamper.detect(env)
    expect(not scan.blocked and scan.codes.http_hook == nil)
    local flow = makeFlow(env, scan, taskStub, makeKk(counter))
    expect(flow.run() == "started")
    expectStarted()
    expect(#timers == 1, "background timer was not scheduled")
    local wrapper = function() return nil end
    env.http_request = wrapper
    env.islclosure = function(value) return value == wrapper end
    timers[1]()
    expect(counter.reports == 1, "the new Level 2 signal was not reported once")
    expect(#timers == 2, "the rare timer did not reschedule")
    timers[2]()
    expect(counter.reports == 1, "the same Level 2 code was reported twice")
    result[#result + 1] = "reports=1"
elseif MODE == "update" then
    local env = cleanEnvironment()
    local scan = _KKAutoTamper.detect(env)
    expect(not scan.blocked)
    local flow = makeFlow(env, scan, taskStub, makeKk(counter))
    expect(flow.run() == "update_required", "expected 409 update_required")
    expect(MESSAGES[#MESSAGES] == "Loader updated · please re-run script")
    expect(capture.started == nil, "Stage 2 must not start after update_required")
    result[#result + 1] = "update_required=true"
elseif MODE == "tamper_loadstring" then
    local wrapper = function(source) return loadstring(source) end
    local env = cleanEnvironment()
    env.loadstring = wrapper
    env.islclosure = function(value) return value == wrapper end
    local scan = _KKAutoTamper.detect(env)
    expect(scan.blocked and scan.codes.loadstring_lclosure == 1)
    local flow = makeFlow(env, scan, taskStub, makeKk(counter))
    expect(flow.run() == "blocked", "Level 1 must block")
    expect(MESSAGES[#MESSAGES] == "Session expired · try again")
    expect(capture.started == nil, "Stage 2 must not start after Level 1")
    result[#result + 1] = "blocked=true"
elseif MODE == "replay" then
    local env = cleanEnvironment()
    local scan = _KKAutoTamper.detect(env)
    expect(not scan.blocked)
    local loader = makeLoader(scan)
    local challenge = loader.challenge()
    expect(challenge ~= nil, "challenge failed")
    local first = loader.payload(challenge, {})
    expect(first ~= nil, "first payload failed")
    local second, reason = loader.payload(challenge, {})
    expect(second == nil and reason == "session_expired", "replay was not rejected")
    result[#result + 1] = "replay=true"
else
    error("unknown mode", 0)
end

return table.concat(result, "\n")
