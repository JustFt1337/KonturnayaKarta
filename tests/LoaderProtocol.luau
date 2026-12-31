-- Deterministic protocol tests for the loader transport wrapper.
local Crypto = require("../KartaUI/account/Crypto")
local LoaderFactory = require("../KartaUI/account/Loader")

local PLACE = 1537690962
local USER = 42
local EXECUTOR = "Test runtime"
local BASE64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

local function base64Encode(buf)
    local out = {}
    local n = buffer.len(buf)
    for i = 0, n - 1, 3 do
        local a = buffer.readu8(buf, i)
        local b = if i + 1 < n then buffer.readu8(buf, i + 1) else 0
        local c = if i + 2 < n then buffer.readu8(buf, i + 2) else 0
        local value = a * 65536 + b * 256 + c
        local x1 = value // 262144
        local x2 = (value // 4096) % 64
        local x3 = (value // 64) % 64
        local x4 = value % 64
        local parts = { BASE64:sub(x1 + 1, x1 + 1), BASE64:sub(x2 + 1, x2 + 1) }
        if i + 1 < n then parts[3] = BASE64:sub(x3 + 1, x3 + 1) else parts[3] = "=" end
        if i + 2 < n then parts[4] = BASE64:sub(x4 + 1, x4 + 1) else parts[4] = "=" end
        out[#out + 1] = table.concat(parts)
    end
    return table.concat(out)
end

local function assertProof(loader, challenge, payload)
    local expected = Crypto.hmacSha256(
        challenge.nonce,
        challenge.stage1Sha256 .. ":" .. tostring(PLACE) .. ":" .. tostring(USER)
    )
    assert(payload.proof == expected, "proof must use the ASCII nonce as HMAC key")
    assert(payload.cid == challenge.cid)
    assert(payload.placeId == PLACE and payload.robloxUserId == USER and payload.executor == EXECUTOR)
end

local function make(transport, options)
    options = options or {}
    local state = { gets = 0, challenges = 0, payloads = 0, reports = 0, requests = {} }
    local function request(request)
        state.gets += 1
        assert(request.Method == "GET" and request.Redirect == false)
        assert(request.Url == "https://getkarta.store/release")
        return { StatusCode = 200, Body = "local body = 1\r\n-- raw\r\n" }
    end
    local function send(op, data)
        state.requests[#state.requests + 1] = { op = op, data = data }
        if op == "challenge" then
            state.challenges += 1
            assert(data.channel == "release" and data.placeId == PLACE and data.robloxUserId == USER)
            assert(data.executor == EXECUTOR)
            assert(data.stage1Sha256 == Crypto.sha256Hex("local body = 1\r\n-- raw\r\n"))
            if transport.challenge then return transport.challenge(state, data) end
            return { cid = "cid-" .. state.challenges, nonce = string.rep("ab", 32), expiresIn = 20 }
        elseif op == "payload" then
            state.payloads += 1
            if transport.payload then return transport.payload(state, data) end
            return {
                cipher = "chacha20", watermarkId = "KM-0123456789abcdef0123",
                key = string.rep("00", 32), nonce = string.rep("00", 12),
                payloadB64 = "", funcKey = string.rep("a", 64), serverData = {},
            }
        elseif op == "report" then
            state.reports += 1
            if transport.report then return transport.report(state, data) end
            return { ok = true }
        end
        error("unexpected op")
    end
    local clock = options.clock or function() return 0 end
    local loader = LoaderFactory({
        crypto = Crypto,
        loader = send,
        request = options.request or request,
        placeId = PLACE,
        robloxUserId = USER,
        executor = EXECUTOR,
        clock = clock,
    })
    return loader, state
end

-- Canonical bytes are hashed once per session and never line-ending adjusted.
local cached, cacheState = make({})
local canonical = cached.stage1Sha256()
assert(canonical == Crypto.sha256Hex("local body = 1\r\n-- raw\r\n"))
assert(cacheState.gets == 1)
assert(cached.stage1Sha256() == canonical and cacheState.gets == 1)

-- Challenge fields and proof are exactly the server contract.
local seenChallenge, seenPayload
local contract, contractState = make({
    challenge = function(_, data)
        seenChallenge = data
        return { cid = "contract-cid", nonce = string.rep("5a", 32), expiresIn = 20 }
    end,
    payload = function(_, data)
        seenPayload = data
        return { cipher = "chacha20" }
    end,
})
local delivered, failure = contract.deliver({
    { code = "http_hook", level = 2 },
    { code = "executor_env", level = 3, detail = { executor = EXECUTOR } },
})
assert(delivered and failure == nil)
assert(contractState.challenges == 1 and contractState.payloads == 1)
assertProof(contract, { cid = "contract-cid", nonce = string.rep("5a", 32),
    stage1Sha256 = Crypto.sha256Hex("local body = 1\r\n-- raw\r\n") }, seenPayload)
assert(#seenPayload.signals == 2)

-- A payload network failure or 5xx must start over with a fresh challenge.
for _, reason in { "network", "server" } do
    local calls = 0
    local retried, state = make({
        payload = function(_, data)
            calls += 1
            if calls == 1 then return nil, reason, 0 end
            return { cipher = "chacha20", cidSeen = data.cid }
        end,
    })
    local result = assert(retried.deliver({}))
    assert(result.cidSeen == "cid-2")
    assert(state.challenges == 2 and state.payloads == 2, "fresh challenge after " .. reason)
    local first, second = state.requests[1], state.requests[3]
    assert(first.op == "challenge" and second.op == "challenge")
    assert(state.requests[2].data.cid ~= state.requests[4].data.cid)
end

-- 409 update_required is terminal and never retried.
local strict, strictState = make({
    challenge = function() return nil, "update_required", 409 end,
})
local update, updateReason = strict.deliver({})
assert(update == nil and updateReason == "update_required")
assert(strictState.challenges == 1 and strictState.payloads == 0)

local strictPayload, strictPayloadState = make({
    payload = function() return nil, "update_required", 409 end,
})
local update2, updateReason2 = strictPayload.deliver({})
assert(update2 == nil and updateReason2 == "update_required")
assert(strictPayloadState.challenges == 1 and strictPayloadState.payloads == 1)

-- Client report limits: 1..12 signals and five reports per clock minute.
local clock = { now = 0 }
local reporting, reportState = make({}, { clock = function() return clock.now end })
local signal = { { code = "http_hook", level = 2 } }
for i = 1, 5 do assert(reporting.report(signal)) end
local limited, limitedReason = reporting.report(signal)
assert(limited == nil and limitedReason == "rate" and reportState.reports == 5)
clock.now += 61
assert(reporting.report(signal))
assert(reporting.report({}) == nil)
assert(reporting.report({ signal[1], signal[1], signal[1], signal[1], signal[1],
    signal[1], signal[1], signal[1], signal[1], signal[1], signal[1], signal[1], signal[1] }) == nil)

-- ChaCha20 uses the decoded 32-byte key, 12-byte nonce and initial counter 1.
local key = Crypto.hexToBytes("000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f")
local nonce = Crypto.hexToBytes("000000000000004a00000000")
local plaintext = "stage2 payload\r\n-- KM-0123456789abcdef0123\n"
local ciphertext = Crypto.chacha20Xor(plaintext, key, nonce, 1)
local encryptor, _ = make({})
local decoded, plainBuffer = encryptor.decrypt({
    cipher = "chacha20",
    key = Crypto.bytesToHex(key),
    nonce = Crypto.bytesToHex(nonce),
    payloadB64 = base64Encode(ciphertext),
})
assert(decoded == plaintext)
assert(buffer.tostring(plainBuffer) == plaintext)
buffer.fill(plainBuffer, 0, 0)
assert(buffer.readu8(plainBuffer, 0) == 0)
assert(encryptor.decrypt({ cipher = "aes" }) == nil)
buffer.fill(key, 0, 0)
buffer.fill(nonce, 0, 0)
buffer.fill(ciphertext, 0, 0)

print("LoaderProtocol OK")
