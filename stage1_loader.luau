
print("[DEBUG] 01: main started; PlaceId:", game.PlaceId, "loading:", _G.loading)
if _G.loading then return end
_G.loading = true
-- Luraph Macro SDK (https://github.com/Luraph/macrosdk)
-- MIT License. Copyright (c) 2024 CorruptedMemes LLC.
-- Permission is hereby granted, free of charge, to any person obtaining a copy
-- of this software and associated documentation files (the "Software"), to deal
-- in the Software without restriction, including without limitation the rights
-- to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
-- copies of the Software, and to permit persons to whom the Software is
-- furnished to do so, subject to the following conditions:
-- The above copyright notice and this permission notice shall be included in all
-- copies or substantial portions of the Software.
-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
-- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
-- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
-- AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
-- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
-- OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
-- SOFTWARE.
if not LPH_OBFUSCATED then

    -- Macros:

    LPH_ENCSTR = function(n) return n end
    LPH_ENCNUM = function(n) return n end

    LPH_STRENC = function(n) return n end
    LPH_NUMENC = function(n) return n end

    if buffer then

        local buffer_fromstring = buffer.fromstring

        LPH_ENCBUF = function(n) return buffer_fromstring(n) end
        LPH_BUFENC = function(n) return buffer_fromstring(n) end

    end

    LPH_CRASH = function() end

    do

        local table_unpack = table.unpack or unpack
        local table_pack = table.pack or function(...) return { n = select("#", ...), ... } end

        local __stackalloc = { }
        __stackalloc.__index = __stackalloc

        __stackalloc.clear = function(self, first, last)

            first = first or self.__base
            last = last or self.__end

            for i = first, last do self[i] = nil end

        end

        __stackalloc.unpack = function(self, first, last)

            first = first or self.__base
            last = last or self.__end

            return table_unpack(self, first, last)

        end

        __stackalloc.pack = function(self, first, last)

            first = first or self.__base
            last = last or self.__end

            return table_pack(table_unpack(self, first, last))

        end

        __stackalloc.__len = function(self) return self.__size end

        LPH_STACKALLOC = function(size, base)

            base = base or 1

            local allocation = { }
            allocation.__size = size
            allocation.__base = base
            allocation.__end = base + size - 1

            return setmetatable(allocation, __stackalloc)

        end

    end

    LPH_PRECHECK = function(check) check() end

    LPH_REWRITE = function(e) return e end
    LPH_ASSUME = function(e) return e end
    LPH_OPAQUE = function(e) return e end

    -- Attributes:

    local __attribute = function() end

    LPH_ATTRIBUTES = __attribute

    ENCRYPT = __attribute

    VM = __attribute
    PRESET = __attribute
    OPTIMIZE = __attribute
    NO_UPVALUES = __attribute
    ERROR_HANDLING = __attribute
    UNSAFE_ENVIRONMENT = __attribute

    UNROLL = __attribute
    INLINE = __attribute

    TRANSFORM = __attribute

    -- VM Options:

    NONE = __attribute
    OPAL = __attribute
    ONYX = __attribute

    -- PRESET Options:

    FAST = __attribute
    BALANCED = __attribute
    SECURE = __attribute

    -- TRANSFORM Options:

    EXTRACT = __attribute
    CONTROL_FLOW = __attribute
    REWRITE_NAMECALLS = __attribute

    -- EXTRACT Options:

    GLOBALS = __attribute
    CONSTANTS = __attribute

end
local _KKCrypto = (function()
-- Pure Luau cryptography for the Karta loader.
-- Only bit32 and buffer are used; no executor crypto API is required.
-- Inputs may be Luau strings or buffers. Callers own and clear their buffers.
local M = {}

local band, bor, bxor, bnot = bit32.band, bit32.bor, bit32.bxor, bit32.bnot
local lshift, rshift, lrotate, rrotate = bit32.lshift, bit32.rshift, bit32.lrotate, bit32.rrotate
local MASK = 0xffffffff
local HAS_BUFFER = typeof(buffer) == "table" or typeof(buffer) == "userdata"

local function isBuffer(value)
    return typeof(value) == "buffer"
end

local function toBuffer(value)
    if isBuffer(value) then return value, false end
    if type(value) == "string" then
        if not HAS_BUFFER then error("buffer is unavailable") end
        return buffer.fromstring(value), true
    end
    return nil, false
end

local function readU32BE(buf, offset)
    return bor(
        lshift(buffer.readu8(buf, offset), 24),
        lshift(buffer.readu8(buf, offset + 1), 16),
        lshift(buffer.readu8(buf, offset + 2), 8),
        buffer.readu8(buf, offset + 3)
    )
end

local function writeU32BE(buf, offset, value)
    buffer.writeu8(buf, offset, band(rshift(value, 24), 0xff))
    buffer.writeu8(buf, offset + 1, band(rshift(value, 16), 0xff))
    buffer.writeu8(buf, offset + 2, band(rshift(value, 8), 0xff))
    buffer.writeu8(buf, offset + 3, band(value, 0xff))
end

local function readU32LE(buf, offset)
    return bor(
        buffer.readu8(buf, offset),
        lshift(buffer.readu8(buf, offset + 1), 8),
        lshift(buffer.readu8(buf, offset + 2), 16),
        lshift(buffer.readu8(buf, offset + 3), 24)
    )
end

local function writeU32LE(buf, offset, value)
    buffer.writeu8(buf, offset, band(value, 0xff))
    buffer.writeu8(buf, offset + 1, band(rshift(value, 8), 0xff))
    buffer.writeu8(buf, offset + 2, band(rshift(value, 16), 0xff))
    buffer.writeu8(buf, offset + 3, band(rshift(value, 24), 0xff))
end

local HEX = "0123456789abcdef"

function M.bytesToHex(value)
LPH_ATTRIBUTES(VM(NONE))

    local buf = toBuffer(value)
    if not buf then error("hex input") end
    local parts = table.create(buffer.len(buf) * 2)
    local n = 0
    for i = 0, buffer.len(buf) - 1 do
        local byte = buffer.readu8(buf, i)
        n += 1
        parts[n] = HEX:sub(band(rshift(byte, 4), 0xf) + 1, band(rshift(byte, 4), 0xf) + 1)
        n += 1
        parts[n] = HEX:sub(band(byte, 0xf) + 1, band(byte, 0xf) + 1)
    end
    return table.concat(parts)
end

function M.hexToBytes(hex)
LPH_ATTRIBUTES(VM(NONE))

    if type(hex) ~= "string" or #hex % 2 ~= 0 then error("hex string") end
    local out = buffer.create(#hex // 2)
    for i = 1, #hex, 2 do
        local value = tonumber(hex:sub(i, i + 1), 16)
        if value == nil then error("hex digits") end
        buffer.writeu8(out, (i - 1) // 2, value)
    end
    return out
end

local BASE64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local BASE64_VALUE = {}
for i = 1, #BASE64 do BASE64_VALUE[BASE64:byte(i)] = i - 1 end

function M.base64Decode(text)
LPH_ATTRIBUTES(VM(NONE))

    if type(text) ~= "string" or #text % 4 ~= 0 then error("base64 length") end
    local n = #text
    local padding = 0
    if n > 0 and text:sub(n, n) == "=" then padding += 1 end
    if n > 1 and text:sub(n - 1, n - 1) == "=" then padding += 1 end
    if padding > 2 then error("base64 padding") end
    local outputLength = (n // 4) * 3 - padding
    if outputLength < 0 then error("base64 padding") end
    local out = buffer.create(outputLength)
    local position = 0
    local nextYield = 512 * 1024
    for i = 1, n, 4 do
        local a, b, c, d = text:byte(i), text:byte(i + 1), text:byte(i + 2), text:byte(i + 3)
        if a == 61 or b == 61 then error("base64 padding") end
        local va, vb = BASE64_VALUE[a], BASE64_VALUE[b]
        if va == nil or vb == nil then error("base64 digit") end
        local vc, vd = 0, 0
        local final = i + 3 == n
        if c == 61 then
            if not final or d ~= 61 then error("base64 padding") end
        else
            vc = BASE64_VALUE[c]
            if vc == nil then error("base64 digit") end
            if d == 61 then
                if not final then error("base64 padding") end
            else
                vd = BASE64_VALUE[d]
                if vd == nil then error("base64 digit") end
            end
        end
        local value = va * 262144 + vb * 4096 + vc * 64 + vd
        local b1 = value // 65536
        local b2 = (value // 256) % 256
        local b3 = value % 256
        if position < outputLength then
            buffer.writeu8(out, position, b1)
            position += 1
        end
        if position < outputLength then
            buffer.writeu8(out, position, b2)
            position += 1
        end
        if position < outputLength then
            buffer.writeu8(out, position, b3)
            position += 1
        end
        if position >= nextYield then
            if type(task) == "table" and type(task.wait) == "function" then
                task.wait()
            end
            nextYield += 512 * 1024
        end
    end
    return out
end

local K = {
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
}

local H0 = { 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19 }

local function sha256Raw(value)
LPH_ATTRIBUTES(VM(NONE))

    local message, owned = toBuffer(value)
    if not message then error("sha256 input") end
    local h = {
        H0[1], H0[2], H0[3], H0[4], H0[5], H0[6], H0[7], H0[8],
    }
    local w = table.create(64)
    local function compress(buf, offset)
LPH_ATTRIBUTES(VM(NONE))

        for i = 1, 16 do w[i] = readU32BE(buf, offset + (i - 1) * 4) end
        for i = 17, 64 do
            local x, y = w[i - 15], w[i - 2]
            local s0 = bxor(rrotate(x, 7), rrotate(x, 18), rshift(x, 3))
            local s1 = bxor(rrotate(y, 17), rrotate(y, 19), rshift(y, 10))
            w[i] = band(w[i - 16] + s0 + w[i - 7] + s1, MASK)
        end
        local a, b, c, d, e, f, g, hh = h[1], h[2], h[3], h[4], h[5], h[6], h[7], h[8]
        for i = 1, 64 do
            local s1 = bxor(rrotate(e, 6), rrotate(e, 11), rrotate(e, 25))
            local ch = bxor(band(e, f), band(bnot(e), g))
            local temp1 = band(hh + s1 + ch + K[i] + w[i], MASK)
            local s0 = bxor(rrotate(a, 2), rrotate(a, 13), rrotate(a, 22))
            local maj = bxor(band(a, b), band(a, c), band(b, c))
            local temp2 = band(s0 + maj, MASK)
            hh, g, f, e, d, c, b, a = g, f, e, band(d + temp1, MASK), c, b, a, band(temp1 + temp2, MASK)
        end
        h[1], h[2], h[3], h[4] = band(h[1] + a, MASK), band(h[2] + b, MASK), band(h[3] + c, MASK), band(h[4] + d, MASK)
        h[5], h[6], h[7], h[8] = band(h[5] + e, MASK), band(h[6] + f, MASK), band(h[7] + g, MASK), band(h[8] + hh, MASK)
    end
    local length = buffer.len(message)
    local full = length // 64
    for block = 0, full - 1 do compress(message, block * 64) end
    local remainder = length - full * 64
    local tail = buffer.create(128)
    buffer.fill(tail, 0, 0)
    for i = 0, remainder - 1 do
        buffer.writeu8(tail, i, buffer.readu8(message, full * 64 + i))
    end
    buffer.writeu8(tail, remainder, 0x80)
    local tailBlocks = if remainder + 9 <= 64 then 1 else 2
    local lengthOffset = tailBlocks * 64 - 8
    local high = math.floor(length / 536870912)
    local low = band(length * 8, MASK)
    writeU32BE(tail, lengthOffset, high)
    writeU32BE(tail, lengthOffset + 4, low)
    for block = 0, tailBlocks - 1 do compress(tail, block * 64) end
    buffer.fill(tail, 0, 0)
    if owned then buffer.fill(message, 0, 0) end
    local out = buffer.create(32)
    for i = 1, 8 do writeU32BE(out, (i - 1) * 4, h[i]) end
    return out
end

function M.sha256(value)
    local raw = sha256Raw(value)
    local hex = M.bytesToHex(raw)
    return hex, raw
end

function M.sha256Hex(value)
    local hex, raw = M.sha256(value)
    buffer.fill(raw, 0, 0)
    return hex
end

local function hashConcat(left, right)
    local total = buffer.len(left) + buffer.len(right)
    local joined = buffer.create(total)
    for i = 0, buffer.len(left) - 1 do buffer.writeu8(joined, i, buffer.readu8(left, i)) end
    local offset = buffer.len(left)
    for i = 0, buffer.len(right) - 1 do buffer.writeu8(joined, offset + i, buffer.readu8(right, i)) end
    local raw = sha256Raw(joined)
    buffer.fill(joined, 0, 0)
    return raw
end

function M.hmacSha256(key, message)
    local keyBuffer, keyOwned = toBuffer(key)
    local messageBuffer, messageOwned = toBuffer(message)
    if not keyBuffer or not messageBuffer then error("hmac input") end
    local block = buffer.create(64)
    buffer.fill(block, 0, 0)
    if buffer.len(keyBuffer) > 64 then
        local hashed = sha256Raw(keyBuffer)
        for i = 0, 31 do buffer.writeu8(block, i, buffer.readu8(hashed, i)) end
        buffer.fill(hashed, 0, 0)
    else
        for i = 0, buffer.len(keyBuffer) - 1 do buffer.writeu8(block, i, buffer.readu8(keyBuffer, i)) end
    end
    local ipad, opad = buffer.create(64), buffer.create(64)
    for i = 0, 63 do
        local byte = buffer.readu8(block, i)
        buffer.writeu8(ipad, i, bxor(byte, 0x36))
        buffer.writeu8(opad, i, bxor(byte, 0x5c))
    end
    local inner = hashConcat(ipad, messageBuffer)
    local outer = hashConcat(opad, inner)
    local hex = M.bytesToHex(outer)
    buffer.fill(outer, 0, 0)
    buffer.fill(inner, 0, 0)
    buffer.fill(ipad, 0, 0)
    buffer.fill(opad, 0, 0)
    buffer.fill(block, 0, 0)
    if keyOwned then buffer.fill(keyBuffer, 0, 0) end
    if messageOwned then buffer.fill(messageBuffer, 0, 0) end
    return hex
end

local SIGMA = "expand 32-byte k"
local SIGMA_BUFFER = buffer.fromstring(SIGMA)

local function quarterRound(state, a, b, c, d)
LPH_ATTRIBUTES(VM(NONE))

    local xa, xb, xc, xd = state[a], state[b], state[c], state[d]
    xa = band(xa + xb, MASK); xd = lrotate(bxor(xd, xa), 16)
    xc = band(xc + xd, MASK); xb = lrotate(bxor(xb, xc), 12)
    xa = band(xa + xb, MASK); xd = lrotate(bxor(xd, xa), 8)
    xc = band(xc + xd, MASK); xb = lrotate(bxor(xb, xc), 7)
    state[a], state[b], state[c], state[d] = xa, xb, xc, xd
end

function M.chacha20Xor(input, key, nonce, initialCounter)
LPH_ATTRIBUTES(VM(NONE))

    local inputBuffer, inputOwned = toBuffer(input)
    local keyBuffer, keyOwned = toBuffer(key)
    local nonceBuffer, nonceOwned = toBuffer(nonce)
    if not inputBuffer or not keyBuffer or not nonceBuffer then error("chacha20 input") end
    if buffer.len(keyBuffer) ~= 32 or buffer.len(nonceBuffer) ~= 12 then
        error("chacha20 parameters")
    end
    initialCounter = initialCounter or 1
    if type(initialCounter) ~= "number" or initialCounter % 1 ~= 0
        or initialCounter < 0 or initialCounter > MASK then
        error("chacha20 counter")
    end
    local base = table.create(16)
    base[1] = readU32LE(SIGMA_BUFFER, 0)
    base[2] = readU32LE(SIGMA_BUFFER, 4)
    base[3] = readU32LE(SIGMA_BUFFER, 8)
    base[4] = readU32LE(SIGMA_BUFFER, 12)
    for i = 0, 7 do base[5 + i] = readU32LE(keyBuffer, i * 4) end
    base[13] = 0
    for i = 0, 2 do base[14 + i] = readU32LE(nonceBuffer, i * 4) end
    local length = buffer.len(inputBuffer)
    local out = buffer.create(length)
    local counter = initialCounter
    local nextYield = 512 * 1024
    for offset = 0, length - 1, 64 do
        base[13] = band(counter, MASK)
        counter = band(counter + 1, MASK)
        local working = table.clone(base)
        for _ = 1, 10 do
            quarterRound(working, 1, 5, 9, 13)
            quarterRound(working, 2, 6, 10, 14)
            quarterRound(working, 3, 7, 11, 15)
            quarterRound(working, 4, 8, 12, 16)
            quarterRound(working, 1, 6, 11, 16)
            quarterRound(working, 2, 7, 12, 13)
            quarterRound(working, 3, 8, 9, 14)
            quarterRound(working, 4, 5, 10, 15)
        end
        for i = 1, 16 do
            local word = band(working[i] + base[i], MASK)
            local byteOffset = (i - 1) * 4
            for j = 0, 3 do
                local index = offset + byteOffset + j
                if index >= length then break end
                local streamByte = band(rshift(word, j * 8), 0xff)
                buffer.writeu8(out, index, bxor(buffer.readu8(inputBuffer, index), streamByte))
            end
        end
        if offset + 64 >= nextYield then
            if type(task) == "table" and type(task.wait) == "function" then
                task.wait()
            end
            nextYield += 512 * 1024
        end
    end
    if inputOwned then buffer.fill(inputBuffer, 0, 0) end
    if keyOwned then buffer.fill(keyBuffer, 0, 0) end
    if nonceOwned then buffer.fill(nonceBuffer, 0, 0) end
    return out
end

function M.zero(value)
    if isBuffer(value) then buffer.fill(value, 0, 0) end
end

return M
end)()
local _KKAutoTamper = (function()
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
end)()
local _KKLoaderModule = (function()
-- Licensed Stage 2 delivery over the device bearer transport.
-- The bearer never leaves the device adapter. No response body, challenge,
-- proof or key is logged or returned to callers other than the delivery.
return function(deps)
    assert(type(deps) == "table", "loader dependencies")
    local crypto = assert(deps.crypto, "loader crypto")
    local loader = assert(deps.loader, "loader transport")
    local request = deps.request
    local site = deps.site or "https://getkarta.store"
    local channel = deps.channel or "release"
    local placeId = assert(deps.placeId, "loader place")
    local robloxUserId = assert(deps.robloxUserId, "loader user")
    local executor = deps.executor or "unknown"
    local clock = deps.clock or os.clock
    local hashes, reportTimes = {}, {}
    local MAX_REPORTS = 5
    local self = {}

    local function releasePath(name)
        return if name == "release" then "/release" else "/release/" .. name
    end

    function self.executor()
        return executor
    end

    function self.channel()
        return channel
    end

    function self.placeId()
        return placeId
    end

    function self.robloxUserId()
        return robloxUserId
    end

    -- Hash the exact GET body. Line endings and UTF-8 bytes are never rewritten.
    function self.stage1Sha256(name)
        name = name or channel
        if hashes[name] then return hashes[name] end
        if type(request) ~= "function" then return nil, "transport" end
        local ok, response = pcall(request, {
            Url = site .. releasePath(name),
            Method = "GET",
            Headers = { Accept = "text/plain" },
            Redirect = false,
            Timeout = 15,
        })
        if not ok or type(response) ~= "table" then return nil, "network" end
        local status = tonumber(response.StatusCode) or 0
        if status < 200 or status > 299 then
            if status == 404 then return nil, "missing" end
            if status == 429 then return nil, "rate" end
            if status == 0 or status >= 500 then return nil, "server" end
            return nil, "invalid"
        end
        if type(response.Body) ~= "string" then return nil, "invalid" end
        local digest = crypto.sha256Hex(response.Body)
        hashes[name] = digest
        return digest
    end

    function self.challenge(name)
        name = name or channel
        local digest, reason = self.stage1Sha256(name)
        if not digest then return nil, reason end
        local result, problem, status = loader("challenge", {
            channel = name,
            placeId = placeId,
            robloxUserId = robloxUserId,
            stage1Sha256 = digest,
            executor = executor,
        })
        if type(result) ~= "table" then return nil, problem or "invalid", status end
        if type(result.cid) ~= "string" or #result.cid < 1 or #result.cid > 128 then
            return nil, "invalid", status
        end
        if type(result.nonce) ~= "string" or #result.nonce < 32 or #result.nonce > 256 then
            return nil, "invalid", status
        end
        return {
            cid = result.cid,
            nonce = result.nonce,
            stage1Sha256 = digest,
            expiresIn = result.expiresIn,
        }
    end

    -- HMAC-SHA256 with the ASCII nonce string as the key, not its hex bytes.
    function self.proof(challenge)
        local message = challenge.stage1Sha256 .. ":" .. tostring(placeId) .. ":" .. tostring(robloxUserId)
        return crypto.hmacSha256(challenge.nonce, message)
    end

    function self.payload(challenge, signals)
        local body = {
            cid = challenge.cid,
            proof = self.proof(challenge),
            placeId = placeId,
            robloxUserId = robloxUserId,
            executor = executor,
        }
        if type(signals) == "table" and #signals > 0 then
            body.signals = signals
        end
        local result, problem, status = loader("payload", body)
        if type(result) ~= "table" then return nil, problem or "invalid", status end
        return result
    end

    -- A payload timeout, network failure or 5xx always discards the challenge.
    -- The next attempt starts with a fresh challenge and a fresh proof.
    function self.deliver(signals, name)
        name = name or channel
        local last = "network"
        for attempt = 1, 3 do
            local challenge, challengeProblem = self.challenge(name)
            if challenge then
                local result, payloadProblem = self.payload(challenge, signals)
                if result then return result end
                if payloadProblem ~= "network" and payloadProblem ~= "server" then
                    return nil, payloadProblem
                end
                last = payloadProblem
            elseif challengeProblem == "network" or challengeProblem == "server" then
                last = challengeProblem
            else
                return nil, challengeProblem
            end
        end
        return nil, last
    end

    -- Background corrections: at most five reports per minute, 1..12 signals.
    function self.report(signals, name)
        name = name or channel
        if type(signals) ~= "table" or #signals < 1 or #signals > 12 then
            return nil, "invalid"
        end
        local now = clock()
        local recent = {}
        for i = 1, #reportTimes do
            if now - reportTimes[i] < 60 then recent[#recent + 1] = reportTimes[i] end
        end
        reportTimes = recent
        if #reportTimes >= MAX_REPORTS then return nil, "rate" end
        reportTimes[#reportTimes + 1] = now
        local result, problem, status = loader("report", {
            channel = name,
            executor = executor,
            signals = signals,
        })
        if type(result) ~= "table" then return nil, problem or "invalid", status end
        return result
    end

    -- Decode and decrypt exactly once. The caller clears the returned plaintext
    -- buffer immediately after compilation with buffer.fill(buffer, 0, 0).
    function self.decrypt(delivery)
        if type(delivery) ~= "table" or delivery.cipher ~= "chacha20"
            or type(delivery.payloadB64) ~= "string"
            or type(delivery.key) ~= "string" or type(delivery.nonce) ~= "string" then
            return nil, "invalid"
        end
        local cipher, key, nonce
        local ok = pcall(function()
            cipher = crypto.base64Decode(delivery.payloadB64)
            key = crypto.hexToBytes(delivery.key)
            nonce = crypto.hexToBytes(delivery.nonce)
        end)
        if not ok or not cipher or not key or not nonce then
            if cipher then buffer.fill(cipher, 0, 0) end
            if key then buffer.fill(key, 0, 0) end
            if nonce then buffer.fill(nonce, 0, 0) end
            return nil, "invalid"
        end
        if buffer.len(key) ~= 32 or buffer.len(nonce) ~= 12 then
            buffer.fill(cipher, 0, 0)
            buffer.fill(key, 0, 0)
            buffer.fill(nonce, 0, 0)
            return nil, "invalid"
        end
        local plain = crypto.chacha20Xor(cipher, key, nonce, 1)
        buffer.fill(cipher, 0, 0)
        buffer.fill(key, 0, 0)
        buffer.fill(nonce, 0, 0)
        return buffer.tostring(plain), plain
    end

    return self
end
end)()
local _KKLoaderFlow = (function()
-- Stage 1 orchestration: anti-tamper, delivery, decrypt, compile, Stage 2.
-- The flow never prints and never returns key material. Level 1 stops Stage 2;
-- levels 2 and 3 are reported only.
return function(deps)
    assert(type(deps) == "table", "loader flow dependencies")
    local crypto = assert(deps.crypto, "loader flow crypto")
    local loaderModule = assert(deps.loaderModule, "loader flow loader")
    local autoTamper = assert(deps.autoTamper, "loader flow anti-tamper")
    local environment = assert(deps.environment, "loader flow environment")
    local scan = assert(deps.scan, "loader flow scan")
    local kk = assert(deps.kk, "loader flow account API")
    local game = assert(deps.game, "loader flow game")
    local compile = assert(deps.compile, "loader flow compile")
    local channel = deps.channel or "release"
    local taskLib = deps.task
    local self = {}
    local licenseNotice = "Proprietary commercial software (Karta / getkarta.store). Protected by license DRM. Unauthorized deobfuscation, reverse engineering, or bypassing license checks is prohibited. Session watermark: "

    local function show(text)
        if type(kk.status) == "function" then pcall(kk.status, text) end
    end

    local function fail(text)
        show(text)
        pcall(function() if _G then _G.loading = false end end)
    end

    local function readEnvironment()
        if type(environment.getgenv) == "function" then
            local ok, current = pcall(environment.getgenv)
            if ok and type(current) == "table" then
                return {
                    loadstring = current.loadstring,
                    islclosure = current.islclosure,
                    debug = current.debug,
                    pcall = current.pcall,
                    rawget = current.rawget,
                    http_request = current.http_request,
                    request = current.request,
                    load = current.load,
                    getgenv = environment.getgenv,
                    identifyexecutor = current.identifyexecutor,
                }
            end
        end
        return environment
    end

    function self.run()
        local players = game:GetService("Players")
        local player = players and players.LocalPlayer
        if not player then
            fail("Session expired · try again")
            return "session_expired"
        end
        local loader = loaderModule({
            crypto = crypto,
            loader = function(operation, data) return kk.loader(operation, data) end,
            request = deps.request,
            channel = channel,
            placeId = game.PlaceId,
            robloxUserId = player.UserId,
            executor = scan.executor,
        })

        if scan.blocked then
            -- Send the blocking signal so the server records the alert and
            -- answers session_expired. Never compile or start Stage 2 here.
            pcall(loader.deliver, scan.signals)
            fail("Session expired · try again")
            return "blocked"
        end

        local delivery, reason = loader.deliver(scan.signals)
        if not delivery then
            if reason == "update_required" then
                fail("Loader updated · please re-run script")
            elseif reason == "session_expired" then
                fail("Session expired · try again")
            else
                fail("Connection problem · try again")
            end
            return reason or "failed"
        end

        local source, plain = loader.decrypt(delivery)
        if not source then
            fail("Connection problem · try again")
            return "decrypt"
        end
        local compiled, chunk = pcall(compile, source)
        buffer.fill(plain, 0, 0)
        source = nil
        if not compiled or type(chunk) ~= "function" then
            fail("Connection problem · try again")
            return "compile"
        end

        local serverData = delivery.serverData
        local funcKey = delivery.funcKey
        local watermarkId = delivery.watermarkId
        delivery.payloadB64, delivery.key, delivery.nonce = nil, nil, nil
        if type(serverData) ~= "table" or type(funcKey) ~= "string"
            or #funcKey ~= 64 or not funcKey:match("^[0-9a-fA-F]+$")
            or type(watermarkId) ~= "string" or #watermarkId < 1 or #watermarkId > 64 then
            fail("Connection problem · try again")
            return "delivery"
        end

        local licenseText = licenseNotice .. watermarkId
        local function licenseValid()
            return type(licenseText) == "string"
                and #licenseText > #licenseNotice
                and licenseText:sub(1, #licenseNotice) == licenseNotice
                and licenseNotice:sub(1, 31) == "Proprietary commercial software"
        end
        if not licenseValid() then
            fail("Connection problem · try again")
            return "license"
        end

        local reported = {}
        for _, signal in ipairs(scan.signals) do reported[signal.code] = true end
        local function tick()
            if type(taskLib) ~= "table" or type(taskLib.delay) ~= "function" then return end
            taskLib.delay(180, function()
                if not licenseValid() then return end
                local ok, latest = pcall(autoTamper.detect, readEnvironment())
                if ok and type(latest) == "table" then
                    local fresh = {}
                    for _, signal in ipairs(latest.signals) do
                        if signal.level == 2 and not reported[signal.code] then
                            fresh[#fresh + 1] = signal
                        end
                    end
                    if #fresh >= 1 and #fresh <= 12 then
                        local called, sent = pcall(loader.report, fresh)
                        if called and type(sent) == "table" then
                            for _, signal in ipairs(fresh) do reported[signal.code] = true end
                        end
                    end
                end
                tick()
            end)
        end
        tick()
        chunk(kk, serverData, funcKey, watermarkId)
        return "started"
    end

    return self
end
end)()

local _kkCompile = loadstring
local _kkHttp = http_request or request
local _kkEnv = {
    loadstring = _kkCompile,
    islclosure = islclosure,
    debug = debug,
    pcall = pcall,
    rawget = rawget,
    http_request = http_request,
    request = request,
    load = load,
    getgenv = getgenv,
    identifyexecutor = identifyexecutor,
}
local _kkScanOk, _kkScan = pcall(_KKAutoTamper.detect, _kkEnv)
if not _kkScanOk or type(_kkScan) ~= "table" then
    _kkScan = { signals = {}, codes = {}, executor = "unknown", blocked = false }
end
if typeof(_G.atlas) == "Instance" and _G.atlas.Parent and _G.atlas:GetAttribute("KKAccountMounted") then
    _G.loading = false
    return
end
-- Wait before mounting any account UI. A late start usually has no loading GUI.
if not game:IsLoaded() then game.Loaded:Wait() end
do
    local gui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    local since = os.clock()
    while true do
        local loader = gui:FindFirstChild("LoadingScreenGui")
        local message = loader and loader:FindFirstChild("LoadingMessage")
        if loader and loader.Enabled and message and message.Visible then
            since = os.clock()
        elseif (gui:FindFirstChild("ScreenGui") or os.clock()-since >= .5) then
            break
        end
        task.wait(.05)
    end
end
local kk = (function()
    local function launchStyle()
        for i=0,3 do
            local file=i==0 and "KK/settings.json" or "KK/backups/settings."..i..".json"
            local ok,data=pcall(function()
                local raw=readfile(file)
                if type(raw)=="string" and #raw<=4194304 then
                    return game:GetService("HttpService"):JSONDecode(raw)
                end
            end)
            if ok and type(data)=="table" then
                return {theme=data.theme,scale=data.scale,motion=data.motion,perf=data.perf}
            end
        end
    end
local accountOrigin = "https://getkarta.store"
local makeRejoinVault = (function()
-- Persistent KK device storage. Both random shares live in private local
-- files, so a rejoin after a new Roblox launch can restore the device until
-- the grant expires or the device is revoked on the website. Neither share
-- alone is a credential; only the original HTTPS endpoint validates the pair.
return function(io, origin, scope)
    if origin~="https://getkarta.store" then return end
    if type(scope)~="string" or not scope:match("^%d+_%d+$") then return end
    for _,name in ipairs({"read","write","delete","get","set","random","time","guid"}) do
        if type(io[name])~="function" then return end
    end
    local name="KartaRejoin1_"..scope
    local function file(id)
        return "KK_rejoin_"..scope.."_"..id..".bin"
    end
    local function hex(s)
        return (s:gsub(".",function(c) return string.format("%02x",string.byte(c)) end))
    end
    local function mix(data,pad)
        local out={}
        for i=1,#data do out[i]=string.char(bit32.bxor(data:byte(i),pad:byte(i))) end
        return table.concat(out)
    end
    local function unhex(text)
        assert(#text==94 and text:match("^[0-9a-f]+$"))
        return (text:gsub("..",function(v) return string.char(tonumber(v,16)) end))
    end
    local function random()
        local value=io.random(48)
        assert(type(value)=="string")
        if #value==64 and value:match("^[%w+/]+$") and io.decode then value=io.decode(value) end
        assert(#value==48 and value:sub(1,24)~=value:sub(25))
        return value:sub(1,47)
    end
    local function parse()
        local setting=io.get(name)
        if type(setting)~="string" then return end
        local id,untilTime,share=setting:match("^([0-9a-f]+):(%d+):([0-9a-f]+)$")
        if id and #id==32 and #share==94 then return id,tonumber(untilTime),share end
    end
    local storage={temporary=false}
    function storage.clear(site)
        assert(site==origin)
        local id=parse()
        io.set(name,"")
        if id then pcall(io.delete,file(id)) end
        return not parse()
    end
    function storage.read(site)
        assert(site==origin)
        local id,expiry,first=parse()
        if not id then return end
        local ok,record=pcall(io.read,file(id))
        if ok and type(record)=="string" then
            local bound,untilTime,second=record:match("^([^|]+)|(%d+)|([0-9a-f]+)$")
            if bound==site and tonumber(untilTime)==expiry and second and #second==94 then
                local result=mix(unhex(first),unhex(second))
                if result:match("^kkd_[%w_-]+$") then return site.."|"..result end
            end
        end
        storage.clear(site)
    end
    function storage.save(value,site)
        assert(site==origin and value:sub(1,#site+1)==site.."|")
        local data=value:sub(#site+2)
        assert(#data==47 and data:match("^kkd_[%w_-]+$"))
        local pad=random()
        local id=io.guid()
        assert(#id==32 and id:match("^[0-9a-f]+$"))
        -- No local 12-hour expiry. The server's device grant owns revocation
        -- and expiry; the website can invalidate the device at any time.
        local expiry=0
        local record=site.."|"..expiry.."|"..hex(pad)
        local previous=parse()
        local ok=pcall(function()
            io.write(file(id),record)
            assert(io.read(file(id))==record)
            io.set(name,id..":"..expiry..":"..hex(mix(data,pad)))
            assert(storage.read(site)==value)
        end)
        if not ok then
            pcall(io.delete,file(id))
            if parse()==id then pcall(io.set,name,"") end
            return false
        end
        if previous and previous~=id then pcall(io.delete,file(previous)) end
        return true
    end
    return storage
end

end)()
local function clientVault()
    local ok,store=pcall(function()
        local players=game:GetService("Players")
        local deadline=os.clock()+12
        while (not players.LocalPlayer or players.LocalPlayer.UserId<=0 or game.GameId<=0)
            and os.clock()<deadline do task.wait(0.1) end
        local player=players.LocalPlayer
        if not player or player.UserId<=0 or game.GameId<=0 then return end
        local http=game:GetService("HttpService")
        local crypto=crypt
        if not crypto or type(crypto.generatebytes)~="function" then return end
        local scope=tostring(game.GameId).."_"..tostring(player.UserId)
        local io={
            read=readfile, write=writefile, delete=delfile, time=os.time,
            random=crypto.generatebytes,
            decode=crypto.base64decode or (crypto.base64 and crypto.base64.decode) or base64_decode,
            -- Both shares are private files now. The transient TeleportService
            -- setting was what limited rejoin to the current Roblox process.
            get=function(k)
                local ok,value=pcall(readfile,k)
                return ok and value or nil
            end,
            set=function(k,v)
                if v=="" then pcall(delfile,k) return end
                local ok=pcall(writefile,k,v)
                if not ok then error("device storage write failed") end
            end,
            guid=function() return (http:GenerateGUID(false):lower():gsub("-","")) end,
        }
        local vault=makeRejoinVault(io,accountOrigin,scope)
        if not vault then return end
        local test="KartaProbe1_"..scope
        io.set(test,"ok")
        local ready=io.get(test)=="ok"
        io.set(test,"")
        if ready then return vault end
    end)
    if ok then return store end
end

--[[
# MIT License

Copyright (c) 2023 Latte Softworks <https://latte.to>

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

# Lucide License (ISC)

Lucide Icons (this package's icon sources) are licensed under ISC License. You can view it online directly at <https://lucide.dev/license>.

## ISC License

Copyright (c) for portions of Lucide are held by Cole Bemis 2013-2022 as part of Feather (MIT). All other copyright (c) for Lucide are held by Lucide Contributors 2022.

Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted, provided that the above copyright notice and this permission notice appear in all copies.

THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

]]
-- latte-soft/lucide-roblox, 48px atlas
local sprites = {
    ["eye"] = {16898613353, 771, 563},
    ["eye-off"] = {16898613353, 820, 514},
    ["copy"] = {16898613044, 918, 612},
    ["external-link"] = {16898613353, 257, 820},
    ["link"] = {16898613509, 918, 453},
    ["wifi-off"] = {16898613869, 918, 759},
    ["loader-circle"] = {16898613509, 820, 857},
    ["arrow-left"] = {16898612629, 98, 918},
    ["house"] = {16898613509, 820, 147},
    ["map"] = {16898613613, 306, 771},
    ["layout-grid"] = {16898613509, 918, 404},
    ["search"] = {16898613699, 918, 857},
    ["minus"] = {16898613613, 771, 196},
    ["x"] = {16898613869, 869, 906},
    ["circle-check"] = {16898612819, 869, 710},
    ["log-out"] = {16898613509, 820, 955},
}

local function lucide(view, parent, name, x, y, size, color)
    local rect = sprites[name]
    local image = view:box(parent, x, y, size, size, nil, nil, nil, "ImageLabel")
    image.Name = name
    image.Image = "rbxassetid://" .. rect[1]
    image.ImageRectOffset = Vector2.new(rect[2], rect[3])
    image.ImageRectSize = Vector2.new(48, 48)
    image.ScaleType = Enum.ScaleType.Fit
    view:color(image, "ImageColor3", color or "Accent")
    return image
end

local UI = (function()
-- Generated by build.py · KartaUI 2.0
local Core = (function()
	local Input = game:GetService("UserInputService")
	local Core = {}
	local offset = UDim2.fromOffset
	function Core.make(class, parent, props)
		local obj = Instance.new(class)
		for k, v in props or {} do
			obj[k] = v
		end
		obj.Parent = parent
		return obj
	end
	function Core.new(themes, options, motion)
		local appearance = options.Appearance or {}
		local w = {
			themes = themes,
			theme = options.Theme or "Aurora",
			bindings = {},
			running = {},
			nodes = {},
			tabs = {},
			keys = {},
			connections = {},
			appearance = {
				Scale = options.Scale or appearance.Scale or 1,
				Transparency = 0.07,
				Blur = 3,
				Animations = true,
				Performance = appearance.Performance == true,
				ReducedMotion = appearance.ReducedMotion == true,
			},
		}
		w.colors = assert(themes.Palettes[w.theme], "Unknown theme")
		local make = Core.make
		motion(w)
		function w:bind(obj, fn)
			if not self.bindings[obj] then
				self.bindings[obj] = {}
				obj.Destroying:Once(function()
					self.bindings[obj] = nil
					for _, tw in self.running[obj] or {} do
						tw:Cancel()
					end
					self.running[obj] = nil
				end)
			end
			table.insert(self.bindings[obj], fn)
			fn(self.colors, true)
		end
		function w:color(obj, prop, token)
			self:bind(obj, function(t, first)
				local color = if type(token) == "function" then token(t) else t[token]
				if first then
					obj[prop] = color
				elseif self.blending then
					-- A hover or selection tween must not overwrite the next palette.
					if self.running[obj] and self.running[obj][prop] then
						self:animate(obj, { [prop] = color }, 0)
					else
						obj[prop] = color
					end
				else
					self:animate(obj, { [prop] = color }, 0.18)
				end
			end)
		end
		function w:refresh()
			for _, list in self.bindings do
				for _, fn in list do
					fn(self.colors, false)
				end
			end
		end
		function w:SetTheme(name)
			self.colors = assert(themes.Palettes[name], "Unknown theme")
			self.theme = name
			self:refresh()
		end
		function w:box(parent, x, y, width, height, radius, color, alpha, class)
			local obj = make(class or "Frame", parent, {
				Position = offset(x, y),
				Size = offset(width, height),
				BorderSizePixel = 0,
				BackgroundTransparency = color and (alpha or 0) or 1,
			})
			if color then
				self:color(obj, "BackgroundColor3", color)
			end
			if radius then
				make("UICorner", obj, { CornerRadius = UDim.new(0, radius) })
			end
			return obj
		end
		-- Remember design sizes so shrinking and restoring a window is reversible.
		local sizes=setmetatable({}, {__mode="k"})
		local scale=1
		local function applySize(label,base,secondary)
			label.TextSize=if w.hudLayer and label:IsDescendantOf(w.hudLayer) then base else math.max(base,math.ceil((secondary and 12 or 13)/scale))
		end
		function w:setTextSize(label,base,secondary)
			sizes[label]=secondary and -base or base
			applySize(label,base,secondary)
		end
		function w:setTextScale(target)
			if scale==target then return end
			scale=target
			for label,base in pairs(sizes) do
				if label.Parent then applySize(label,math.abs(base),base<0) else sizes[label]=nil end
			end
		end
		function w:text(parent, label, x, y, width, height, size, color, bold, align, edit)
			local obj = self:box(parent, x, y, width, height, nil, nil, nil, edit and "TextBox" or "TextLabel")
			obj.Text = label or ""
			obj.Font = bold and Enum.Font.BuilderSansBold or Enum.Font.BuilderSansMedium
			self:setTextSize(obj, math.max(15, math.round(size * (size >= 24 and 1.18 or 1.14))))
			obj.TextTruncate = Enum.TextTruncate.AtEnd
			obj.TextXAlignment = align or Enum.TextXAlignment.Left
			self:color(obj, "TextColor3", color or "Text")
			if edit then
				obj.ClearTextOnFocus = false
				self:color(obj, "PlaceholderColor3", "Muted")
			end
			return obj
		end
		function w:feedback(b, render)
			local hover, focused, pressed = false, false, false
			local function update()
				local active = b.Interactable and (not self.popup or b:IsDescendantOf(self.popup))
				render(active and (hover or focused), active and pressed)
			end
			b.MouseEnter:Connect(function() hover = true update() end)
			b.MouseLeave:Connect(function() hover, pressed = false, false update() end)
			b.MouseButton1Down:Connect(function() pressed = true update() end)
			b.MouseButton1Up:Connect(function() pressed = false update() end)
			b.SelectionGained:Connect(function() focused = true update() end)
			b.SelectionLost:Connect(function() focused, pressed = false, false update() end)
		end
		function w:button(parent, x, y, width, height, fn, radius, quiet)
			local b = self:box(parent, x, y, width, height, radius or 7, "Accent", 1, "TextButton")
			b.AutoButtonColor = false
			b.Text = ""
			if not quiet then
				self:feedback(b, function(hot, down)
					self:animate(b, { BackgroundTransparency = down and 0.8 or hot and 0.91 or 1 }, down and "Micro" or "Fast")
				end)
			end
			b.Activated:Connect(function(...)
				if not b.Parent or self.popup and not b:IsDescendantOf(self.popup) then return end
				fn(...)
			end)
			return b
		end
		-- Shared switch visual. Keep all hover and press feedback inside the track.
		function w:switchTrack(parent, x, y, width, height)
			local r = height / 2
			local base = self:box(parent, x, y, width, height, r, "Inactive")
			local fill = self:box(base, 0, 0, width, height, r, "White", 1)
			self:gradient(fill, "Accent", "Secondary", 22)
			local rim = self:rim(base, 0.88)
			local thumb = self:box(base, 3, 3, height - 6, height - 6, r)
			thumb.BackgroundTransparency = 0
			thumb.AnchorPoint = Vector2.new(0.5, 0.5)
			local on, hot, down = false, false, false
			local function thumbColor(t)
				return on and t.Panel or t.Text
			end
			self:color(thumb, "BackgroundColor3", thumbColor)
			local function place(t)
				local inset = down and 2 or 0
				local center = on and width - r - inset or r + inset
				self:animate(thumb, { Position = offset(center, r), Size = offset(height - 6 + inset * 2, height - 6) }, t)
			end
			local function render(v, init)
				on = not not v
				local t = init == "initial" and 0 or "Switch"
				self:animate(fill, { BackgroundTransparency = on and 0 or 1 }, t)
				self:animate(thumb, { BackgroundColor3 = thumbColor(self.colors) }, t)
				place(t)
			end
			local function feedback(hover, pressed)
				hot, down = hover, pressed
				self:animate(rim, { Transparency = down and 0.16 or hot and 0.42 or 0.88 }, "Fast")
				place("Micro")
			end
			return base, render, feedback
		end
		function w:listen(event, fn)
			table.insert(self.connections, event:Connect(fn))
		end
		function w:dragOn(obj, start)
			obj.Active = true
			obj.InputBegan:Connect(function(input)
				local touch = input.UserInputType == Enum.UserInputType.Touch
				if self.popup and not obj:IsDescendantOf(self.popup) then return end
				if not self.drag and (touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
					self.drag = { obj = obj, input = input, touch = touch, move = start(input.Position) }
				end
			end)
		end
		w:listen(Input.InputChanged, function(input)
			local d = w.drag
			if
				d
				and d.move
				and d.obj.Parent
				and (input == d.input or (not d.touch and input.UserInputType == Enum.UserInputType.MouseMovement))
			then
				d.move(input.Position)
			end
		end)
		w:listen(Input.InputEnded, function(input)
			local d = w.drag
			if d and (input == d.input or (not d.touch and input.UserInputType == Enum.UserInputType.MouseButton1)) then
				w.drag = nil
				if w.afterDrag then
					local f = w.afterDrag
					w.afterDrag = nil
					f()
				end
			end
		end)
		w:listen(Input.InputBegan, function(input, handled)
			if w.editingHud or input.UserInputType ~= Enum.UserInputType.Keyboard then
				return
			end
			local key = input.KeyCode
			if w.capture then
				local c = w.capture
				w.capture = nil
				if key ~= Enum.KeyCode.Escape and not c:IsDisabled() then
					c:Set(key)
				end
				c.render()
			elseif not handled and not Input:GetFocusedTextBox() and not w.popup then
				for c, fn in w.keys do
					if c.value == key and not c:IsDisabled() then
						fn(key)
					end
				end
			end
		end)
		function w:Destroy()
			if self.dead then
				return
			end
			self.dead = true
			if self.syncDecor then self:syncDecor() end
			if self.shutdown then
				self:shutdown()
			end
			for _, conn in self.connections do
				conn:Disconnect()
			end
			for _, slots in self.running do
				for _, tw in slots do
					tw:Cancel()
				end
			end
			for node in self.nodes do
				node.dead = true
			end
			if not self.guiDestroying and self.gui then
				self.gui:Destroy()
			end
			table.clear(self.tabs)
			table.clear(self.connections)
			self.tab = nil
			self.popup = nil
			self.popupOwner = nil
			table.clear(self.bindings)
			table.clear(self.nodes)
			table.clear(self.keys)
			table.clear(self.running)
			self.drag = nil
			self.capture = nil
		end
		return w
	end
	return Core
end)()
local Themes = (function()
	local Themes = { Names = {}, Palettes = {} }
	local keys = string.split("Background BackgroundEnd Glass Surface Panel Accent Secondary Text Muted Inactive", " ")
	function Themes.register(name: string, colors)
		local t = {}
		for i, k in keys do
			local v = colors[k] or colors[i]
			if not v and k == "Inactive" then
				v = t.Surface:Lerp(t.Muted, 0.35)
			end
			t[k] = if typeof(v) == "Color3" then v else Color3.fromHex(v)
		end
		t.White = Color3.new(1, 1, 1)
		t.Active = t.Surface:Lerp(t.Accent, 0.21)
		if not Themes.Palettes[name] then
			table.insert(Themes.Names, name)
		end
		Themes.Palettes[name] = table.freeze(t)
	end
	local function palette(name, data)
		Themes.register(name, string.split(data, " "))
	end
	palette("Aurora", "354F48 202C40 1C3038 34454E 17232E ACE6CF A5BCED EDF7F4 A8BEC2")
	palette("Obsidian", "202126 07080B 111217 212329 0D0E12 E2E5EE ADB4C9 F6F6F9 BCBFCA 494D58")
	palette("Glacier", "456681 1A304A 203850 344E69 192C44 A6DCFF AEBCF6 EAF5FF A9C1D8")
	palette("Amethyst", "67527C 281D40 352742 493B59 241C35 D9B8FF EAB0D8 F5EDFF C0B1CF 645772")
	palette("Honey", "806322 332409 413111 57421B 2B210E FFDF67 FFB934 FFF9E6 E2D2A4 806A37")
	palette("Pearl", "C6D6D4 B3C2D6 EDF5F3 E1ECEC F4F8F8 20675E 496CA0 253D46 45606D")
	palette("Festive", "164033 07130F 142B23 203D32 0D1E18 F6C85F FFDB87 FFF9EC B4C9C4 57796C")
	return Themes
end)()
local GlassMaterial = (function()
	return function(w, make, options)
		function w:gradient(obj, a, b, rotation)
			local g = make("UIGradient", obj, { Rotation = rotation or 0 })
			self:bind(g, function(t)
				g.Color = ColorSequence.new(t[a], t[b])
			end)
			return g
		end
		function w:rim(obj, alpha)
			local stroke = make("UIStroke", obj, {
				Color = self.colors.White,
				Transparency = alpha or 0.64,
				Thickness = 1,
				BorderStrokePosition = Enum.BorderStrokePosition.Inner,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			})
			local light = self:gradient(stroke, "Text", "Muted", 55)
			light.Transparency = NumberSequence.new(0.04, 0.46)
			return stroke
		end
		function w:glass(parent, x, y, width, height, radius, a, b, alpha, native)
			local panel = self:box(parent, x, y, width, height, radius, "White", alpha)
			local g = self:gradient(panel, a, b, native and 31 or 68)
			g.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.38, 0.035),
				NumberSequenceKeypoint.new(1, 0.09),
			})
			self:rim(panel, native and 0.52 or 0.65)
			if native then
				local blur
				self:bind(panel, function(t)
					local ap = self.appearance
					local use = ap.Blur > 0 and not ap.Performance and options.UseBlur ~= false and not self.blurFailed
					if use or blur then
						local ok = pcall(function()
							blur = blur or Instance.new("UIBlur")
							blur.Enabled = use
							if use then
								blur.Strength = Enum.UIBlurStrength[({ "Light", "Medium", "Heavy" })[ap.Blur]]
							end
							blur.Color = t.Glass
							blur.Transparency = 0.84
							blur.Parent = panel
						end)
						if not ok then
							if blur then
								blur:Destroy()
								blur = nil
							end
							self.blurFailed = true
						end
					end
					self.nativeBlur = use and blur ~= nil
					panel.BackgroundTransparency =
						math.clamp(alpha + ap.Transparency * (blur and use and 1 or 0.6), 0, 0.76)
				end)
			end
			return panel
		end
	end
end)()
local Icons = (function()
	-- Local vector artwork in a 20-unit viewBox.
	local shapes = {
		Map = "1 4 7 1 13 4 19 1 19 16 13 19 7 16 1 19 1 4;7 1 7 16;13 4 13 19",
		Home = "2 9 10 2 18 9 18 18 12 18 12 12 8 12 8 18 2 18 2 9",
		Sprout = "10 19 10 10 6 10 3 8 2 5 2 2 6 2 9 4 10 7 10 14 14 14 17 12 18 9 18 7 15 7 12 8 10 11",
		["Waxing Crescent Moon"] = "7 2 4 4 2 7 2 11 4 14 7 16 11 17 8 13 7 9 8 5 12 2 7 2",
		Tornado = "1 3 19 3;4 7 16 7;2 11 16 11;6 15 14 15;8 18 12 18",
		["Glowing Smile"] = "6 2 10 1 14 2 17 5 18 9 17 13 14 16 10 18 6 17 3 14 2 10 3 6 6 2;6 8 6 10;14 8 14 10;6 13 8 15 10 15 12 15 14 13",
		Combat = "3 18 17 3 11 3;17 3 17 9;2 12 8 18",
		Quests = "4 2 16 2 16 18 4 18 4 2;7 6 13 6;7 10 13 10;7 14 11 14",
		Planters = "2 10 18 10 15 18 5 18 2 10;10 10 10 6 5 5 3 2 8 2 10 5 13 2 17 2 15 5 10 7",
		Toys = "2 7 18 7 18 11 2 11 2 7;3 11 3 18 17 18 17 11;10 18 10 7 5 5 5 2 8 2 10 6 12 2 15 2 15 5 10 7",
		Stats = "2 18 2 10 5 10 5 18 2 18;9 18 9 2 12 2 12 18 9 18;16 18 16 6 19 6 19 18 16 18",
		RBC = "2 6 18 6 18 17 2 17 2 6;10 6 10 2;6 9 6 11;14 9 14 11;8 14 12 14",
		Dashboard = "2 2 18 2 18 18 2 18 2 2;9 2 9 18;2 8 18 8",
		Config = "1 5 19 5;1 10 19 10;1 15 19 15;5 3 8 3 8 7 5 7 5 3;12 8 15 8 15 12 12 12 12 8;6 13 9 13 9 17 6 17 6 13",
		["KK Account"] = "6 6 7 3 10 2 13 3 14 6 13 9 10 10 7 9 6 6;2 18 3 15 6 13 14 13 17 15 18 18",
		Debug = "5 7 7 4 13 4 15 7 15 15 12 18 8 18 5 15 5 7 15 7;10 9 10 18;1 6 5 9 1 11;19 6 15 9 19 11;1 16 5 14;19 16 15 14;7 4 6 1;13 4 14 1",
		Search = "13 13 19 19;15 8 14 11 11 14 8 15 5 14 2 11 1 8 2 5 5 2 8 1 11 2 14 5 15 8",
		Close = "2 2 18 18;18 2 2 18",
		Min = "1 10 19 10",
	}
	return function(w, make)
		local function path(parent, points, token, weight)
			local p = make("Path2D", parent, { Thickness = weight, Visible = true })
			p:SetControlPoints(points)
			w:color(p, "Color3", token)
		end
		-- A six-dot grip with equal pitch in both directions. Children are passive,
		-- leaving the row or its handle responsible for the full drag target.
		function w:GripIcon(parent,x,y,size,color)
			local holder = self:box(parent,x,y,size,size)
			holder.Name = "Grip"
			local pitch = math.round(size*.3)
			local d = math.max(2,math.round(size*.16))
			local left,top = (size-pitch-d)/2,(size-2*pitch-d)/2
			for i=0,5 do
				self:box(holder,left+(i%2)*pitch,top+math.floor(i/2)*pitch,d,d,d,color or "Muted")
			end
			return holder
		end
		function w:isTabSticker(name)
			return name == "RBC" or (self.assets and self.assets.tabStickers and self.assets.tabStickers[name])
		end
		function w:icon(parent, name, x, y, size, token)
			local key = "tab/" .. tostring(name)
			local sticker = self.assets and self.assets.manifest[key]
			if self:isTabSticker(name) then
				local side = math.round(size * 1.5)
				x, y, size = x + (size-side)/2, y + (size-side)/2, side
			end
			local holder = self:box(parent, x, y, size, size)
			if self:isTabSticker(name) then
				if sticker then
					local image = self:box(holder,0,0,size,size,nil,nil,nil,"ImageLabel")
					image.ScaleType = Enum.ScaleType.Fit
					self.assets:Bind(image,key,nil,nil,true)
				end
				return holder
			end
			if name == "All" then name = "Dashboard" end
			for _, line in string.split(shapes[name] or shapes.Dashboard, ";") do
				local points = {}
				for a, b in line:gmatch("(%d+) (%d+)") do
					table.insert(points, Path2DControlPoint.new(UDim2.fromScale(tonumber(a) / 20, tonumber(b) / 20)))
				end
				path(holder, points, token or "Accent", size >= 18 and 1.65 or 1.1)
			end
			return holder
		end
		function w:contours(root)
			for side = 0, 1 do
				for ring = 1, 18 do
					local points = {}
					local radius = 32 + ring * 18
					for step = 0, 50 do
						local a = step * math.pi / 100
						local r = radius * (1 + 0.085 * math.sin(5 * a + ring * 0.18))
						local x = math.cos(a) * r
						local y = math.sin(a) * r * 0.9
						if side == 1 then
							x = 720 - x
							y = 510 - y
						end
						table.insert(points, Path2DControlPoint.new(UDim2.fromScale(x / 720, y / 510)))
					end
					local p = make("Path2D", root, { Thickness = 1, Visible = true, ZIndex = 0 })
					p:SetControlPoints(points)
					self:bind(p, function(t)
						p.Visible = not self.appearance.Performance
						p.Color3 = t.Background
							:Lerp(t.BackgroundEnd, math.clamp((side == 1 and 1 - radius / 950 or radius / 950), 0, 1))
							:Lerp(t.Text, 0.215)
					end)
				end
			end
		end
	end
end)()
local Layout = (function()
	local offset = UDim2.fromOffset
	return function(w, make)
		local Node = {}
		Node.__index = Node
		function w:node(parent, kind, name, obj, width)
			local n = setmetatable(
				{ parent = parent, kind = kind, name = name or "", obj = obj, width = width, children = {}, visible = true },
				Node
			)
			self.nodes[n] = true
			if parent then
				table.insert(parent.children, n)
			end
			obj.Name = n.name ~= "" and n.name or kind
			return n
		end
		function Node:SetText(value)
			self.name = value
			self.obj.Name = value
			if self.label then
				self.label.Text = value
			end
			if w.tab == self then
				w.title.Text = value
			end
			return self
		end
		function Node:SetVisible(show)
			self.visible = show
			self.obj.Visible = show and (self.kind ~= "Inspector" or self.selected == true)
			if not show and self.selected and (self.selector or self.kind == "Inspector") then
				for _, other in (self.parent and self.parent.children or w.tabs) do
					if other.kind == self.kind and not other:IsDisabled() then
						other:Select()
						break
					end
				end
			end
			if self.selector then
				self.selector.Visible = show
				self.obj.Visible = show and self.selected
			end
			if self.parent and self.parent.arrange then
				self.parent:arrange()
			end
			return self
		end
		function Node:IsDisabled()
			local node = self
			while node do
				if node.disabled or not node.visible or node.dead then
					return true
				end
				node = node.parent
			end
			return false
		end
		function Node:SetDisabled(state)
			self.disabled = state
			self.obj.Interactable = not state
			if self.selector then
				self.selector.Interactable = not state
			end
			if self.label then
				self.label.TextTransparency = state and 0.52 or 0
			end
			return self
		end
		function Node:Destroy()
			if self.dead then
				return
			end
			self.dead = true
			if w.popupOwner == self then
				w:closePopup()
			end
			if w.capture == self then
				w.capture = nil
			end
			if self.inspector then
				self.inspector:Destroy()
			end
			if self.owner then
				self.owner.inspector = nil
				self.owner.selected = false
				if not self.owner.dead then
					self.owner.render()
				end
			end
			for _, c in table.clone(self.children) do
				c:Destroy()
			end
			if self.selector then
				self.selector:Destroy()
			end
			self.obj:Destroy()
			w.nodes[self] = nil
			w.keys[self] = nil
			local siblings = self.parent and self.parent.children or w.tabs
			local index = table.find(siblings, self)
			if index then
				table.remove(siblings, index)
			end
			if self.parent and self.parent.arrange then
				self.parent:arrange()
			end
			if self.kind == "Tab" and self == w.tab then
				w.tab = nil
				if w.tabs[1] then
					w.tabs[1]:Select()
				end
			end
			if self.kind == "SubTab" and self.selected and not self.parent.dead then
				for _, c in siblings do
					if c.kind == "SubTab" then
						c:Select()
						break
					end
				end
			end
		end
		function w:scroll(parent, x, y, width, height)
			local s = self:box(parent, x, y, width, height, nil, nil, nil, "ScrollingFrame")
			s.ScrollBarThickness = 3
			s.ScrollBarImageTransparency = 0.5
			self:color(s, "ScrollBarImageColor3", "Accent")
			s.CanvasSize = offset(0, 0)
			s.ScrollingDirection = Enum.ScrollingDirection.Y
			s.AutomaticCanvasSize = Enum.AutomaticSize.Y
			make("UIListLayout", s, { SortOrder = Enum.SortOrder.LayoutOrder })
			return s
		end
		local function page(parent, kind, o)
			local host = parent and parent.obj or w.body
			local frame = w:box(host, 0, parent and 48 or 67, 644, parent and 222 or 270)
			frame.Visible = false
			local n = w:node(parent, kind, o.Name, frame, 644)
			n.lazy = o.Build
			n.height = parent and 204 or 252
			n.layout = o.Layout or "Single"
			return n
		end
		local function selectStyle(n, active)
			n.selected = active
			w:animate(n.plate, { BackgroundColor3 = active and w.colors.Active or w.colors.Surface })
			n.obj.Visible = active
			w:animate(n.plate, { BackgroundTransparency = active and 0.23 or (n.parent and 0.7 or 1) })
			w:animate(n.border, { Transparency = active and 0.57 or 1 })
			if n.mark then
				w:animate(n.mark, { BackgroundTransparency = active and 0 or 1, Size = offset(active and 16 or 4, 2) }, "Switch")
			end
			w:animate(n.label, { TextColor3 = active and w.colors.Text or w.colors.Muted })
			for _, p in n.selector:GetDescendants() do
				if p:IsA("Path2D") then
					w:animate(p, { Color3 = active and w.colors.Accent or w.colors.Muted })
				end
			end
		end
		function Node:Select()
			if self.dead or self.disabled or not self.visible then
				return
			end
			if self.kind == "Inspector" then
				for _, c in self.parent.children do
					if c.kind == "Inspector" then
						c.obj.Visible = c == self
						c.selected = c == self
						if c.owner then
							c.owner.selected = c.selected
							c.owner.render()
						end
					end
				end
				return
			end
			if self.kind ~= "Tab" and self.kind ~= "SubTab" then
				if self.inspector then
					self.inspector:Select()
				end
				return
			end
			if self.parent and w.tab ~= self.parent and not self.parent.initializing then
				self.parent:Select()
			end
			if not (self.parent and self.parent.initializing) then
				w:closePopup()
				w.search.Text = ""
				if w.capture then
					local old = w.capture
					w.capture = nil
					old.render()
				end
			end
			local prev = self.parent and self.parent.current or nil
			if not self.parent then
				prev = w.tab
			end
			if prev and not prev.dead then
				selectStyle(prev, false)
			end
			if self.parent then
				self.parent.current = self
			else
				w.tab = self
				w.title.Text = self.name
				if w.headingIcon then
					w.headingIcon:Destroy()
				end
				w.headingIcon = w:icon(w.body, self.icon, 23, 24, 21)
			end
			selectStyle(self, true)
			if self.lazy then
				local build = self.lazy
				self.lazy = nil
				build(self)
			end
		end
		local function selector(n, host, width, height)
			local tab = not n.parent
			local b = w:button(host, 0, 0, width, height, function()
				n:Select()
			end, 10)
			n.selector = b
			n.plate = w:box(b, tab and 6 or 0, 0, tab and 46 or width, height, tab and 11 or 9, function(t)
				return n.selected and t.Active or t.Surface
			end, tab and 1 or 0.7)
			n.border = w:rim(n.plate, 1)
			local function ink(t)
				return n.selected and t.Text or t.Muted
			end
			if tab then
				w:icon(b, n.icon, 22, 6, 15, function(t)
					return n.selected and t.Accent or t.Muted
				end)
				n.mark = w:box(b, 29, 37, 4, 2, 1, "Accent", 1)
				n.mark.AnchorPoint = Vector2.new(0.5, 0)
			end
			n.label = w:text(
				b,
				n.name,
				0,
				tab and 20 or 0,
				width,
				tab and 16 or height,
				tab and 9 or 11,
				ink,
				false,
				Enum.TextXAlignment.Center
			)
		end
		function w:AddTab(o)
			local n = page(nil, "Tab", o)
			n.icon = o.Icon or o.Name
			table.insert(self.tabs, n)
			selector(n, self.dock, 58, 39)
			if not self.tab then
				n:Select()
			end
			return n
		end
		function Node:AddSubTab(o)
			if not self.strip then
				self.strip = w:box(self.obj, 21, 6, 602, 28)
				make("UIListLayout", self.strip, {
					FillDirection = Enum.FillDirection.Horizontal,
					Padding = UDim.new(0, 7),
					SortOrder = Enum.SortOrder.LayoutOrder,
				})
			end
			local n = page(self, "SubTab", o)
			selector(n, self.strip, 93, 27)
			if not self.current then
				self.initializing = true
				n:Select()
				self.initializing = nil
			end
			return n
		end
		function Node:arrange()
			if self.kind ~= "Group" and not self.auto then
				return
			end
			local y = 0
			local gap = self.content.UIListLayout.Padding.Offset
			for _, c in self.children do
				if c.visible and not c.dead then
					y += c.obj.Size.Y.Offset + (y > 0 and gap or 0)
				end
			end
			if self.kind == "Group" then
				self.content.Visible = not self.collapsed
				self.obj.Size = offset(self.width, 32 + (self.collapsed and 0 or y))
				if self.parent.arrange then
					self.parent:arrange()
				end
			elseif self.auto then
				self.obj.Size = offset(self.width + 32, self.header + y + 10)
				if self.parent.arrange then
					self.parent:arrange()
				end
			end
		end
		function Node:SetCollapsed(value)
			self.collapsed = value
			self.arrow.Text = value and "+" or "−"
			self:arrange()
		end
		function Node:AddGroup(o)
			local frame = w:box(self.content, 0, 0, self.width, 32)
			local n = w:node(self, "Group", o.Name, frame, self.width)
			n.label = w:text(frame, n.name, 0, 0, n.width - 22, 32, 12, "Accent", true)
			n.arrow = w:text(frame, "−", n.width - 16, 0, 16, 32, 15, "Muted")
			n.content = w:box(frame, 0, 32, n.width, 0)
			make("UIListLayout", n.content, { SortOrder = Enum.SortOrder.LayoutOrder })
			w:button(frame, 0, 0, n.width, 32, function()
				n:SetCollapsed(not n.collapsed)
			end)
			n:SetCollapsed(o.Collapsed or false)
			return n
		end
		local function section(self, o, kind)
			local inspector = kind == "Inspector"
			local right = inspector or o.Column == 2
			if not self.content then
				assert(
					not right or self.layout == "Split" or self.layout == "Double",
					"Set Layout to Split or Double before adding a second column"
				)
				assert(not inspector or self.layout == "Split", "Inspectors require Layout = Split")
			end
			local split = self.layout == "Split" or inspector
			local left = split and 373 or 295
			local width = right and 590 - left or ((split or self.layout == "Double") and left or 602)
			local x = right and 21 + left + 12 or 21
			local height = o.Height or self.height or 0
			if self.content then
				width = self.width
				x = 0
			end
			local frame = w:glass(
				self.content or self.obj,
				x,
				o.Y or 0,
				width,
				height,
				17,
				inspector and "Surface" or "Panel",
				inspector and "Glass" or "Panel",
				inspector and 0.27 or 0.18
			)
			local n = w:node(self, kind, o.Title or o.Name, frame, width - 32)
			if self.content and kind == "Card" then
				local layout = self.content:FindFirstChildOfClass("UIListLayout")
				if layout then
					layout.Padding = UDim.new(0, 7)
				end
			end
			n.header = inspector and 36 or (n.name == "" and 7 or 38)
			n.auto = self.content and not o.Height
			if inspector then
				w:text(frame, o.Caption or "Options", 16, 11, n.width, 20, 11, "Muted")
				n.label = w:text(frame, n.name, 16, 38, n.width, 27, 17, "Text", true)
				n.header = 67
				n.owner = o.For
				if n.owner then
					n.owner.inspector = n
				end
				frame.Visible = false
				if o.Selected or not self.hasInspector then
					n:Select()
				end
				self.hasInspector = true
			elseif n.name ~= "" then
				n.label = w:text(frame, n.name, 16, 9, n.width, 23, 12, "Text", true)
				w:box(frame, 16, 37, n.width, 1, nil, "Muted", 0.85)
			end
			if n.auto then
				n.content = w:box(frame, 16, n.header, n.width, 0)
				make("UIListLayout", n.content, { SortOrder = Enum.SortOrder.LayoutOrder })
			else
				n.content = w:scroll(frame, 16, n.header, n.width + 5, height - n.header - 6)
			end
			n:arrange()
			return n
		end
		function Node:AddSection(o)
			return section(self, o, "Section")
		end
		function Node:AddCard(o)
			return section(self, o, "Card")
		end
		function Node:AddScrollContainer(o)
			return section(self, o, "ScrollContainer")
		end
		function Node:AddInspector(o)
			return section(self, o, "Inspector")
		end
		return Node
	end
end)()
local Controls = (function()
	local offset = UDim2.fromOffset
	local function copy(v)
		return type(v) == "table" and table.clone(v) or v
	end
	local function equal(a, b)
		if a == b then
			return true
		end
		if type(a) ~= "table" or type(b) ~= "table" or #a ~= #b then
			return false
		end
		for i, v in a do
			if b[i] ~= v then
				return false
			end
		end
		return true
	end
	return function(w, make, Node)
		function Node:Get()
			return copy(self.value)
		end
		function Node:Set(value, silent)
			if self.dead then
				return self
			end
			if self.normalize then
				value = self.normalize(value)
			end
			local old = self.value
			if equal(old, value) then
				return self
			end
			self.value = copy(value)
			self.render()
			if self.callback and not silent then
				self.callback(copy(value), copy(old))
			end
			return self
		end
		local function row(parent, kind, o, height)
			local width = parent.width
			local frame = w:box(parent.content, 0, 0, width, height)
			local n = w:node(parent, kind, o.Name, frame, width)
			n.callback = o.Callback
			n.value = copy(o.Default)
			n.render = function() end
			if o.Tooltip then
				n:SetTooltip(o.Tooltip)
			end
			parent:arrange()
			return n, width, frame
		end
		local function caption(n, width, height)
			n.label = w:text(n.obj, n.name, 0, 0, width, height, 12, function(t)
				return n.selected and t.Accent or t.Text
			end)
		end
		function Node:AddLabel(o)
			local n, width = row(self, "Label", o, o.Height or 28)
			caption(n, width, o.Height or 28)
			return n
		end
		function Node:AddParagraph(o)
			local h = o.Height or 48
			local n, width, frame = row(self, "Paragraph", o, h)
			n.label = w:text(frame, n.name, 0, 0, width, h, 11, "Muted")
			n.label.TextWrapped = true
			n.label.TextYAlignment = Enum.TextYAlignment.Top
			n.label.TextTruncate = Enum.TextTruncate.None
			return n
		end
		function Node:AddSeparator()
			local n, width, frame = row(self, "Separator", {}, 11)
			w:box(frame, 0, 5, width, 1, nil, "Muted", 0.78)
			return n
		end
		function Node:AddButton(o)
			local n, width, frame = row(self, "Button", o, 38)
			local plate = w:box(frame, 0, 4, width, 30, 9, "Active", 0.35)
			n.label = w:text(plate, n.name, 5, 0, width - 10, 30, 12, "Text", true, Enum.TextXAlignment.Center)
			w:button(plate, 0, 0, width, 30, function()
				if o.Callback then
					o.Callback()
				end
			end)
			return n
		end
		function Node:AddToggle(o)
			local height = o.Compact and 29 or 38
			local n, width, frame = row(self, "Toggle", o, height)
			n.normalize = function(v)
				return v == true
			end
			n.value = o.Default == true
			caption(n, width - 48, height)
			if #self.children > 1 then
				w:box(frame, 0, 0, width, 1, nil, "Muted", 0.88)
			end
			local _, draw, feedback = w:switchTrack(frame, width - 39, math.floor((height - 20) / 2), 37, 20)
			draw(n.value, "initial")
			n.render = function()
				draw(n.value)
				w:animate(n.label, { TextColor3 = n.selected and w.colors.Accent or w.colors.Text })
			end
			n.render()
			w:button(frame, 0, 0, width - 48, height, function()
				n:Select()
			end)
			local hit = w:button(frame, width - 48, 0, 48, height, function()
				n:Select()
				n:Set(not n.value)
			end, 10, true)
			w:feedback(hit, feedback)
			return n
		end
		local function numeric(o)
			local low, high, step = o.Min or 0, o.Max or 100, o.Increment or 1
			assert(high > low and step > 0, "Invalid numeric limits")
			local function round(v)
				v = tonumber(v) or low
				if v >= high then
					return high
				end
				return math.clamp(tonumber(string.format("%.10f", low + math.round((v - low) / step) * step)), low, high)
			end
			return round, low, high
		end
		local function slider(parent, o, range, progress)
			local large = parent.kind == "Inspector" or o.Large
			local y = large and 62 or (o.Compact and 25 or 34)
			local n, width, frame = row(
				parent,
				progress and "ProgressBar" or range and "RangeSlider" or "Slider",
				o,
				large and 117 or (o.Compact and 36 or 51)
			)
			local round, low, high = numeric(o)
			n.normalize = function(v)
				if range then
					local a, b = round(v[1]), round(v[2])
					return { math.min(a, b), math.max(a, b) }
				end
				return round(v)
			end
			n.value = n.normalize(o.Default or (range and { low, high } or low))
			n.label = w:text(
				frame,
				n.name,
				0,
				large and 7 or 0,
				large and width or width * 0.59,
				large and 45 or 23,
				large and 11 or 12,
				large and "Muted" or "Text"
			)
			if large then
				n.label.TextWrapped = true
				n.label.TextYAlignment = Enum.TextYAlignment.Top
				n.label.TextTruncate = Enum.TextTruncate.None
			end
			local value = w:text(
				frame,
				"",
				large and 0 or width * 0.59,
				large and 76 or 0,
				large and width or width * 0.41,
				large and 30 or 23,
				large and 20 or 12,
				"Text",
				true,
				large and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right
			)
			local suffix = large and w:text(frame, o.Suffix or "", 0, 80, 74, 25, 11, "Muted")
			local track = w:box(frame, 6, y, width - 12, 4, 2, "Inactive", 0.22)
			local fill = w:box(track, 0, 0, 0, 4, 2, "White")
			w:gradient(fill, "Accent", "Secondary")
			local function handle()
				local dot = w:box(track, 0, 0, 12, 12, 6, "Accent")
				dot.AnchorPoint = Vector2.new(0.5, 0.5)
				return dot
			end
			local first = range and handle()
			local last = not progress and handle()
			local function fraction(v)
				return (v - low) / (high - low)
			end
			n.render = function()
				local a = range and fraction(n.value[1]) or 0
				local b = fraction(range and n.value[2] or n.value)
				local display = range and table.concat(n.value, " – ") or tostring(n.value)
				value.Text = display .. (not large and o.Suffix and " " .. o.Suffix or "")
				if suffix then
					suffix.Position = offset(#display * 12 + 10, 80)
				end
				fill.Position = UDim2.fromScale(a, 0)
				fill.Size = UDim2.fromScale(b - a, 1)
				if first then
					first.Position = UDim2.fromScale(a, 0.5)
				end
				if last then
					last.Position = UDim2.fromScale(b, 0.5)
				end
			end
			n.render()
			if not progress then
				local hit = w:box(frame, 0, y - 11, width, 26)
				hit.ZIndex = 2
				w:dragOn(hit, function(pos)
					local function read(p)
						return low
							+ math.clamp((p.X - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
								* (high - low)
					end
					local index = range and (read(pos) < (n.value[1] + n.value[2]) / 2 and 1 or 2)
					local function move(p)
						if n:IsDisabled() or n.dead then
							return
						end
						local v = read(p)
						if range then
							local pair = n:Get()
							pair[index] = index == 1 and math.min(v, pair[2]) or math.max(v, pair[1])
							n:Set(pair)
						else
							n:Set(v)
						end
					end
					move(pos)
					return move
				end)
			end
			return n
		end
		function Node:AddSlider(o)
			return slider(self, o, false, false)
		end
		function Node:AddRangeSlider(o)
			return slider(self, o, true, false)
		end
		function Node:AddProgressBar(o)
			return slider(self, o, false, true)
		end
		local function field(parent, kind, o)
			local n, width, frame = row(parent, kind, o, 39)
			local cut = math.floor(width * 0.49)
			caption(n, cut - 4, 39)
			local box = w:box(frame, cut, 5, width - cut, 29, 8, "Surface", 0.23)
			local edit = kind == "TextBox" or kind == "NumberInput"
			local text = w:text(box, "", 7, 0, width - cut - 14, 29, 11, "Text", false, Enum.TextXAlignment.Left, edit)
			if edit then
				text.PlaceholderText = o.Placeholder or ""
				if kind == "NumberInput" then
					n.normalize = numeric(o)
					n.value = n.normalize(o.Default)
				else
					n.value = o.Default or ""
				end
				n.render = function()
					text.Text = tostring(n.value)
				end
				local stroke = w:rim(box, 1)
				text.Focused:Connect(function()
					w:animate(stroke, { Transparency = 0.38 }, "Fast")
				end)
				text.FocusLost:Connect(function()
					w:animate(stroke, { Transparency = 1 }, "Fast")
					if not n.dead and not n.disabled and (kind == "TextBox" or tonumber(text.Text)) then
						n:Set(text.Text)
					end
					n.render()
				end)
			elseif kind == "Keybind" then
				n.value = o.Default or Enum.KeyCode.Unknown
				n.render = function()
					text.Text = w.capture == n and "Press a key…" or n.value.Name
				end
				w.keys[n] = o.OnTrigger or function() end
				w:button(box, 0, 0, width - cut, 29, function()
					local prev = w.capture
					w.capture = n
					if prev then
						prev.render()
					end
					n.render()
				end)
			elseif kind == "ColorPicker" then
				n.value = o.Default or w.colors.Accent
				local swatch = w:box(box, 6, 6, 17, 17, 5)
				text.Position = offset(28, 0)
				text.Size = offset(width - cut - 30, 29)
				n.render = function()
					swatch.BackgroundColor3 = n.value
					text.Text = "#" .. n.value:ToHex()
				end
				w:button(box, 0, 0, width - cut, 29, function()
					w:pickColor(n)
				end)
			else
				n.items = table.clone(o.Items or {})
				local multi = kind == "MultiDropdown"
				n.value = copy(o.Default or (multi and {} or n.items[1]))
				n.render = function()
					text.Text = (multi and table.concat(n.value, ", ") or n.value or "Select…")
				end
				w:text(box, "⌄", width - cut - 18, 0, 16, 26, 13, "Muted")
				text.Size = offset(width - cut - 27, 29)
				function n:SetItems(items)
					self.items = table.clone(items)
					if w.popupOwner == self then
						w:closePopup()
					end
				end
				function n:Open()
					w:choices(self, box, multi)
				end
				w:button(box, 0, 0, width - cut, 29, function()
					n:Open()
				end)
			end
			n.render()
			return n
		end
		for _, kind in { "TextBox", "NumberInput", "Keybind", "ColorPicker", "Dropdown", "MultiDropdown" } do
			Node["Add" .. kind] = function(self, o)
				return field(self, kind, o)
			end
		end
		return row
	end
end)()
local Overlays = (function()
	local offset = UDim2.fromOffset
	return function(w, make, Node)
		function w:closePopup()
			if self.popup then
				local old = self.popup
				self.popup = nil
				self.popupOwner = nil
				self.drag = nil
				old.Interactable = false
				if self.appearance.Animations and not self.appearance.Performance then
					self:animate(
						old.Panel,
						{ Position = old.Panel.Position + offset(0, 6), BackgroundTransparency = 1 },
						0.12
					)
					task.delay(0.12, function()
						old:Destroy()
					end)
				else
					old:Destroy()
				end
			end
		end
		function w:overlay(x, y, width, height, owner, dim)
			self:closePopup()
			local layer = self:box(self.root, -1500, -1500, 3720, 3510, nil, "Panel", dim and 0.44 or 1)
			layer.ZIndex = 20
			self.popup = layer
			self.popupOwner = owner
			local dismiss = self:box(layer, 0, 0, 3720, 3510, nil, nil, nil, "TextButton")
			dismiss.Text = ""
			dismiss.AutoButtonColor = false
			dismiss.Activated:Connect(function()
				self:closePopup()
			end)
			dismiss.Visible = not dim
			layer.Active = true
			local panel = self:glass(layer, x + 1500, y + 1493, width, height, 15, "Glass", "Panel", 0, true)
			panel.Name = "Panel"
			panel.Active = true
			panel.ZIndex = 2
			self:animate(panel, { Position = offset(x + 1500, y + 1500) })
			return panel
		end
		function w:choices(n, anchor, multi)
			local pos = (anchor.AbsolutePosition - self.root.AbsolutePosition) / self.scale.Scale
			local height = math.clamp(#n.items * 30 + 14, 44, 194)
			local panel = self:overlay(math.clamp(pos.X, 8, 508), math.min(pos.Y + 31, 500 - height), 204, height, n)
			local list = self:scroll(panel, 7, 7, 190, height - 14)
			for _, item in n.items do
				local function picked()
					return multi and table.find(n.value, item) or n.value == item
				end
				local caption
				local b = self:button(list, 0, 0, 186, 30, function()
					if multi then
						local nextValues = n:Get()
						local i = table.find(nextValues, item)
						if i then
							table.remove(nextValues, i)
						else
							table.insert(nextValues, item)
						end
						n:Set(nextValues)
						if not n.dead then
							caption.Text = (picked() and "●  " or "") .. item
							caption.TextColor3 = picked() and self.colors.Accent or self.colors.Text
						end
					else
						self:closePopup()
						n:Set(item)
					end
				end)
				caption = self:text(b, (picked() and "●  " or "") .. item, 8, 0, 171, 30, 12, function(t)
					return picked() and t.Accent or t.Text
				end)
			end
		end
		function w:dialog(title, height)
			local panel = self:overlay(180, (510 - height) / 2, 360, height, nil, true)
			self:text(panel, title, 18, 10, 285, 32, 17, "Text", true)
			local close = self:button(panel, 318, 11, 28, 28, function()
				self:closePopup()
			end)
			self:icon(close, "Close", 7, 7, 14, "Text")
			return panel
		end
		function w:Modal(o)
			local p = self:dialog(o.Title, 168)
			local message = self:text(p, o.Text, 18, 45, 324, 65, 13, "Muted")
			message.TextWrapped = true
			message.TextTruncate = Enum.TextTruncate.None
			local function action(x, name, result)
				local b = self:button(p, x, 119, 150, 33, function()
					self:closePopup()
					if o.Callback then
						o.Callback(result)
					end
				end)
				self:box(b, 0, 0, 150, 33, 9, "Active", 0.35)
				self:text(b, name, 0, 0, 150, 33, 13, "Text", true, Enum.TextXAlignment.Center)
			end
			if o.Confirm then
				action(18, o.CancelText or "Cancel", false)
			end
			action(192, o.AcceptText or "OK", true)
			return p
		end
		function w:ConfirmDialog(o)
			local args = table.clone(o)
			args.Confirm = true
			return self:Modal(args)
		end
		function w:pickColor(n)
			local p = self:dialog(n.name, 220)
			self.popupOwner = n
			local preview = self:box(p, 18, 49, 324, 29, 8)
			local values = { n.value:ToHSV() }
			local bars = {}
			local function draw()
				preview.BackgroundColor3 = Color3.fromHSV(unpack(values))
				for i, bar in bars do
					bar.dot.Position = UDim2.fromScale(values[i], 0.5)
				end
				bars[2].gradient.Color = ColorSequence.new(self.colors.White, Color3.fromHSV(values[1], 1, values[3]))
				bars[3].gradient.Color = ColorSequence.new(Color3.fromHSV(0, 0, 0), Color3.fromHSV(values[1], values[2], 1))
			end
			for i, label in { "Hue", "Saturation", "Value" } do
				local y = 91 + 38 * (i - 1)
				self:text(p, label, 19, y, 78, 26, 12, "Muted")
				local hit = self:box(p, 100, y, 238, 26)
				local track = self:box(hit, 0, 9, 238, 8, 4, "White")
				local g = make("UIGradient", track)
				if i == 1 then
					local keys = {}
					for k = 0, 6 do
						table.insert(keys, ColorSequenceKeypoint.new(k / 6, Color3.fromHSV(k / 6, 1, 1)))
					end
					g.Color = ColorSequence.new(keys)
				end
				local dot = self:box(track, 0, 0, 13, 13, 7, "White")
				dot.AnchorPoint = Vector2.new(0.5, 0.5)
				self:rim(dot)
				bars[i] = { gradient = g, dot = dot }
				self:dragOn(hit, function(pos)
					local function move(v)
						values[i] = math.clamp((v.X - hit.AbsolutePosition.X) / hit.AbsoluteSize.X, 0, 1)
						draw()
						n:Set(preview.BackgroundColor3)
					end
					move(pos)
					return move
				end)
			end
			draw()
		end
		function w:Notify(o)
			if self.toast then
				self.toast:Destroy()
			end
			local panel = self:glass(self.root, 418, 389, 267, 55, 13, "Glass", "Panel", 0, false)
			self.toast = panel
			panel.ZIndex = 30
			self:text(panel, o.Title, 13, 5, 241, 21, 13, "Text", true)
			self:text(panel, o.Text, 13, 25, 241, 23, 11, "Muted")
			self:animate(panel, { Position = offset(418, 381) })
			task.delay(o.Duration or 3, function()
				if self.toast == panel and not self.dead then
					panel:Destroy()
					self.toast = nil
				end
			end)
			return panel
		end
		function Node:SetTooltip(message)
			self.tip = message
			if self.tipBound then
				return
			end
			self.tipBound = true
			local function hide()
				if self.tooltip then
					self.tooltip:Destroy()
					self.tooltip = nil
				end
			end
			self.obj.MouseLeave:Connect(hide)
			self.obj.Destroying:Once(hide)
			self.obj.MouseEnter:Connect(function()
				if self.disabled or not self.tip then
					return
				end
				hide()
				local pos = (self.obj.AbsolutePosition - w.root.AbsolutePosition) / w.scale.Scale
				local p = w:glass(w.root, math.clamp(pos.X, 5, 455), pos.Y - 39, 250, 36, 9, "Glass", "Panel", 0, false)
				self.tooltip = p
				p.ZIndex = 12
				local t = w:text(p, self.tip, 9, 0, 232, 36, 11, "Text")
				t.TextWrapped = true
				t.TextTransparency = 1
				w:animate(t, { TextTransparency = 0 })
			end)
		end
	end
end)()
local Search = (function()
	local function lower(s)
		return string.lower((s:gsub("[\208][\144-\175\129]", function(char)
			local code = utf8.codepoint(char)
			return utf8.char(code == 1025 and 1105 or code + 32)
		end)))
	end
	return function(w, box)
		function w:Find(query: string)
			local matches = {}
			query = lower(query)
			for n in self.nodes do
				if n.name ~= "" and lower(n.name):find(query, 1, true) then
					local path = {}
					local c = n
					local visible = true
					while c do
						if not c.visible then
							visible = false
						end
						if c.name ~= "" then
							table.insert(path, 1, (c.name:gsub("\n", " ")))
						end
						c = c.parent
					end
					if visible then
						table.insert(matches, { Node = n, Path = table.concat(path, "  /  ") })
					end
				end
			end
			table.sort(matches, function(a, b)
				return a.Path < b.Path
			end)
			return matches
		end
		function w:Reveal(n)
			if self.minimized then
				self:Minimize(false)
			end
			box.Text = ""
			box:ReleaseFocus()
			self:closePopup()
			local chain = {}
			local c = n
			while c do
				table.insert(chain, 1, c)
				c = c.parent
			end
			for _, item in chain do
				if item.kind == "Group" then
					item:SetCollapsed(false)
				else
					item:Select()
				end
			end
			task.defer(function()
				if self.dead or n.dead then
					return
				end
				local target = n.selector or n.obj
				local scroll = target:FindFirstAncestorOfClass("ScrollingFrame")
				if scroll then
					scroll.CanvasPosition = Vector2.new(
						0,
						math.max(0, scroll.CanvasPosition.Y + target.AbsolutePosition.Y - scroll.AbsolutePosition.Y - 6)
					)
				end
				local rim = self:rim(target, 0.1)
				self:animate(rim, { Transparency = 1 }, 0.85)
				task.delay(0.9, function()
					rim:Destroy()
				end)
			end)
		end
		local results
		local function update()
			if results then
				results:Destroy()
				results = nil
			end
			if box.Text == "" or w.dead then
				return
			end
			local hits = w:Find(box.Text)

			local height = math.clamp(#hits * 34, 34, 272)
			results = w:glass(w.root, 253, 77, 336, height + 14, 12, "Glass", "Panel", 0, true)
			results.ZIndex = 15
			local list = w:scroll(results, 7, 7, 322, height)
			if #hits == 0 then
				w:text(list, "No matches", 0, 0, 310, 34, 12, "Muted")
			end
			local index = 0
			local function more()
				for i = index + 1, math.min(index + 40, #hits) do
					local hit = hits[i]
					index = i
					local b = w:button(list, 0, 0, 317, 34, function()
						if not hit.Node.dead then
							w:Reveal(hit.Node)
						end
					end)
					w:text(b, hit.Path, 7, 0, 303, 34, 11, "Text")
				end
				if index < #hits then
					local nextButton
					nextButton = w:button(list, 0, 0, 317, 34, function()
						nextButton:Destroy()
						more()
					end)
					w:text(nextButton, "More results…", 7, 0, 303, 34, 11, "Accent")
				end
			end
			more()
		end
		box:GetPropertyChangedSignal("Text"):Connect(update)
		box.Focused:Connect(update)
		box.FocusLost:Connect(function(enter)
			if enter then
				local top = w:Find(box.Text)[1]
				if top and box.Text ~= "" then
					w:Reveal(top.Node)
				end
			end
		end)
	end
end)()
local Appearance = (function()
	local O = UDim2.fromOffset

	-- Compare in screen pixels so UIScale cancels out.
	local function reveal(scroll, card)
		if not card or scroll.ClassName ~= "ScrollingFrame" then return end
		local y = card.AbsolutePosition.Y - scroll.AbsolutePosition.Y
		local overflow = y + card.AbsoluteSize.Y - scroll.AbsoluteSize.Y
		local delta = y < 0 and y - 2 or overflow > 0 and overflow + 2 or 0
		if delta ~= 0 then
			scroll.CanvasPosition = Vector2.new(0, math.max(0, scroll.CanvasPosition.Y + delta))
		end
	end

	-- The preview keeps its own palette throughout a window theme blend.
	local function grid(w, make, parent, names, width, cols, compact, callback)
		local gap = compact and 6 or 9
		local height = compact and 84 or 137
		local cell = math.floor((width - gap * (cols - 1)) / cols)
		local stride = height + gap
		for i, name in names do
			local t = w.themes.Palettes[name]
			local x = (i - 1) % cols * (cell + gap)
			local y = 2 + math.floor((i - 1) / cols) * stride
			local radius = compact and 10 or 16
			local card = w:box(parent, x, y, cell, height, radius, "White")
			card.Name = name
			make("UIGradient", card, { Color = ColorSequence.new(t.Background, t.BackgroundEnd), Rotation = 40 })
			local function tile(x, y, a, h, r, color, alpha)
				local f = w:box(card, x, y, a, h, r)
				f.BackgroundColor3 = color
				f.BackgroundTransparency = alpha or 0
			end

			local pad = compact and 6 or 9
			local head = compact and 10 or 17
			tile(pad, head - (compact and 5 or 7), cell - 2 * pad, compact and 10 or 15, 6, t.Glass)
			tile(pad + 5, head - 1, cell * 0.17, 3, 2, t.Text)
			if name == "Festive" then
				for j = 1, 3 do
					local cx = math.floor(cell * (0.36 + j * 0.15))
					local cy = head + (j == 2 and 2 or 0)
					tile(cx - 4, cy - 4, 8, 8, 4, t.Accent, 0.79)
					tile(cx - 2, cy - 2, 4, 4, 2, j == 2 and t.Text or t.Accent)
				end
			end
			if compact then
				tile(pad, 18, cell - 2 * pad, 24, 6, t.Panel)
				tile(11, 23, cell * 0.36, 3, 2, t.Muted)
				tile(11, 32, cell * 0.26, 3, 2, t.Muted)
				tile(cell - 24, 22, 12, 6, 3, t.Accent)
				tile(cell - 24, 31, 12, 6, 3, t.Inactive)
				tile(pad, 45, cell - 2 * pad, 9, 5, t.Glass)
				tile(cell * 0.35, 46, 12, 6, 3, t.Accent)
			else
				tile(9, 30, cell - 18, 54, 9, t.Panel)
				for j = 1, 3 do
					local cy = 39 + (j - 1) * 16
					tile(16, cy, cell * 0.34, 3, 2, t.Muted)
					tile(cell - 37, cy - 3, 20, 10, 5, j == 2 and t.Inactive or t.Accent)
					tile(cell - (j == 2 and 35 or 26), cy - 1, 6, 6, 3, j == 2 and t.White or t.Panel)
				end
				tile(9, 89, cell - 18, 14, 6, t.Glass)
				tile(14, 92, 16, 8, 4, t.Active)
				for k = 1, 5 do
					tile(31 + k * (cell - 53) / 5, 94, 4, 4, 2, t.Muted)
				end
			end
			local caption = compact and 27 or 31
			w:text(card, name, 0, height - caption, cell, caption, compact and 12 or 16, function()
				return t.Text
			end, true, Enum.TextXAlignment.Center)
			local stroke = make("UIStroke", card, { BorderStrokePosition = Enum.BorderStrokePosition.Inner })
			w:bind(stroke, function()
				local selected = w.theme == name
				stroke.Color = selected and t.Accent or t.Text
				stroke.Transparency = selected and 0.04 or 0.78
				stroke.Thickness = selected and 2 or 1
			end)
			w:button(card, 0, 0, cell, height, function()
				reveal(compact and parent.Parent or parent, card)
				w:SetTheme(name)
				if callback then
					callback(name)
				end
			end, radius)
		end
		return math.ceil(#names / cols) * stride + 2
	end

	return function(w, make, Node, row)
		if not Node then
			function w:AppearancePage(v, settings)
				local height = v.height
				if self.low then
					-- Only the inner columns should scroll in landscape.
					local outer = v.host.Parent
					height = outer.Size.Y.Offset
					outer.ScrollingEnabled = false
					outer.CanvasSize = O(0, height)
					v.host.Size = O(v.width, height)
				end
				local width = self.mobile and v.width or math.floor(v.width * 0.53)
				local cols = self.mobile and width < 360 and 2 or 3
				local themes = self:Scroll(v.host, 0, 0, width, height)
				themes.Name = "ThemePicker"
				themes.ClipsDescendants = true
				local bottom = grid(self, make, themes, self.themes.Names, width - 9, cols, false)
				local step = self.compact and 44 or 48
				local controls = themes
				local top = bottom
				if not self.mobile then
					themes.CanvasSize = O(0, bottom)
					local x = width + 14
					width = v.width - x
					controls = self:Scroll(v.host, x, 0, width, height)
					controls.ClipsDescendants = true
					top = 0
				end
				-- Portrait uses one continuous scroll, with settings after the last row.
				for j, id in settings do
					v.rows[id] = self:Setting(controls, id, 0, top + (j - 1) * step, width - 9)
				end
				controls.CanvasSize = O(0, top + #settings * step + 3)
				v.resume = function()
					-- Run after Workspace restores the previous offsets on rotation.
					task.defer(function()
						if self.current == v and not v.disposed and themes.Parent then
							reveal(themes, themes:FindFirstChild(self.theme))
						end
					end)
				end
			end
			return
		end

		function Node:AddThemePicker(o)
			local names = o.Names or w.themes.Names
			local n, width, frame = row(self, "ThemePicker", o, 0)
			-- Classic already has a scrolling section with automatic canvas height.
			local previous
			local function layout()
				local cols = o.Columns or math.clamp(math.floor(width * math.min(1, w.scale.Scale) / 86), 1, 3)
				if previous == cols then return end
				if previous then frame:ClearAllChildren() end
				previous = cols
				frame.Size = O(width, grid(w, make, frame, names, width, cols, true, o.Callback))
				self:arrange()
				task.defer(function()
					if not n.dead and frame.Parent then reveal(self.content, frame:FindFirstChild(w.theme)) end
				end)
			end
			layout()
			if not o.Columns then
				local resize = w.scale:GetPropertyChangedSignal("Scale"):Connect(layout)
				frame.Destroying:Once(function() resize:Disconnect() end)
			end
			return n
		end
		function Node:AddAppearance()
			self.layout = "Split"
			local cards = self:AddSection({ Name = "Themes" })
			cards.content.ClipsDescendants = true
			cards:AddThemePicker({ Name = "Theme" })
			local panel = self:AddSection({ Name = "Appearance", Column = 2 })
			local controls = {}
			local defaults = { Scale = 1, Transparency = 0.07, Blur = 3, Animations = true, Performance = false }
			local function add(key, label, min, max, step)
				local args = {
					Name = label,
					Compact = true,
					Default = w.appearance[key],
					Min = min,
					Max = max,
					Increment = step,
					Callback = function(v)
						w.appearance[key] = v
						if key == "Scale" then
							w:resize()
						else
							w:refresh()
						end
					end,
				}
				controls[key] = if min then panel:AddSlider(args) else panel:AddToggle(args)
			end
			add("Scale", "Scale", 0.55, 1.8, 0.05)
			add("Transparency", "Transparency", 0, 0.55, 0.01)
			add("Blur", "Blur", 0, 3, 1)
			add("Animations", "Animations")
			add("Performance", "Performance")
			panel:AddButton({
				Name = "Reset appearance",
				Callback = function()
					for key, v in defaults do
						controls[key]:Set(v, true)
						w.appearance[key] = v
					end
					w:SetTheme("Aurora")
					w:resize()
				end,
			})
			return controls
		end
	end
end)()
local Motion = (function()
	local service = game:GetService("TweenService")
	local tokens = {
		Micro = { 0.08, "Quad" },
		Fast = { 0.135, "Quad" },
		Normal = { 0.21, "Cubic" },
		Expressive = { 0.32, "Quint" },
		Entrance = { 0.28, "Quart" },
		Exit = { 0.155, "Quad", "In" },
		Spring = { 0.34, "Back" },
		Glide = { 0.255, "Quart" },
		Switch = { 0.185, "Cubic" },
		PanelIn = { 0.37, "Quart" },
		PanelFade = { 0.26, "Sine", "InOut" },
		PanelOut = { 0.145, "Quad" },
		ReducedMotion = { 0, "Linear" },
	}
	return function(w)
		w.motion = tokens
		local watch = setmetatable({}, { __mode = "k" })
		local goals = setmetatable({}, { __mode = "k" })
		function w:cancel(obj)
			local slots = self.running[obj]
			self.running[obj] = nil
			if slots then
				for _, tw in slots do
					tw:Cancel()
				end
			end
		end
		function w:duration(t)
			if
				self.dead
				or not self.appearance.Animations
				or self.appearance.Performance
				or self.appearance.ReducedMotion
			then
				return 0
			end
			return type(t) == "number" and t or tokens[t or "Fast"][1]
		end
		function w:animate(obj, props, t, easing)
			local dt = self:duration(t)
			local spec = tokens[t] or tokens.Fast
			for k, v in props do
				local slots = self.running[obj]
				if slots and slots[k] then
					local prev = slots[k]
					-- Registry callbacks and direct input may request the same transition in one frame.
					if dt > 0 and not self.blending and goals[prev] == v then
						continue
					end
					slots[k] = nil
					prev:Cancel()
					if not next(slots) then
						self.running[obj] = nil
					end
				end
				if dt == 0 or obj[k] == v or self.blending then
					obj[k] = v
					continue
				end
				if not watch[obj] then
					watch[obj] = true
					obj.Destroying:Once(function()
						self:cancel(obj)
					end)
				end
				slots = self.running[obj] or {}
				self.running[obj] = slots
				local tw = service:Create(
					obj,
					TweenInfo.new(dt, Enum.EasingStyle[easing or spec[2]], Enum.EasingDirection[spec[3] or "Out"]),
					{ [k] = v }
				)
				slots[k] = tw
				goals[tw] = v
				tw.Completed:Once(function()
					if slots[k] == tw then
						slots[k] = nil
					end
					if not next(slots) and self.running[obj] == slots then
						self.running[obj] = nil
					end
				end)
				tw:Play()
			end
		end
		-- Use an existing CanvasGroup as a single compositing surface. Each channel
		-- owns at most one exiting group. Re-entering it reverses its current fade.
		function w:panelMotion()
			local outgoing
			local masks = {}
			local function clearMask(group)
				local mask = masks[group]
				if mask then
					masks[group] = nil
					self:cancel(mask)
					mask:Destroy()
				end
			end
			local function retire(exit)
				if outgoing ~= exit then return end
				outgoing = nil
				local group = exit.group
				self:cancel(group)
				clearMask(group)
				if group.Parent then
					if exit.dispose then
						group:Destroy()
					else
						group.Visible = false
						group.GroupTransparency = 1
					end
				end
			end
			local function leave(group, target, dispose, nextGroup)
				if outgoing then
					if outgoing.group == nextGroup then
						outgoing = nil
						self:cancel(nextGroup)
					else
						retire(outgoing)
					end
				end
				group.Interactable = false
				local exit = { group = group, dispose = dispose }
				outgoing = exit
				if masks[group] then self:cancel(masks[group]) end
				if self:duration("PanelOut") == 0 or group.GroupTransparency >= 0.99 then
					retire(exit)
					return
				end
				self:animate(group, { Position = target, GroupTransparency = 1 }, "PanelOut")
				local fade = self.running[group] and self.running[group].GroupTransparency
				if fade then
					fade.Completed:Once(function() retire(exit) end)
				else
					retire(exit)
				end
			end
			local function enter(group, target, shift, quick, instant)
				local fresh = not group.Visible or group.GroupTransparency >= 0.99
				group.Visible = true
				group.Interactable = true
				if instant or self:duration("PanelIn") == 0 or self.blending then
					self:cancel(group)
					clearMask(group)
					group.Position, group.GroupTransparency = target, 0
					return
				end
				if fresh then group.Position = target + shift end
				local mask = masks[group]
				if fresh and not quick and not mask then
					-- The same soft, descending edge as the sign-in form. The mask
					-- lives only for the reveal, never for a cached page's lifetime.
					local point = NumberSequenceKeypoint.new
					mask = Instance.new("UIGradient")
					mask.Rotation = 90
					mask.Transparency = NumberSequence.new({
						point(0, 0), point(0.24, 0), point(0.79, 1), point(1, 1),
					})
					mask.Offset = Vector2.new(0, -0.75)
					mask.Parent = group
					masks[group] = mask
				end
				if mask then
					self:animate(mask, { Offset = Vector2.new(0, 0.8) }, 0.34, "Quad")
					local tween = self.running[mask] and self.running[mask].Offset
					if tween then
						tween.Completed:Once(function(status)
							if status == Enum.PlaybackState.Completed and masks[group] == mask then clearMask(group) end
						end)
					else
						clearMask(group)
					end
				end
				self:animate(group, { Position = target }, quick and "Glide" or "PanelIn")
				self:animate(group, { GroupTransparency = 0 }, quick and "Switch" or "PanelFade")
			end
			local function forget(group)
				if outgoing and outgoing.group == group then outgoing = nil end
				self:cancel(group)
				clearMask(group)
			end
			return { enter = enter, leave = leave, forget = forget }
		end
		-- Nested sections rebuild their contents on selection. Let the outer tab
		-- animate the first visit, then reveal only the changed area in place.
		local inner
		function w:revealPanel(group,quick)
			if self:duration("PanelIn")==0 then return end
			if not inner then inner=self:panelMotion() end
			local goal=group.Position
			group.GroupTransparency=1
			inner.enter(group,goal,UDim2.fromOffset(quick and 6 or 11,0),quick,false)
			group.Destroying:Once(function() inner.forget(group) end)
		end
		function w:Blend(name)
			local target = assert(self.themes.Palettes[name])
			self.theme = name
			if self.syncDecor then self:syncDecor() end
			if self.blend then
				self.blend:Destroy()
			end
			local start = self.colors
			local clock = Instance.new("NumberValue")
			self.blend = clock
			clock.Parent = self.gui
			clock.Changed:Connect(function(q)
				if clock ~= self.blend or self.dead then
					return
				end
				local t = {}
				for k, c in target do
					t[k] = start[k]:Lerp(c, q)
				end
				self.blending = true
				self.colors = t
				self:refresh()
				self.blending = false
				if q == 1 then
					self.colors = target
					self.blend = nil
					clock:Destroy()
				end
			end)
			self:animate(clock, { Value = 1 }, "Normal")
		end
	end
end)()
local S = (function()
	local function copy(t)
		if type(t) ~= "table" then
			return t
		end
		local out = {}
		for k, v in t do
			out[k] = copy(v)
		end
		return out
	end
	local function equal(a, b)
		if a == b then
			return true
		end
		if type(a) ~= "table" or type(b) ~= "table" then
			return false
		end
		for k, v in a do
			if not equal(v, b[k]) then
				return false
			end
		end
		for k in b do
			if a[k] == nil then
				return false
			end
		end
		return true
	end
	local function fold(s)
		local parts = {}
		for _, c in utf8.codes(string.lower(s)) do
			table.insert(parts, utf8.char(if c >= 1040 and c <= 1071 then c + 32 elseif c == 1025 then 1105 else c))
		end
		return table.concat(parts)
	end
	local function emit(fn, ...)
		local ok, err = pcall(fn, ...)
		if not ok then
			warn(err)
		end
	end
	local R = {}
	R.__index = R
	function R.new()
		return setmetatable(
			{ defs = {}, order = {}, values = {}, listeners = {}, revision = 0, pins = {}, recent = {}, count = 0 },
			R
		)
	end
	function R:Register(d)
		local id = d.id
		assert(
			type(id) == "string" and id ~= "" and not self.defs[id] and d.default ~= nil,
			"Invalid or duplicate setting " .. tostring(id)
		)
		d = copy(d)
		d.name = d.name or id
		d.path = d.path or ""
		d.type = d.type or typeof(d.default)
		d.index = fold(
			table.concat(
				{ id, d.name, d.path, d.description or "", d.category or "", table.concat(d.tags or {}, " ") },
				" "
			)
		)
		self.defs[id] = d
		self.values[id] = copy(d.default)
		table.insert(self.order, id)
		return d
	end
	function R:Get(id)
		assert(self.defs[id], id)
		return copy(self.values[id])
	end
	function R:Snapshot()
		return copy(self.values), self.revision
	end
	function R:Diff(snapshot)
		local delta = {}
		for id, v in snapshot do
			if self.defs[id] and not equal(self.values[id], v) then
				delta[id] = copy(v)
			end
		end
		return delta
	end
	function R:Enabled(id, values)
		for key, v in self.defs[id].depends or {} do
			if not equal((values or self.values)[key], v) then
				return false, key
			end
		end
		return true
	end
	local function validate(self, patch, origin)
		local view = table.clone(self.values)
		for id, v in patch do
			local d = self.defs[id]
			if type(id) ~= "string" then
				return false, "Invalid setting ID"
			end
			if not d or typeof(v) ~= d.type then
				return false, "Invalid type: " .. id
			end
			if d.allowed and not table.find(d.allowed, v) then
				return false, "Unknown option: " .. id
			end
			if
				type(v) == "number" and (v ~= v or math.abs(v) == math.huge or d.min and v < d.min or d.max and v > d.max)
			then
				return false, "Outside limits: " .. id
			end
			view[id] = v
		end
		for id, v in patch do
			if origin == "user" and not self:Enabled(id, view) then
				return false, "Disabled: " .. id
			end
		end
		for _, key in self.order do
			local check = self.defs[key].validate
			if check then
				local ok, valid, err = pcall(check, copy(view[key]), copy(view))
				if not ok or not valid then
					return false, if ok and type(err) == "string" then err else "Invalid: " .. key
				end
			end
		end
		return true
	end
	local function prepare(self, patch, origin)
		if type(patch) ~= "table" then
			return false, "Invalid patch"
		end
		local snapshot = copy(patch)
		local ok, err = validate(self, snapshot, origin)
		if not ok then
			return false, err
		end
		return true, nil, self:Diff(snapshot)
	end
	local function check(self, patch, origin, expected)
		if self.dead or self.busy or expected and expected ~= self.revision then
			return false, "Revision conflict"
		end
		self.busy = true
		local ran, ok, err, delta = pcall(prepare, self, patch, origin)
		self.busy = false
		if not ran then
			return false, "Invalid patch"
		end
		if self.dead then
			return false, "Revision conflict"
		end
		return ok, err, delta
	end
	function R:Validate(patch, origin)
		local ok, err = check(self, patch, origin)
		return ok, err
	end
	function R:Batch(patch, origin, expected)
		local ok, err, delta = check(self, patch, origin, expected)
		if not ok then
			return false, err
		end
		if not next(delta) then
			return true
		end
		self.busy = true
		self.revision += 1
		local old = {}
		for id, v in delta do
			old[id] = self.values[id]
			self.values[id] = v
		end
		for id, v in delta do
			for _, channel in { id, "*" } do
				for token, fn in table.clone(self.listeners[channel] or {}) do
					if self.listeners[channel] and self.listeners[channel][token] then
						emit(fn, copy(v), copy(old[id]), origin or "sync", id)
					end
				end
			end
		end
		self.busy = false
		if origin == "user" then
			for id, v in delta do
				local cb = self.defs[id].callback
				if cb then
					emit(cb, copy(v), copy(old[id]), id)
				end
			end
		end
		return true
	end
	function R:Set(id, v, origin)
		assert(v ~= nil)
		return self:Batch({ [id] = v }, origin)
	end
	function R:Reset(id)
		return self:Set(id, self.defs[id].default, "user")
	end
	function R:Subscribe(id, fn)
		assert(not self.dead and (id == "*" or self.defs[id]))
		local list = self.listeners[id] or {}
		self.listeners[id] = list
		local token = {}
		list[token] = fn
		self.count += 1
		return function()
			if list[token] then
				list[token] = nil
				if not self.dead then
					self.count -= 1
				end
			end
		end
	end
	function R:Find(query)
		local out = {}
		local q = fold(query)
		for _, id in self.order do
			local d = self.defs[id]
			if not d.hidden and string.find(d.index, q, 1, true) then
				table.insert(out, d)
			end
		end
		return out
	end
	function R:Pin(id, on)
		assert(self.defs[id])
		self.pins[id] = on or nil
	end
	function R:Visit(id)
		local a = self.recent
		local i = table.find(a, id)
		if i then
			table.remove(a, i)
		end
		table.insert(a, 1, id)
		a[9] = nil
	end
	function R:Destroy()
		self.dead = true
		self.count = 0
		table.clear(self.listeners)
	end
	local Session = {}
	Session.__index = Session
	function Session.Open(r)
		local values, rev = r:Snapshot()
		return setmetatable({ registry = r, base = values, revision = rev, patch = {} }, Session)
	end
	function Session:Get(id)
		if self.patch[id] ~= nil then
			return copy(self.patch[id])
		end
		return copy(self.base[id])
	end
	function Session:Set(id, v)
		assert(not self.closed and v ~= nil)
		self.patch[id] = copy(v)
	end
	function Session:Validate()
		if self.closed or self.registry.revision ~= self.revision then
			return false, "Revision conflict"
		end
		return self.registry:Validate(self.patch, "user")
	end
	function Session:Apply()
		if self.closed then
			return false, "Session closed"
		end
		local ok, msg = self.registry:Batch(self.patch, "user", self.revision)
		if ok then
			self:Cancel()
		end
		return ok, msg
	end
	function Session:Cancel()
		self.closed = true
		self.base = {}
		self.patch = {}
	end
	Session.Destroy = Session.Cancel
	return { Registry = R, EditorSession = Session, copy = copy, fold = fold }
end)()
local Typography = (function()
	local roles = {
		Brand = { 32, "ExtraBold", 1, "Text" },
		PageTitle = { 32, "Bold", 1.08, "Text" },
		SectionTitle = { 19, "Bold", 1.1, "Text" },
		ControlLabel = { 19, "Medium", 1.1, "Text" },
		Body = { 18, "Medium", 1.12, "Text" },
		Description = { 16, "Medium", 1.14, "Muted" },
		NavigationLabel = { 17, "Medium", 1, "Text" },
		NumericValue = { 26, "Bold", 1, "Text" },
		Caption = { 15, "Medium", 1.08, "Muted" },
	}
	return function(w)
		w.typography = roles
		function w:label(p, s, x, y, a, h, role, c, align, edit)
			local v = roles[role or "Body"]
			local l = self:text(p, s, x, y, a, h, 14, c or v[4], false, align and Enum.TextXAlignment[align], edit)
			l.Font = Enum.Font["BuilderSans" .. v[2]] or Enum.Font.BuilderSans
			self:setTextSize(l, v[1] - (self.compact and v[1] > 16 and 1 or 0), role == "Caption" or role == "Description")
			l.LineHeight = v[3]
			return l
		end
	end
end)()
local Assets = (function()
	local Provider = {}
	Provider.__index = Provider
	local function preload(id)
		-- Request an image explicitly. Bare content IDs can fail in Studio.
		local image = Instance.new("ImageLabel")
		image.Image = id
		local loaded = false
		local ok = pcall(function()
			game:GetService("ContentProvider"):PreloadAsync({ image }, function(_, status)
				loaded = status == Enum.AssetFetchStatus.Success
			end)
		end)
		image:Destroy()
		return ok and loaded
	end
	function Provider.new(manifest, loader)
		local approved = {}
		for key, s in manifest or {} do
			assert(
				(s.id and string.match(s.id, "^rbxassetid://%d+$"))
					or (not s.id and typeof(s.image) == "Object" and s.image:IsA("EditableImage")),
				"Unapproved resource"
			)
			if s.size then
				local max = s.bounds or s.image.Size
				assert(
					s.offset
						and s.offset.X >= 0
						and s.offset.Y >= 0
						and s.size.X > 0
						and s.size.Y > 0
						and s.offset.X + s.size.X <= max.X
						and s.offset.Y + s.size.Y <= max.Y,
					"Invalid crop"
				)
			end
			approved[key] = table.clone(s)
		end
		return setmetatable(
			{ manifest = approved, load = loader or preload, cache = {}, queue = {}, active = 0, owners = {}, leases = 0 },
			Provider
		)
	end
	function Provider:pump()
		if self.dead then
			return
		end
		while self.active < 3 and #self.queue > 0 do
			local e = table.remove(self.queue, 1)
			if not next(e.waiters) then
				self.cache[e.key] = nil
				continue
			end
			self.active += 1
			task.defer(function()
				if not self.dead and next(e.waiters) then
					local ok, result = pcall(self.load, e.id)
					e.ready = ok and result == true
					e.time = os.clock()
					for token, fn in table.clone(e.waiters) do
						if e.waiters[token] then
							fn(e.ready)
						end
					end
				else
					self.cache[e.key] = nil
				end
				self.active -= 1
				self:pump()
			end)
		end
	end
	function Provider:Bind(label, key, fallback, tint, priority)
		assert(not self.dead)
		if self.owners[label] then
			self.owners[label]()
		end
		label.Image = ""
		label.ImageRectOffset = Vector2.zero
		label.ImageRectSize = Vector2.zero
		label.ImageColor3 = Color3.new(1, 1, 1)
		label.ImageTransparency = 0
		label.Visible = false
		if fallback then
			fallback.Visible = true
		end
		local spec = self.manifest[key]
		if not spec then
			return function() end
		end
		local token = {}
		local conn, entry
		local function release()
			if self.owners[label] ~= release then
				return
			end
			self.owners[label] = nil
			self.leases -= 1
			if conn then
				conn:Disconnect()
			end
			if entry then
				entry.waiters[token] = nil
			end
			if label.Parent then
				label.Image = ""
				label.Visible = false
			end
			local n, oldest = 0, nil
			for _, e in self.cache do
				if e.time and not next(e.waiters) then
					n += 1
					if not oldest or e.time < oldest.time then
						oldest = e
					end
				end
			end
			if n > 64 then
				self.cache[oldest.key] = nil
			end
		end
		self.owners[label] = release
		self.leases += 1
		conn = label.Destroying:Once(release)
		local function apply(ok)
			if self.dead or self.owners[label] ~= release or not label.Parent or not ok then
				return
			end
			if spec.image then
				label.ImageContent = Content.fromObject(spec.image)
			else
				label.Image = spec.id
			end
			label.ImageRectOffset = spec.offset or Vector2.zero
			label.ImageRectSize = spec.size or Vector2.zero
			if spec.mask and tint then
				label.ImageColor3 = tint
			end
			label.Visible = true
			if fallback then
				fallback.Visible = false
			end
		end
		if spec.image then
			apply(true)
			return release
		end
		local k = spec.id .. "@" .. tostring(spec.version or 1)
		entry = self.cache[k]
		if not entry or entry.ready == false and os.clock() - entry.time > 15 then
			entry = { id = spec.id, key = k, waiters = {} }
			self.cache[k] = entry
			table.insert(self.queue, priority and 1 or #self.queue + 1, entry)
		end
		entry.waiters[token] = apply
		if entry.ready ~= nil then
			entry.time = os.clock()
			apply(entry.ready)
		else
			self:pump()
		end
		return release
	end
	function Provider:Destroy()
		self.dead = true
		for _, release in table.clone(self.owners) do
			release()
		end
		table.clear(self.cache)
		table.clear(self.queue)
		table.clear(self.manifest)
	end
	return Provider
end)()
local WindowFold = (function()
	-- Both the account card and workspace stay at their real size and position.
	-- A themed cover takes over before travel. Only it turns into the restore tile.
	local O = UDim2.fromOffset
	local S = UDim2.fromScale
	local center = Vector2.new(.5,.5)
	local function ease(t, a, b)
		local u = math.clamp((t-a)/(b-a),0,1)
		return u*u*(3-2*u)
	end

	local function axis(value, size)
		local margin = math.min(30, size/2)
		local travel = size - 2*margin
		local fraction = travel > 0 and math.clamp((value-margin)/travel,0,1) or .5
		return fraction, margin*(1-2*fraction)
	end

	return function(w, make, surface, toggle)
		local gui = w.gui
		local launcher = w:box(gui,0,0,52,52)
		launcher.Name = "RestoreKarta"
		launcher.AnchorPoint = center
		local automatic = UDim2.new(0,38,.5,0)
		launcher.Position = automatic
		launcher.ZIndex = 6
		launcher.Visible = false
		local fold = {launcher=launcher}
		local plate = w:box(launcher,0,0,52,52,nil,"White")
		plate.Name = "Tile"
		plate.AnchorPoint = center
		plate.Position = S(.5,.5)
		local corner = make("UICorner",plate,{CornerRadius=UDim.new(0,17)})
		local background = w:gradient(plate,"Background","Panel",18)
		local rim = w:rim(plate,.55)
		local glass = w:box(plate,0,0,0,0,nil,"White",.1)
		glass.Size = S(1,1)
		local bevel = make("UICorner",glass,{CornerRadius=corner.CornerRadius})
		w:gradient(glass,"Background","Panel",58)
		local shine = w:box(plate,0,0,52,52,nil,"Accent",1)
		shine.Size = S(1,1)
		local inner = make("UICorner",shine,{CornerRadius=corner.CornerRadius})
		local key = NumberSequenceKeypoint.new
		background.Transparency = NumberSequence.new({key(0,1),key(.31,1),key(.69,0),key(1,0)})
		local edge = make("UIGradient",shine,{Transparency=NumberSequence.new({
			key(0,1),key(.35,1),key(.55,0),key(.76,1),key(1,1),
		})})
		background.Offset = Vector2.new(-1,0)
		local emblem = w:box(plate,0,0,52,52,nil,nil,nil,"CanvasGroup")
		emblem.AnchorPoint = center
		emblem.Position = S(.5,.5)
		emblem.ZIndex = 3
		local fallback = w:icon(emblem,"Map",10,10,32,"Accent")
		if w.assets and w.assets.manifest["button/Restore"] then
			local image = w:box(emblem,0,0,52,52,nil,nil,nil,"ImageLabel")
			image.ScaleType = Enum.ScaleType.Fit
			w.assets:Bind(image,"button/Restore",fallback,nil,true)
		end

		-- Build the contour lines on the first animated fold, then keep the
		-- geometry. The compact button never needs a per-frame update.
		local chart,halo,stroke,light,trail,pen
		local function route(u)
			return .5+.435*u, .5-.16*u+.09*math.sin(2*math.pi*u)*math.sin(math.pi*u)
		end
		local function artwork()
			chart = w:box(plate,0,0,0,0,nil,nil,nil,"CanvasGroup")
			chart.Size = S(1,1)
			for n=1,12 do
				local points = {}
				local r = .19+.81*n/12
				for i=0,92 do
					local a = i*math.pi/46
					local d = .39*r*(1+.1*math.sin(3*a+r)+.07*math.cos(5*a-r))
					points[i+1] = Path2DControlPoint.new(S(.5+d*(math.cos(a)+.11*math.sin(a)),.5+d*math.sin(a)))
				end
				local line = make("Path2D",chart,{Thickness=1})
				line:SetControlPoints(points)
				w:color(line,"Color3",function(t) return t.Panel:Lerp(t.Accent,.37-.019*n) end)
			end
			-- The light starts on the leading edge and hands off to the badge.
			-- Its trail needs only a small strip of the surface.
			trail = w:box(plate,0,0,0,0,nil,nil,nil,"CanvasGroup")
			trail.Position,trail.Size = S(.49,.29),S(.46,.29)
			local points = {}
			for i=0,48 do
				local x,y = route(i/48)
				points[i+1] = Path2DControlPoint.new(S((x-.49)/.46,(y-.29)/.29))
			end
			local path = make("Path2D",trail,{Thickness=1.5})
			path:SetControlPoints(points)
			w:color(path,"Color3","Accent")
			pen = make("UIGradient",trail,{Transparency=NumberSequence.new({
				key(0,1),key(.49,1),key(.51,0),key(.78,.48),key(1,1),
			})})
			halo = w:box(plate,0,0,0,0,100,"Accent",1)
			halo.AnchorPoint = center
			light = w:box(halo,0,0,9,9,5,"White")
			light.AnchorPoint,light.Position = center,S(.5,.5)
			stroke = make("UIStroke",halo,{Thickness=1})
			w:color(stroke,"Color","Accent")
		end

		local phase,folded,moved,right = 0,false,false,false
		local hit = w:button(plate,0,0,52,52,function()
			if not moved and not w.dead then toggle() end
		end,17,true)
		hit.Name = "Restore"
		hit.Size = S(1,1)
		hit.ZIndex = 4
		local function hover(alpha)
			if not fold.running then w:animate(rim,{Transparency=alpha},"Fast") end
		end
		hit.MouseEnter:Connect(function() hover(.14) end)
		hit.MouseLeave:Connect(function() hover(.55) end)
		hit.MouseButton1Down:Connect(function() hover(0) end)
		hit.MouseButton1Up:Connect(function() hover(.14) end)
		w:dragOn(hit,function(start)
			moved = false
			local size,anchor = gui.AbsoluteSize,launcher.Position
			local x = anchor.X.Scale*size.X + anchor.X.Offset
			local y = anchor.Y.Scale*size.Y + anchor.Y.Offset
			return function(pos)
				if not folded or fold.running then return end
				local dx,dy = pos.X-start.X,pos.Y-start.Y
				if not moved and dx*dx+dy*dy < 36 then return end
				moved = true
				fold.placed = true
				local sx,ox = axis(x+dx,size.X)
				local sy,oy = axis(y+dy,size.Y)
				launcher.Position = UDim2.new(sx,ox,sy,oy)
			end
		end)

		local function disconnect()
			if fold.running then fold.running:Disconnect() fold.running=nil end
		end
		gui.Destroying:Once(disconnect)
		function fold:Finish()
			disconnect()
			phase = folded and 1 or 0
			surface.Visible = not folded
			surface.Interactable = not folded
			launcher.Visible = folded and not w.editingHud
			plate.Size,plate.Position = O(52,52),S(.5,.5)
			corner.CornerRadius = UDim.new(0,17)
			inner.CornerRadius = corner.CornerRadius
			bevel.CornerRadius = corner.CornerRadius
			glass.BackgroundTransparency = .1
			background.Rotation = 18
			background.Offset = Vector2.new(-1,0)
			rim.Transparency = .55
			shine.BackgroundTransparency = 1
			emblem.GroupTransparency = 0
			if chart then chart.Visible=false halo.Visible=false trail.Visible=false end
		end

		local function draw()
			local size,pos = surface.AbsoluteSize,surface.AbsolutePosition
			local target = launcher.AbsolutePosition
			local dx = pos.X+size.X*.5-target.X-26
			local dy = pos.Y+size.Y*.5-target.Y-26
			local wipe = ease(phase,0,.32)
			local flight = ease(phase,.32,1)
			local shrink = ease(phase,.32,.94)
			local bend = math.min(54,math.abs(dx)*.105)
			local width = size.X+(52-size.X)*shrink
			local height = size.Y+(52-size.Y)*ease(phase,.32,.88)
			local x,y = dx*(1-flight),dy*(1-flight)-4*bend*flight*(1-flight)
			y = math.max(y,gui.AbsolutePosition.Y+height*.5-target.Y-26)
			-- Fractional positions avoid pixel stepping. The parent is always 52px.
			plate.Position = S(.5+x/52,.5+y/52)
			plate.Size = S(width/52,height/52)
			local radius = 34*fold.scale
			corner.CornerRadius = UDim.new(0,radius+(17-radius)*shrink)
			inner.CornerRadius = corner.CornerRadius
			bevel.CornerRadius = corner.CornerRadius
			glass.BackgroundTransparency = 1-.9*ease(phase,.25,.5)
			surface.Visible = phase<.32
			background.Offset = Vector2.new((right and -1 or 1)*(1-2*wipe),0)
			edge.Offset = background.Offset
			shine.BackgroundTransparency = 1-.28*math.sin(math.pi*wipe)
			rim.Transparency = 1-wipe*(.45+.32*math.sin(math.pi*flight))
			local relief = ease(phase,.20,.38)*(1-ease(phase,.60,.78))
			chart.Visible = relief>0
			chart.GroupTransparency = 1-relief
			emblem.GroupTransparency = 1-ease(phase,.48,.68)
			local pulse = ease(phase,.135,.22)*(1-ease(phase,.65,.86))
			local px,py = route(1-ease(phase,.14,.53))
			trail.Visible = phase<.68
			trail.GroupTransparency = 1-pulse*(1-ease(phase,.5,.68))
			pen.Offset = Vector2.new((px-.49)/.46-.5,0)
			local diameter = math.min(32+58*ease(phase,.45,.69),height-9,width-9)
			halo.Visible = pulse>0
			halo.Position = right and S(1-px,1-py) or S(px,py)
			light.BackgroundTransparency = 1-pulse*(1-ease(phase,.46,.58))
			halo.Size = O(diameter,diameter)
			halo.BackgroundTransparency = 1-.14*pulse
			stroke.Transparency = 1-.64*pulse
		end

		-- Pick a free section of the left edge once, before the flight. Live buffs
		-- and short alerts must not move the button while the player is using it.
		local function dock()
			if fold.placed or launcher.Position ~= automatic or not w.hudLayer then return end
			local height = gui.AbsoluteSize.Y
			if height < 60 then return end
			local origin = gui.AbsolutePosition
			local blocked = {}
			for _,panel in w.hudLayer:GetChildren() do
				if not panel:IsA("GuiObject") or not panel.Visible then continue end
				local pos,size = panel.AbsolutePosition-origin,panel.AbsoluteSize
				if pos.X < 72 and pos.X+size.X > 4 and size.Y > 0 then
					table.insert(blocked,{pos.Y-34,pos.Y+size.Y+34})
				end
			end
			table.sort(blocked,function(a,b) return a[1]<b[1] end)
			local goal = height*.43
			local low, best, distance = 30,goal,math.huge
			local function gap(high)
				if high < low then return end
				local y = math.clamp(goal,low,high)
				if math.abs(y-goal)<distance then best,distance=y,math.abs(y-goal) end
			end
			for _,span in blocked do
				gap(math.min(height-30,span[1]))
				low = math.max(low,span[2])
			end
			gap(height-30)
			local sy,oy = axis(best,height)
			launcher.Position = UDim2.new(0,38,sy,oy)
			automatic = launcher.Position
		end

		function fold:Set(value,instant,scale)
			if value and not self.running then dock() end
			folded = value
			w.drag,w.afterDrag = nil,nil
			moved = false
			if instant or w.editingHud or w:duration("Entrance")==0 or not gui.Enabled
				or surface.AbsoluteSize.X<=0 or surface.AbsoluteSize.Y<=0 then
				self:Finish()
				return
			end
			-- A second toggle reverses the same trajectory, including mid-wipe.
			if self.running then return end
			self.scale = scale or 1
			if not chart then artwork() end
			right = launcher.AbsolutePosition.X+26 > surface.AbsolutePosition.X+surface.AbsoluteSize.X*.5
			background.Rotation = right and 198 or 18
			edge.Rotation = right and 180 or 0
			trail.Rotation = right and 180 or 0
			trail.Position = right and S(.05,.42) or S(.49,.29)
			w:cancel(rim)
			surface.Interactable = false
			launcher.Visible = true
			draw()
			local connection
			connection = game:GetService("RunService").RenderStepped:Connect(function(dt)
LPH_ATTRIBUTES(VM(NONE))

				if self.running ~= connection then return end
				if w.dead or not surface.Parent or not launcher.Parent then disconnect() return end
				phase = math.clamp(phase + (folded and dt or -dt)/.66,0,1)
				if (folded and phase==1) or (not folded and phase==0) or w:duration("Entrance")==0 then
					self:Finish()
				else
					draw()
				end
			end)
			self.running = connection
		end
		return fold
	end
end)()
local Workspace = (function()
	local O = UDim2.fromOffset
	local input = game:GetService("UserInputService")
	local textService = game:GetService("TextService")
	local function measure(name, size)
		return math.ceil(textService:GetTextSize(name, size, Enum.Font.BuilderSansBold, Vector2.new(4000, 60)).X)
	end
	-- Keep manual scrolling independent from selection. Only expose the active
	-- section on a navigation action, and only by the distance it needs.
	local function revealSection(w, strip, item, instant)
		local pos = strip.CanvasPosition.X / w.scale.Scale
		local width = strip.Size.X.Offset
		local goal = math.clamp(pos, math.max(0, item.x + math.min(width, item.width) - width), item.x)
		w:animate(strip, { CanvasPosition = Vector2.new(goal * w.scale.Scale, 0) }, instant and 0 or "Glide")
	end
	return function(w, make, o, WindowFold)
		local gui = w.gui
		-- The host owns the resting position. Minimize never moves this frame.
		local reveal = w:box(gui, 0, 0, 0, 0)
		reveal.Name = "WindowReveal"
		reveal.AnchorPoint = Vector2.new(0.5, 0.5)
		reveal.Position = UDim2.fromScale(0.5, 0.5)
		reveal.Size = UDim2.fromScale(1, 1)
		local root = w:glass(reveal, 0, 0, 960, 608, 34, "Background", "BackgroundEnd", 0.015, true)
		w.root = root
		root.Name = "Window"
		root.AnchorPoint = Vector2.new(0.5, 0.5)
		root.Position = UDim2.fromScale(0.5, 0.5)
		w.scale = make("UIScale", root)
		w.cache = {}
		w.history = {}
		w.sections = {}
		w.pages = o.Pages
		w.SetTheme = w.Blend
		local contours = w:box(root, 0, 0, 0, 0)
		contours.Size = UDim2.fromScale(1, 1)
		contours.ZIndex = 0
		w:contours(contours)
		local header, body, dock, cap, slots, nav, parts, subPill
		local contentMotion, navMotion = w:panelMotion(), w:panelMotion()
		local positions = {}
		local function remember(view)
			local saved = {}
			for _, node in view.frame:GetDescendants() do
				if node:IsA("ScrollingFrame") then
					table.insert(saved, node.CanvasPosition / w.scale.Scale)
				end
			end
			positions[view.key] = saved
		end
		local function discard(view)
			if not positions[view.key] then
				remember(view)
			end
			view.disposed = true
			contentMotion.forget(view.frame)
			view.frame:Destroy()
			w.cache[view.key] = nil
		end
		function w:Invalidate(tab, section)
			local cached = w.cache[tab .. "/" .. section]
			if not cached then
				return
			end
			if cached == w.current then
				w:Show(tab, section, true)
			else
				discard(cached)
			end
		end
		function w:Show(tab, section, reset)
			local page = assert(w.pages[tab])
			section = section or w.sections[tab] or 1
			if page.sections[section] and page.sections[section].hidden then
				for i, s in page.sections do
					if not s.hidden then
						section = i
						break
					end
				end
			end
			local sub = assert(page.sections[section])
			local key = tab .. "/" .. section
			local prev = w.current
			if prev and prev.key == key and not reset then
				w:Close()
				if parts[section] then revealSection(w, w.strip, parts[section]) end
				return prev
			end
			w:Close()
			if w.minimized and prev and prev.key ~= key then
				w:Minimize(false)
			end
			local replacing = prev and reset and prev.key == key
			local function shift(px)
				return UDim2.fromScale(px / w.bw, 0)
			end
			if prev then
				remember(prev)
				if replacing then
					discard(prev)
					prev = nil
				else
					local nextView = w.cache[key]
					contentMotion.leave(prev.frame, O(0, w.top) + shift(-6), false, nextView and nextView.frame)
				end
			end
			w.sections[tab] = section
			if w.tab ~= tab or reset then
				if nav then
					if replacing then
						navMotion.forget(nav)
						nav:Destroy()
					else
						navMotion.leave(nav, shift(-5), true)
					end
				end
				nav = w:box(body, 0, 0, w.bw, w.top, nil, nil, nil, "CanvasGroup")
				nav.GroupTransparency = 1
				local left = w.mobile and 15 or 24
				w:icon(nav, page.icon or page.name, left, 19, 27)
				w:label(nav, page.name, left + 39, 7, w.bw - left - 46, 49, "PageTitle")
				local list = page.sections
				parts = {}
				local currentParts = parts
				local edge = left
				if w.low then
					left = 192
				end
				local barY = w.low and 8 or 54
				local lengths = {}
				local total = 0
				for i, s in list do
					if s.hidden then
						continue
					end
					local width = math.max(w.mobile and 86 or 103, measure(s.name, 18) + 26)
					lengths[i] = width
					total += width + 7
				end
				total = math.max(0, total - 7)
				local overflow = total > w.bw - left - edge
				local inset = overflow and 33 or 0
				local available = w.bw - left - edge - inset * 2
				local stripParent = nav
				local stripX,stripY = left+inset, barY
				if overflow and not w.appearance.Performance then
					stripParent = w:box(nav,stripX,stripY,available,41,nil,nil,nil,"CanvasGroup")
					stripX,stripY = 0,0
				end
				local strip = w:box(stripParent, stripX, stripY, available, 41, nil, nil, nil, "ScrollingFrame")
				strip.ScrollBarThickness = 0
				strip.ScrollBarImageTransparency = 1
				strip.CanvasSize = O(total, 0)
				strip.ScrollingDirection = Enum.ScrollingDirection.X
				strip.ClipsDescendants = true
				w.strip = strip
				subPill = w:box(strip, 0, 2, 0, 36, 12, "Active", 0.02)
				subPill.Name = "SelectedSection"
				local x = 0
				for i, s in list do
					if s.hidden then
						continue
					end
					local width = lengths[i]
					local plate = w:box(strip, x, 2, width, 36, 12, "Active", 0.81)
					if i == section then
						subPill.Position = O(x, 2)
						subPill.Size = O(width, 36)
					end
					local caption = w:label(plate, s.name, 4, 0, width - 8, 36, "Body", function(t)
						return currentParts[i] and currentParts[i].on and t.Text or t.Muted
					end, "Center")
					parts[i] = { box = plate, label = caption, x = x, width = width }
					w:button(plate, 0, 0, width, 36, function()
						w:Show(tab, i)
					end, 12)
					x += width + 7
				end
				if overflow then
					-- Fade the clipped edges without changing the scroll position.
					if stripParent ~= nav then
						local mask = make("UIGradient",stripParent,{})
						local key = NumberSequenceKeypoint.new
						local edgeWidth = math.min(.12,24/available)
						local state
						local function edges()
							local x = strip.CanvasPosition.X
							local right = strip.AbsoluteCanvasSize.X - strip.AbsoluteSize.X - x
							local mode = (x>1 and 1 or 0) + (right>1 and 2 or 0)
							if mode==state then return end
							state=mode
							mask.Transparency = NumberSequence.new({
								key(0,x>1 and 1 or 0),key(edgeWidth,0),
								key(1-edgeWidth,0),key(1,right>1 and 1 or 0)
							})
						end
						strip:GetPropertyChangedSignal("CanvasPosition"):Connect(edges)
						strip:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(edges)
						edges()
					end
					local function manual(key)
						local kind = key.UserInputType
						if kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.MouseWheel then
							w:cancel(strip)
						end
					end
					strip.InputBegan:Connect(manual)
					strip.InputChanged:Connect(manual)
					for _, sign in { -1, 1 } do
						local xx = sign < 0 and left - 6 or w.bw - edge - 27
						w:label(nav, sign < 0 and "‹" or "›", xx, barY - 2, 32, 42, "NumericValue", "Accent", "Center")
						w:button(nav, xx, barY - 2, 32, 42, function()
							local goal = math.clamp(
								strip.CanvasPosition.X + sign * available * 0.74 * w.scale.Scale,
								0, math.max(0, strip.AbsoluteCanvasSize.X - strip.AbsoluteSize.X)
							)
							w:animate(strip, { CanvasPosition = Vector2.new(goal, 0) }, "Glide")
						end)
					end
				end
				navMotion.enter(nav, O(0, 0), shift(13), true, replacing)
			end
			w.tab = tab
			for i, item in parts do
				item.on = section == i
				if item.on then
					w:animate(subPill, { Position = O(item.x, 2), Size = O(item.width, 36) }, "Glide")
					revealSection(w, w.strip, item, not prev or prev.tab ~= tab)
				end
				item.label.Font = item.on and Enum.Font.BuilderSansBold or Enum.Font.BuilderSansMedium
				w:animate(item.label, { TextColor3 = item.on and w.colors.Text or w.colors.Muted })
			end
			local active = slots[tab] or slots[0]
			if active then
				if prev and prev.tab ~= tab and w:duration("Glide") > 0 then
					local stroke = cap:FindFirstChildOfClass("UIStroke")
					stroke.Transparency = 0.21
					w:animate(stroke, { Transparency = 0.55 }, "Expressive")
				end
				w:animate(cap, { Position = O(active.x + 1, 4), Size = O(active.a - 2, 56) }, prev and "Glide" or 0)
				for _, s in slots do
					local on = s == active
					if s.on == on then continue end
					s.on = on
					s.name.Font = on and Enum.Font.BuilderSansBold or Enum.Font.BuilderSansMedium
					s.update(prev == nil)
				end
			end
			local view = w.cache[key]
			if view and sub.dynamic then
				discard(view)
				view = nil
			end
			if not view then
				local frame = w:box(body, 0, w.top, w.bw, w.bh - w.top, nil, nil, nil, "CanvasGroup")
				frame.Name = key
				frame.GroupTransparency = 1
				view = {
					frame = frame,
					tab = tab,
					section = section,
					key = key,
					width = w.bw - 2 * w.pad,
					height = w.bh - w.top - 14,
					rows = {},
				}
				if w.low then
					local host = w:Scroll(frame, w.pad, 0, view.width, view.height, 294)
					view.width -= 6
					view.height = 294
					view.host = w:box(host, 0, 0, view.width, view.height)
				else
					view.host = w:box(frame, w.pad, 0, view.width, view.height)
				end
				w.cache[key] = view
				w.current = view
				-- Never reuse an invisible, partially built section after a render error.
				local ok, err = xpcall(sub.build, debug.traceback, w, view)
				if not ok then
					if w.current == view then w.current = nil end
					if w.cache[key] == view then w.cache[key] = nil end
					view.disposed = true
					frame:Destroy()
					error(err, 0)
				end
				if view.disposed or w.current ~= view or w.dead then return view end
				local saved = positions[key]
				if saved then
					task.defer(function()
						if view.disposed or w.current ~= view or w.dead then
							return
						end
						local i = 0
						for _, node in view.frame:GetDescendants() do
							if node:IsA("ScrollingFrame") then
								i += 1
								if saved[i] then
									node.CanvasPosition = saved[i] * w.scale.Scale
								end
							end
						end
					end)
				end
			else
				w.current = view
			end
			view.frame.ZIndex = 2
			if prev then
				prev.frame.ZIndex = 1
			end
			contentMotion.enter(view.frame, O(0, w.top), shift(w.mobile and 9 or 17), false, replacing)
			if view.resume then
				view.resume()
			end
			local index = table.find(w.history, key)
			if index then
				table.remove(w.history, index)
			end
			table.insert(w.history, 1, key)
			if #w.history > (o.CacheSize or 4) then
				local gone = table.remove(w.history)
				if w.cache[gone] then
					discard(w.cache[gone])
				end
			end
			return view
		end
		local function buildDock()
			-- Match the header and body edges. Size the cells from measured labels
			-- and distribute the remaining space without a trailing rounding gap.
			local margin = (w.W - w.bw) / 2
			dock = w:glass(root, margin, w.H - 79, w.bw, 64, 21, "Glass", "Panel", 0.045)
			dock.Name = "Dock"
			w.dock = dock
			slots = {}
			cap = w:glass(dock, 6, 4, 70, 56, 17, "Active", "Surface", 0)
			cap.Name = "CurrentPage"
			w.capsule = cap
			local glow = w:box(cap, 0, 0, 0, 0, 17, "White", 0.83)
			glow.Size = UDim2.fromScale(1, 1)
			w:gradient(glow, "Accent", "Secondary", 40)
			local items, total = {}, 0
			local available = w.bw - 12
			local fontSize = math.max(w.compact and 16 or 17, math.ceil(13 / w.scale.Scale))
			local function add(i, page, width)
				table.insert(items, {i, page, width})
				total += width
			end
			local minWidth = w.mobile and 60 or 55
			for i, page in w.pages do
				local width = math.max(minWidth, measure(page.name, fontSize) + 10)
				local reserve = i < #w.pages and minWidth or 0
				if total + width + reserve > available then
					add(0, { name = "All", icon = "All" }, minWidth)
					break
				end
				add(i, page, width)
			end
			local span = math.min(available, math.max(total, #items * 140))
			local x0 = math.floor((w.bw - span) / 2)
			local spare = (span - total) / #items
			local consumed, x = 0, x0
			for index, entry in items do
				local i, page, width = unpack(entry)
				consumed += width
				local right = x0 + math.round(consumed + spare * index)
				local a = right - x
				local slot = w:box(dock, x, 4, a, 56)
				slot.Name = page.name
				local key = page.icon or page.name
				local sticker = i ~= 0 and w:isTabSticker(key)
				local s = { a = a, x = x }
				slots[i] = s
				local function ink(t)
					return (s.on or s.hot) and t.Text or t.Muted:Lerp(t.Text, 0.26)
				end
				local function line(t)
					return (s.on or s.hot) and t.Accent or t.Muted
				end
				local shade = w:box(slot, 1, 0, a - 2, 56, 17, "Accent", 1)
				s.icon = w:icon(slot, key, 0, 0, sticker and 20 or 22, line)
				s.icon.AnchorPoint = Vector2.new(0.5, 0.5)
				s.icon.Position = O(a / 2, 18)
				s.name = w:label(slot, page.name, 1, 32, a - 2, 21, "NavigationLabel", ink, "Center")
				-- A scale-only resize keeps existing views. Bound the floor applied by
				-- setTextScale so long names cannot spill into a neighbour on resize.
				s.name.TextScaled = true
				make("UITextSizeConstraint", s.name, { MinTextSize = 11, MaxTextSize = math.min(fontSize, 19) })
				local scale = make("UIScale", s.icon)
				local image = s.icon:FindFirstChildOfClass("ImageLabel")
				local paths = {}
				for _, child in s.icon:GetChildren() do
					if child:IsA("Path2D") then table.insert(paths, child) end
				end
				function s.update(instant)
					local hot = s.hot or s.on
					local t = instant and 0 or s.down and "Micro" or "Fast"
					w:animate(shade, { BackgroundTransparency = s.down and 0.82 or s.hot and not s.on and 0.91 or 1 }, t)
					w:animate(s.name, { TextColor3 = ink(w.colors) }, t)
					for _, path in paths do
						w:animate(path, { Color3 = line(w.colors) }, t)
					end
					if image then
						w:animate(image, { ImageTransparency = hot and 0 or 0.13 }, t)
					end
					local animated = w:duration("Glide") > 0
					local rise = animated and hot and not s.down
					local move = rise and not instant and "Glide" or t
					w:animate(s.icon, {
						Position = O(a / 2, rise and 16 or 18),
						Rotation = sticker and s.hot and rise and -6 or 0,
					}, move)
					w:animate(scale, { Scale = not animated and 1 or s.down and 0.91 or s.hot and 1.09 or s.on and 1.04 or 1 }, move)
				end
				local hit = w:button(slot, 0, 0, a, 56, function()
					if i == 0 then
						w:Choose(w.pages, function(_, idx)
							w:Show(idx)
						end, "All")
					else
						w:Show(i)
					end
				end, 17, true)
				w:feedback(hit, function(hot, down)
					s.hot, s.down = hot, down
					s.update(false)
				end)
				x = right
			end
		end
		local fold = WindowFold(w, make, root, function() w:Minimize(not w.minimized) end)
		w.restoreButton = fold.launcher
		local targetScale = 1
		function w:Minimize(value,instant)
			if self.dead or self.editingHud or (value == self.minimized and not instant) then return end
			self:Close()
			self.minimized = value
			if self.syncDecor then self:syncDecor() end
			self:animate(self.scale,{Scale=targetScale},0)
			fold:Set(value,instant,targetScale)
		end
		function w:FinishFold()
			if fold.running then fold:Finish() end
		end
		function w:DragWindow(handle)
			w:dragOn(handle, function(start)
				local delta = reveal.Position
				return function(pos)
					local bounds = (gui.AbsoluteSize - root.AbsoluteSize) / 2
					reveal.Position = UDim2.new(
						0.5,
						math.clamp(delta.X.Offset + pos.X - start.X, -math.abs(bounds.X), math.abs(bounds.X)),
						0.5,
						math.clamp(delta.Y.Offset + pos.Y - start.Y, -math.abs(bounds.Y), math.abs(bounds.Y))
					)
				end
			end)
		end
		function w:resize()
			local v = o.Viewport or gui.AbsoluteSize
			local mobile = v.Y > v.X or (v.X < 730 and v.Y > v.X * 0.74)
			local low = not mobile and v.Y < 500
			local W = low and 804
				or mobile and math.clamp(v.X - 26, 346, 430)
				or (o.Size and math.max(850, o.Size.X) or 864)
			local H = low and 444
				or mobile and math.clamp(v.Y - 100, 590, 714)
				or (o.Size and math.max(570, o.Size.Y) or 584)
			local fit = math.min((v.X - 16) / W, (v.Y - 32) / H)
			local base = math.min(1, fit * (mobile and 0.93 or 0.92))
			local target = math.max(0.15, math.min(fit, base * w.appearance.Scale))
			targetScale = target
			self:setTextScale(target)
			if self.drag then
				self.drag = nil
			end
			local folded = w.minimized
			if folded or fold.running then
				w:FinishFold()
				w:animate(self.scale,{Scale=target},0)
			elseif w.W and w.W == W and w.H == H then
				w:animate(self.scale, { Scale = target }, "Normal")
			else
				self.scale.Scale = target
			end
			local compact = w.density == "Compact" or w.density == "Auto" and H < 580 and not mobile
			if w.W == W and w.H == H and w.compact == compact then
				return
			end
			local tab = w.tab or 1
			if w.current then
				remember(w.current)
			end
			w:Close()
			for _, view in table.clone(w.cache) do
				discard(view)
			end
			w.history = {}
			w.current = nil
			w.tab = nil
			if header then
				header:Destroy()
				navMotion.forget(nav)
				body:Destroy()
				dock:Destroy()
				nav = nil
			end
			w.low = low
			w.W = W
			w.H = H
			w.compact = compact
			w.mobile = mobile
			w.pad = mobile and 10 or 21
			root.Size = O(W, H)
			local m = mobile and 9 or 23
			header = w:glass(root, m, 15, W - 2 * m, 60, 20, "Glass", "Panel", 0.09)
			local a = W - 2 * m
			w:label(header, o.Title or "KARTA", mobile and 12 or 22, 0, a - 120, 60, "Brand")
			local searchWidth = mobile and 40 or 218
			local sx = a - searchWidth - 113
			local drag = w:box(header, 0, 0, sx, 60)
			w:DragWindow(drag)
			local search = w:box(header, sx, 11, searchWidth, 38, 18, "Surface", 0.33)
			w:rim(search, 0.74)
			w:icon(search, "Search", 11, 10, 18, "Muted")
			if not mobile then
				w:label(search, "Find a setting…", 40, 0, 150, 38, "Description")
			end
			w:button(search, 0, 0, searchWidth, 38, function()
				w:CommandPalette()
			end, 18)
			for j, name in { "Min", "Close" } do
				local x = a - 100 + (j - 1) * 45
				w:icon(header, name, x + 12, 21, 18, "Text")
				w:button(header, x, 9, 42, 42, function()
					if j == 1 then
						w:Minimize(not w.minimized)
					else
						w:Destroy()
					end
				end, 13).Name = j == 1 and "Minimize" or "Close"
			end
			w.bw = W - m * 2
			w.bh = H - 180
			w.top = low and 60 or 99
			body = w:glass(root, m, 87, w.bw, w.bh, 23, "Surface", "Panel", 0.095)
			w.body = body
			buildDock()
			w:Show(tab)
		end
		function w:SetDensity(mode)
			w.density = mode
			w:resize()
		end
		function w:SetViewport(v)
			o.Viewport = v
			reveal.Position = UDim2.fromScale(0.5, 0.5)
			w:resize()
		end
		w:listen(gui:GetPropertyChangedSignal("AbsoluteSize"), function()
			if not w.dead then
				reveal.Position = UDim2.fromScale(0.5, 0.5)
				w:resize()
			end
		end)
		w:listen(input.InputBegan, function(key, handled)
			if w.editingHud then return end
			if key.KeyCode == Enum.KeyCode.Escape then
				local editing = w.textEditing
				if editing and editing.Parent then
					if w.textCancel then
						pcall(w.textCancel)
					end
					return
				end
				if (w.textCancelGuard and os.clock() - w.textCancelGuard < 0.25) or input:GetFocusedTextBox() then
					return
				end
				w.textEditing = nil
				w.textCancel = nil
				w:Close()
				return
			end
			if handled or input:GetFocusedTextBox() then
				return
			end
			if w.minimized then return end
			if key.KeyCode == Enum.KeyCode.K and input:IsKeyDown(Enum.KeyCode.LeftControl) then
				w:CommandPalette()
			elseif key.KeyCode == Enum.KeyCode.Tab and not w.popup then
				w:Show((w.tab - 1 + (input:IsKeyDown(Enum.KeyCode.LeftShift) and -1 or 1)) % #w.pages + 1)
			end
		end)
		w:resize()
	end
end)()
local Hud = (function()
	-- Independent screen-space panels. Only committed values leave the editor.
	local O = UDim2.fromOffset
	local input = game:GetService("UserInputService")
	local function number(v, fallback, lo, hi)
		if type(v) ~= "number" or v ~= v or math.abs(v) == math.huge then return fallback end
		return math.clamp(v, lo, hi)
	end
	local function read(data, default)
		local d = type(data) == "table" and data or {}
		return {
			x = number(d.x, default.x, 0, 1), y = number(d.y, default.y, 0, 1),
			scale = number(d.scale, default.scale, 0.55, 1.8),
			opacity = number(d.opacity, default.opacity, 0, 1),
			locked = d.locked == true, free = d.free == true, slot = d.slot == true,
			keepFit = d.keepFit == true or nil,
		}
	end
	local function clone(layout)
		local result = {}
		for id, item in layout do result[id] = table.clone(item) end
		return result
	end
	return function(w, make)
		local list, saved, draft, selected = {}, {}, nil, nil
		local layer, bar, barScale, title, snapLabel, lockLabel, vertical, horizontal
		local snap, mode, refresh = true, nil, nil
		local global,columns=1,4
		local gridId="boost.grid"
		local defaults={x=0.016,y=0.8,scale=1,opacity=0.88}
		saved[gridId]=table.clone(defaults)
		local marked={}
		local function grouped(h)
			return h.card and not (draft or saved)[h.id].free
		end
		local function layout(h)
			return (draft or saved)[grouped(h) and gridId or h.id]
		end
		local loaded
		local hidden = {}
		local function suppress(obj)
			if draft and obj.Parent == w.gui and obj ~= layer and obj:IsA("GuiObject") and hidden[obj] == nil then
				hidden[obj] = obj.Visible
				obj.Visible = false
			end
		end
		local function viewport()
			local v = w.gui.AbsoluteSize
			return math.max(1,v.X), math.max(1,v.Y)
		end
		-- Lucide move-diagonal-2, 24px path. See KartaUI/LUCIDE-LICENSE.
		function w:ResizeIcon(parent, small)
			local icon=w:box(parent,0,0,24,24)
			if small then make("UIScale",icon,{Scale=.76}) end
			icon.AnchorPoint=Vector2.new(0.5,0.5)
			icon.Position=UDim2.fromScale(0.5,0.5)
			for _,v in {{4,4,8,2},{4,4,2,8},{12,18,8,2},{18,12,2,8},{1,11,22,2,45}} do
				local stroke=w:box(icon,v[1],v[2],v[3],v[4],1,"Accent")
				stroke.Rotation=v[5] or 0
			end
		end
		local function eligible(h)
			return not h.skip and not h.anchor
		end
		local function multiplier(h)
			if h.fixed then return 1 end
			local a,b=viewport()
			local factor=global
			if factor==0 then
				-- Use the limiting dimension so an ultrawide display does not inflate the HUD.
				local x=math.min(a,b*16/9)
				if x<=1280 then factor=math.max(0.65,x/1280*0.85)
				elseif x<=1600 then factor=0.85+(x-1280)/3200
				elseif x<=1920 then factor=0.95+(x-1600)/6400
				elseif x<=2560 then factor=1+(x-1920)/2560
				else factor=math.min(1.5,1.25+(x-2560)/5120) end
			end
			return factor*(h.base or 1)
		end
		-- Reflow only the visible cards. A detached card keeps its normalised coordinates.
		local function arrange()
			local cards={}
			for _,h in list do
				-- Keep a manually moved card's old slot empty so its neighbours stay put.
				if h.card and not h.skip and (draft or h.visible) and (grouped(h) or (draft or saved)[h.id].slot) then
					table.insert(cards,h)
				end
			end
			if #cards==0 then return end
			table.sort(cards,function(l,r) return l.card<r.card end)
			local a,b=viewport()
			local d=(draft or saved)[gridId]
			local cols=math.min(columns,#cards)
			local rows=math.ceil(#cards/cols)
			local grid={}
			grid.width,grid.height=cols*90-8,rows*106-8
			local s=math.min(d.scale*multiplier(cards[1]),a/grid.width,b/grid.height)
			grid.dx,grid.dy=math.max(0,a-grid.width*s),math.max(0,b-grid.height*s)
			grid.x,grid.y=math.round(grid.dx*d.x),math.round(grid.dy*d.y)
			for i,h in cards do
				if not grouped(h) then continue end
				h.zoom.Scale=s
				h.dx,h.dy=a-h.width*s,b-h.height*s
				h.x=grid.x+math.round((i-1)%cols*90*s)
				h.y=grid.y+math.round(math.floor((i-1)/cols)*106*s)
				h.frame.Position=O(h.x,h.y)
			end
		end
		local function stack(h)
			local root=h.anchor or h
			if not root.members or draft then return end
			local active={}
			for _,item in root.members do
				if item.visible then table.insert(active,item) end
			end
			if #active==0 then return end
			table.sort(active,function(a,b) return a.order<b.order end)
			local a,b=viewport()
			local d=saved[root.id]
			local s=math.min(d.scale*multiplier(root),a/root.width,b/((root.height+6)*#active-6))
			local step=(root.height+6)*s
			local span=(#active-1)*step
			local y=d.y*(b-root.height*s)
			local up=y+span+root.height*s>b and y>=span
			if not up then y=math.min(y,b-root.height*s-span) end
			for i,item in active do
				item.zoom.Scale=s
				item.frame.Position=O(math.round(d.x*(a-root.width*s)),math.round(y+(up and -1 or 1)*(i-1)*step))
				item.surface.BackgroundTransparency=1-d.opacity
				item.edge.Transparency=d.opacity==0 and 1 or 0.65
			end
		end
		local function draw(h)
			local d = layout(h)
			local a,b = viewport()
			local unit=multiplier(h)
			local s = math.min(d.scale*unit, a/h.width, b/h.height)
			local x,y
			if h.dock then
				local docked=d.x==h.default.x and d.y==h.default.y
				local auto=global==0 and d.scale==h.default.scale
				if docked or (auto and d.keepFit) then
					local left,top,limit=h.dock(a,b,unit,auto)
					if docked then x,y=left,top end
					if auto and limit and (docked or limit<unit*0.55) then s=math.min(s,limit) end
				end
			end
			h.zoom.Scale = s
			h.dx,h.dy = math.max(0,a-h.width*s),math.max(0,b-h.height*s)
			h.x,h.y = math.round(math.clamp(x or h.dx*d.x,0,h.dx)),math.round(math.clamp(y or h.dy*d.y,0,h.dy))
			h.frame.Position = h.fixed and not draft and h.slotPosition or O(h.x,h.y)
			h.frame.Visible = (draft ~= nil and eligible(h)) or (not draft and h.visible) or false
			h.live.Visible = not draft
			h.preview.Visible = draft ~= nil
			h.surface.BackgroundTransparency = 1-d.opacity
			h.edge.Transparency = d.opacity == 0 and 1 or 0.65
			h.handle.Visible = draft ~= nil and eligible(h) and not h.fixed
			stack(h)
			local active = draft and selected == h
			h.frame.ZIndex = active and 3 or 1
			h.outline.Enabled = draft~=nil and marked[h]==true
			h.grip.Visible = active == true and not d.locked
			if active and refresh then refresh() end
		end
		-- Keep the toolbar along the top. Prefer the centre, then the least obstructed
		-- position beside the current overlays. Do not follow the pointer during a drag.
		local function placeToolbar()
			local a,b=viewport()
			local width=608*barScale.Scale
			local height=(mode and 144 or 96)*barScale.Scale
			local y=math.min(20,b*.035)
			local left=math.max(0,(a-width)/2)
			local best,cost=left,math.huge
			local function test(x)
				x=math.clamp(x,0,math.max(0,a-width))
				local score=math.abs(x-left)
				for _,h in list do
					if not eligible(h) or h.fixed then continue end
					local dx=math.min(x+width+8,h.x+h.width*h.zoom.Scale)-math.max(x-8,h.x)
					local dy=math.min(y+height+8,h.y+h.height*h.zoom.Scale)-math.max(y-8,h.y)
					if dx>0 and dy>0 then score+=dx*dy*(h==selected and 20 or 1) end
				end
				if score<cost then best,cost=x,score end
			end
			test(left)
			if cost>0 then
				for _,h in list do
					if eligible(h) and not h.fixed and h.y<y+height+8 then
						test(h.x-width-8)
						test(h.x+h.width*h.zoom.Scale+8)
					end
				end
			end
			bar.Position=O(math.round(best+width*.5),math.round(y))
		end
		local function redraw()
			if bar then
				local a,b=viewport()
				local width=608
				local height=mode and 144 or 96
				barScale.Scale=math.min(1,math.max(1,a-12)/width,b/(height+72))
				vertical.Visible,horizontal.Visible=false,false
			end
			for _,h in list do draw(h) end
			arrange()
			if bar and draft then placeToolbar() end
		end
		function w:SetHudScale(percent,cols)
			local scale=percent==0 and 0 or number(percent,100,60,160)/100
			global=scale
			columns=number(cols,4,1,8)
			redraw()
		end
		local function enter(content)
			w:animate(content,{Position=O(0,8)},0)
			w:animate(content,{Position=O(0,0)},"Entrance")
		end
		local function selectPanel(h,keep)
			if not keep then table.clear(marked) end
			marked[h]=true
			selected = h
			redraw()
			if h.alert then enter(h.preview) end
		end
		local function align(h, axis, span, value, guide)
			local a,b = viewport()
			local total = axis == "x" and a or b
			local size = total-span
			local best, point, distance = value,nil,7
			local function compare(target, offset)
				local v = target-offset
				local delta = math.abs(value-v)
				if v >= 0 and v <= span and delta < distance then
					best,point,distance = v,target,delta
				end
			end
			compare(total/2,size/2)
			compare(0,0)
			compare(total,size)
			for _,other in list do
				if not marked[other] and eligible(other) then
					local start = other[axis]
					local edge = start + total - other["d"..axis]
					compare(start,0)
					compare(edge,size)
					compare(start-8,size)
					compare(edge+8,0)
				end
			end
			guide.Visible = point ~= nil
			if point then guide.Position = axis == "x" and O(point,0) or O(0,point) end
			return point and best or math.round(value/8)*8
		end
		local function anchor(d,x,y,dx,dy)
			if dx>0 then d.x=math.clamp(x/dx,0,1) end
			if dy>0 then d.y=math.clamp(y/dy,0,1) end
		end
		-- The grid only supplies defaults. Selecting a card is not a layout change.
		local function individual(h)
			if not grouped(h) then
				local d=draft[h.id]
				if h.dock and global==0 and d.scale==h.default.scale and d.x==h.default.x and d.y==h.default.y then
					local fit=h.zoom.Scale/multiplier(h)
					-- A tiny viewport may fit a history below the manual size floor.
					-- Keep only this exception on drag, never its dock coordinates.
					if fit<0.55 then d.keepFit=true
					elseif fit<d.scale then d.scale=fit end
				end
				return d
			end
			local d=table.clone(layout(h))
			d.free,d.slot=true,true
			d.scale=math.clamp(h.zoom.Scale/multiplier(h),0.55,1.8)
			anchor(d,h.x,h.y,h.dx,h.dy)
			draft[h.id]=d
			return d
		end
		local function movement(h)
			local origins={}
			local left,top,right,bottom=-math.huge,-math.huge,math.huge,math.huge
			for item in marked do
				if layout(item).locked or item.fixed or not eligible(item) then continue end
				origins[item]={x=item.x,y=item.y}
				left,top=math.max(left,-item.x),math.max(top,-item.y)
				right,bottom=math.min(right,math.round(item.dx)-item.x),math.min(bottom,math.round(item.dy)-item.y)
			end
			local origin=origins[h]
			return function(dx,dy,magnet)
				if not origin then return end
				if magnet then
					dx=align(h,"x",h.dx,origin.x+dx,vertical)-origin.x
					dy=align(h,"y",h.dy,origin.y+dy,horizontal)-origin.y
				end
				-- Clamp once for the selection, preserving spacing at screen edges.
				dx=math.clamp(math.round(dx),left,right)
				dy=math.clamp(math.round(dy),top,bottom)
				for item,start in origins do
					local x,y=start.x+dx,start.y+dy
					if item.x==x and item.y==y then continue end
					anchor(individual(item),x,y,item.dx,item.dy)
					draw(item)
				end
			end
		end
		local function begin(h,pos,resize)
			if not draft or not eligible(h) or h.fixed then return end
			local ctrl=not resize and (input:IsKeyDown(Enum.KeyCode.LeftControl) or input:IsKeyDown(Enum.KeyCode.RightControl))
			if ctrl and marked[h] then
				for _,other in list do
					if other~=h and marked[other] then
						marked[h]=nil
						selectPanel(selected==h and other or selected,true)
						return
					end
				end
			end
			local keep=ctrl or marked[h]==true
			selectPanel(h,keep)
			if layout(h).locked then return end
			local move=not resize and movement(h)
			local x,y,scale=h.x,h.y,h.zoom.Scale
			local lengthSquared=h.width*h.width+h.height*h.height
			local moved=false
			if not ctrl and not resize and keep then
				w.afterDrag=function()
					if draft and not moved and selected==h then selectPanel(h) end
				end
			end
			return function(now)
				if not draft or selected~=h or layout(h).locked then return end
				local dx,dy=now.X-pos.X,now.Y-pos.Y
				if not moved and dx*dx+dy*dy<(resize and 1 or 9) then return end
				moved=true
				if not resize then move(dx,dy,snap) return end
				-- A grip always edits one panel, even in a multiple selection.
				local a,b=viewport()
				local delta=(dx*h.width+dy*h.height)/lengthSquared
				local factor=multiplier(h)
				local limit=math.min((a-x)/h.width,(b-y)/h.height)
				local d=individual(h)
				d.keepFit=nil
				d.scale=math.clamp(math.min(scale+delta,limit)/factor,0.55,1.8)
				local nextScale=math.min(d.scale*factor,a/h.width,b/h.height)
				anchor(d,x,y,a-h.width*nextScale,b-h.height*nextScale)
				draw(h)
			end
		end
		local function finish(save)
			if not draft then return end
			if save then saved = draft end
			table.clear(marked)
			draft,selected,w.editingHud,w.drag,w.afterDrag = nil,nil,nil,nil,nil
			mode=nil
			bar.Visible = false
			for obj,visible in hidden do
				if obj.Parent == w.gui then obj.Visible = visible end
			end
			table.clear(hidden)
			w:syncDecor()
			redraw()
			if save and w.onHudSave then
				local data=clone(saved)
				for id,v in loaded or {} do
					if type(id)=="string" and id:sub(1,11)=="boost.card." and not data[id] and type(v)=="table" then
						data[id]=table.clone(v)
						if not loaded[gridId] then data[id].free=true end
					end
				end
				w.onHudSave(data)
			end
		end
		local function toolbar()
			vertical = w:box(layer,0,0,1,1,nil,"Accent",0.25)
			horizontal = w:box(layer,0,0,1,1,nil,"Accent",0.25)
			vertical.Size,horizontal.Size = UDim2.new(0,1,1,0),UDim2.new(1,0,0,1)
			vertical.ZIndex,horizontal.ZIndex = 5,5
			bar=w:glass(layer,0,0,608,96,16,"Glass","Panel",0.015)
			barScale=make("UIScale",bar)
			bar.ZIndex,bar.Active=8,true
			bar.AnchorPoint=Vector2.new(0.5,0)
			local function action(p,text,x,y,width,fn,primary)
				return w:Action(p,text,x,y,width,fn,primary,34)
			end
			title=w:label(bar,"",16,8,246,34,"SectionTitle","Text")
			action(bar,"Next",264,8,70,function()
				local i=table.find(list,selected)
				repeat i=i%#list+1 until not list[i].fixed and eligible(list[i])
				selectPanel(list[i])
			end)
			local solo=action(bar,"Solo",340,8,90,function() selectPanel(selected) end)
			local hint=w:label(bar,"Ctrl + click",334,8,102,34,"Caption","Muted","Center")
			action(bar,"Cancel",436,8,80,function() finish(false) end)
			action(bar,"Save",522,8,76,function() finish(true) end,true)
			local function open(key)
				if mode==key then mode=nil else mode=key end
				redraw()
			end
			local size=action(bar,"Size",10,52,108,function() open("scale") end)
			local fill=action(bar,"Fill",124,52,104,function() open("opacity") end)
			lockLabel=action(bar,"Lock",234,52,78,function()
				local d=individual(selected)
				d.locked=not d.locked
				redraw()
			end)
			snapLabel=action(bar,"Snap on",318,52,94,function() snap=not snap redraw() end)
			action(bar,"Reset",418,52,74,function()
				draft[selected.id]=table.clone(selected.default)
				redraw()
			end)
			action(bar,"Reset all",498,52,100,function()
				draft[gridId]=table.clone(defaults)
				for _,h in list do draft[h.id]=table.clone(h.default) end
				redraw()
			end)
			local editors={}
			for _,spec in {{"scale",55,180,"Size"},{"opacity",0,100,"Fill"}} do
				local key,lo,hi,name=table.unpack(spec)
				local p=w:box(bar,0,96,608,44)
				local function get() return math.round(layout(selected)[key]*100) end
				local function set(value)
					if not draft or not selected then return end
					local d=layout(selected)
					if not d.locked and value and math.round(value)~=get() then
						local item=individual(selected)
						if key=="scale" then item.keepFit=nil end
						item[key]=math.clamp(math.round(value),lo,hi)/100
					end
					redraw()
				end
				w:label(p,name,16,0,64,34,"Body","Accent")
				action(p,"−",80,0,42,function() set(get()-1) end)
				local update=w:Slider(p,146,16,282,lo,hi,1,get,set)
				action(p,"+",452,0,42,function() set(get()+1) end)
				local bg=w:box(p,502,0,96,34,9,"Surface",0.08)
				local entry=w:label(bg,"",4,0,60,34,"Body","Text","Center",true)
				w:label(bg,"%",65,0,26,34,"Body","Muted")
				entry.ClearTextOnFocus=true
				entry.FocusLost:Connect(function()
					if draft and mode==key then set(tonumber(entry.Text:match("^%s*(%d+)%s*%%?%s*$"))) end
				end)
				editors[key]=function()
					p.Visible=mode==key
					if p.Visible then
						update(get())
						entry.TextEditable=not layout(selected).locked
						if not entry:IsFocused() then entry.Text=tostring(get()) end
					end
				end
			end
			refresh=function()
				local d=layout(selected)
				local count=0
				for _ in marked do count+=1 end
				title.Text=selected.name..(count>1 and "  (+"..(count-1)..")" or "")
				solo.Parent.Visible=count>1
				hint.Visible=count<=1
				size.Text="Size  "..math.round(d.scale*100).."%"
				fill.Text="Fill  "..math.round(d.opacity*100).."%"
				lockLabel.Text=d.locked and "Unlock" or "Lock"
				snapLabel.Text=snap and "Snap on" or "Snap off"
				bar.Size=O(608,mode and 144 or 96)
				for _,update in editors do update() end
			end
		end
		local function init()
			layer = w:box(w.gui,0,0,1,1)
			w.hudLayer = layer
			local shutdown = w.shutdown
			function w:shutdown()
				for _,h in list do
					if h.timeout then task.cancel(h.timeout) h.timeout = nil end
				end
				table.clear(hidden)
				self.onHudSave = nil
				if shutdown then shutdown(self) end
			end
			layer.Name,layer.Size,layer.ZIndex = "KartaHUD",UDim2.fromScale(1,1),6
			w:listen(w.gui.ChildAdded,suppress)
			w:listen(w.gui:GetPropertyChangedSignal("AbsoluteSize"),redraw)
			w:listen(input.InputEnded,function()
				if draft and not w.drag then vertical.Visible,horizontal.Visible = false,false end
			end)
			w:listen(input.InputBegan,function(key,handled)
				if not draft or key.UserInputType ~= Enum.UserInputType.Keyboard then return end
				local k = key.KeyCode.Name
				if input:GetFocusedTextBox() then return end
				if k == "Escape" then finish(false) return end
				if handled then return end
				local step = input:IsKeyDown(Enum.KeyCode.LeftShift) and 8 or 1
				local x = k == "Left" and -step or k == "Right" and step or 0
				local y = k == "Up" and -step or k == "Down" and step or 0
				if x~=0 or y~=0 then movement(selected)(x,y,false) end
			end)
		end
		function w:CreateOverlay(o)
			assert(not draft and type(o.Id)=="string" and not saved[o.Id],"Invalid or duplicate overlay")
			assert(o.Width>0 and o.Height>0,"Invalid overlay size")
			if not layer then init() end
			local h = {dock=o.DefaultPosition,card=o.Card,base=o.BaseScale,id=o.Id,name=o.Title or o.Id,width=o.Width,height=o.Height,fixed=o.Fixed==true,alert=o.Alert==true,visible=o.Visible==true}
			h.default = read(o.Layout,{x=0.5,y=0.5,scale=1,opacity=0.86})
			saved[h.id] = read(loaded and loaded[h.id],h.default)
			if h.card and loaded and loaded[h.id] and not loaded[gridId] then saved[h.id].free=true end
			local f = w:box(layer,0,0,h.width,h.height)
			f.Name,h.frame,h.zoom = h.id,f,make("UIScale",f)
			local surface = w:glass(f,0,0,h.width,h.height,14,"Glass","Panel",0.1)
			h.surface,h.edge = surface,surface:FindFirstChildOfClass("UIStroke")
			h.live = w:box(f,0,0,h.width,h.height)
			h.preview = w:box(f,0,0,h.width,h.height)
			h.live.ZIndex,h.preview.ZIndex = 2,2
			h.handle = w:box(f,0,0,h.width,h.height,14)
			h.handle.ZIndex = 3
			h.outline = make("UIStroke",h.handle,{Thickness=2})
			w:color(h.outline,"Color","Accent")
			local side=h.card and 23 or 30
			-- Small buff cards keep the label and timer readable beneath the corner grip.
			h.grip = w:box(f,h.width-side,h.height-side,side,side,math.floor(side*.33),"Active",0.05)
			h.grip.ZIndex = 4
			w:ResizeIcon(h.grip,h.card)
			function h:SetEditable(value)
				self.skip=not value
				if draft then draw(self) end
			end
			w:dragOn(h.handle,function(pos) return begin(h,pos,false) end)
			w:dragOn(h.grip,function(pos) return begin(h,pos,true) end)
			-- Content height is independent of the user's stored scale and anchor.
			function h:SetHeight(height)
				if draft or self.fixed or self.height==height then return end
				assert(height>=30 and height<math.huge,"Invalid panel height")
				self.height=height
				for _,frame in {self.frame,self.surface,self.preview,self.live,self.handle} do
					frame.Size=O(self.width,height)
				end
				self.grip.Position=O(self.width-side,height-side)
				draw(self)
			end
			function h:SetVisible(value)
				if self.timeout then
					task.cancel(self.timeout)
					self.timeout = nil
				end
				self.visible = value == true
				draw(self)
				if self.card then arrange() end
			end
			function h:ShowFor(seconds)
				local root=self.anchor or self
				if root.members then
					root.serial=(root.serial or 0)+1
					self.order=root.serial
				end
				if w.dead then return end
				self:SetVisible(true)
				enter(self.live)
				self.timeout = task.delay(number(seconds,3,0.1,120),function()
					self.timeout = nil
					if not w.dead then self:SetVisible(false) end
				end)
			end
			h.order=#list+1
			table.insert(list,h)
			draw(h)
			if o.Preview then o.Preview(h.preview) end
			return h
		end
		function w:LoadOverlayLayout(data,onSave)
			assert(not draft,"Close the position editor before loading")
			loaded=type(data)=="table" and data or nil
			saved[gridId]=read(loaded and loaded[gridId],defaults)
			self.onHudSave = onSave
			for _,h in list do
				if not h.fixed then
					saved[h.id]=read(loaded and loaded[h.id],h.default)
					if h.card and loaded and loaded[h.id] and not loaded[gridId] then saved[h.id].free=true end
				end
			end
			redraw()
		end
		function w:ConfigurePositions()
			if draft or self.dead then return false end
			for _,h in list do if eligible(h) and not h.fixed then selected = h break end end
			if not selected then return false end
			if self.FinishFold then self:FinishFold() end
			self:Close()
			self.drag,self.afterDrag = nil,nil
			draft,self.editingHud = clone(saved),true
			self:syncDecor()
			marked[selected]=true
			if not bar then toolbar() end
			for _,obj in self.gui:GetChildren() do suppress(obj) end
			bar.Visible = true
			redraw()
			for _,h in list do if h.alert then enter(h.preview) end end
			return true
		end
		function w:FinishPositions(save)
			finish(save == true)
		end
	end
end)()
local Widgets = (function()
	local O = UDim2.fromOffset
	return function(w, make, S)
		local reg = w.registry
		local UIS = game:GetService("UserInputService")
		function w:Watch(parent, id, fn)
			local off = reg:Subscribe(id, function(...)
				if parent.Parent and not w.dead then
					fn(...)
				end
			end)
			parent.Destroying:Once(off)
			fn(reg:Get(id))
			return off
		end
		function w:Scroll(parent, x, y, a, h, height)
			local s = w:box(parent, x, y, a, h, nil, nil, nil, "ScrollingFrame")
			s.ScrollBarThickness = 3
			s.ScrollBarImageTransparency = 0.38
			s.CanvasSize = O(0, height or h)
			s.ScrollingDirection = Enum.ScrollingDirection.Y
			w:color(s, "ScrollBarImageColor3", "Accent")
			return s
		end
		function w:Segments(parent,width,names,current,change)
			local rail=self:box(parent,0,0,width,36,12,"Panel",0.08)
			local step=(width-8)/#names
			local function x(i) return math.floor(4+(i-1)*step) end
			local size=math.floor(step)
			local pill=self:box(rail,x(table.find(names,current) or 1),4,size,28,11,"Active",0)
			for i,name in names do
				local label=self:label(rail,name,x(i),4,size,28,"Body","Text","Center")
				if size<100 then self:setTextSize(label,size<84 and 15 or 16,true) end
				if size<84 and label.TextSize then
					label.TextScaled=true
					make("UITextSizeConstraint",label,{MinTextSize=10,MaxTextSize=15})
				end
				self:button(rail,x(i),4,size,28,function()
					if name==current or change(name)==false then return end
					current=name
					if rail.Parent then self:animate(pill,{Position=UDim2.fromOffset(x(i),4)},"Glide") end
				end,12)
			end
		end
		function w:Action(p, name, x, y, a, fn, primary, h)
			h = h or 38
			local radius = math.min(13, math.floor(h * 0.34))
			local b = w:box(p, x, y, a, h, radius, primary and "Active" or "Surface", primary and 0.04 or 0.23)
			local rim = primary and w:rim(b, 0.62)
			local l = w:label(b, name, 4, 0, a - 8, h, "Body", primary and "Accent" or "Text", "Center")
			if primary then l.Font = Enum.Font.BuilderSansBold end
			local hit = w:button(b, 0, 0, a, h, fn, radius, true)
			w:feedback(hit, function(hot, down)
				w:animate(hit, { BackgroundTransparency = down and 0.82 or hot and 0.9 or 1 }, down and "Micro" or "Fast")
				if rim then w:animate(rim, { Transparency = hot and 0.28 or 0.62 }, "Fast") end
			end)
			return l
		end
		function w:Thumbnail(p, key, x, y, size, alt, tint)
			local l = w:label(p, alt or "—", x, y, size, size, "Caption", "Muted", "Center")
			local img = w:box(p, x, y, size, size, nil, nil, nil, "ImageLabel")
			img.ScaleType = Enum.ScaleType.Fit
			w.assets:Bind(img, key, l, tint, true)
			return img, l
		end
		-- Only one dismissing layer may exist. Its timer must never destroy
		-- a replacement dialog or interfere with the next focus session.
		local retiring,shade
		local function retire(layer,keepShade)
			if retiring==layer then
				retiring=nil
				layer:Destroy()
				if shade and not keepShade and not w.popup then
					shade:Destroy()
					shade=nil
				end
			end
		end
		function w:Close()
			if self.hideTip then self.hideTip() end
			local old = self.popup
			if not old then
				return
			end
			self.popup = nil
			if retiring then retire(retiring) end
			retiring=old
			if self.drag and self.drag.obj and self.drag.obj:IsDescendantOf(old) then
				self.drag,self.afterDrag=nil,nil
			end
			for obj, previous in pairs(self.modalPeers or {}) do
				if obj.Parent then obj.Interactable = previous end
			end
			self.modalPeers = nil
			old.Interactable = false
			old.Active = false
			if self.onDismiss then
				local f = self.onDismiss
				self.onDismiss = nil
				f()
			end
			-- The dismissal callback is allowed to open a replacement.
			if retiring~=old then return end
			local duration=w:duration("PanelOut")
			if duration==0 then retire(old) return end
			for _, obj in old:GetDescendants() do
				if w.running[obj] then
					w:cancel(obj)
				end
			end
			local dialog=old:FindFirstChild("Dialog")
			if dialog then
				local scale=dialog:FindFirstChild("DialogScale")
				if scale then w:animate(scale,{Scale=.978},"PanelOut") end
				w:animate(dialog,{Position=dialog.Position+O(0,10)},"PanelOut")
			end
			if shade then w:animate(shade,{BackgroundTransparency=1},"PanelOut") end
			w:animate(old, { GroupTransparency = 1 }, "PanelOut")
			task.delay(duration,retire,old)
		end
		function w:Overlay(width, height)
			w:Close()
			local switching=retiring~=nil
			if retiring then retire(retiring,true) end
			if w.toast then w.toast:Destroy() w.toast=nil end
			-- Cross-dialog switches share the backdrop. Only the foreground
			-- fades again, so the underlying screen never flashes between taps.
			if not shade then
				shade=w:box(w.root,0,0,w.W,w.H,34,"Panel",1)
				shade.Name="ModalShade"
				shade.ZIndex=29
			end
			shade.Size=O(w.W,w.H)
			w:animate(shade,{BackgroundTransparency=.37},"Normal")
			local layer = w:box(w.root, 0, 0, w.W, w.H, nil, nil, nil, "CanvasGroup")
			layer.GroupTransparency = 1
			layer.ZIndex = 30
			w.popup = layer
			layer.Active = true
			w.modalPeers = {}
			for _, child in ipairs(w.root:GetChildren()) do
				if child ~= layer and child:IsA("GuiObject") then
					w.modalPeers[child] = child.Interactable
					child.Interactable = false
				end
			end
			local x, y = (w.W - width) / 2, (w.H - height) / 2
			-- Never put a dismiss button under sliders or other controls inside the panel.
			local function outside(left, top, a, h)
				if a <= 0 or h <= 0 then return end
				local close = make("TextButton", layer, {
					Text = "", Position = O(left, top), Size = O(a, h),
					BackgroundTransparency = 1, AutoButtonColor = false, Selectable = false,
				})
				close.Activated:Connect(function()
					if w.popup == layer and not w.drag then w:Close() end
				end)
			end
			outside(0, 0, w.W, y)
			outside(0, y + height, w.W, y)
			outside(0, y, x, height)
			outside(x + width, y, x, height)
			local p = w:glass(layer, x, y, width, height, 22, "Glass", "Panel", 0)
			p.Name = "Dialog"
			p.AnchorPoint=Vector2.new(.5,.5)
			local target=O(w.W/2,w.H/2)
			local entrance=switching and "Glide" or "PanelIn"
			p.Position=target+O(0,switching and 7 or 16)
			local scale = make("UIScale",p,{Name="DialogScale",Scale=switching and .986 or .968})
			p.Active = true
			w:animate(layer, { GroupTransparency = 0 }, switching and "Normal" or "PanelFade")
			w:animate(scale,{Scale=1},entrance)
			w:animate(p, { Position = target }, entrance)
			return p
		end
		function w:Modal(o)
			local a = math.min(w.W - 32, 438)
			local msgWidth = a - 46
			local text = tostring(o.Message or "")
			local bounds = game:GetService("TextService"):GetTextSize(text,19,Enum.Font.BuilderSansMedium,Vector2.new(msgWidth-4,100000))
			local bodyH = math.max(54, math.ceil(bounds.Y*1.16)+6)
			local h = math.min(w.H-50,bodyH+132)
			local p = w:Overlay(a,h)
			w:label(p, o.Title, 20, 12, a-40, 37, "SectionTitle")
			local content = w:Scroll(p,20,53,a-40,h-128,bodyH)
			local msg = w:label(content,text,0,0,msgWidth,bodyH,"Body")
			msg.TextWrapped, msg.TextYAlignment = true,Enum.TextYAlignment.Top
			local width=(a-46)/2
			for j, caption in {o.Cancel or "Cancel",o.Confirm or "Apply"} do
				w:Action(p,caption,18+(j-1)*(width+10),h-56,width,function()
					w:Close()
					if o.Callback then o.Callback(j==2) end
				end,j==2,39)
			end
			return p
		end
		function w:Notify(title, detail)
			if w.toast then w.toast:Destroy() end
			title=tostring(title or "")
			if detail==nil then
				local head,body=title:match("^(.-) · (.+)$")
				title,detail=head or "Karta",body or title
			end
			local width=math.min(w.W-30,374)
			local x=(w.W-width)/2
			local panel=w:box(w.root,x,0,width,86,18,nil,nil,"CanvasGroup")
			panel.Name="Notification"
			panel.ZIndex=50
			w.toast=panel
			local card=w:box(panel,0,0,width,86,18,"White")
			card.Size=UDim2.fromScale(1,1)
			w:gradient(card,"Surface","Glass",16)
			w:rim(card,.54)
			local badge=w:box(panel,13,13,54,54,15,"Active")
			local sticker=w:box(badge,1,0,52,52,nil,nil,nil,"ImageLabel")
			sticker.Image="rbxassetid://15460479124"
			sticker.Rotation=-16
			w:animate(sticker,{Rotation=-5},"Spring")
			local textWidth=width-118
			local content=w:Scroll(panel,80,11,textWidth+6,53)
			local function line(text,top,role,color,size)
				local l=w:label(content,tostring(text),0,top,textWidth,24,role,color)
				w:setTextSize(l,size)
				l.TextWrapped=true
				l.TextTruncate=Enum.TextTruncate.None
				l.TextYAlignment=Enum.TextYAlignment.Top
				local bounds=game:GetService("TextService"):GetTextSize(l.Text,l.TextSize,l.Font,Vector2.new(textWidth-3,100000))
				local height=math.ceil(bounds.Y*l.LineHeight)+4
				l.Size=O(textWidth,height)
				return height
			end
			local header=line(title,0,"SectionTitle","Text",19)
			local total=header+line(detail,header+1,"Body","Text",16)+1
			local height=math.clamp(total+31,83,math.max(83,w.H-128))
			content.CanvasSize=O(0,total)
			content.Size=O(textWidth+6,height-30)
			content.ScrollingEnabled=total>height-30
			panel.Size=O(width,height)
			local rail=w:box(panel,80,height-13,width-99,3,2,"Inactive",.29)
			local bar=w:box(rail,0,0,width-99,3,2,"White")
			w:gradient(bar,"Accent","Secondary")
			local duration=math.clamp(4+(total-48)/22,4,14)
			local y=w.H-92-height
			panel.Position=O(x,y+17)
			panel.GroupTransparency=1
			w:animate(panel,{GroupTransparency=0,Position=O(x,y)},"Entrance")
			rail.Visible=w:duration("Fast")>0
			if rail.Visible then w:animate(bar,{Size=O(0,3)},duration,"Linear") end
			local dismissed=false
			local function dismiss()
				if dismissed or w.dead or w.toast~=panel or not panel.Parent then return end
				dismissed=true
				w:animate(panel,{GroupTransparency=1,Position=O(x,y+10)},"Exit")
				task.delay(w:duration("Exit"),function()
					if w.toast==panel then w.toast=nil end
					panel:Destroy()
				end)
			end
			w:icon(panel,"Close",width-26,15,13,"Muted")
			w:button(panel,width-34,6,30,30,dismiss,11)
			task.delay(duration,dismiss)
			return panel
		end
		function w:Choose(list, fn, title, search, command, observe, multiple)
			local a = math.min(w.W - 36, command and 540 or 410)
			search = search or multiple or #list > 9
			local top = search and 81 or 58
			local step = command and 57 or 47
			local h = math.min(w.H - 90, top + math.max(#list, 1) * step + 18)
			local p = w:Overlay(a, h)
			local field
			if search then
				local railWidth = a - (multiple and 110 or 30)
				if multiple then
					w:Action(p,"Done",a-88,20,72,function() w:Close() end,true,39)
				end
				local rail = w:box(p, 15, 16, railWidth, 47, 15, "Surface", 0.12)
				local outline = w:rim(rail, 0.88)
				w:icon(rail, "Search", 14, 14, 18)
				field = w:label(rail, "", 43, 0, railWidth - 55, 47, "ControlLabel", "Text", nil, true)
				field.PlaceholderText = title
				field.Focused:Connect(function() w:animate(outline, { Transparency = 0.47 }, "Fast") end)
				field.FocusLost:Connect(function() w:animate(outline, { Transparency = 0.88 }, "Fast") end)
			else
				w:label(p, title, 19, 10, a - 36, 39, "SectionTitle")
			end
			local sc = w:Scroll(p, 12, top, a - 24, h - top - 12)
			local first
			local start = 1
			local selections = {}
			local function draw()
				sc:ClearAllChildren()
				table.clear(selections)
				sc.CanvasPosition = Vector2.zero
				local n = 0
				first = nil
				local q = S.fold(field and field.Text or "")
				for i, row in list do
					if i < start then
						continue
					end
					local d = type(row) == "table" and row or { name = tostring(row) }
					if string.find(d.index or S.fold(d.name), q, 1, true) then
						local y = n * step
						n += 1
						local sticker = list == w.pages and w:isTabSticker(d.icon or d.name)
						local rowWidth = a - (command and 86 or 30)
						local marks = not command and (multiple or d.selected ~= nil or list == w.pages)
						local tint = marks and w:box(sc, 0, y + 2, rowWidth, step - 4, 11, "Accent", 1)
						if sticker then
							w:icon(sc, d.icon or d.name, 14, y + 11, 24)
						elseif d.image or d.slot then
							if d.crop then
								local image = w:Thumbnail(sc, d.image, 12, y + 8, 30, tostring(d.value or d.name):sub(1,1), d.tint)
								image.ScaleType = Enum.ScaleType.Crop
								local corner = Instance.new("UICorner")
								corner.CornerRadius = UDim.new(0, 5)
								corner.Parent = image
							elseif d.background then
								local tile = w:box(sc, 12, y + 8, 30, 30, 5)
								tile.BackgroundColor3 = d.background
								tile.BackgroundTransparency = 0
								if d.face then
									local face=w:box(tile,0,0,30,30,5,nil,nil,"ImageLabel")
									face.Image=d.face
									face.ImageColor3=d.tint or Color3.new(1,1,1)
								else
									w:Thumbnail(tile, d.image, 2, 2, 26, tostring(d.value or d.name):sub(1,1), d.tint)
								end
							else
								w:Thumbnail(sc, d.image, 9, y + 5, 35, tostring(d.value or d.name):sub(1,1), d.tint)
							end
						elseif d.icon then
							w:icon(sc, d.icon, 14, y + 11, 24)
						end
						local x = (sticker or d.image or d.slot or d.icon) and 56 or 12
						local endPad = d.grade and 46 or marks and 33 or 12
						local label = w:label(sc, d.name, x, y, rowWidth - x - endPad, command and 30 or step, "ControlLabel")
						if marks then
							local dot = w:box(sc, rowWidth - 17, y + step / 2, 9, 9, 5, "Accent")
							dot.AnchorPoint = Vector2.new(0.5, 0.5)
							local selected
							local function show(on, init)
								if selected == on then return end
								selected = on
								local t = init and 0 or "Switch"
								w:animate(tint, { BackgroundTransparency = on and 0.85 or 1 }, t)
								w:animate(dot, { BackgroundTransparency = on and 0 or 1, Size = on and O(9, 9) or O(4, 4) }, t)
							end
							selections[i] = show
							show(list == w.pages and w.tab == i or d.selected == true, true)
						end
						if command then
							w:label(sc, d.path, x, y + 26, a - x - 88, 25, "Caption")
							if not d.action then
								local pin
								pin = w:Action(sc, reg.pins[d.id] and "−" or "+", a - 78, y + 9, 39, function()
									reg:Pin(d.id, not reg.pins[d.id])
									pin.Text = reg.pins[d.id] and "−" or "+"
								end, false)
							end
						end
						local function pick()
							if multiple then
								local position = sc.CanvasPosition
								local updated = fn(list[i],i)
								if updated and w.popup == p.Parent and p.Parent then
									-- The settings bridge returns fresh rows even when only a marker changed.
									-- Keep image leases, focus and scroll intact for an unchanged catalogue.
									local same = #updated == #list
									if same then
										for index, item in updated do
											local old = list[index]
											if type(item) ~= "table" or type(old) ~= "table" or item.selected == nil
												or item.value ~= old.value or item.name ~= old.name or item.image ~= old.image
												or item.background ~= old.background or item.tint ~= old.tint or item.crop ~= old.crop then
												same = false
												break
											end
										end
									end
									list = updated
									if same then
										for index, show in selections do show(updated[index].selected == true) end
									else
										draw()
										sc.CanvasPosition = position
									end
								end
							else
								w:Close()
								fn(row, i)
							end
						end
						if not first then
							first = pick
						end
						local hit = w:button(sc, 0, y + 2, rowWidth, step - 4, pick, 11)
						if d.tip then
							w:Tooltip(hit, d.tip)
						elseif #tostring(d.name) * label.TextSize > label.Size.X.Offset then
							local size = game:GetService("TextService"):GetTextSize(label.Text, label.TextSize, label.Font, Vector2.new(4000, 60))
							if size.X > label.Size.X.Offset then w:Tooltip(hit, label.Text) end
						end
						if d.grade then
							w:label(sc, d.grade, rowWidth - 44, y, 38, step, "ControlLabel", function(t)
								return d.color or t.Accent
							end, "Center")
						end
						if n >= 60 then
							if i < #list then
								w:Action(sc, "More results", 5, n * step, a - 44, function()
									start = i + 1
									draw()
								end)
								n += 1
							end
							break
						end
					end
				end
				if n == 0 then
					w:EmptyState(sc, "No matches", 0, 0, a - 28)
				end
				sc.CanvasSize = O(0, math.max(1, n) * step)
			end
			draw()
			if observe then
				observe(function(newItems)
					if w.popup == p.Parent and p.Parent then
						list = newItems
						start = 1
						draw()
					end
				end)
			end
			if field then
				field:GetPropertyChangedSignal("Text"):Connect(function()
					start = 1
					draw()
				end)
				field.FocusLost:Connect(function(enter)
					if enter and first and p.Parent and p.Parent == w.popup then
						first()
					end
				end)
				field:CaptureFocus()
			end
			return field
		end
		function w:Jump(d)
			if not d.action then
				reg:Visit(d.id)
			end
			local v = w:Show(d.tab, d.section)
			local function focus()
				if w.dead or v ~= w.current then
					return
				end
				if v.reveal then
					v.reveal(d.id)
					if v ~= w.current then v = w.current task.defer(focus) return end
				end
				local node = v.rows[d.id]
				if not node then
					if v.pending then
						task.delay(0.04, focus)
					end
					return
				end
				local parent = node.Parent
				if parent:IsA("ScrollingFrame") then
					parent.CanvasPosition = Vector2.new(0, math.max(0, node.Position.Y.Offset - 16) * w.scale.Scale)
				end
				local flash = w:box(node, 0, 0, node.Size.X.Offset, node.Size.Y.Offset, 12, "Accent", 0.67)
				w:animate(flash, { BackgroundTransparency = 1 }, 0.75)
				task.delay(0.8, function()
					flash:Destroy()
				end)
			end
			task.defer(focus)
		end
		function w:CommandPalette()
			local list = {}
			local seen = {}
			local function add(d)
				if d and not d.hidden and not seen[d.id] and d.tab then
					seen[d.id] = true
					table.insert(list, d)
				end
			end
			for _, id in reg.recent do
				add(reg.defs[id])
			end
			for id in reg.pins do
				add(reg.defs[id])
			end
			for _, d in reg:Find("") do
				add(d)
			end
			for _, d in w.commands or {} do
				add(d)
			end
			return w:Choose(list, function(d)
				w:Jump(d)
			end, "Find a setting…", true, true)
		end
		function w:Slider(p, x, y, a, min, max, step, get, set, hitHeight)
			assert(max > min and step > 0)
			local rail = w:box(p, x, y, a, 6, 3, "Inactive", 0.18)
			local fill = w:box(rail, 0, 0, a, 6, 3, "White")
			w:gradient(fill, "Accent", "Secondary")
			local knob = w:box(rail, 0, 3, 18, 18, 9, "Accent")
			knob.AnchorPoint = Vector2.new(0.5, 0.5)
			w:rim(knob, 0.4)
			hitHeight = hitHeight or 42
			local target = w:box(rail, -6, 3 - hitHeight / 2, a + 12, hitHeight)
			local hover = false
			local function size(down)
				local d = math.min(hitHeight - 2, down and 22 or hover and 20 or 18)
				w:animate(knob, { Size = O(d, d) }, down and "Micro" or "Fast")
			end
			local function update(v)
				local q = math.clamp((v - min) / (max - min), 0, 1)
				fill.Size = UDim2.new(q, 0, 1, 0)
				knob.Position = UDim2.new(q, 0, 0.5, 0)
			end
			w:dragOn(target, function(start)
				local origin, extent = rail.AbsolutePosition.X, math.max(1, rail.AbsoluteSize.X)
				local function move(pos)
					local t = math.clamp((pos.X - origin) / extent, 0, 1)
					local v = math.clamp(min + math.round(t * (max - min) / step) * step, min, max)
					set(v)
					update(get())
				end
				size(true)
				move(start)
				return move
			end)
			target.InputEnded:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					size(false)
				end
			end)
			target.MouseEnter:Connect(function() hover = true size(w.drag and w.drag.obj == target) end)
			target.MouseLeave:Connect(function() hover = false size(false) end)
			update(get())
			return update
		end
		function w:Toggle(p, x, y, get, set, quiet)
			local base, render, feedback = w:switchTrack(p, x, y, 49, 26)
			render(get(), "initial")
			local pad = UIS.TouchEnabled and not quiet and 2 or 0
			local hit = w:button(base, -pad, -pad, 49 + 2 * pad, 26 + 2 * pad, function()
				set(not get())
				if base.Parent then render(get()) end
			end, 13, true)
			w:feedback(hit, feedback)
			return render
		end
		function w:Tooltip(obj, message)
			message = tostring(message)
			local ticket = 0
			local tip
			local function hide()
				ticket += 1
				if w.hideTip == hide then w.hideTip = nil end
				if tip then
					tip:Destroy()
					tip = nil
				end
			end
			obj.MouseLeave:Connect(hide)
			obj.Destroying:Once(hide)
			obj.MouseEnter:Connect(function()
				hide()
				if w.hideTip then w.hideTip() end
				w.hideTip = hide
				local stamp = ticket
				local page = w.current
				task.delay(0.36, function()
					if w.dead or not obj.Parent or ticket ~= stamp or w.current ~= page or w.popup and not obj:IsDescendantOf(w.popup) then
						return
					end
					local pos = (obj.AbsolutePosition - w.root.AbsolutePosition) / w.scale.Scale
					local maxWidth = math.min(340, w.W - 24)
					local fontSize = math.max(w.typography.Description[1], math.ceil(12 / w.scale.Scale))
					local bounds = game:GetService("TextService"):GetTextSize(
						message, fontSize, Enum.Font.BuilderSansMedium, Vector2.new(maxWidth - 28, 100000)
					)
					local width = math.clamp(math.ceil(bounds.X) + 28, 84, maxWidth)
					local height = math.clamp(math.ceil(bounds.Y * w.typography.Description[3]) + 19, 38, w.H - 12)
					local top = pos.Y - height - 7
					local side = top < 6 and 1 or -1
					if side == 1 then top = pos.Y + obj.AbsoluteSize.Y / w.scale.Scale + 7 end
					local left = math.clamp(pos.X + (obj.AbsoluteSize.X / w.scale.Scale - width) / 2, 12, w.W - 12 - width)
					top = math.clamp(top, 6, w.H - height - 6)
					tip = w:glass(
						w.root,
						left,
						top - side * 4,
						width,
						height,
						14,
						"Glass",
						"Panel",
						0
					)
					tip.ZIndex = 40
					tip.Active = false
					w:animate(tip, { Position = O(left, top) }, "Switch")
					local l = w:label(tip, message, 12, 0, width - 24, height, "Description", "Text")
					l.TextWrapped = true
					l.TextTransparency = 1
					w:animate(l, { TextTransparency = 0 }, "Fast")

				end)
			end)
		end
		function w:RowHover(b)
			b:SetAttribute("KartaRowHover",true)
			local corner = b:FindFirstChildOfClass("UICorner")
			local shade = self:box(b, 1, 1, 0, 0, corner and math.max(0, corner.CornerRadius.Offset - 1) or 9, "Accent", 1)
			shade.Size = UDim2.new(1, -2, 1, -2)
			shade.Active = false
			b.MouseEnter:Connect(function()
				if b.Interactable and (not w.popup or b:IsDescendantOf(w.popup)) then
					w:animate(shade, {BackgroundTransparency=0.935}, "Fast")
				end
			end)
			b.MouseLeave:Connect(function() w:animate(shade, {BackgroundTransparency=1}, "Fast") end)
		end
		function w:Setting(p, id, x, y, a, focus, rowHeight, inspect)
			local d = reg.defs[id]
			local h = rowHeight or (w.compact and 44 or 48)
			local stacked = d.kind == "S" and (inspect or h >= 72)
			local below = inspect and d.kind~="T" and d.kind~="S"
			local titleH = below and h-44 or stacked and h-31 or h
			local b = w:box(p, x, y, a, h)
			b.Name = id
			if not inspect then
				w:RowHover(b)
				w:box(b, 0, h - 1, a, 1, nil, "Muted", 0.84)
			end
			local function get()
				return reg:Get(id)
			end
			local function set(v)
				if d.commit then
					d.commit(v)
					return
				end
				local ok, msg = reg:Set(id, v, "user")
				if not ok then
					w:Notify(msg)
				end
			end
			local cut = below and 0 or stacked and (inspect and 87 or 53) or d.kind == "T" and 68 or math.min(a * 0.49, 218)
			local labelX = inspect and 0 or 5
			if d.image or d.icon then
				local alt = d.icon and "" or tostring(d.name):sub(1, 1)
				local tile
				if d.background then
					tile = w:box(b, 2, (titleH - 28) / 2, 28, 28, 5)
					tile.BackgroundColor3 = d.background
					tile.BackgroundTransparency = 0
				end
				if d.icon then
					local parent = tile or b
					w:icon(parent, d.icon, 2, tile and 2 or (titleH - 28) / 2, tile and 24 or 28, "Accent")
				end
				if d.image then
					if tile then
						w:Thumbnail(tile, d.image, 2, 2, 24, alt, d.tint)
					else
						w:Thumbnail(b, d.image, 2, (titleH - 28) / 2, 28, alt, d.tint)
					end
				end
				labelX = 36
			end
			local l = w:label(b, d.name, labelX, 0, a - cut - labelX - 5, titleH, inspect and "SectionTitle" or "ControlLabel", function(t)
				return reg:Enabled(id) and t.Text or t.Muted
			end)
			l.TextWrapped = true
			if not inspect and a<372 then w:setTextSize(l,16) end
			if focus then
				w:button(b, 0, 0, a - cut, stacked and h-31 or h, focus, 7, true)
			end
			local render
			if d.kind == "T" then
				render = w:Toggle(b, a - (inspect and 49 or 57), (h - 26) / 2, get, set, inspect)
			elseif d.kind == "S" then
				local value = w:label(b, "", inspect and a-84 or a-56, 0, inspect and 84 or 51, titleH, "Body", "Accent", "Right")
				local draw = w:Slider(b, stacked and 12 or a-cut+7, stacked and h-21 or h/2-3, stacked and a-24 or cut-75, d.min or 0, d.max or 100, d.step or 1, get, set, stacked and 29 or math.min(h,42))
				render = function(v)
					value.Text = tostring(v) .. (d.unit or "")
					draw(v)
				end
			elseif d.kind == "X" then
				local height = math.min(h - 10,38)
				local left,top,wide = below and 0 or a-cut, below and h-height or (h-height)/2, below and a or cut-5
				local box = w:box(b, left, top, wide, height, 11, "Surface", 0.39)
				local rim = w:rim(box, 0.9)
				local edit = w:label(b, "", left+10, top, wide-20, height, "Body", "Accent", below and "Left" or "Right", true)
				edit.PlaceholderText = "Enter value"
				local function display(v)
					return d.secret and v ~= "" and "••••••••" or tostring(v)
				end
				local before
				local placeholder = edit.PlaceholderText
				local cancelled = false
				edit.Focused:Connect(function()
					w:animate(rim, { Transparency = 0.32 }, "Fast")
					before = tostring(get())
					cancelled = false
					w.textEditing = edit
					w.textCancel = function()
						if not edit.Parent then return end
						cancelled = true
						edit.Text = display(before or get())
						edit:ReleaseFocus()
					end
					edit.PlaceholderText = d.secret and "Enter new value" or display(before)
					edit.Text = ""
				end)
				edit.FocusLost:Connect(function(enter)
					if box.Parent then w:animate(rim, { Transparency = 0.9 }, "Fast") end
					if edit.Parent and b.Parent and not w.dead and before then
						local cancel = cancelled or (not enter and (UIS:IsKeyDown(Enum.KeyCode.Escape) or edit.Text == ""))
						if enter or not cancel then
							set(edit.Text)
						end
						if cancel then
							w.textCancelGuard = os.clock()
						end
						before = nil
						edit.Text = display(get())
					end
					cancelled = false
					if w.textEditing == edit then
						w.textEditing = nil
						w.textCancel = nil
					end
					edit.PlaceholderText = placeholder
				end)
				render = function(v)
					if not edit:IsFocused() then
						edit.Text = display(v)
					end
				end
			else
				local name = w:Action(b, "", below and 0 or a-cut, below and h-38 or (h-34)/2, below and a or cut-5, function()
					if d.open then
						d.open(w)
						return
					end
					w:Choose(d.items, function(v)
						if d.kind == "M" then
							local selected = get()
							local j = table.find(selected, v)
							if j then
								table.remove(selected, j)
							else
								table.insert(selected, v)
							end
							set(selected)
						else
							set(v)
						end
					end, d.name, true)
				end, false, below and 38 or 34)
				render = function(v)
					if d.format then
						name.Text = d.format(v) .. "  ›"
						return
					end
					name.Text = (type(v) == "table" and (#v == 0 and "None" or table.concat(v, ", ")) or tostring(v))
						.. "   ›"
				end
			end
			if not inspect and (d.description or not l.TextFits or l.TextBounds.X > l.AbsoluteSize.X and l.AbsoluteSize.X > 0) then
				w:Tooltip(b, d.description or d.name)
			end
			w:Watch(b, id, function(value) render(value) end)
			for dep in d.depends or {} do
				w:Watch(b, dep, function()
					b.Interactable = reg:Enabled(id)
					l.TextColor3 = b.Interactable and w.colors.Text or w.colors.Muted
				end)
			end
			return b
		end
		function w:RuleGroup(v, ids, focus)
			local a = v.width
			local h = w.compact and 44 or 48
			if w.mobile and a < 400 then
				for _, id in ids do
					if reg.defs[id].kind=="S" then h=76 break end
				end
			end
			local panel = w:glass(v.host, 0, 0, a, v.height, 17, "Panel", "Panel", 0.16)
			local sc = w:Scroll(panel, 14, 7, a - 28, v.height - 14, h * #ids)
			local active = {}
			local function draw()
				if w.dead or v.disposed or w.current ~= (v.owner or v) then
					return
				end
				local from = math.max(1, math.floor(sc.CanvasPosition.Y / (h * w.scale.Scale)))
				local last = math.min(#ids, from + math.ceil(v.height / h) + 1)
				for i, b in active do
					if i < from or i > last then
						if b:FindFirstChildWhichIsA("TextBox") and b:FindFirstChildWhichIsA("TextBox"):IsFocused() then
							continue
						end
						active[i] = nil
						v.rows[ids[i]] = nil
						b:Destroy()
					end
				end
				for i = from, last do
					if not active[i] then
						local id = ids[i]
						local b = w:Setting(sc, id, 0, (i - 1) * h, a - 33, focus and function()
							focus(id)
						end, h)
						active[i] = b
						v.rows[id] = b
					end
				end
			end
			local view = v.owner or v
			view.reveal = function(id)
				local i = table.find(ids, id)
				if not i then
					return
				end
				sc.CanvasPosition = Vector2.new(0, math.max(0, (i - 1) * h - 8) * w.scale.Scale)
				draw()
			end
			sc:GetPropertyChangedSignal("CanvasPosition"):Connect(draw)
			v.resume = draw
			return sc
		end

		function w:SplitView(v, ratio)
			if w.mobile then
				return v, nil
			end
			local a = math.floor((v.width - 16) * (ratio or 0.6))
			local left = table.clone(v)
			left.owner = v
			left.width = a
			local right = w:glass(v.host, a + 16, 0, v.width - a - 16, v.height, 17, "Surface", "Glass", 0.26)
			return left, w:box(right, 0, 0, v.width - a - 16, v.height), v.width - a - 16
		end
		function w:EditorHost(title, build)
			local a = math.min(450, w.W - 32)
			local p = w:Overlay(a, 332)
			w:label(p, title, 20, 12, a - 40, 46, "SectionTitle")
			local draft = S.EditorSession.Open(reg)
			w.onDismiss = function()
				draft:Cancel()
			end
			local msg = w:label(p, "", 20, 226, a - 40, 32, "Description")
			build(p, draft, a)
			w:Action(p, "Cancel", 18, 272, 105, function()
				w:Close()
			end)
			w:Action(p, "Apply", a - 123, 272, 105, function()
				local ok, err = draft:Apply()
				if ok then
					w:Close()
				else
					msg.Text = err
				end
			end, true)
			return draft
		end
		function w:StatusIndicator(p, name, x, y, a, token)
			w:box(p, x, y + 11, 8, 8, 4, token or "Accent")
			return w:label(p, name, x + 18, y, a - 18, 30, "Description")
		end
		function w:InlineAlert(p, name, x, y, a)
			return w:StatusIndicator(p, name, x, y, a, "Secondary")
		end
		function w:EmptyState(p, name, x, y, a)
			return w:label(p, name or "No items", x, y, a, 50, "Body", "Muted", "Center")
		end
		function w:LoadingState(p, x, y, a)
			return w:EmptyState(p, "Loading…", x, y, a)
		end
		function w:StatCard(p, title, value, x, y, a)
			w:label(p, title, x, y, a, 23, "Description")
			return w:label(p, value, x, y + 23, a, 38, "NumericValue")
		end
		function w:ProgressCard(p, row, x, y, a, activate)
			local b = w:box(p, x, y, a, 80)
			local img, alt = w:Thumbnail(b, row.image, 3, 7, 60)
			local image = row.image
			local title = w:label(b, row.name, 77, 0, a - 147, 32, "ControlLabel")
			local detail = w:label(b, row.detail or "", 77, 30, a - 86, 25, "Description")
			local readout = w:label(b, "", a - 79, 0, 74, 32, "Body", "Accent", "Right")
			local track = w:box(b, 77, 65, a - 87, 5, 3, "Inactive", 0.18)
			local fill = w:box(track, 0, 0, 0, 5, 3, "White")
			w:gradient(fill, "Accent", "Secondary")
			local last
			local function update(v, status, name, desc, key)
				if name then
					title.Text = name
					detail.Text = desc or ""
					if key ~= image then
						image = key
						w.assets:Bind(img, key, alt, nil, true)
					end
				end
				local short, remaining = tostring(status or ""):match("^(%d+%%)%s+·%s+(.+)$")
				if remaining and desc then
					detail.Text = desc .. "   ·   " .. remaining
					status = short
				end
				local progress = if status then status elseif v ~= nil then tostring(math.round(v * 100)) .. "%" else "—"
				readout.Text = progress
				track.Visible = v ~= nil
				local q = math.clamp(v or 0, 0, 1)
				if q ~= last then
					w:animate(fill, { Size = UDim2.fromScale(q, 1) }, last and q >= last and "Normal" or 0)
					last = q
				end
			end
			update(row.value, row.status)
			if activate then
				w:button(b, 0, 0, a, 80, activate)
			end
			return update
		end
		function w:EntityCard(p, row, x, y, a, fn)
			local b = w:box(p, x, y, a, 79)
			w:Thumbnail(b, row.image, 4, 4, 69, row.alt)
			w:label(b, row.name, 87, 7, a - 96, 30, "SectionTitle")
			local detail = w:label(b, row.detail or row.rarity or "", 87, 37, a - 96, 29, "Description")
			if fn then
				w:button(b, 0, 0, a, 79, fn)
			end
			return detail
		end
		function w:EditableList(p, x, y, a, h, id)
			local list = w:Scroll(p, x, y, a, h)
			w:Watch(list, id, function(items)
				list:ClearAllChildren()
				local function save(candidate)
					local ok, err = reg:Set(id, candidate, "user")
					if not ok then
						w:Notify(err)
					end
					return ok
				end
				for i, s in items do
					local yy = (i - 1) * 47
					local field = w:label(list, s, 8, yy, a - 72, 42, "Body", "Text", nil, true)
					field.FocusLost:Connect(function()
						if field.Parent and s ~= field.Text then
							local candidate = table.clone(items)
							candidate[i] = field.Text
							if not save(candidate) and field.Parent then
								field.Text = s
							end
						end
					end)
					w:Action(list, "−", a - 54, yy, 43, function()
						local candidate = table.clone(items)
						table.remove(candidate, i)
						save(candidate)
					end)
				end
				w:Action(list, "Add", 0, #items * 47, 90, function()
					local candidate = table.clone(items)
					table.insert(candidate, "")
					save(candidate)
				end, true)
				list.CanvasSize = O(0, (#items + 1) * 47)
			end)
		end
		w.ProfilePicker = w.Choose
		w.SearchableDropdown = w.Choose
		w.ImageDropdown = w.Choose
	end
end)()
local Accents = (function()
	-- Ambient motion is scoped to the current view. No tween loops on cached cards.
	return function(w, make)
		local groups = {}
		local elapsed, clock = 0, 0
		local speed = math.pi * 2
		local function observe(node, draw)
			local group = w.popup or (w.current and w.current.frame)
			if not group or not node:IsDescendantOf(group) then group = node end
			local entries = groups[group]
			if not entries then
				entries = {}
				groups[group] = entries
			end
			entries[node] = draw
			node.Destroying:Once(function()
				entries[node] = nil
				if not next(entries) then groups[group] = nil end
			end)
			draw(clock, w:duration("Normal") == 0)
		end
		local frozen = false
		w:listen(game:GetService("RunService").Heartbeat, function(dt)
			if w.dead or w.minimized or w.editingHud or not next(groups) then return end
			elapsed += dt
			if elapsed < 1 / 48 then return end
			clock += elapsed
			elapsed = 0
			local still = w:duration("Normal") == 0
			if still and frozen then return end
			frozen = still
			for group, entries in groups do
				if still or group.Parent and group.Visible and (not w.popup or group == w.popup) then
					for node, draw in entries do
						if node.Parent then draw(clock, still) end
					end
				end
			end
		end)
		function w:Sparkle(parent, x, y, size, phase)
			-- Draw the silhouette locally. Some devices replace the Unicode four-point star with a square.
			local star = self:box(parent,x,y,size,size)
			star.Name = "Glint"
			star.AnchorPoint = Vector2.new(.5,.5)
			local core = self:box(star,0,0,0,0,nil,"White")
			core.AnchorPoint,core.Rotation = Vector2.new(.5,.5),45
			core.Position,core.Size=UDim2.fromScale(.5,.5),UDim2.fromScale(.38,.38)
			local shape = make("Path2D",star,{Thickness=1.5,Color3=Color3.new(1,1,1)})
			local points={}
			for _,pos in {{.5,0},{.59,.34},{.67,.42},{1,.5},{.67,.58},{.59,.66},{.5,1},{.41,.66},{.33,.58},{0,.5},{.33,.42},{.41,.34},{.5,0}} do
				table.insert(points,Path2DControlPoint.new(UDim2.fromScale(pos[1],pos[2])))
			end
			shape:SetControlPoints(points)
			local zoom = make("UIScale",star)
			observe(star, function(t, still)
				local wave = (t / 3.8 + (phase or 0)) % 1
				local a = still and .84 or math.sin(math.pi * math.min(wave * 1.26, 1)) ^ 2
				star.Visible = a>.065
				if not star.Visible then return end
				zoom.Scale = .18 + .88 * a
				star.Rotation = still and 0 or (wave - .4) * 55
			end)
			return star
		end
		-- Only the image rotates. Its wrapper is free to animate on pointer enter/exit.
		function w:FloatArt(image, angle, phase, amplitude)
			observe(image, function(t, still)
				image.Rotation = angle + (still and 0 or math.sin(speed * (t / 6.4 + phase)) * amplitude)
			end)
		end
		function w:Sheen(parent, width, height, radius)
			local sweep = self:box(parent,0,0,width,height,radius,"White",.8)
			local gradient = make("UIGradient", sweep, {
				Rotation = 23,
				Offset = Vector2.new(-1,0),
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0,1), NumberSequenceKeypoint.new(.33,1),
					NumberSequenceKeypoint.new(.51,.18), NumberSequenceKeypoint.new(.68,1),
					NumberSequenceKeypoint.new(1,1),
				}),
			})
			return function()
				if self:duration("Normal") == 0 then return end
				self:animate(gradient, { Offset=Vector2.new(-1,0) }, 0)
				self:animate(gradient, { Offset=Vector2.new(1,0) }, .65)
			end
		end
	end
end)()
local Festive = (function()
	-- Inset snow vertically and lights horizontally to clear the rounded corners.
	local center = Vector2.new(.5, .5)
	local interval = 1 / 24

	local function build(root, make, palette)
		local layer = make("Frame", root, {
			Name = "Festive", Size = UDim2.fromScale(1, 1), ZIndex = 0,
			ClipsDescendants = true, BackgroundTransparency = 1, Interactable = false,
		})
		local snow = make("Frame", layer, {
			Name = "Snow", Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 1, -80),
			ClipsDescendants = true, BackgroundTransparency = 1,
		})
		local function dot(parent, size, tint, alpha)
			local node = make("Frame", parent, {
				AnchorPoint = center, Position = UDim2.fromScale(.5, .5),
				Size = UDim2.fromOffset(size, size), BorderSizePixel = 0,
				BackgroundColor3 = tint, BackgroundTransparency = alpha,
			})
			make("UICorner", node, { CornerRadius = UDim.new(.5, 0) })
			return node
		end
		local lights, flakes = {}, {}
		for i = 0, 10 do
			local x = i / 10
			local halo = dot(layer, 13, palette.Accent, .91)
			halo.Position = UDim2.new(x, 48 * (1 - 2 * x), 0, 6 + 4 * math.sin(math.pi * x))
			local glow = dot(halo, 8, palette.Secondary, .8)
			lights[i + 1] = dot(glow, 4, i % 3 == 1 and palette.Text or palette.Secondary, .15)
		end
		for i = 1, 16 do
			local flake = dot(snow, 2 + i % 3, palette.Text, .65 + .04 * (i % 4))
			if i % 4 == 0 then
				for angle = 0, 120, 60 do
					make("Frame", flake, {
						AnchorPoint = center, Position = UDim2.fromScale(.5, .5),
						Size = UDim2.fromOffset(8, 1), Rotation = angle,
						BorderSizePixel = 0, BackgroundColor3 = palette.Text, BackgroundTransparency = .74,
					})
				end
			end
			flakes[i] = flake
		end
		local function draw(t)
			for i, flake in flakes do
				-- A few flakes stay in the margins of the glass workspace.
				local edge = i <= 4
				local x = edge and i % 2 or (i - 4.5) / 12
				local drift = math.sin(.65 * t + i * 2.4) * (edge and 4 or 9)
				local y = (i * .618 + t / (18 + i % 7 * 2)) % 1
				flake.Position = UDim2.new(x, drift + (edge and 10 * (1 - 2 * x) or 0), y, 0)
			end
			for i, light in lights do
				light.BackgroundTransparency = .22 + .15 * math.sin(t * 1.35 + i * 1.8)
			end
		end
		return layer, draw
	end

	return function(w, make, root)
		local container = root.Parent
		local layer, draw, heartbeat
		local elapsed = 0
		local function stop()
			if heartbeat then
				heartbeat:Disconnect()
				heartbeat = nil
			end
		end
		local function tickDecor(dt)
LPH_ATTRIBUTES(VM(NONE))

			elapsed += dt
			if elapsed < interval then return end
			elapsed %= interval
			-- Keep both windows in phase during handoff.
			draw(os.clock())
		end
		local function sync()
			if w.dead or not root.Parent or w.theme ~= "Festive" or w.appearance.Performance then
				stop()
				if layer then
					layer:Destroy()
					layer, draw = nil, nil
				end
				return
			end
			if w.minimized or w.editingHud or not w.gui.Enabled or not root.Visible
				or (container ~= w.gui and not container.Visible) then
				stop()
				if layer then layer.Visible = false end
				return
			end
			local fresh = not layer or not layer.Visible
			if not layer then layer, draw = build(root, make, w.themes.Palettes.Festive) end
			if fresh then layer.Visible = true end
			if w:duration("Normal") == 0 then
				if fresh or heartbeat then draw(0) end
				stop()
			elseif not heartbeat then
				draw(os.clock())
				elapsed = 0
				heartbeat = game:GetService("RunService").Heartbeat:Connect(tickDecor)
			end
		end
		w.syncDecor = sync
		w:listen(w.gui:GetPropertyChangedSignal("Enabled"), sync)
		w:listen(root:GetPropertyChangedSignal("Visible"), sync)
		if container ~= w.gui then w:listen(container:GetPropertyChangedSignal("Visible"), sync) end
		root.Destroying:Once(stop)
		w:bind(root, sync)
	end
end)()
local Home = (function()
	-- The four numbers and the stop switch use the same sources as the settings registry.
	local O = UDim2.fromOffset
	local mid = Vector2.new(.5,.5)
	local function ink(w, p, x, y, a, h, text, size, bold, color)
		local label = w:label(p,text,x,y,a,h,"Body",color or "Text")
		label.Font = bold and Enum.Font.BuilderSansBold or Enum.Font.BuilderSansMedium
		w:setTextSize(label,size,size<=15)
		return label
	end
	local function surface(w, parent, x,y,a,h,from,to)
		local box = w:box(parent,x,y,a,h,17,"White")
		local gradient = Instance.new("UIGradient")
		gradient.Rotation, gradient.Parent = 23,box
		w:bind(gradient,function(t)
			local left,right
			if from then
				local mix=w.theme=="Obsidian" and .35 or .06
				left=Color3.fromHex(from):Lerp(t.BackgroundEnd,mix)
				right=Color3.fromHex(to):Lerp(t.Secondary,mix)
			else
				left=t.Panel
				right=t.Surface:Lerp(t.Accent,.23)
			end
			gradient.Color=ColorSequence.new({
				ColorSequenceKeypoint.new(0,left),
				ColorSequenceKeypoint.new(.48,left:Lerp(right,.24)),
				ColorSequenceKeypoint.new(1,right),
			})
		end)
		return box,w:rim(box,.67)
	end
	local function art(w, parent, key, cx, cy, dim, angle, phase)
		local wrap=w:box(parent,cx,cy,dim,dim)
		wrap.AnchorPoint=mid
		local img=w:box(wrap,0,0,dim,dim,nil,nil,nil,"ImageLabel")
		img.ScaleType=Enum.ScaleType.Fit
		img.Image=w.assets.manifest[key] and w.assets.manifest[key].id or ""
		w:FloatArt(img,angle,phase,4.2)
		return wrap,img
	end
	local function route(w,pageName,name)
		for i,page in w.pages do
			if page.name==pageName then
				for j,section in page.sections do
					if section.name==name and not section.hidden then return i,j end
				end
				return i,1
			end
		end
	end
	return function(w,v,api,stats,data,stop)
		local narrow=v.width<610
		local small=w.low or narrow and v.height<400
		local gap=small and 8 or 12
		local width=v.width-2
		local height=v.height-2
		local panel=v.host
		if w.low then
			height=187
			panel.Size=O(v.width,height+2)
			panel.Parent.CanvasSize=O(0,height+2)
		end
		local heroH=w.low and 96 or narrow and (small and 121 or 155) or 142
		local cardH=math.floor((height-heroH)/(narrow and 2 or 1))-gap
		local cardW=narrow and width or math.floor((width-gap)/2)
		local hero=surface(w,panel,1,1,width,heroH)
		hero.Name="Session"
		local pad=narrow and 13 or 20
		local second=narrow and math.floor(width/2)+3 or math.floor(width*.254)
		local top=small and 3 or narrow and 9 or 14
		local div=small and 51 or narrow and 66 or 81
		local values={}
		local names={"Session honey","Honey per hour","Session","Server"}
		local extent=narrow and width-2*pad or second*2-2*pad
		w:box(hero,pad,div,extent,1,nil,"Muted",.73)
		for i=1,2 do
			local x=i==1 and pad or second
			local span=(i==1 and second-x or pad+extent-x)-3
			ink(w,hero,x,top,span,21,names[i],narrow and 15 or 17,false)
			values[i]=ink(w,hero,x,top+19,span,small and 29 or narrow and 35 or 45,"",small and 25 or narrow and 30 or 39,true)
			local dy=div+(small and 0 or 6)
			local col=narrow and 56 or 65
			ink(w,hero,x,dy,col,small and 27 or 34,names[i+2],15,false,"Muted")
			values[i+2]=ink(w,hero,x+col,dy,span-col,small and 27 or 34,"",narrow and 14 or 17,true)
		end
		local sx=narrow and pad or second*2+8
		local sa=narrow and width-pad*2 or math.min(232,width-sx-123)
		local sh=narrow and (small and 34 or 42) or small and 48 or 58
		local sy=narrow and heroH-sh-(small and 6 or 10) or math.floor((heroH-sh)/2)
		local r=math.min(18,math.floor(sh/2))
		local track=w:box(hero,sx,sy,sa,sh,r,"Panel")
		track.Name=stop.id
		v.rows[stop.id]=track
		local wash=w:box(track,0,0,sa,sh,r,"White",.88)
		w:gradient(wash,"Accent","Secondary",24)
		local border=w:rim(track,.43)
		local icon=sa>=209
		if icon then
			local glyph=w:box(track,14,(sh-20)/2,20,20)
			local pts={}
			for i=0,24 do
				local a=math.rad(-52+284*i/24)
				pts[i+1]=Path2DControlPoint.new(UDim2.fromScale(.5+.405*math.cos(a),.54+.405*math.sin(a)))
			end
			local arc=Instance.new("Path2D")
			arc.Thickness=2
			arc:SetControlPoints(pts)
			arc.Parent=glyph
			w:color(arc,"Color3","Accent")
			w:box(glyph,9,0,2,10,1,"Accent")
		end
		local inset=icon and 43 or 12
		ink(w,track,inset,0,sa-inset-64,sh,stop.name,sa>=224 and 17 or 15,true)
		local function get() return w.registry:Get(stop.id) end
		local function set(value)
			if stop.commit then return stop.commit(value) end
			local ok,reason=w.registry:Set(stop.id,value,"user")
			if not ok then w:Notify(reason) end
		end
		local _,render,hover=w:switchTrack(track,sa-62,(sh-28)/2,50,28)
		local hot,down=false,false
		local function paint(value,init)
			render(value,init)
			local speed=init and 0 or "Switch"
			w:animate(wash,{BackgroundTransparency=down and .58 or (value and .73 or .91)-(hot and .07 or 0)},speed)
			w:animate(border,{Transparency=hot and .15 or value and .27 or .49},speed)
		end
		paint(get(),"initial")
		w:Watch(track,stop.id,function(value) paint(value) end)
		local hit=w:button(track,0,0,sa,sh,function() set(not get()) paint(get()) end,r,true)
		w:feedback(hit,function(on,pressed)
			hot,down=on,pressed
			hover(on,pressed)
			paint(get())
		end)
		if not narrow then
			if not w.appearance.Performance then
				for i=0,8 do
					local curve=Instance.new("Path2D")
					curve.Thickness=1
					curve.Parent=hero
					local pts={}
					for j=0,29 do
						local k=j/29
						local x=width-178+(120-3*i)*k+7*i+math.sin(5.5*k)*19
						table.insert(pts,Path2DControlPoint.new(UDim2.fromScale(math.min(width-6,x)/width,1-k)))
					end
					curve:SetControlPoints(pts)
					w:bind(curve,function(c)
						curve.Color3=c.Surface:Lerp(c.Accent,.29+.012*i)
						curve.Visible=not w.appearance.Performance
					end)
				end
			end
			local drop=art(w,hero,"token/Honey",width-69,heroH/2,small and 76 or 104,11,.05)
			w:Sparkle(hero,width-108,heroH*.26,17,.29)
			w:Sparkle(hero,width-21,heroH*.68,12,.07)
			hero.MouseEnter:Connect(function() w:animate(drop,{Rotation=-10},"Expressive") end)
			hero.MouseLeave:Connect(function() w:animate(drop,{Rotation=0},"Normal") end)
		end
		local function widget(idx,title,action,from,to,key,extra,target)
			local x=(idx==1 or narrow) and 1 or cardW+gap+1
			local y=1+heroH+gap+((idx==2 and narrow) and cardH+gap or 0)
			local box,edge=surface(w,panel,x,y,cardW,cardH,from,to)
			box.Name=title
			local m=narrow and 14 or 19
			local dim=math.min(math.floor(cardH*.76),math.floor(cardW*.29),108)
			local cx=cardW-dim*.62-(idx==1 and 2 or 12)
			local cy=cardH/2
			if not w.appearance.Performance then
				for i=1,math.floor((cardH-8)/16) do
					local dots=ink(w,box,math.floor(cardW*.43)+i%2*6,5+(i-1)*16,math.floor(cardW*.57)-12,16,string.rep("·   ",13),14,true,"White")
					dots.TextTruncate=Enum.TextTruncate.None
					dots.TextTransparency=.84
					dots.ClipsDescendants=true
					w:bind(dots,function() dots.Visible=not w.appearance.Performance end)
				end
			end
			local cluster=w:box(box,cx,cy,dim,dim)
			cluster.AnchorPoint=mid
			local zoom=Instance.new("UIScale")
			zoom.Parent=cluster
			local _,picture=art(w,cluster,key,dim/2,dim/2,dim,idx==1 and -9 or 11,idx*.34)
			local chip,origin
			if extra then
				chip=art(w,cluster,extra,dim*.07,dim*.74,math.floor(dim*.44),-16,idx*.17)
				origin=chip.Position
			end
			w:Sparkle(box,cx-dim*.48,cy-dim*.32,15,idx*.23)
			w:Sparkle(box,cardW-18,cy+dim*.34,12,idx*.23+.48)
			local a=math.floor(cx-dim*.62)-m
			local hasTag=cardH>=111
			local labelTop=hasTag and 11 or math.floor((cardH-54)/2)
			ink(w,box,m,labelTop,a,28,title,narrow and 21 or 24,true,"White")
			local hint=ink(w,box,m,labelTop+29,a,22,"",narrow and 15 or 16,false,"White")
			local tag,arrow
			if hasTag then
				local tw=math.min(a,143)
				tag=w:box(box,m,cardH-44,tw,32,10,"White",.04)
				local tint=function() return Color3.fromHex(from) end
				ink(w,tag,14,0,tw-31,32,action,16,true,tint)
				arrow=ink(w,tag,tw-25,0,18,30,"›",22,true,tint)
			end
			local shine=w:Sheen(box,cardW,cardH,17)
			local function hover(on,pressed)
				w:animate(zoom,{Scale=pressed and .96 or on and 1.09 or 1},"Expressive")
				w:animate(cluster,{Rotation=on and (idx==1 and 8 or -9) or 0,Position=O(cx,cy-(on and 3 or 0))},"Expressive")
				if chip then w:animate(chip,{Position=origin+O(on and -3 or 0,on and 3 or 0)},"Normal") end
				w:animate(edge,{Transparency=on and .21 or .67},"Normal")
				if arrow then w:animate(arrow,{Position=O(tag.Size.X.Offset-(on and 20 or 25),0)},"Normal") end
				if on then shine() end
			end
			local btn=w:button(box,0,0,cardW,cardH,target,17,true)
			btn.Name="Open"
			w:feedback(btn,hover)
			return hint,picture
		end
		local planter,pot=widget(1,"Planters","View timers","502052","DF4089","planter/Petal Planter",nil,function()
			w:Show(route(w,"Planters","Planter Timers"))
		end)
		local helper=widget(2,"Boost Helper","Open helper","25265C","675DFF","item/Super Smoothie","token/Star Treat",function()
			w:Show(route(w,"Misc","Boost Helper"))
		end)
		local function sync()
			for i,label in values do label.Text=tostring(stats.stats[i].value.Text) end
			local lead,count=nil,0
			for _,c in data.cards do
				if c.track.Visible then
					count+=1
					if not lead or c.fill.Size.X.Scale>lead.fill.Size.X.Scale then lead=c end
				end
			end
			local kind=lead and w.assets.manifest["planter/"..tostring(lead.title.Text)] or w.assets.manifest["planter/Petal Planter"]
			pot.Image=kind and kind.id or ""
			local summary=lead and (lead.remaining or ""):gsub(" left$","") or ""
			planter.Text=lead and (count.." active"..(summary~="" and "  ·  "..summary or "")) or "No active planters"
			local prefs=api.env.store and api.env.store.prefs
			local cfg=prefs and prefs.boostHelperV1 or {}
			local preset=({"Red","Blue","White"})[cfg.preset or 1] or "Red"
			helper.Text=preset.." hive  ·  "..(cfg.enabled and "Active" or "Off")
		end
		v.refreshName,v.refreshPeriod="Overview",.5
		v.refreshLocal,v.resume=sync,sync
		sync()
	end
end)()
local Collections = (function()
	local O = UDim2.fromOffset
	return function(w)
		function w:GridSelector(p, x, y, a, h, model, cols, rows, fn)
			local gap = 6
			local size = math.floor(
				math.min(
					62,
					(a - gap * (cols - 1) - 8) / cols,
					math.max(w.mobile and 48 or 52, (h - gap * (rows - 1)) / rows)
				)
			)
			local stride = size + gap
			local sc = w:Scroll(p, x, y, a, h, rows * stride)
			local nodes = {}
			local function draw(init)
				for id, n in nodes do
					local on = model.selection[id] == true
					local focus = model.focus == id
					if n.on ~= on or n.focus ~= focus then
						n.on, n.focus = on, focus
						local duration = init == true and 0 or "Switch"
						w:animate(n.rim, { Transparency = focus and 0 or 0.86, Thickness = focus and 2 or 1 }, duration)
						w:animate(n.base, { BackgroundTransparency = on and 0.02 or 0.6 }, duration)
						w:animate(n.mark, { BackgroundTransparency = on and 0 or 1, Size = O(on and 13 or 4, 4) }, duration)
					end
				end
			end
			for row = 1, rows do
				for col = 1, cols do
					local id = col .. "," .. (rows - row + 1)
					local item = model.source.map[id]
					local b = w:box(
						sc,
						math.floor((a - cols * stride + gap) / 2) + (col - 1) * stride + 1,
						3 + (row - 1) * stride,
						size,
						size,
						10,
						"Active",
						0.6
					)
					b.Name = id
					local mark = w:box(b, 3, size - 7, 13, 4, 2, "Accent")
					mark.BackgroundTransparency = 1
					mark.ZIndex = 4
					nodes[id] = { base = b, rim = w:rim(b), mark = mark }
					if item and not item.empty then
						w:Thumbnail(b, item.image, 1, 1, size - 2, item.alt)
						if item.level then
							local tag = w:box(b, size - 21, size - 20, 21, 16, 6, "Panel", 0.05)
							w:label(tag, tostring(item.level), 0, 0, 21, 16, "Caption", "Text", "Center")
						end
						if item.gifted then
							local d = w:box(b, 3, 3, 7, 7, 2, "Secondary")
							d.Rotation = 45
						end
						if item.mutation then
							w:box(b, size - 9, 3, 6, 6, 3, "Text")
						end
						w:button(b, 0, 0, size, size, function()
							model:Focus(id)
							draw()
							if fn then
								fn(item, draw)
							end
						end, 10)
					end
				end
			end
			draw(true)
			local off = model.source:Subscribe(function(id)
				if sc.Parent then
					sc:Destroy()
					w:GridSelector(p, x, y, a, h, model, cols, rows, fn)
				end
			end)
			sc.Destroying:Once(off)
			return sc, draw
		end
		function w:Collection(p, x, y, a, h, model, options)
			local cols = options.columns
			local stride = cols and (w.compact and 44 or 52) or 92
			local count = cols and 1 or math.max(1, math.floor((a - 5) / stride))
			local span = math.floor((a - 5) / count)
			local top = cols and 87 or 51
			local panel = w:box(p, x, y, a, h)
			local rail = w:box(panel, 0, 0, a - 165, 38, 13, "Panel", 0.22)
			w:icon(rail, "Search", 11, 10, 17, "Muted")
			local search = w:label(rail, model.query, 36, 0, a - 210, 38, "Body", "Text", nil, true)
			local outline = w:rim(rail, 0.89)
			search.Focused:Connect(function() w:animate(outline, { Transparency = 0.47 }, "Fast") end)
			search.FocusLost:Connect(function() w:animate(outline, { Transparency = 0.89 }, "Fast") end)
			search.PlaceholderText = "Search"
			local sc = w:Scroll(panel, 0, top, a, h - top)
			local list, pool = {}, {}
			local render, refresh
			local function sort(key)
				model.desc = model.sort == key and not model.desc
				model.sort = key
				refresh()
			end
			if cols then
				for _, c in cols do
					local cx = 1 + math.floor((span - 5) * c.x)
					local width = math.floor((span - 5) * c.w)
					w:label(panel, c.title, cx + 5, 43, width - 10, 39, "Description", nil, c.align)
					w:button(panel, cx, 43, width, 39, function()
						sort(c.key)
					end)
				end
			else
				w:Action(panel, "A–Z", a - 66, 0, 65, function()
					sort("name")
				end)
			end
			local filter = w:Action(panel, options.filterName or "Selected", a - 156, 0, cols and 155 or 84, function()
				model.filter = not model.filter and (options.filter or function(_, on)
					return on
				end) or nil
				refresh()
			end)
			local empty = w:EmptyState(panel, "No matches", 0, top, a)
			local function makeSlot()
				local b = w:box(sc, 0, 0, span - 5, stride - 5, 13, "Surface", 0.85)
				local u = { base = b, labels = {}, rim = w:rim(b, 0.95) }
				if not cols then
					u.image, u.placeholder = w:Thumbnail(b, nil, math.floor((span - 75) / 2), 7, 70)
					u.mark = w:box(b, span - 17, 12, 10, 10, 5, "Accent")
					u.mark.AnchorPoint = Vector2.new(0.5, 0.5)
					w:button(b, 0, 0, span - 5, stride - 5, function()
						if u.id then
							model:Focus(u.id)
							render(true)
							if options.focus then
								options.focus(model.source.map[u.id], refresh)
							end
						end
					end)
				else
					for j, c in cols do
						local x0 = math.floor((span - 5) * c.x)
						local wide = math.floor((span - 5) * c.w)
						local pad = c.image and 48 or 5
						if c.image then
							u.image, u.placeholder = w:Thumbnail(b, nil, x0 + 4, 2, stride - 10)
						end
						local l = w:label(
							b,
							"",
							x0 + pad,
							0,
							math.max(1, wide - pad - 6),
							stride - 5,
							"Body",
							c.edit and "Accent" or "Text",
							c.align,
							c.edit ~= nil
						)
						u.labels[j] = l
						if c.edit then
							l.Focused:Connect(function()
								u.editing = u.id
								model:Focus(u.id)
							end)
							l.FocusLost:Connect(function()
								local id = u.editing
								u.editing = nil
								if id and b.Parent and model.source.map[id] then
									c.edit(model.source.map[id], l.Text)
									refresh()
								end
							end)
						else
							w:button(b, x0, 0, wide, stride - 5, function()
								model:Focus(u.id)
								render(true)
								if options.focus then
									options.focus(model.source.map[u.id], refresh)
								end
							end)
						end
					end
				end
				table.insert(pool, u)
				return u
			end
			render = function(force)
				local first = math.max(0, math.floor(sc.CanvasPosition.Y / (stride * w.scale.Scale)) - 1) * count
				for i = 1, (math.ceil((h - top) / stride) + 3) * count do
					local index = first + i
					local item = list[index]
					local u = pool[i]
					if u and u.editing and (not item or u.editing ~= item.id) then
						for _, l in u.labels do
							if l:IsA("TextBox") then
								l:ReleaseFocus()
							end
						end
					end
					if u and u.editing then
						continue
					end
					if not item then
						if u then
							u.base.Visible = false
							u.id = nil
							if u.image and w.assets.owners[u.image] then
								w.assets.owners[u.image]()
							end
						end
						continue
					end
					u = u or makeSlot()
					if force or u.id ~= item.id then
						local same = u.id == item.id
						u.id = item.id
						u.base.Visible = true
						u.base.Position = O((index - 1) % count * span + 1, math.floor((index - 1) / count) * stride + 1)
						local t = same and "Fast" or 0
						w:animate(u.rim, { Transparency = model.focus == item.id and 0 or 0.95 }, t)
						w:animate(u.base, { BackgroundTransparency = model.selection[item.id] and 0.15 or (cols and 0.8 or 0.48) }, t)
						if u.mark then
							local selected = model.selection[item.id] == true
							w:animate(u.mark, {
								BackgroundTransparency = selected and 0 or 1,
								Size = selected and O(10, 10) or O(4, 4),
							}, t)
						end
						if u.image and (u.key ~= item.image or not w.assets.owners[u.image]) then
							u.key = item.image
							u.placeholder.Text = item.alt or "—"
							w.assets:Bind(u.image, u.key, u.placeholder, nil, true)
						end
						for j, l in u.labels do
							local c = cols[j]
							l.Text = tostring(c.format and c.format(item) or item[c.key] or "")
						end
					end
				end
			end
			refresh = function()
				list = model:Rows()
				empty.Visible = #list == 0
				filter.TextColor3 = model.filter and w.colors.Accent or w.colors.Text
				sc.CanvasSize = O(0, math.ceil(#list / count) * stride + 3)
				render(true)
			end
			search:GetPropertyChangedSignal("Text"):Connect(function()
				model.query = search.Text
				sc.CanvasPosition = Vector2.zero
				refresh()
			end)
			sc:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
				render(false)
			end)
			local off = model.source:Subscribe(function(id)
				if panel.Parent then
					if id and not model.filter and not model.sort and model.query == "" then
						render(true)
					else
						refresh()
					end
				end
			end)
			panel.Destroying:Once(off)
			refresh()
			return sc, refresh
		end
		function w:DataTable(p, x, y, a, h, m, o)
			assert(o.columns)
			return self:Collection(p, x, y, a, h, m, o)
		end
		function w:ImageGrid(p, x, y, a, h, m, o)
			return self:Collection(p, x, y, a, h, m, o or {})
		end
	end
end)()
local Source, Model = (function()
	return function(S)
		local Source = {}
		Source.__index = Source
		function Source.new(rows)
			local self = setmetatable({ listeners = {}, revision = 0 }, Source)
			self:Replace(rows or {})
			return self
		end
		function Source:emit(id)
			self.revision += 1
			for _, fn in table.clone(self.listeners) do
				fn(id, self.revision)
			end
		end
		function Source:Replace(rows)
			local map, order = {}, {}
			for _, row in rows do
				assert(row.id and not map[row.id], "Duplicate entity")
				map[row.id] = S.copy(row)
				table.insert(order, row.id)
			end
			self.map = map
			self.order = order
			self:emit()
		end
		function Source:Update(id, patch)
			assert(self.map[id] and not patch.id)
			for k, v in patch do
				self.map[id][k] = S.copy(v)
			end
			self:emit(id)
		end
		function Source:Subscribe(fn)
			local token = {}
			self.listeners[token] = fn
			return function()
				self.listeners[token] = nil
			end
		end
		function Source:Destroy()
			table.clear(self.listeners)
		end
		local Model = {}
		Model.__index = Model
		function Model.new(source, multi)
			return setmetatable({ source = source, multi = multi, selection = {}, query = "" }, Model)
		end
		function Model:Focus(id)
			self.focus = id
		end
		function Model:Select(id)
			assert(self.source.map[id])
			local on = not self.selection[id]
			if not self.multi then
				self.selection = {}
			end
			self.selection[id] = on or nil
		end
		function Model:Rows()
			local list = {}
			local q = S.fold(self.query)
			for _, id in self.source.order do
				local row = self.source.map[id]
				if
					(q == "" or string.find(S.fold(row.name or id), q, 1, true))
					and (not self.filter or self.filter(row, self.selection[id]))
				then
					table.insert(list, row)
				end
			end
			if self.sort then
				table.sort(list, function(a, b)
					local x, y = a[self.sort], b[self.sort]
					if x == y then
						return tostring(a.id) < tostring(b.id)
					end
					if x == nil then
						return false
					elseif y == nil then
						return true
					end
					if self.desc then
						return x > y
					else
						return x < y
					end
				end)
			end
			return list
		end
		return Source, Model
	end
end)()(S)
local KartaUI = {
	SettingsRegistry = S.Registry,
	EditorSession = S.EditorSession,
	CollectionModel = Model,
	EntitySource = Source,
	AssetProvider = Assets,
	Compatibility = (function()
	return function(S)
		local function array(map)
			local a = {}
			for k, v in map do
				if v then
					table.insert(a, k)
				end
			end
			table.sort(a)
			return a
		end
		return function(w, config)
			local api = {}
			function api.Export()
				return S.copy(config)
			end
			function api.AddTab(name, _, two)
				local tab = w:AddTab({ Name = name, Layout = two and "Double" or "Single" })
				local columns = {}
				local t = {
					Node = tab,
					Select = function()
						tab:Select()
					end,
				}
				function t.AddFolder(title, right)
					local i = right and two and 2 or 1
					columns[i] = columns[i] or tab:AddSection({ Name = "", Column = i })
					local g = columns[i]:AddGroup({ Name = title })
					local f = {
						Node = g,
						Toggle = function(v)
							if v == nil then
								v = not g.collapsed
							end
							g:SetCollapsed(v)
						end,
						SetVisible = function(v)
							g:SetVisible(v)
						end,
					}
					local function control(kind, label, cb, src, key, opts, extra)
						local cfg = if type(src) == "string" then config[src] else src
						local o = extra or {}
						o.Name = label
						o.Tooltip = opts and opts.Tooltip
						if cfg and key and cfg[key] ~= nil then
							o.Default = S.copy(cfg[key])
						end
						local multi = kind == "MultiDropdown"
						if multi and type(o.Default) == "table" then
							o.Default = array(o.Default)
						end
						local function changed(v)
							if multi then
								local map = {}
								for _, k in v do
									map[k] = true
								end
								v = map
							end
							if cfg and key then
								cfg[key] = S.copy(v)
							end
							if cb then
								cb(v)
							end
						end
						o.Callback = changed
						local n = g["Add" .. kind](g, o)
						local h = {
							Node = n,
							Get = function()
								return n:Get()
							end,
							SetTitle = function(s)
								n:SetText(s)
							end,
							SetVisible = function(v)
								n:SetVisible(v)
							end,
							Destroy = function()
								n:Destroy()
							end,
						}
						function h.Set(v, silent)
							if multi and type(v) == "table" and #v == 0 then
								v = array(v)
							end
							n:Set(v, silent)
						end
						function h.Sync()
							if cfg then
								h.Set(cfg[key], true)
							end
						end
						if n.items then
							function h.Add(v)
								local a = table.clone(n.items)
								if not table.find(a, v) then
									table.insert(a, v)
									n:SetItems(a)
								end
							end
							function h.Remove(v)
								local a = table.clone(n.items)
								local pos = table.find(a, v)
								if pos then
									table.remove(a, pos)
									n:SetItems(a)
								end
							end
							function h.Toggle()
								if w.popupOwner == n then
									w:closePopup()
								else
									n:Open()
								end
							end
						end
						return h
					end
					function f.AddSwitch(label, cb, src, key, o)
						return control("Toggle", label, cb, src, key, o)
					end
					function f.AddSlider(label, cb, low, high, src, key, o)
						return control(
							"Slider",
							label,
							cb,
							src,
							key,
							o,
							{ Min = low, Max = high, Increment = o and o.Decimal and 0.1 or 1 }
						)
					end
					function f.AddDropdown(label, items, keyed, cb, src, key, o)
						local list = {}
						for k, v in items or {} do
							table.insert(list, keyed and k or v)
						end
						if keyed then
							table.sort(list)
						end
						return control(
							o and o.Multiple and "MultiDropdown" or "Dropdown",
							label,
							cb,
							src,
							key,
							o,
							{ Items = list }
						)
					end
					function f.AddLabel(label)
						return g:AddLabel({ Name = label }).label
					end
					function f.AddButton(label, cb)
						g:AddButton({ Name = label, Callback = cb })
					end
					function f.AddTextBox(label, cb, value, _, o)
						return control(
							o and o.Number and "NumberInput" or "TextBox",
							label,
							cb,
							nil,
							nil,
							o,
							{ Default = value }
						)
					end
					return f
				end
				return t
			end
			return api
		end
	end
end)()(S),
}
local function attachGuiDestroy(w, gui)
	gui.Destroying:Once(function()
		w.guiDestroying = true
		if not w.dead then
			w:Destroy()
		end
	end)
end
function KartaUI:CreateApp(o)
	local make = Core.make
	local w = Core.new(Themes, o, Motion)
	w.density = o.Density or "Auto"
	w.registry = o.Registry or S.Registry.new()
	w.assets = o.Assets or Assets.new({})
	w.gui = o.ScreenGui
		or make("ScreenGui", o.Parent or game.Players.LocalPlayer:WaitForChild("PlayerGui"), {
			Name = "KartaUI",
			ScreenInsets = Enum.ScreenInsets.None,
			ResetOnSpawn = false,
			DisplayOrder = 90,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		})
	attachGuiDestroy(w, w.gui)
	function w:shutdown()
		if w.onDismiss then
			w.onDismiss()
		end
		if o.Cleanup then
			o.Cleanup()
		end
		if not o.Registry then
			w.registry:Destroy()
		end
		if not o.Assets then
			w.assets:Destroy()
		end
		table.clear(w.cache)
		w.current = nil
	end
	GlassMaterial(w, make, o)
	Icons(w, make)
	Typography(w)
	Widgets(w, make, S)
	Appearance(w, make)
	Accents(w, make)
	w.SessionHome = Home
	Collections(w)
	Workspace(w, make, o, WindowFold)
	Festive(w, make, w.root)
	Hud(w, make)
	return w
end
function KartaUI:RegisterTheme(name: string, palette)
	Themes.register(name, palette)
end
function KartaUI:CreateWindow(options)
	options = options or {}
	local make = Core.make
	local w = Core.new(Themes, options, Motion)
	GlassMaterial(w, make, options)
	Icons(w, make)
	local Node = Layout(w, make)
	local row = Controls(w, make, Node)
	Overlays(w, make, Node)
	Appearance(w, make, Node, row)
	local gui = make("ScreenGui", options.Parent or game.Players.LocalPlayer:WaitForChild("PlayerGui"), {
		Name = "KartaUI",
		DisplayOrder = 90,
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.None,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	w.gui = gui
	attachGuiDestroy(w, gui)
	local root = w:glass(gui, 0, 0, 720, 510, 40, "Background", "BackgroundEnd", 0, true)
	root.Name = "Window"
	w.root = root
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	w.scale = make("UIScale", root)
	local delta = Vector2.zero
	function w:resize()
		local size = gui.AbsoluteSize
		local preferred = options.Size or Vector2.new(720, 510)
		local scale = math.max(
			0.1,
			math.min(
				(size.X - 18) / 720,
				(size.Y - 18) / 510,
				math.clamp(math.min(preferred.X / 720, preferred.Y / 510) * self.appearance.Scale, 0.45, 2)
			)
		)
		self.scale.Scale = scale
		self:setTextScale(scale)
		local x = math.max(0, (size.X - 720 * scale) / 2)
		local y = math.max(0, (size.Y - 510 * scale) / 2)
		delta = Vector2.new(math.clamp(delta.X, -x, x), math.clamp(delta.Y, -y, y))
		root.Position = UDim2.new(0.5, delta.X, 0.5, delta.Y)
	end
	w:listen(gui:GetPropertyChangedSignal("AbsoluteSize"), function()
		w:resize()
	end)
	w:resize()
	local contours = w:box(root, 0, 0, 720, 510)
	contours.ZIndex = 0
	w:contours(contours)
	Festive(w, make, root)
	local header = w:glass(root, 38, 24, 644, 65, 21, "Glass", "Glass", 0.055)
	header.Name = "Header"
	local title = w:text(header, options.Title or "KARTA", 21, 0, 315, 65, 24, "Text", true)
	title.Font = Enum.Font.BuilderSansExtraBold
	local handle = w:box(header, 0, 0, 385, 65)
	w:dragOn(handle, function(start)
		local initial = delta
		return function(pos)
			delta = initial + Vector2.new(pos.X - start.X, pos.Y - start.Y)
			w:resize()
		end
	end)
	local search = w:box(header, 392, 18, 139, 29, 15, "Surface", 0.44)
	w:rim(search)
	w:icon(search, "Search", 10, 7, 15, "Muted")
	w.search = w:text(search, "", 31, 0, 101, 29, 11, "Text", false, nil, true)
	w.search.PlaceholderText = "Find a setting..."
	Search(w, w.search)
	w.body = w:glass(root, 38, 100, 644, 337, 23, "Surface", "Panel", 0.105)
	w.body.Name = "Workspace"
	w.title = w:text(w.body, "", 56, 15, 559, 45, 29, "Text", true)
	w.dock = w:glass(root, 28, 450, 664, 45, 20, "Glass", "Glass", 0.16)
	w.dock.Name = "Dock"
	make("UIListLayout", w.dock, {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 1),
	})
	function w:Minimize(value)
		self.minimized = value
		self:syncDecor()
		contours.Visible = not value
		self:closePopup()
		self.search.Text = ""
		self.body.Visible = not value
		self.dock.Visible = not value
		self:animate(root, { Size = UDim2.fromOffset(720, value and 113 or 510) })
	end
	local function action(x, icon, fn)
		local bg = w:box(header, x, 18, 29, 29, 9, "Surface", 0.38)
		w:icon(bg, icon, 7, 7, 15, "Text")
		w:button(bg, 0, 0, 29, 29, fn)
	end
	action(542, "Min", function()
		w:Minimize(not w.minimized)
	end)
	action(578, "Close", function()
		w:Destroy()
	end)
	return w
end
-- Keep the optional sign-in view on the same component and theme instances.
function KartaUI.InstallAccount(factory)
    factory(KartaUI, Core, Themes, GlassMaterial, Typography, Icons, Motion, WindowFold, Festive)
end
return KartaUI

end)()
local function windowMetrics(v,o,w)
local mobile = v.Y > v.X or (v.X < 730 and v.Y > v.X * 0.74)
			local low = not mobile and v.Y < 500
			local W = low and 804
				or mobile and math.clamp(v.X - 26, 346, 430)
				or (o.Size and math.max(850, o.Size.X) or 864)
			local H = low and 444
				or mobile and math.clamp(v.Y - 100, 590, 714)
				or (o.Size and math.max(570, o.Size.Y) or 584)
			local fit = math.min((v.X - 16) / W, (v.Y - 32) / H)
			local base = math.min(1, fit * (mobile and 0.93 or 0.92))
			local target = math.max(0.15, math.min(fit, base * w.appearance.Scale))
			return W,H,target,mobile,low
end
UI.InstallAccount(function(KartaUI, Core, Themes, GlassMaterial, Typography, Icons, Motion, WindowFold, Festive)
local Device = (function()
-- Native sign-in uses the fixed KK origin. Never log request bodies or host errors.
return function(host, http, identity)
    local self = {}
    local bearer
    local site = "https://getkarta.store"
    local routes = {pair="/pair", register="/register", recover="/recover",
        account="/account", license="/license", activate="/activate",
        profiles="/profiles", devices="/devices", stats="/stats",
        telegram="https://t.me/KKarta_app"}
    local messages = {
        transport="HTTPS unavailable in this host",
        network="Connection problem · try again",
        server="Server unavailable · retry",
        invalid="Invalid response · retry",
        rate="Too many attempts · try later",
        wait="Too many attempts · try later",
        expired="Code expired or cancelled",
        denied="Access denied · check your account",
        no_license="No active license · activate one on the website",
        license_expired="License expired · activate a new key",
        license_revoked="License revoked · check your account",
        feature="This feature is not in your license",
        limit="No free slots · choose an existing profile",
        profile="Profile inactive · choose one on the website",
        account_suspended="Account suspended · contact support",
        device_revoked="Device revoked · sign in again",
        device_expired="Session expired · sign in again",
        device="Session expired or revoked · sign in again",
        unauthorized="Sign in required",
        invalid_credentials="Check KK login and password",
        select_profile="Use browser to create or choose a profile",
    }
    local function codeOK(code)
        return type(code) == "string" and #code == 10 and code:match("^[A-Z2-7]+$") ~= nil
    end
    local function errorCode(value)
        if type(value) == "string" and #value <= 32
            and value:match("^[a-z0-9_]+$") ~= nil then
            return value
        end
        return nil
    end
    local function explain(code, status)
        if code and messages[code] then return messages[code] end
        if status == 429 then return messages.rate end
        if status == 401 then return messages.device end
        if status == 403 then return messages.denied end
        if status == 410 then return messages.expired end
        return messages.server
    end
    function self.link(route, code)
        local url = assert(routes[route])
        if route=="telegram" and site=="https://review.invalid" then return site.."/telegram" end
        if code then
            assert(route == "pair" and codeOK(code))
            url ..= "#" .. code
        end
        return route == "telegram" and url or site .. url
    end
    function self.visit(route, code, copyOnly)
        local url = self.link(route, code)
        if host.open and not copyOnly then
            local ok, opened = pcall(host.open, url)
            if ok and opened ~= false then return "Opened in browser" end
        end
        if host.copy then
            local ok, copied = pcall(host.copy, url)
            if ok and copied ~= false then return "Copied" end
        end
        return "Select link to copy", true
    end
    local function post(path, data, token, live, wire)
        local preferences = path == "stats/preferences"
        if not host.request then return nil, messages.transport, "transport", false end
        local headers = {["Content-Type"]="application/json"}
        if token then headers.Authorization = "Bearer " .. token end
        local ok, response = pcall(host.request, {
            Url=site .. (live and "/kk/v2/" or preferences and "/kk/" or "/kk/v1/") .. path, Method=preferences and "GET" or "POST", Headers=headers,
            Body=wire or (not preferences and (data and http:JSONEncode(data) or "{}") or nil), Redirect=false,
            Timeout=wire and 12 or nil,
        })
        if not ok or type(response) ~= "table" then
            return nil, messages.network, "network", false
        end
        local status = tonumber(response.StatusCode) or 0
        local body
        if type(response.Body) == "string" and #response.Body > 0
            and #response.Body <= 32768 then
            local parsed, result = pcall(http.JSONDecode, http, response.Body)
            if parsed and type(result) == "table" then body = result end
        end
        if path=="capabilities" and (status==400 or status==422 or status==200) and body
            and (body.error=="not supported" or body.error=="not_supported" or body.error=="unsupported") then
            return nil, messages.server, "not_supported", false, status
        end
        if status == 409 and path=="pair" then return nil,messages.select_profile,"select_profile" end
        if status == 204 then return {},nil,nil,false,status end
        if status == 401 then
            local code = errorCode(body and body.error) or "device"
            return nil, explain(code, status), code, true, status
        end
        if status < 200 or status > 299 then
            local code = (status==403 or status==429 or status==410) and errorCode(body and body.error)
                or (status == 429 and "rate"
                    or status == 410 and "expired"
                    or status == 403 and "denied"
                    or "server")
            if live and status>=400 and status<500 and status~=429 then
                if status==404 then code="lab_off"
                elseif status==412 and body and body.error=="resync" then code="resync"
                elseif status==409 then code="restart"
                elseif status~=403 or not messages[code] then code="rejected" end
            end
            return nil, explain(code, status), code, false, status, errorCode(body and body.error)
        end
        if type(body) == "table" then return body,nil,nil,false,status end
        return nil, messages.invalid, "invalid", false, status
    end
    local vault = host.vault
    self.canRemember = type(vault)=="table" and type(vault.read)=="function"
        and type(vault.save)=="function" and type(vault.clear)=="function"
    self.rememberDefault = self.canRemember
    local function valid(value)
        return type(value)=="string" and #value==47 and value:match("^kkd_[%w_-]+$")~=nil
    end
    function self.saved()
        if self.canRemember then
            local ok, value = pcall(vault.read, site)
            if not ok then
                self.canRemember, self.rememberDefault = false, false
                return nil, "Secure storage unavailable"
            end
            if type(value)=="string" and value:sub(1,#site+1)==site.."|" then
                local token=value:sub(#site+2)
                if valid(token) then return token end
            end
            -- Unbound legacy records belong to the previous origin. Require fresh pairing.
        end
        return nil
    end
    function self.signIn(login,password)
        if site~="https://getkarta.store" then return nil,messages.transport end
        local request={mode="device_login",login=login,password=password,approve=true}
        if identity then
            for _,key in ipairs({"roblox","username","display","kind","name"}) do
                if identity[key]~=nil then request[key]=identity[key] end
            end
        end
        local result,why,code=post("pair",request)
        if not result then return nil,why,code end
        if valid(result.token) then return result.token end
        if result.device_code then self.cancel(result.device_code) end
        return nil,"Use browser · server update required"
    end
    function self.begin()
        -- The Roblox account is only a profile-selection hint. The browser still
        -- confirms the comparison code and chooses or creates the matching profile.
        local result, message, code = post("pair", identity)
        if not result then return nil, message, code end
        if type(result.device_code)=="string" and #result.device_code==43 and codeOK(result.user_code)
            and type(result.expires_in)=="number" and result.expires_in>0 and result.expires_in<=600 then return result end
        return nil, "Invalid code · retry", "invalid"
    end
    function self.cancel(secret)
        return post("pair/poll", {device_code=secret,cancel=true})
    end
    function self.poll(secret)
        local result, message, code = post("pair/poll", {device_code=secret})
        if not result then
            -- A poll just before the five-second server window is still pending.
            if code == "wait" then return false end
            return nil, message, code
        end
        if result.pending == true then return false end
        if valid(result.token) then return result.token end
        return nil, "Connection refused", "invalid"
    end
    function self.check(token)
        local data, message, code, denied = post("device", nil, token or bearer)
        if not data then return nil, message, code, denied end
        if type(data.username)~="string" or type(data.license)~="table" or not data.kkid
            or data.state~="active" or data.license.status~="active" or type(data.profile)~="string"
            or type(data.license.features)~="table" then
            return nil, "Check access in your account", "invalid", false
        end
        if identity and data.roblox~=identity.roblox then
            return nil, "Roblox profile changed", "profile", true
        end
        local function unsigned(x)
            return type(x)=="number" and x>=0 and x%1==0 and x<253402300800
        end
        local function strings(values)
            if type(values)~="table" then return false end
            for i,v in values do
                if not unsigned(i) or i<1 or i>#values or type(v)~="string" then return false end
            end
            return true
        end
        local lic=data.license
        if (data.avatar_label~=nil and type(data.avatar_label)~="string")
            or (data.display~=nil and type(data.display)~="string")
            or data.username=="" or type(data.profile_id)~="string" or data.profile_id==""
            or not unsigned(data.used) or not unsigned(lic.slots) or lic.slots<1 or data.used<1 or data.used>lic.slots
            or not unsigned(data.seen) or not unsigned(data.expires) or data.expires<=data.seen
            or (lic.ends~=nil and (not unsigned(lic.ends) or lic.ends<=data.seen))
            or not strings(lic.features) or (data.badges~=nil and not strings(data.badges)) then
            return nil, "Check access in your account", "invalid", false
        end
        return data
    end
    -- Only named operations may select a URL. Never return the bearer to a caller.
    local features = {Statistics="stats", Diagnostics="diagnostics", Dashboard="dashboard",
        CloudConfigs="cloud_publish", Studio="studio"}
    function self.request(module, operation)
        -- Collections has no dedicated entitlement in W1. Never infer one.
        if module=="Collections" then return nil,"unsupported" end
        local feature=features[module]
        if not feature then return nil,"unsupported" end
        local grant=bearer
        if not grant then return nil,"unauthorized" end
        local data,message,code,denied=self.check(grant)
        if grant~=bearer then return nil,"disconnected" end
        if not data then
            if self.onDenied and (denied or code=="account_suspended" or code=="license_expired"
                or code=="license_revoked" or code=="no_license" or code=="profile") then
                self.onDenied(message)
            end
            return nil,code
        end
        if not table.find(data.license.features,feature) then return nil,"feature" end
        if operation=="access" then return {profile_id=data.profile_id,expires=data.expires} end
        if module=="Statistics" and operation=="preferences" then
            local prefs,_,problem=post("stats/preferences",nil,grant)
            if grant~=bearer then return nil,"disconnected" end
            return prefs,problem
        end
        return nil,"unsupported"
    end
    local liveRoutes={permissions=true,sessions=true,batches=true,["end"]=true,
        ["diagnostic-permissions"]=true,incidents=true}
    function self.telemetry(op,body)
        local grant=bearer
        if not grant or not liveRoutes[op] then return nil,"unauthorized" end
        local result,_,code,denied=post(op,body,grant,true)
        if grant~=bearer then return nil,"disconnected" end
        if denied or code=="account_suspended" or code=="license_expired" or code=="license_revoked"
            or code=="no_license" or code=="profile" then
            if self.onDenied then self.onDenied(messages[code] or messages.device) end
            return nil,"unauthorized"
        end
        return result,code
    end
    -- W2 statistics has a private transport. Diagnostics retains the original
    -- code mapping above. An uncertain retry reuses the already encoded bytes.
    local statistics={permissions=true,capabilities=true,sessions=true,batches=true,["end"]=true}
    function self.encode(data)
        return http:JSONEncode(data)
    end
    function self.statistics(op, wire)
        local grant=bearer
        if not grant or not statistics[op] then return nil,"unauthorized",401 end
        local result,message,code,denied,status,reason=post(op,nil,grant,true,wire)
        if grant~=bearer then return nil,"disconnected",401 end
        if denied or code=="account_suspended" or code=="license_expired" or code=="license_revoked"
            or code=="no_license" or code=="profile" or reason=="device_revoked" then
            if self.onDenied then self.onDenied(message or messages.device) end
            return nil,"unauthorized",status
        end
        return result,reason or code,status or 0
    end
    function self.capabilities()
        local result,code,status=self.statistics("capabilities",self.encode({schema=1}))
        if status==404 or status==405 or status==501 or
            code=="not_supported" then
            return {schemas={1},legacy=true},nil,status
        end
        return result,code,status
    end
    function self.accept(token, persist)
        assert(valid(token))
        bearer = token
        if persist and self.canRemember then
            local ok, saved = pcall(vault.save, site.."|"..token, site)
            return ok and saved ~= false
        end
        return true
    end
    function self.renew()
        if bearer and self.canRemember and vault.temporary then
            local ok,saved=pcall(vault.save,site.."|"..bearer,site)
            return ok and saved~=false
        end
        return true
    end
    function self.release()
        bearer = nil
    end
    function self.forget()
        bearer = nil
        if self.canRemember then
            local ok, cleared = pcall(vault.clear, site)
            return ok and cleared ~= false
        end
        return true
    end
    function self.revoke(token)
        return post("device/logout", nil, token)
    end
    function self.logout()
        local token = bearer
        local cleared = self.forget()
        local result, message, code = self.revoke(token)
        return result, message, code, cleared
    end
    -- Loader traffic uses the same device grant. The bearer never leaves this
    -- adapter, and every operation selects one fixed server route by name.
    local loaderRoutes = {challenge="loader/challenge", payload="loader/payload", report="loader/report"}
    function self.loader(op, data)
        local grant = bearer
        local route = loaderRoutes[op]
        if not grant then return nil, "unauthorized", 401 end
        if not route then return nil, "unsupported", 0 end
        if not host.request then return nil, messages.transport, 0 end
        local headers = {["Content-Type"]="application/json", Authorization="Bearer " .. grant}
        local ok, response = pcall(host.request, {
            Url = site .. "/kk/v1/" .. route, Method = "POST", Headers = headers,
            Body = http:JSONEncode(data or {}), Redirect = false, Timeout = 15,
        })
        if not ok or type(response) ~= "table" then return nil, messages.network, 0 end
        local status = tonumber(response.StatusCode) or 0
        local body
        if type(response.Body) == "string" and #response.Body > 0
            and #response.Body <= 16 * 1024 * 1024 then
            local parsed, result = pcall(http.JSONDecode, http, response.Body)
            if parsed and type(result) == "table" then body = result end
        end
        if grant ~= bearer then return nil, "disconnected", status end
        if status >= 200 and status <= 299 then
            if type(body) == "table" then return body, nil, status end
            return nil, messages.invalid, status
        end
        local reason = type(body) == "table" and body.error or nil
        if status == 409 and reason == "update_required" then return nil, "update_required", status end
        if status == 403 then
            if reason == "session_expired" then return nil, "session_expired", status end
            return nil, "denied", status
        end
        if status == 401 then return nil, "unauthorized", status end
        if status == 404 then return nil, "missing", status end
        if status == 429 then return nil, "rate", status end
        if status == 0 or status >= 500 then return nil, "server", status end
        return nil, "invalid", status
    end
    return self
end

end)()
local function renderProfile(w,v,a,show,signOut,sessionName,connected)
    local narrow=v.width<520
    local h=narrow and 480 or 280
    local host=v.host
    local width=v.width
    if v.height<h then
        host=w:Scroll(host,0,0,width,v.height,h)
        width-=8
    end
    local left=narrow and width or math.floor(width*.46)
    local right=narrow and width or width-left-12
    local identity=w:glass(host,0,0,left,146,18,"Glass","Panel",.05,false)
    local monogram=w:box(identity,16,16,52,52,26,"Accent")
    w:label(monogram,string.upper(string.sub(a.username,1,(utf8.offset(a.username,2) or #a.username+1)-1)),0,0,52,52,"NumericValue","Panel","Center")
    if type(a.avatar)=="string" and a.avatar:match("^rbxassetid://%d+$") then
        local image=w:box(monogram,0,0,52,52,26,nil,nil,"ImageLabel")
        image.Image=a.avatar
    end
    w:label(identity,a.username,80,14,left-94,30,"SectionTitle").TextSize=21
    w:label(identity,"@"..a.username,80,40,left-94,21,"Caption","Text")
    w:label(identity,"KK ID "..a.kkid,80,61,left-94,21,"Caption")
    w:label(identity,a.role..(#a.badges>0 and "   ·   "..table.concat(a.badges,"  ·  ") or ""),16,84,left-32,26,"SectionTitle","Accent")
    w:label(identity,(connected and "Connected device" or "Retrying").."  ·  "..sessionName,16,112,left-32,23,"Caption","Text")
    local access=w:glass(host,narrow and 0 or left+12,narrow and 158 or 0,right,146,18,"Glass","Panel",.05,false)
    w:label(access,connected and "License active" or "Access paused",16,12,right-32,24,"Caption")
    w:label(access,a.license.ends and os.date("!%Y-%m-%d",a.license.ends) or "Lifetime",16,38,right-32,34,"Brand","Accent")
    w:label(access,"Profiles".."   "..a.used.." / "..a.license.slots.."    ·    "..a.profile,16,81,right-32,24,"Body")
    local line=w:box(access,16,119,right-32,4,2,"Surface")
    w:box(line,0,0,math.round((right-32)*a.used/a.license.slots),4,2,"Accent")
    local y=narrow and 316 or 158
    local session=w:glass(host,0,y,width,60,16,"Surface","Panel",.1,false)
    w:label(session,"Current device  ·  "..sessionName,14,7,width-28,26,"Body")
    w:label(session,"Last sync".."   "..os.date("!%H:%M UTC",a.seen),14,30,width-28,22,"Caption")
    local col=math.floor((width-(narrow and 8 or 16))/(narrow and 2 or 3))
    w:Action(host,"Open website",0,y+72,col,function() show("account") end)
    w:Action(host,"Open Telegram",col+8,y+72,col,function() show("telegram") end)
    local x=narrow and 0 or 2*col+16
    if narrow then col=width end
    local logout=w:box(host,x,y+(narrow and 118 or 72),col,38,12,"Accent")
    lucide(w,logout,"log-out",col/2-55,10,18,"Panel")
    w:label(logout,"Sign out",12,0,col,38,"SectionTitle","Panel","Center")
    w:button(logout,0,0,col,38,signOut,12)
end

-- Shared cartography for launch, sign-in and the workspace handoff.
local function smooth(t,a,b)
    local u=math.clamp((t-a)/(b-a),0,1)
    return u*u*(3-2*u)
end

local function trace(parent,points,color,width)
    local path=Core.make("Path2D",parent,{Color3=color,Thickness=width})
    path:SetControlPoints(points)
end

-- Construct the path geometry just once. The entire group drifts as one.
local function contourHill(w,map,x,y,rx,ry,count,phase)
    for i=1,count do
        local points={}
        local r=i/count
        for j=0,64 do
            local a=j*math.pi/32
            local d=r*(1+.14*math.cos(3*a+phase+r)+.07*math.sin(5*a+phase-r))
            local u=x+rx*(d*math.cos(a)+.21*d*math.sin(a))
            local v=y+ry*d*math.sin(a)
            points[j+1]=Path2DControlPoint.new(UDim2.fromScale(u,v))
        end
        trace(map,points,w.colors.BackgroundEnd:Lerp(w.colors.Accent,.13+.23*(1-r)),1)
    end
end

local function routeMarker(w,root)
    local marker=w:box(root,0,0,0,0)
    local function disk(diameter,token,alpha)
        local v=w:box(marker,0,0,diameter,diameter,100,token,alpha)
        v.AnchorPoint=Vector2.new(.5,.5)
        return v
    end
    local halo=disk(34,"Accent",1)
    local ring=Core.make("UIStroke",halo,{Color=w.colors.Accent,Thickness=1})
    local glow=disk(18,"Accent",1)
    local dot=disk(9,"White",1)
    marker.ZIndex=3
    return marker,function(position,light,diameter)
        marker.Position=position
        halo.Size=UDim2.fromOffset(diameter,diameter)
        halo.BackgroundTransparency=1-.12*light
        ring.Transparency=1-.6*light
        glow.BackgroundTransparency=1-.48*light
        dot.BackgroundTransparency=1-light
    end
end

-- One owner for short-lived effects. Cancellation always leaves the current
-- page at its final layout and removes masks before a new page takes over.
local function accountAnimator(w,root,brand,subtitle,divider,controls)
    local step=game:GetService("RunService").RenderStepped
    local motion={launchDuration=1.48}
    local running,cleanup
    function motion.finish()
        if running then running:Disconnect() running=nil end
        local done=cleanup
        cleanup=nil
        if done and not w.dead and root.Parent then done() end
    end
    w:listen(w.gui.Destroying,motion.finish)
    local function play(duration,draw,done)
        local started=os.clock()
        cleanup=done
        draw(0)
        running=step:Connect(function()
            local t=os.clock()-started
            if t>=duration or w.dead or not root.Parent then motion.finish() else draw(t) end
        end)
    end
    local key=NumberSequenceKeypoint.new
    local function mask(parent,rotation,a,b,invert)
        local l,r=invert and 1 or 0,invert and 0 or 1
        return Core.make("UIGradient",parent,{Rotation=rotation,Transparency=NumberSequence.new({
            key(0,l),key(a,l),key(b,r),key(1,r),
        })})
    end

    function motion.launch(splash,W,H,s,zoom)
        if w:duration("Entrance")==0 then return end
        -- The path passes through the space between the wordmark and status.
        -- Its vertical excursion scales with the content even in portrait.
        local slim=1-math.clamp((W/s-540)/250,0,1)
        local span=.84+.04*slim
        local function route(u)
            local rise=124*math.exp(-((u-.1)/(.142-.036*slim))^2)
                +184*math.exp(-((u-.91)/(.157-.046*slim))^2)
            return UDim2.fromScale(.5+span*(u-.5),.5+(6-rise)*s/H)
        end
        local map=w:box(root,0,0,W,H,nil,nil,nil,"CanvasGroup")
        map.AnchorPoint=Vector2.new(.5,.5)
        map.Position=UDim2.fromScale(.5,.5)
        local scale=Core.make("UIScale",map,{Scale=.9})
        map.ZIndex=0
        contourHill(w,map,.17,.5-116*s/H,.155,.20*s,11,1.3)
        contourHill(w,map,.82,.5-178*s/H,.16,.154*s,12,.5)
        local line=w:box(root,0,0,W,H,nil,nil,nil,"CanvasGroup")
        local points={}
        for i=0,80 do points[i+1]=Path2DControlPoint.new(route(i/80)) end
        trace(line,points,w.colors.Accent,2)
        local trail=Core.make("UIGradient",line,{Transparency=NumberSequence.new({
            key(0,1),key(.26,.65),key(.49,0),key(.505,1),key(1,1),
        })})
        local marker,placeMarker=routeMarker(w,root)
        local ink=mask(brand,0,.32,.62)
        local z=brand.ZIndex
        brand.ZIndex=4
        play(motion.launchDuration,function(t)
            local u=smooth(t,.06,1.13)
            local pos=route(u)
            local pulse=smooth(t,1.01,1.47)
            local fade=smooth(t,.91,motion.launchDuration)
            local x=span*(u-.5)
            map.GroupTransparency=1-.9*smooth(t,0,.58)*(1-fade)
            scale.Scale=.9+.1*smooth(t,0,1.47)
            line.GroupTransparency=1-smooth(t,.07,.29)*(1-fade)
            trail.Offset=Vector2.new(x,0)
            placeMarker(pos,smooth(t,.06,.24)*(1-pulse),(30+84*pulse)*s)
            ink.Offset=Vector2.new(math.clamp(x*W/(310*zoom),-1,1),0)
            subtitle.TextTransparency=1-smooth(t,.56,1.01)
            splash.GroupTransparency=1-smooth(t,.36,.91)
        end,function()
            map:Destroy()
            line:Destroy()
            marker:Destroy()
            ink:Destroy()
            brand.ZIndex=z
            subtitle.TextTransparency=0
            splash.GroupTransparency=0
        end)
    end

    -- The outgoing and incoming masks share the same moving boundary. On
    -- Back, both the boundary and the light on the divider travel upwards.
    function motion.change(old,page,x,y,W,H,first,reverse,instant)
        local function present()
            if old then old:Destroy() end
            divider.BackgroundTransparency=.58
            controls.GroupTransparency=0
            controls.Interactable=true
            page.Position=UDim2.fromOffset(x,y)
            page.GroupTransparency=0
            page.Interactable=true
        end
        if instant or w:duration("Entrance")==0 then present() return end
        local dir=reverse and -1 or 1
        local angle=reverse and 270 or 90
        local into=mask(page,angle,.30,.48)
        local out=not first and mask(old,angle,.52,.70,true)
        local seam=first and divider.Visible and mask(divider,angle,.44,.55)
        local marker,placeMarker=routeMarker(w,root)
        local start=first and (divider.Visible and .69 or .90) or 0
        local length=first and .79 or .41
        local guideX=divider.Visible and math.floor(W*.45)+divider.Size.X.Offset*.5 or 10
        local top=divider.Visible and 50 or y
        local bottom=divider.Visible and H-50 or H-y+32
        local gleam=w:box(marker,-1,-50,2,100,1,"Accent")
        Core.make("UIGradient",gleam,{Rotation=90,Transparency=NumberSequence.new({
            key(0,1),key(.5,0),key(1,1),
        })})
        page.Interactable=false
        if first then controls.Interactable=false end
        play(start+length,function(t)
            local u=smooth(t,start,start+length)
            local shift=(u-.5)*1.48
            local edge=Vector2.new(0,dir*shift)
            if first then
                old.GroupTransparency=smooth(t,0,.34)
                controls.GroupTransparency=1-smooth(t,start,start+.38)
                controls.Interactable=t>=start+.28
                if seam then seam.Offset=edge end
            else
                out.Offset=edge
            end
            into.Offset=edge
            page.Position=UDim2.new((first and 19 or 9)*dir*(1-u)/W,x,0,y)
            page.Interactable=u>.86
            local p=math.clamp(.5+dir*shift,0,1)
            local light=smooth(u,.12,.27)*(1-smooth(u,.73,.92))
            gleam.BackgroundTransparency=1-.78*light
            placeMarker(UDim2.fromScale(guideX/W,(top+(bottom-top)*p)/H),light,first and 31 or 23)
        end,function()
            marker:Destroy()
            into:Destroy()
            if seam then seam:Destroy() end
            present()
        end)
    end
    return motion
end

-- A single, frame-rate independent handoff from the filled progress bar to
-- the live header. All visual instances belong to the outgoing account UI.
local function revealWorkspace(w,window,ui,skip,step)
    local shell,root=ui.shell,ui.root
    local W,H=shell.Size.X.Offset,shell.Size.Y.Offset
    local k=ui.scale
    local frame=window.root.Parent
    local origin,destination=shell.Position,frame.Position
    local logoPos,zoom,ink=ui.brand.Position,ui.zoom.Scale,ui.logo.TextColor3
    local header,heading
    for _,child in window.root:GetChildren() do
        if child:IsA("Frame") then
            local title=child:FindFirstChildOfClass("TextLabel")
            if title and title.Text==ui.logo.Text then header,heading=child,title break end
        end
    end
    if not heading then return end
    local function point(node,x,y)
        return (node.AbsolutePosition + node.AbsoluteSize*Vector2.new(x,y) - root.AbsolutePosition)/k
    end
    local start=point(ui.bar,1,.5)
    local left=(heading.AbsolutePosition-window.root.AbsolutePosition)/k
    local size=heading.TextBounds.X/k
    local targetZoom=heading.TextSize/ui.logo.TextSize*window.scale.Scale/k
    local baseline=left.Y+heading.AbsoluteSize.Y/(2*k)
    local centerOffset=(ui.brand.Size.Y.Offset-ui.logo.Size.Y.Offset)*.5
    local landing=UDim2.fromScale((left.X+size*.5)/W,(baseline+centerOffset*targetZoom)/H)
    local goal=Vector2.new(left.X+size+20,baseline)
    if start.X<=goal.X or size<=0 then return end

    local accent=w.colors.Accent
    local offset=UDim2.fromOffset
    local function layer(parent)
        local group=w:box(parent,0,0,W,H,nil,nil,nil,"CanvasGroup")
        group.GroupTransparency=1
        return group
    end
    -- Closed isolines, computed once. Only the map's transform changes in flight.
    local map=layer(root)
    map.AnchorPoint=Vector2.new(.5,.5)
    map.Position=UDim2.fromScale(.5,.5)
    local mapScale=Core.make("UIScale",map,{Scale=.88})
    contourHill(w,map,.74,.67,.205,.26,14,.2)
    contourHill(w,map,.46,.29,.164,.199,10,2.1)

    -- The tail is a stationary curve revealed by a moving mask. The point
    -- follows the same equation, so no Path2D geometry is rebuilt per frame.
    local function route(t)
        local y=t*t*(3-2*t)+.088*math.sin(t*math.pi*4)*math.sin(t*math.pi)
        return Vector2.new(start.X+(goal.X-start.X)*t,start.Y+(goal.Y-start.Y)*y)
    end
    local line=layer(root)
    local points={}
    for i=0,80 do
        local p=route(i/80)
        points[i+1]=Path2DControlPoint.new(UDim2.fromScale(p.X/W,p.Y/H))
    end
    trace(line,points,accent,2)
    local key=NumberSequenceKeypoint.new
    local trail=Core.make("UIGradient",line,{Transparency=NumberSequence.new({
        key(0,1),key(.495,1),key(.51,0),key(.72,.3),key(1,1),
    })})
    local beacons={}
    for _,fraction in {.27,.61} do
        local p=route(fraction)
        local node=w:box(line,0,0,7,7,4,"Text")
        node.AnchorPoint=Vector2.new(.5,.5)
        node.Position=UDim2.fromScale(p.X/W,p.Y/H)
        local pulse=w:box(node,0,0,0,0,40)
        pulse.AnchorPoint=Vector2.new(.5,.5)
        pulse.Position=UDim2.fromScale(.5,.5)
        beacons[fraction]={pulse=pulse,ring=Core.make("UIStroke",pulse,{Color=accent,Thickness=1})}
    end
    local _,placeMarker=routeMarker(w,root)
    ui.brand.ZIndex=4
    local sheen=w:box(root,0,0,W,H,34,"Accent",.86)
    local edge=Core.make("UIGradient",sheen,{
        Rotation=24,Transparency=NumberSequence.new({key(0,1),key(.44,1),key(.56,0),key(.74,1),key(1,1)}),
    })
    local sweep=Core.make("UIGradient",shell,{
        Rotation=edge.Rotation,
        Transparency=NumberSequence.new({key(0,1),key(.36,1),key(.64,0),key(1,0)}),
    })
    sweep.Offset=Vector2.new(-1,0)
    local started=os.clock()
    while not skip() and header.Parent and frame.Position==destination do
        local t=os.clock()-started
        if t>=1.68 then break end
        local fade=smooth(t,0,.32)
        local travel=smooth(t,.06,.98)
        local settle=smooth(t,.13,.98)
        local pulse=smooth(t,.94,1.43)
        local light=smooth(t,0,.11)*(1-pulse)
        local p=route(travel)
        ui.content.GroupTransparency=fade
        ui.divider.BackgroundTransparency=.58+.42*fade
        ui.version.TextTransparency=fade
        ui.subtitle.TextTransparency=fade
        ui.brand.Position=logoPos:Lerp(landing,settle)
        ui.zoom.Scale=zoom+(targetZoom-zoom)*settle
        ui.logo.TextColor3=ink:Lerp(heading.TextColor3,settle)
        map.GroupTransparency=1-smooth(t,.10,.53)*(1-smooth(t,.84,1.62))
        mapScale.Scale=.88+.12*smooth(t,.02,1.4)
        line.GroupTransparency=1-smooth(t,.1,.24)*(1-smooth(t,.88,1.26))
        trail.Offset=Vector2.new(p.X/W-.5,0)
        for fraction,beacon in beacons do
            local r=smooth(travel,fraction,fraction+.36)
            beacon.pulse.Size=offset(8+62*r,8+62*r)
            beacon.ring.Transparency=.13+.87*r
        end
        placeMarker(UDim2.fromScale(p.X/W,p.Y/H),light,34+108*pulse)
        shell.Position=origin:Lerp(destination,smooth(t,0,.82))
        if t>=.82 then frame.Visible=true end
        sweep.Offset=Vector2.new(-1+2*smooth(t,.78,1.68),0)
        edge.Offset=sweep.Offset
        step:Wait()
    end
end

-- Built inside KartaUI. The splash uses the same Core and theme as CreateApp
-- without mounting a second workspace, settings registry or service tree.
function KartaUI.Account(host, onReady, owner)
    local player = game:GetService("Players").LocalPlayer
    local parent = player and player:WaitForChild("PlayerGui", 10)
    if not parent then return nil end
    local identity
    if player and player.UserId and player.UserId > 0 and not host.preview then
        local input = game:GetService("UserInputService")
        local kind = input.TouchEnabled and not input.KeyboardEnabled and "Touch"
            or input.KeyboardEnabled and "Desktop"
            or input.GamepadEnabled and "Gamepad" or "Roblox"
        identity = {
            roblox = tostring(player.UserId), username = player.Name,
            display = player.DisplayName, kind = kind, name = "KARTA " .. kind,
        }
    end
    local device = Device(host, game:GetService("HttpService"), identity)
    if not identity and not host.preview then
        device.canRemember, device.rememberDefault = false, false
    end
    -- A new install remains usable offline. Only verified bindings may start W2.
    local localSession = host.localFirst and not onReady and not device.saved()
    if host.offline or localSession then
        local username = identity and identity.username or "Local"
        local display = identity and identity.display or username
        local now = os.time()
        local localAccount = {
            username = username, display = display, kkid = "LOCAL",
            roblox = identity and identity.roblox or nil,
            role = "user", badges = {}, state = "active",
            profile = "Offline", profile_id = "offline",
            used = 1, avatar_label = display,
            device = "Local session", seen = now, expires = now + 315360000,
            license = {status = "active", slots = 1, ends = nil,
                features = {"stats", "diagnostics", "dashboard", "cloud_publish", "studio"}},
        }
        device.canRemember, device.rememberDefault = false, false
        device.saved = function() return "offline" end
        device.check = function() return localAccount end
        device.accept = function() return false end
        device.forget = function() return true end
        device.renew = function() return true end
        device.release = function() end
        device.logout = function() return {} end
        device.signIn = function() return nil, "Account verification is disabled" end
        device.request = function() return nil, "unauthorized" end
        device.telemetry = function() return nil, "unauthorized" end
        device.loader = function() return nil, "unauthorized", 401 end
    end
    local roleNames={owner="Owner",admin="Admin",moderator="Moderator",user="Member"}
    local function roleName(value)
        return roleNames[value] or (type(value)=="string" and #value>0
            and string.upper(string.sub(value,1,1))..string.sub(value,2) or "Member")
    end
    local function portrait(view, parent, data, size)
        local name=data.avatar_label and data.avatar_label~="" and data.avatar_label or data.username
        local first=name:sub(1,(utf8.offset(name,2) or #name+1)-1):upper()
        local initial=view:label(parent,first,0,0,size,size,"NumericValue","Text","Center")
        local src=type(data.avatar)=="string" and data.avatar:match("^rbxassetid://%d+$")
        if not src and (host.preview or identity and data.roblox==identity.roblox) and player.UserId>0 then
            src="rbxthumb://type=AvatarHeadShot&id="..tostring(player.UserId).."&w=150&h=150"
        end
        if src and view.gui then
            local image=view:box(parent,0,0,size,size,size/2,nil,nil,"ImageLabel")
            local function loaded() initial.Visible=not image.IsLoaded end
            image:GetPropertyChangedSignal("IsLoaded"):Connect(loaded)
            image.Image=src
            loaded()
        end
    end
    local style=host.style or {}
    local theme=owner and owner.theme or style.theme
    local w=Core.new(Themes,{Theme=Themes.Palettes[theme] and theme or "Amethyst"},Motion)
    local appearance=owner and owner.appearance
    if appearance then
        w.appearance.Scale=appearance.Scale
        w.appearance.ReducedMotion=appearance.ReducedMotion
        w.appearance.Performance=appearance.Performance
    else
        local zoom=style.scale
        if type(zoom)=="number" and zoom==zoom then w.appearance.Scale=math.clamp(zoom,75,108)/100 end
        w.appearance.ReducedMotion=host.reducedMotion==true or style.motion==true
        w.appearance.Performance=style.perf==true
    end
    -- Initialize the workspace before its first layout and animation. A later
    -- sign-in from Profile inherits its owner, never overwriting launch defaults.
    if not owner then
        KartaUI.LaunchTheme=w.theme
        KartaUI.LaunchAppearance={
            Scale=w.appearance.Scale, ReducedMotion=w.appearance.ReducedMotion,
            Performance=w.appearance.Performance,
        }
    end
    GlassMaterial(w, Core.make, {UseBlur=false})
    Typography(w)
    Icons(w, Core.make)
    -- Account-only type sizes, before the window scale.
    local label=w.label
    local sizes={Body=19,Description=17,Caption=16,SectionTitle=21}
    function w:label(parent,text,x,y,width,height,role,ink,...)
        if ink=="White" and parent~=self.gui then ink="Text" end
        if ink=="Muted" then ink=function(t) return t.Muted:Lerp(t.Text,.16) end end
        local l=label(self,parent,text,x,y,width,height,role,ink,...)
        if sizes[role] then l.TextSize=sizes[role] end
        if role=="Body" or role=="Description" then l.Font=Enum.Font.BuilderSansMedium end
        return l
    end
    local screen = Core.make("ScreenGui", parent, {
        Name="KartaAccount", ScreenInsets=Enum.ScreenInsets.None, ResetOnSpawn=false,
        DisplayOrder=110, ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
    })
    w.gui = screen
    local offset = UDim2.fromOffset
    -- The launch material has no transparency stops. Only this bounded layer
    -- fades away, revealing the live workspace material at its configured alpha.
    local shell=w:box(screen,0,0,864,584,nil,nil,nil,"CanvasGroup")
    shell.Name="Window"
    shell.GroupTransparency=1
    shell.AnchorPoint=Vector2.new(.5,.5)
    shell.Position=UDim2.fromScale(.5,.5)
    local scale=Core.make("UIScale",shell,{})
    local root=w:box(shell,0,0,0,0,34,"White",0)
    root.Size=UDim2.fromScale(1,1)
    local gradient=w:gradient(root,"Background","BackgroundEnd",32)
    -- Use the same inner surfaces as the workspace to avoid a flash across sign-in.
    gradient.Color=ColorSequence.new(w.colors.Surface:Lerp(w.colors.Background,.22),w.colors.Panel:Lerp(w.colors.BackgroundEnd,.25))
    w:rim(root,.62)
    Festive(w,Core.make,root)
    -- The outer contour extends beyond the normalized drawing area.
    local topFade=w:box(root,0,0,0,0,nil,nil,nil,"CanvasGroup")
    local upper=w:box(topFade,0,0,0,0)
    local lower=w:box(root,0,0,0,0,nil,nil,nil,"CanvasGroup")
    local divider=w:box(root,0,0,1,1,nil,"Muted",.58)
    local waves={}
    local function contours()
        for i=0,12 do
            local arc,wave,other={},{},{}
            for j=0,48 do
                local t=j/48
                local x=(.47+i*.043)*t
                local y=(.29+i*.082)*(1+.24*t-1.24*t*t*t)
                table.insert(arc,Path2DControlPoint.new(UDim2.fromScale(x,y)))
                local r=i/12
                local u=(.46+.54*r)*t
                local v=1-(.84-.74*r)*(1-t)*(1+2.4*t-2.25*t*t)
                -- Curve the outer lines away from the rounded bottom corners.
                v-=.15*r*(1-t)^5
                table.insert(wave,Path2DControlPoint.new(UDim2.fromScale(u,v)))
                table.insert(other,Path2DControlPoint.new(UDim2.fromScale(1-u,v)))
            end
            for _,item in {{upper,arc},{lower,wave}} do
                local path=Core.make("Path2D",item[1],{Thickness=1,Color3=w.colors.BackgroundEnd:Lerp(w.colors.Muted,item[1]==upper and .31 or .22)})
                path:SetControlPoints(item[2])
                if item[1]==lower then table.insert(waves,{path,wave,other}) end
            end
        end
    end
    contours()
    local drifts={}
    local function stopDrift()
        for layer,tween in drifts do tween:Cancel() layer.Scale=1 end
        table.clear(drifts)
    end
    local brand=w:box(root,0,0,310,116,nil,nil,nil,"CanvasGroup")
    local logo=w:label(brand,"KARTA",0,0,310,78,"Brand","White","Center")
    logo.TextSize=81
    local subtitle=w:label(brand,"Konturnaya Karta",0,69,310,28,"Body","Text","Center")
    subtitle.TextSize=21
    brand.AnchorPoint=Vector2.new(.5,.5)
    local brandScale=Core.make("UIScale",brand,{})
    local minimized,closeLogin,conceal=false,nil,nil
    local controls=w:box(root,0,9,87,42,nil,nil,nil,"CanvasGroup")
    controls.ZIndex=7
    local motion=accountAnimator(w,root,brand,subtitle,divider,controls)
    local fold
    local tile=WindowFold(w,Core.make,shell,function() fold(not minimized) end)
    if owner and owner.restoreButton then tile.launcher.Position=owner.restoreButton.Position end
    local function settle()
        motion.finish()
        if tile.running then tile:Finish() end
    end
    function fold(value)
        if value and conceal then conceal() end
        motion.finish()
        minimized=value
        w.minimized=value
        w:syncDecor()
        tile:Set(value,false,scale.Scale)
    end
    for i,icon in {"Min","Close"} do
        local x=(i-1)*45
        w:icon(controls,icon,x+12,12,18,"Text")
        local button=w:button(controls,x,0,42,42,function()
            if i==1 then fold(true) elseif closeLogin then closeLogin() end
        end,13)
        button.Name=i==1 and "Minimize" or "Cancel"
    end
    local version=w:label(root,"KK  ·  "..(host.build or "Preview"),0,0,180,22,"Caption","Muted")
    version.TextSize=14
    local content,split,shellTween
    local dx,dy,bx,by,topLimit=0,0,0,0,0
    local function place(x,y)
        if shellTween then shellTween:Cancel() shellTween=nil shell.GroupTransparency=0 end
        dx,dy=math.clamp(x,-bx,bx),math.clamp(y,topLimit,by)
        w:animate(shell,{Position=UDim2.new(.5,dx,.5,dy)},0)
    end
    local grip=w:box(root,0,0,0,30)
    grip.Name="DragRegion"
    grip.ZIndex=6
    w:dragOn(grip,function(start)
        local x,y=dx,dy
        return function(pos) place(x+pos.X-start.X,y+pos.Y-start.Y) end
    end)
    local pageScale
    -- Keep the 400px column fixed while allowing hover fills past both edges.
    local gutter=12
    -- Keep launch easing local to this window. A resize cancels both logo tweens.
    local tweenService=game:GetService("TweenService")
    local function glide(obj,props,seconds,style,direction)
        if w:duration(seconds)==0 then w:animate(obj,props,0) return end
        local info=TweenInfo.new(seconds,style or Enum.EasingStyle.Sine,direction or Enum.EasingDirection.InOut)
        local tween=tweenService:Create(obj,info,props)
        tween:Play()
        return tween
    end
    local logoMove
    local contourFade,revealDelay=.32,1.35
    local function arrangeContours(W,H,side)
        topFade.Size=offset(W*.4,H*.4)
        upper.Size=offset(W*(side and .39 or .34),H*(side and .29 or .18))
        lower.Size=offset(W*(side and .42 or .54),H*(side and .34 or .38))
        lower.Position=offset(side and 0 or W*.46,H*(side and .66 or .62))
        for _,entry in waves do entry[1]:SetControlPoints(entry[side and 2 or 3]) end
    end
    local revision,opening,viewport=0,false,screen.AbsoluteSize
    local function layout(transition)
        revision+=1
        if opening then return end
        if logoMove then logoMove:Cancel() logoMove=nil end
        local v=viewport
        local W,H,k,mobile=windowMetrics(v,{},w)
        shell.Size=offset(W,H)
        scale.Scale=k
        bx,by=math.max(0,(v.X-W*k)/2),math.max(0,(v.Y-H*k)/2)
        local inset=game:GetService("GuiService"):GetGuiInset()
        topLimit=math.min(0,inset.Y-by)
        place(dx,dy)
        version.Visible=not mobile or not split
        version.Position=offset(25,H-38)
        controls.Position=offset(W-102,9)
        controls.Visible=split==true and content.Name~="Welcome"
        grip.Size=offset(W-(controls.Visible and 104 or 0),math.min(32,H*.065))
        divider.Visible=split==true and not mobile
        divider.Size=offset(math.max(1,math.ceil(1/k)),H-100)
        divider.Position=offset(math.floor(W*.45),50)
        if transition then
            for _,layer in {topFade,lower} do glide(layer,{GroupTransparency=1},contourFade) end
        else
            arrangeContours(W,H,split)
            for _,layer in {topFade,lower} do glide(layer,{GroupTransparency=0},.35) end
        end
        topFade.Visible=not mobile
        lower.Visible=not mobile
        local s=math.min(1,(H-64)/500,(W-32)/(split and 400 or 540))
        if mobile and split then s=math.min(s,(H-192)/500) end
        local x=math.floor(W*(split and not mobile and .725 or .5)-(split and 200 or 270)*s)
        if split then x-=gutter*s end
        local y=math.floor(H/2-250*s+(mobile and split and 78 or (split and 10 or 0)))
        -- Text is rasterised at whole font sizes. Keep the same metrics from
        -- the initial trace to the side column and only translate the logo.
        local initial=y+180*s-(mobile and 12 or 0)
        local target=UDim2.fromScale(split and not mobile and .225 or .5,
            (split and (mobile and y-53 or H/2+6) or initial)/H)
        brandScale.Scale=mobile and .88 or 1
        if transition then
            local ticket=revision
            logoMove=glide(brand,{Position=target},revealDelay)
            task.delay(contourFade,function()
                if w.dead or ticket~=revision then return end
                arrangeContours(W,H,split)
                for _,layer in {topFade,lower} do glide(layer,{GroupTransparency=0},revealDelay-contourFade) end
            end)
        else
            w:animate(brand,{Position=target},0)
        end
        if content then
            pageScale.Scale=s
            w:animate(content,{Position=offset(x,y)},0)
        end
        return x,y,W,H
    end
    w:listen(screen:GetPropertyChangedSignal("AbsoluteSize"),function()
        if screen.AbsoluteSize==viewport then return end
        viewport=screen.AbsoluteSize
        w.drag=nil
        settle()
        layout()
    end)
    local skipIntro=false
    local function page(name,side)
        if conceal then conceal() conceal=nil end
        stopDrift()
        settle()
        local old=content
        local first=side and not split
        local instant=minimized or first and skipIntro
        local transition=first and not instant and w:duration("Entrance")>0
        local reverse=old and name=="Authentication" and not first
        if old then old.Interactable=false end
        split=side
        content=w:box(root,0,0,side and 400+2*gutter or 540,500,nil,nil,nil,"CanvasGroup")
        if side then
            Core.make("UIPadding",content,{PaddingLeft=UDim.new(0,gutter),PaddingRight=UDim.new(0,gutter)})
        end
        content.Name=name
        pageScale=Core.make("UIScale",content,{})
        local x,y,W,H=layout(transition)
        if old then motion.change(old,content,x,y,W,H,first,reverse,instant) end
        return content,W,H
    end
    local function center(p,s,y,h,role,color)
        return w:label(p,s,0,y,400,h,role,color,"Center")
    end
    local function action(p,id,s,x,y,width,fn,primary,h)
        h=h or 46
        local box=w:box(p,x,y,width,h,11,primary and "Accent" or "White",primary and 0 or .88)
        w:rim(box,primary and .6 or .84)
        local caption=w:label(box,s,4,0,width-8,h,primary and "SectionTitle" or "Body",primary and "Panel" or "White","Center")
        caption.TextSize=primary and 23 or 19
        local glyph=width<300 and ({Copy="copy",CopyCode="copy",Open="external-link"})[id]
        if glyph then
            local line=w:box(box,0,0,width,h)
            Core.make("UIListLayout",line,{
                FillDirection=Enum.FillDirection.Horizontal,SortOrder=Enum.SortOrder.LayoutOrder,
                HorizontalAlignment=Enum.HorizontalAlignment.Center,VerticalAlignment=Enum.VerticalAlignment.Center,
                Padding=UDim.new(0,8),
            })
            local mark=lucide(w,line,glyph,0,0,20,primary and "Panel" or "Text")
            caption.Parent=line
            caption.LayoutOrder=1
            caption.TextSize=18
            caption.TextTruncate=Enum.TextTruncate.None
            caption.Size=offset(0,h)
            caption.AutomaticSize=Enum.AutomaticSize.X
            w:listen(caption:GetPropertyChangedSignal("Text"),function()
                mark.Visible=caption.Text==s
            end)
        end
        local btn=w:button(box,0,0,width,h,fn,13)
        btn.Name=id
        return caption,btn
    end
    local function link(p,id,s,x,y,width,fn)
        if id=="Register" or id=="Recover" or id=="Activate" then
            local anchor=id=="Register" and 0 or id=="Recover" and 1 or .5
            local pad=10
            local b=w:button(p,x+anchor*width+(2*anchor-1)*pad,y,0,34,fn,9)
            b.Name=id
            b.AnchorPoint=Vector2.new(anchor,0)
            b.AutomaticSize=Enum.AutomaticSize.X
            Core.make("UIPadding",b,{PaddingLeft=UDim.new(0,pad),PaddingRight=UDim.new(0,pad)})
            local text=w:label(b,s,0,0,0,34,"Description","Accent","Center")
            text.TextTruncate=Enum.TextTruncate.None
            text.AutomaticSize=Enum.AutomaticSize.X
            return b
        end
        w:label(p,s,x,y,width,34,"Description","Text","Center")
        local b=w:button(p,x,y,width,34,fn,9)
        b.Name=id
        return b
    end
    local splash,splashW,splashH=page("Splash")
    local intro=w:duration(.62)
    if intro>0 then shell.Position=UDim2.new(.5,dx,.5,dy+18) end
    shellTween=glide(shell,{Position=UDim2.new(.5,dx,.5,dy),GroupTransparency=0},intro,Enum.EasingStyle.Cubic,Enum.EasingDirection.Out)
    local revealAt=os.clock()+w:duration(motion.launchDuration)
    if intro>0 then
        motion.launch(splash,splashW,splashH,pageScale.Scale,brandScale.Scale)
        for i,layer in {upper,lower} do
            local zoom=Core.make("UIScale",layer,{Scale=1})
            local drift=tweenService:Create(zoom,TweenInfo.new(4+i,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Scale=1.055})
            drift:Play()
            drifts[zoom]=drift
            layer.Destroying:Once(function() drift:Cancel() end)
        end
    end
    local skipSplash=w:button(splash,0,0,540,500,function()
        motion.finish()
        skipIntro=true
        revealAt=0
    end,0,true)
    skipSplash.Name="SkipIntro"
    skipSplash.ZIndex=4
    w:label(splash,"Initializing KK Account…",0,282,540,38,"SectionTitle","Text","Center").TextSize=24
    local track=w:box(splash,70,326,400,8,4,"White",.83)
    local light=w:box(track,0,0,0,8,4,"White")
    w:gradient(light,"Accent","Secondary")
    local function progress(n)
        if splash~=content then return end
        local complete=n==260
        local duration=complete and math.clamp(revealAt-os.clock()-.18,.2,1.18) or .75
        glide(light,{Size=offset(400*n/260,8)},duration)
        if complete and not skipIntro then revealAt=math.max(revealAt,os.clock()+w:duration(duration)) end
    end
    local step=w:label(splash,"Checking device…",0,345,540,34,"Body","Muted","Center")
    progress(86)
    if host.preview then
        w:label(screen,"DEMO",12,0,68,24,"Caption","White","Center").Position=UDim2.new(0,12,1,-34)
    end
    local function linkField(window, panel, x, y, width, url)
        local strip = window:box(panel, x, y, width, 38, 11, "Panel", .1)
        local ring = window:rim(strip, .88)
        local field = window:label(strip, url, 6, 0, width-12, 38, "Caption", "Muted", "Center", true)
        field.TextEditable = false
        field.TextTruncate = Enum.TextTruncate.None
        field.ClipsDescendants = true
        field.Focused:Connect(function()
            window:animate(ring, {Transparency=.35})
            field.CursorPosition = #field.Text+1
            field.SelectionStart = 1
        end)
        field.FocusLost:Connect(function() window:animate(ring, {Transparency=.88}) end)
        return field
    end

    local account, cancelled, remember, greetingEnds
    local remembered=false
    local temporary=host.vault and host.vault.temporary
    remember = device.rememberDefault
    local serial = 0
    local function cancel()
        serial += 1
        cancelled = true
    end
    if owner and owner.gui then
        w:listen(owner.gui.Destroying,cancel)
    end
    local function current(n)
        return not w.dead and not cancelled and serial == n and screen.Parent~=nil
    end
    -- Every network call has a UI deadline. Late callbacks cannot write a
    -- credential, restart the app or replace a newer login attempt.
    local function invoke(n, fn, ...)
        local args = table.pack(...)
        local reply
        local abandoned = false
        task.spawn(function()
            local result = table.pack(pcall(fn, table.unpack(args, 1, args.n)))
            if abandoned and result[1] and result[2] then
                if fn == device.begin then device.cancel(result[2].device_code)
                elseif fn == device.poll or fn == device.signIn then device.revoke(result[2]) end
                return
            end
            reply = result
        end)
        local untilTime = os.clock()+12
        while current(n) and not reply and os.clock() < untilTime do task.wait() end
        abandoned = true
        if not reply or not reply[1] then return nil, "Connection timed out" end
        return table.unpack(reply, 2, reply.n)
    end
    local function panel(p,x,y,width,height)
        local bright=p.Name~="Welcome"
        local box=w:box(p,x,y,width,height,14,bright and "White" or "Panel",bright and .92 or .66)
        return box,w:rim(box,.69)
    end
    local function fitLabel(label,maximum)
        label.TextTruncate=Enum.TextTruncate.None
        label.TextScaled=true
        label.TextWrapped=false
        Core.make("UITextSizeConstraint",label,{MinTextSize=12,MaxTextSize=maximum})
        return label
    end
    local function heading(p,title,subtitle)
        fitLabel(w:label(p,title,0,15,400,42,"Brand","White"),39)
        fitLabel(w:label(p,subtitle,0,54,400,26,"Body","Muted"),19)
    end
    local function finishIntro()
        while current(0) and os.clock()<revealAt do
            task.wait(math.min(.05,revealAt-os.clock()))
        end
    end
    local login,readyBar,readyLabel,proceed,skipLabel
    local stages={"Connecting to game…","Loading settings…","Preparing tools…","Building interface…","Workspace ready"}
    local reached=0
    local function stage(index)
        if w.dead or not readyBar or index<=reached or not stages[index] then return end
        reached=index
        readyLabel.Text=stages[index]
        w:animate(readyBar,{Size=offset(400*index/#stages,8)},"Normal")
    end
    local function verify(n, token, saved)
        progress(172)
        local data, reason, code, denied = invoke(n, device.check, token)
        if data and current(n) then progress(260) end
        finishIntro()
        if not current(n) then
            if not saved then task.spawn(device.revoke,token) end
            return
        end
        -- Brief network outages after a transfer must not turn into a manual
        -- pairing prompt. Always stop on an explicit denial or expired grant.
        if saved then
            for _,seconds in ipairs({2,4,8,15,30,60,60,60}) do
                if data or denied or not (code=="network" or code=="server" or code=="rate"
                    or code==nil and reason=="Connection timed out") then break end
                step.Text="Reconnecting · retry in "..seconds.."s"
                task.wait(seconds)
                if not current(n) then return end
                local pending=invoke(n,device.saved)
                if not current(n) then return end
                if pending~=token then return login("Sign in again") end
                data, reason, code, denied = invoke(n, device.check, token)
                if data and current(n) then
                    progress(260)
                    finishIntro()
                end
                if not current(n) then return end
            end
        end
        if not data then
            if not saved then task.spawn(device.revoke,token) end
            if denied and saved then invoke(n, device.forget) end
            if not current(n) then return end
            return login(reason, saved and not denied and token or nil, nil, code)
        end
        if not saved and not remember then invoke(n, device.forget) end
        if not current(n) then return end
        local stored = invoke(n, device.accept, token, remember and not saved)
        if not current(n) then return end
        remembered=stored and (saved or remember) or false
        local transitioning=not split and not skipIntro
        local p=page("Welcome",true)
        heading(p,saved and "Welcome back!" or "Signed in",
            remembered and "This device is remembered." or "This session won’t be saved.")
        local wipe=w:box(p,358,20,0,36)
        wipe.ClipsDescendants=true
        local check=lucide(w,wipe,"circle-check",0,0,36,"Accent")
        check.ImageTransparency=1
        local function confirm()
            if w.dead or content~=p then return end
            glide(wipe,{Size=offset(36,36)},.42)
            w:animate(check,{ImageTransparency=0},"Entrance")
        end
        local delay=w:duration(transitioning and revealDelay+.15 or .2)
        if delay>0 then task.delay(delay,confirm) else confirm() end
        local card,edge=panel(p,0,103,400,232)
        card.BackgroundTransparency=.45
        edge.Transparency=.8
        local avatar=w:box(card,20,17,54,54,27,"Accent",.78)
        portrait(w,avatar,data,54)
        local badges=table.concat(data.badges or {}," · ")
        local role=roleName(data.role)..(badges~="" and " · "..badges or "")
        w:label(card,data.username,90,16,290,30,"SectionTitle","White").TextSize=23
        w:label(card,role,90,46,290,24,"Description","Accent")
        w:box(card,20,87,360,1,nil,"Muted",.78)
        local function detail(y,key,value,color)
            w:label(card,key,20,y,126,31,"Description","Muted")
            w:label(card,value,150,y,230,31,"Body",color or "Text","Right").TextSize=18
        end
        local ends=data.license.ends
        detail(98,"KK ID",tostring(data.kkid))
        detail(129,ends and "Valid until" or "License",ends and os.date("!%Y-%m-%d",ends) or "Lifetime","Accent")
        detail(160,"Active profile",data.profile~="" and data.profile or "Unnamed")
        detail(191,"Profiles used",string.format("%s / %s",data.used,data.license.slots))
        readyLabel=w:label(p,"Preparing workspace…",0,354,400,28,"Description","Text")
        local track=w:box(p,0,390,400,8,4,"White",.83)
        readyBar=w:box(track,0,0,0,8,4,"White")
        w:gradient(readyBar,"Accent","Secondary")
        stage(1)
        local function skip()
            proceed=true
            skipLabel.Text=reached==#stages and "Opening…" or "Opening when ready…"
        end
        skipLabel=action(p,"Continue","Skip",0,422,400,skip,false,48)
        w:button(p,0,0,400,412,skip,0,true).Name="SkipWelcome"
        greetingEnds=os.clock()+w:duration((transitioning and revealDelay or 0)+1.55)
        account=data
    end
    function login(reason,retry,method,code)
        serial+=1
        local n=serial
        local issue=reason~=nil and not reason:find("storage")
        local p=page(issue and "ConnectionProblem" or "Authentication",true)
        local busy,pending=false,nil
        local status,primary,first,second,toggle,alternate
        local access={
            no_license={title="License required",text="Activate a key on the official website to continue.",
                detail="Open the website, sign in and activate your KK key. Return here and retry.",icon="link",
                route="activate",actionLabel="Open activation"},
            license_expired={title="License expired",text="Activate a new key or extend your license on the website.",
                detail="The device cannot reconnect until the license is active again.",icon="link",
                route="activate",actionLabel="Open activation"},
            license_revoked={title="License revoked",text="This license was revoked. Check your account on the website.",
                detail="Activate a valid license before reconnecting this device.",icon="eye-off",
                route="license",actionLabel="Open license"},
            feature={title="Feature unavailable",text="This license does not include the required feature.",
                detail="Check your license on the website.",icon="eye-off",route="license",
                actionLabel="Open license"},
            limit={title="No free slots",text="Select an active profile on the website.",
                detail="Another device can use the same profile without taking a second slot.",
                icon="layout-grid",route="profiles",actionLabel="Manage profiles"},
            profile={title="Profile unavailable",text="The selected profile is no longer active.",
                detail="Choose or create an active profile on the website, then reconnect this device.",
                icon="layout-grid",route="profiles",actionLabel="Manage profiles"},
            account_suspended={title="Account suspended",text="This KK Account cannot use KARTA right now.",
                detail="Check your account on the website or contact support.",icon="eye-off",
                route="account",actionLabel="Open account"},
            device_revoked={title="Device revoked",text="This device was disconnected from your KK Account.",
                detail="Sign in again to connect this device, or review devices on the website.",
                icon="wifi-off",route="devices",actionLabel="Open devices",relogin=true},
            device_expired={title="Session expired",text="This device session has expired.",
                detail="Sign in again to connect this device.",icon="wifi-off",
                route="devices",actionLabel="Open devices",relogin=true},
        }
        local function back()
            if not current(n) then return end
            if pending then task.spawn(device.cancel,pending) end
            if busy or retry then login() else cancel() end
        end
        closeLogin=function()
            if pending then task.spawn(device.cancel,pending) pending=nil end
            cancel()
        end
        local function message(s)
            if current(n) and status then status.Text=s end
        end
        local feedback
        local function help(route,copyOnly)
            local source=p
            local text,manual=device.visit(route,nil,copyOnly~=false)
            if not current(n) or p~=source then return end
            local label=status or primary
            if not label then return end
            local stamp={original=label.Text}
            if feedback and label.Text==feedback.text then stamp.original=feedback.original end
            stamp.text=manual and "Clipboard unavailable" or text=="Copied" and "Link copied" or text
            feedback=stamp
            label.Text=stamp.text
            task.delay(2,function()
                if current(n) and p==source and feedback==stamp and label.Text==stamp.text then
                    label.Text=stamp.original
                    feedback=nil
                end
            end)
        end
        local footerHeight,linkGap=44,10
        local function links(buttonY,activation)
            local y=buttonY+footerHeight+linkGap
            if activation then
                link(p,"Register","Create account",0,y,120,function() help("register") end)
                link(p,"Activate","Activate key",144,y,112,function() help("activate") end)
                link(p,"Recover","Forgot password?",256,y,144,function() help("recover") end)
            else
                link(p,"Register","Create account",0,y,128,function() help("register") end)
                link(p,"Recover","Forgot password?",258,y,142,function() help("recover") end)
            end
        end
        local function start(browser,resume)
            if busy or not current(n) then return end
            busy=true
            for _,b in {first,second,toggle,alternate} do b.Interactable=false end
            primary.Text="Connecting…"
            if retry and resume then return verify(n,retry,true) end
            local began=os.clock()
            local challenge,err,problem=invoke(n,device.begin)
            if not current(n) then
                if challenge then task.spawn(device.cancel,challenge.device_code) end
                return
            end
            if not challenge then return login(err,nil,browser,problem) end
            pending=challenge.device_code
            local pin=challenge.user_code
            local browserCode=browser and pin or nil
            local deadline=began+challenge.expires_in
            local interval=math.clamp(tonumber(challenge.interval) or 5,5,30)
            p=page(browser and "BrowserConfirmation" or "DeviceCode",true)
            local address=device.link("pair"):gsub("^https://","")
            local label
            local copyCaption,copyTicket
            local function copied()
                if not current(n) or not pending then return end
                local stamp={}
                copyTicket=stamp
                copyCaption.Text="Copied!"
                copyCaption.TextTransparency=.75
                w:animate(copyCaption,{TextTransparency=0},"Entrance")
                task.delay(1.6,function()
                    if current(n) and pending and stamp==copyTicket then
                        copyCaption.Text=browser and "Copy link" or "Copy code"
                    end
                end)
            end
            local feedbackUntil=0
            local function feedback(text)
                feedbackUntil=os.clock()+2
                message(text)
            end
            local function visit(copy)
                task.spawn(function()
                    local result,manual=device.visit("pair",browserCode,copy)
                    if not current(n) or not pending then return end
                    if copy and result=="Copied" then return copied() end
                    feedback(manual and "Clipboard unavailable" or result=="Copied" and "Link copied" or result)
                end)
            end
            if browser then
                heading(p,"Continue in browser","Match this code on the website before approving.")
            else
                heading(p,"Use device code","Enter this code on the KK website.")
            end
            local card,edge=panel(p,0,103,400,162)
            card.BackgroundColor3=w.colors.Panel
            card.BackgroundTransparency=.45
            edge.Color=w.colors.Accent
            edge.Transparency=.6
            local caption=center(card,browser and "Confirmation code" or "Device code",16,26,"SectionTitle","Accent")
            caption.TextSize=19
            local display=pin:sub(1,5).."  "..pin:sub(6)
            fitLabel(w:label(card,display,10,37,380,61,"Brand","White","Center"),43)
            w:box(card,18,106,364,1,nil,"Muted",.78)
            fitLabel(w:label(card,address,10,114,380,38,"Body","Accent","Center"),19)
            status=center(p,"",276,38,"Body","Text")
            local function tick()
                if not current(n) or not pending then return end
                local left=math.max(0,math.ceil(deadline-os.clock()))
                if os.clock()>=feedbackUntil then
                    local format=browser and "Waiting for approval   ·   %d:%02d" or "Code expires in %d:%02d"
                    status.Text=string.format(format,math.floor(left/60),left%60)
                end
                if left>0 then task.delay(1,tick) end
            end
            tick()
            local function copyValue()
                if browser then return visit(true) end
                if host.copy then
                    local ok,result=pcall(host.copy,pin)
                    if ok and result~=false then return copied() end
                end
                feedback("Clipboard unavailable")
            end
            label,second=action(p,"Open","Open website",browser and 0 or 206,326,194,function() visit(false) end,browser,48)
            copyCaption=action(p,browser and "Copy" or "CopyCode",browser and "Copy link" or "Copy code",
                browser and 206 or 0,326,194,copyValue,not browser,48)
            local backY=384
            action(p,"Back","Back",0,backY,400,back,false,footerHeight)
            links(backY)
            if browser and host.open and not host.preview then visit(false) end
            repeat
                task.wait(math.min(host.preview and .25 or interval,math.max(0,deadline-os.clock())))
                if not current(n) then return end
                if os.clock()>=deadline then break end
                local token, why, problem = invoke(n, device.poll, pending)
                if not current(n) then
                    if token then task.spawn(device.revoke,token) end
                    return
                end
                if token == nil then
                    task.spawn(device.cancel,pending)
                    return login(why,nil,browser,problem)
                end
                if token then
                    pending=nil
                    second.Interactable=false
                    label.Text="Checking access…"
                    return verify(n, token, false)
                end
            until os.clock() >= deadline
            task.spawn(device.cancel,pending)
            login("Code expired · try again",nil,browser,"expired")
        end
        if issue then
            local state=access[code or ""]
            if state then
                heading(p,state.title,state.text)
                local box=panel(p,0,124,400,98)
                local icon=w:box(box,18,22,58,58,14,"White",.86)
                lucide(w,icon,state.icon,10,10,38,"Secondary")
                w:label(box,reason,90,12,298,32,"SectionTitle","White").TextSize=20
                w:label(box,state.detail,90,44,292,47,"Description","Text").TextWrapped=true
                status=center(p,"",405,18,"Caption","Muted")
                if state.relogin then
                    primary,first=action(p,"Retry","Sign in again",0,244,400,function() login() end,true,50)
                    local ignored
                    ignored,alternate=action(p,"Open",state.actionLabel,0,304,400,function() help(state.route,false) end)
                else
                    primary,first=action(p,"Open",state.actionLabel,0,244,400,function() help(state.route,false) end,true,50)
                    local ignored
                    ignored,alternate=action(p,"Retry","Retry",0,304,400,function() start(method~=false,true) end)
                end
                local ignored
                ignored,second=action(p,"DeviceCode","Use device code",0,358,400,function() start(false) end)
                return
            end
            local expired=reason:find("expired")~=nil
            heading(p,expired and "Code expired" or "Connection problem",expired and "Request a fresh code to link this device." or "We could not connect to KK Account.")
            local box=panel(p,0,124,400,98)
            local icon=w:box(box,18,22,58,58,14,"White",.86)
            lucide(w,icon,"wifi-off",10,10,38,"Secondary")
            w:label(box,reason,90,12,298,32,"SectionTitle","White").TextSize=20
            w:label(box,"Check your connection or try another sign-in method.",90,44,292,47,"Description","Text").TextWrapped=true
            primary,first=action(p,"Retry","Retry",0,244,400,function() start(method~=false,true) end,true,50)
            local ignored
            ignored,alternate=action(p,"Browser","Continue in browser",0,304,400,function() start(true) end)
            ignored,second=action(p,"DeviceCode","Use device code",0,358,400,function() start(false) end)
            return
        end
        w:label(p,"Welcome back!",0,15,364,42,"Brand","White").TextSize=39
        local function input(name,placeholder,y)
            local box=w:box(p,0,y,400,48,11,"Panel",.48)
            local edge=w:rim(box,.69)
            local field=w:label(box,"",16,0,368,48,"Body","White","Left",true)
            field.Name=name
            field.TextEditable=true
            field.ClearTextOnFocus=false
            field.PlaceholderText=placeholder
            field.PlaceholderColor3=w.colors.Muted
            edge.Color=w.colors.Accent
            field.Focused:Connect(function() w:animate(edge,{Transparency=.12},"Fast") end)
            field.FocusLost:Connect(function() w:animate(edge,{Transparency=.69},"Fast") end)
            field.ClipsDescendants=true
            return field,box,edge
        end
        local username,userBox,userEdge=input("KK username or email","Username or email",104)
        local password,box,passEdge=input("KK password","Password",162)
        password.TextTransparency=1
        password.PlaceholderText=""
        password.Size=offset(314,48)
        local mask=w:label(box,"Password",16,0,314,48,"Body","Muted")
        mask.Active=false
        mask.ZIndex=password.ZIndex+1
        local eyeFill=w:box(box,358,8,32,32,10,"Accent",1)
        local eye=lucide(w,eyeFill,"eye",5,5,22,"Text")
        local hidden=lucide(w,eyeFill,"eye-off",5,5,22,"Text")
        hidden.ImageTransparency=1
        local revealed=false
        local function reveal(value)
            revealed=value
            mask.Visible=not value
            password.TextTransparency=value and 0 or 1
            w:animate(eye,{ImageTransparency=value and 1 or 0},"Fast")
            w:animate(hidden,{ImageTransparency=value and 0 or 1},"Fast")
        end
        conceal=function() reveal(false) end
        local eyeButton=w:button(box,351,2,46,44,function()
            if not busy then reveal(not revealed) end
        end,10,true)
        eyeButton.Name="RevealPassword"
        local hovering,selected=false,false
        local function tintEye(pressed)
            local alpha=pressed and .78 or (hovering or selected) and .88 or 1
            w:animate(eyeFill,{BackgroundTransparency=alpha},"Fast")
        end
        eyeButton.MouseEnter:Connect(function() hovering=true tintEye() end)
        eyeButton.MouseLeave:Connect(function() hovering=false tintEye() end)
        eyeButton.MouseButton1Down:Connect(function() tintEye(true) end)
        eyeButton.MouseButton1Up:Connect(function() tintEye() end)
        eyeButton.SelectionGained:Connect(function() selected=true tintEye() end)
        eyeButton.SelectionLost:Connect(function() selected=false tintEye() end)
        local caps=w:label(box,"CAPS",284,0,60,48,"Caption","Secondary","Center")
        caps.Visible=false
        local inputService=game:GetService("UserInputService")
        local function showCaps(on)
            caps.Visible=on
            password.Size=offset(on and 260 or 314,48)
            mask.Size=password.Size
        end
        local lastLength=0
        password:GetPropertyChangedSignal("Text"):Connect(function()
            local count=utf8.len(password.Text) or 0
            mask.Text=count==0 and "Password" or string.rep("•",math.min(24,count))
            if count==0 then
                showCaps(false)
                reveal(false)
            elseif count==lastLength+1 and password:IsFocused() and inputService.KeyboardEnabled then
                -- Only infer from a typed Latin letter, never from a pasted password.
                local cursor=password.CursorPosition
                local pos=cursor>1 and utf8.offset(password.Text,cursor-1)
                local letter=pos and password.Text:sub(pos,pos) or ""
                if letter:match("^[a-zA-Z]$") then
                    local shift=inputService:IsKeyDown(Enum.KeyCode.LeftShift) or inputService:IsKeyDown(Enum.KeyCode.RightShift)
                    showCaps((letter==letter:upper())~=shift)
                end
            end
            lastLength=count
        end)
        password.FocusLost:Connect(function() showCaps(false) end)
        local tabbing=false
        local function focusNext()
            if tabbing or busy or content~=p or minimized then return end
            tabbing=true
            local target=username:IsFocused() and password or username
            task.defer(function()
                if current(n) and content==p and not minimized then target:CaptureFocus() end
                tabbing=false
            end)
        end
        local tab=inputService.InputBegan:Connect(function(key)
            if not current(n) or content~=p or p.Name~="Authentication" or minimized then return end
            if key.KeyCode==Enum.KeyCode.Tab and (username:IsFocused() or password:IsFocused()) then focusNext() end
            if key.KeyCode==Enum.KeyCode.CapsLock and password:IsFocused() then showCaps(not caps.Visible) end
        end)
        username.Destroying:Once(function() tab:Disconnect() end)
        local shaking={}
        local function invalid(target,stroke,y)
            local id=(target:GetAttribute("Shake") or 0)+1
            target:SetAttribute("Shake",id)
            stroke.Color=Color3.fromHex(w.theme=="Pearl" and "A32142" or "FF8087")
            w:animate(stroke,{Transparency=.12},"Fast")
            local duration=w:duration(.48)
            if duration>0 and not shaking[target] then
                local start=os.clock()
                local frames=game:GetService("RunService").RenderStepped
                shaking[target]=frames:Connect(function()
                    local t=math.clamp((os.clock()-start)/duration,0,1)
                    if t>=1 or not current(n) or content~=p or minimized then
                        shaking[target]:Disconnect()
                        shaking[target]=nil
                        if target.Parent then target.Position=offset(0,y) end
                        return
                    end
                    local x=-10*math.sin(4*math.pi*t)*(1-.8*t)
                    target.Position=offset(x,y)
                end)
            end
            task.delay(.8,function()
                if not current(n) or content~=p or target:GetAttribute("Shake")~=id then return end
                stroke.Color=w.colors.Accent
                w:animate(stroke,{Transparency=.69},"Fast")
            end)
        end
        local _,renderRemember=w:switchTrack(p,351,217,49,26)
        w:label(p,"Remember this device",0,215,336,30,"Body","White")
        status=fitLabel(w:label(p,"Sign in to your KK Account.",0,54,400,26,"Body","Muted"),19)
        toggle=w:button(p,0,214,400,32,function()
            if busy or not device.canRemember then return end
            remember=not remember
            renderRemember(remember)
        end)
        if not device.canRemember then remember=false toggle.Interactable=false end
        toggle.Name="Remember"
        renderRemember(remember,"initial")
        local function submit()
            if busy or not current(n) then return end
            local missingName=not username.Text:find("%S")
            local missingPassword=password.Text==""
            if missingName then invalid(userBox,userEdge,104) end
            if missingPassword then invalid(box,passEdge,162) end
            if missingName or missingPassword then
                return message(missingName and missingPassword and "Enter your username and password"
                    or missingName and "Enter your username or email" or "Enter your password")
            end
            busy=true
            local secret=password.Text
            password.Text=""
            message("Checking KK Account…")
            local token,why,problem=invoke(n,device.signIn,username.Text,secret)
            secret=nil
            if not current(n) then
                if token then task.spawn(device.revoke,token) end
                return
            end
            if token then return verify(n,token,false) end
            busy=false
            if problem=="invalid_credentials" then invalid(box,passEdge,162) end
            message(why or "Try again")
        end
        username.FocusLost:Connect(function(enter) if enter and not busy then password:CaptureFocus() end end)
        password.FocusLost:Connect(function(enter) if enter and not tabbing then submit() end end)
        primary,first=action(p,"SignIn","Sign in",0,263,400,submit,true,48)
        w:box(p,0,341,174,1,nil,"Muted",.73)
        w:box(p,226,341,174,1,nil,"Muted",.73)
        center(p,"or",326,30,"Caption","Muted")
        local alt
        local methodsY=370
        alt,alternate=action(p,"Browser","Browser",0,methodsY,194,function() start(true) end,false,footerHeight)
        local code
        code,second=action(p,"DeviceCode","Device code",206,methodsY,194,function() start(false) end,false,footerHeight)
        if not host.request then
            for _,b in {first,alternate,second} do b.Interactable=false end
            for _,label in {primary,alt,code} do label.TextTransparency=.5 end
            message("Connection unavailable")
        end
        links(methodsY,true)
    end
    task.defer(function()
        local token,storageError=invoke(0,device.saved)
        if storageError then device.canRemember=false remember=false end
        if not current(0) then return end
        if token then
            step.Text="Checking license and profile"
            verify(0,token,true)
        else
            progress(260)
            step.Text="Ready to sign in"
            finishIntro()
            if host.preview and host.stage then host.stage("Splash") end
            if current(0) then login(storageError) end
        end
    end)
    while not account and not cancelled and screen.Parent do task.wait() end
    if not account then
        cancel()
        w:Destroy()
        return nil
    end

    if onReady then onReady(device,account,remembered) end
    local api = {UI=KartaUI}
    local available = true
    local function deadlineFor(identity)
        return os.clock()+math.min(identity.expires, identity.license.ends or identity.expires)-identity.seen
    end
    local untilTime = deadlineFor(account)
    local generation = 0
    local closed = false
    local startStatistics, stream
    local function stopStatistics()
        if stream then
            stream:abort()
            stream=nil
        end
    end
    local function syncStatistics()
        if localSession or host.offline or host.preview or not startStatistics or not available
            or closed or not account or not table.find(account.license.features,"stats") then
            stopStatistics()
            return
        end
        if stream then return end
        local session, ticket, pid = device, generation, account.profile_id
        stream = startStatistics(session, function()
            return session == device and ticket == generation and available and not closed
                and account and account.profile_id == pid and os.clock() < untilTime
        end)
    end
    function api.bindStatistics(start)
        if startStatistics or closed then return end
        startStatistics = start
        syncStatistics()
    end
    function api.finishStatistics()
        if stream and not stream:stopped() then
            local ok = pcall(stream.finish,stream)
            if not ok then stopStatistics() end
        end
    end
    -- Licensed delivery only. The device adapter keeps the bearer private.
    function api.loader(op, data)
        if closed or not available or os.clock()>=untilTime or type(device.loader)~="function" then
            return nil,"disconnected",0
        end
        local revision=generation
        local result, reason, status = device.loader(op, data)
        if revision~=generation or closed or not available or os.clock()>=untilTime then
            return nil,"disconnected",0
        end
        return result, reason, status
    end
    -- The diagnostic build uses only the signed-in owner's current profile.
    function api.farmDirectory()
        if closed or not available or not account or account.role~="owner"
            or os.clock()>=untilTime or not account.profile_id:match("^[%w_-]+$") then return end
        local player=game:GetService("Players").LocalPlayer
        if not player or player.UserId~=1582743553 then return end
        return "KK/farm-reports/"..tostring(account.kkid).."_"..account.profile_id.."_MAIN"
    end
    function api.farmPost(dir,op,body)
        if not dir or dir~=api.farmDirectory() or (op~="incidents" and op~="diagnostic-permissions") then
            return nil,"disconnected"
        end
        local revision=generation
        local session=device
        local reply
        local worker=task.spawn(function()
            reply=table.pack(pcall(session.telemetry,op,body))
        end)
        local deadline=os.clock()+25
        while not reply and revision==generation and not closed and os.clock()<deadline do task.wait(0.1) end
        if not reply then pcall(task.cancel,worker) end
        if revision~=generation or dir~=api.farmDirectory() then return nil,"disconnected" end
        if not reply or not reply[1] then return nil,"network" end
        return reply[2],reply[3]
    end
    api.connection = table.freeze({
        request=function(module, operation)
            if closed or not available or os.clock()>=untilTime then return nil,"disconnected" end
            local revision = generation
            local session=device
            local reply
            task.spawn(function()
                reply=table.pack(pcall(session.request,module,operation))
            end)
            local deadline=os.clock()+12
            while not reply and revision==generation and not closed and os.clock()<deadline do task.wait() end
            if revision~=generation or not available or closed or os.clock()>=untilTime then return nil,"disconnected" end
            if not reply or not reply[1] then return nil,"network" end
            return reply[2],reply[3]
        end,
    })
    if host.preview then api.previewData = account end
    api.stage=stage
    function api.status(text)
        if type(text)=="string" and #text>0 and #text<=80 and readyLabel and not w.dead then
            readyLabel.Text=text
        end
    end
    function api.reveal(window)
        if w.dead then return end
        if window.dead then w:Destroy() return end
        if not onReady then
            local shutdown=window.shutdown
            function window:shutdown()
                api.finishStatistics()
                local draining, session = stream, device
                local function release()
                    closed,available=true,false
                    generation+=1
                    stopStatistics()
                    session.release()
                end
                if draining and not draining:stopped() then
                    task.spawn(function()
                        local untilAt = os.clock()+16
                        while not draining:stopped() and os.clock()<untilAt do task.wait(.1) end
                        release()
                    end)
                else release() end
                if shutdown then shutdown(self) end
            end
        end
        local frame=window.root.Parent
        frame.Visible=false
        if host.preview and host.stage then host.stage("Welcome") end
        stage(#stages)
        skipLabel.Text="Open now"
        local function finish()
            if not window.dead and window.root.Parent==frame then
                if tile.placed and window.restoreButton then window.restoreButton.Position=tile.launcher.Position end
                if minimized and not window.minimized and window.Minimize then window:Minimize(true,true) end
                frame.Visible=true
            end
            w:Destroy()
        end
        local function skip()
            return proceed or minimized or window.minimized or w.dead or window.dead or not screen.Parent
                or window.root.Parent~=frame or w:duration("Entrance")==0 or window:duration("Entrance")==0
        end
        -- Workspace services can start immediately. Only the disposable account
        -- layer animates, leaving the live window's layout and controls intact.
        local readyAt=math.max(greetingEnds,os.clock()+w:duration("Normal"))
        local function play()
            local step=game:GetService("RunService").RenderStepped
            while not skip() and os.clock()<readyAt do step:Wait() end
            -- After the host restores the saved position, an explicit drag
            -- takes precedence, including on Skip and with motion disabled.
            if (dx~=0 or dy~=0) and not window.dead and not window.minimized then frame.Position=shell.Position end
            if skip() then return end
            -- The host and the preview can mount their windows in different
            -- GUI containers. Keep the outgoing layer above its destination.
            screen.DisplayOrder=math.max(screen.DisplayOrder,window.gui.DisplayOrder+1)
            if screen.Parent~=window.gui.Parent then screen.Parent=window.gui.Parent end
            motion.finish()
            opening=true
            w.drag=nil
            grip.Active=false
            local ticket=revision
            local cover=w:button(shell,0,0,0,0,function() proceed=true end,0,true)
            cover.Name="SkipWorkspaceReveal"
            cover.Size=UDim2.fromScale(1,1)
            cover.ZIndex=10
            revealWorkspace(w,window,{
                shell=shell,root=root,content=content,bar=readyBar,divider=divider,version=version,
                brand=brand,logo=logo,subtitle=subtitle,zoom=brandScale,scale=scale.Scale,
            },function() return skip() or ticket~=revision end,step)
        end
        task.defer(function()
            local ok,reason=pcall(play)
            finish()
            if not ok and host.preview then error(reason,0) end
        end)
    end
    local attached = false
    function api.attach(ui)
        assert(not attached, "Account already attached")
        attached = true
        -- The live host exposes its Settings and Debug tabs. Keep the account
        -- summary inside Settings; device actions are diagnostics and live in
        -- Debug. The old standalone KK Account tab is intentionally gone.
        local hostControls = ui.controls
        local tab = hostControls and hostControls.config or ui.AddTab("Settings")
        local debugTab = hostControls and hostControls.debug or tab
        ui.accountConnection = api.connection
        local profile = tab.AddFolder("Profile")
        local f = debugTab.AddFolder("Connection")
        local busy, disconnected = false, false
        local function date(seconds)
            return seconds and os.date("!%Y-%m-%d %H:%M UTC", seconds) or "—"
        end
        f.Inline(function(parent, y, width)
            if disconnected then return 0 end
            local view = ui.window
            local row = view:glass(parent, 0, y, width, 87, 18, "Glass", "Panel", .04, false)
            local avatar = view:box(row, 14, 14, 58, 58, 29, "Active")
            portrait(view,avatar,account,58)
            view:label(row, account.display and account.display ~= "" and account.display or account.username, 88, 12, width-102, 32, "SectionTitle")
            view:label(row, "@" .. account.username .. "   ·   KK " .. tostring(account.kkid), 88, 44, width-102, 26, "Caption")
            row.Size=UDim2.fromOffset(width,128)
            local role=roleName(account.role)
            local marks=table.concat(account.badges or {},"  /  ")
            view:label(row,role,16,84,96,28,"NavigationLabel","Text")
            if marks~="" and width>156 then
                local badge=view:box(row,116,85,math.min(width-132,26+8*#marks),26,10,"Active")
                view:label(badge,marks,6,0,math.min(width-132,26+8*#marks)-12,26,"NavigationLabel","Text","Center")
            end
            return 140
        end)
        local labels = {}
        for _, name in {"Account", "Avatar", "License", "Profiles", "Active profile", "Device", "Expires", "Last contact"} do
            labels[name] = f.AddLabel("")
        end
        local function refresh()
            local lic = account.license
            labels.Account.Text = "Account   ·   " .. account.state
            labels.Avatar.Text = "Avatar   ·   " .. (account.avatar_label or "Initials")
            labels.License.Text = "License   ·   " .. (lic.ends and "Timed" or "Lifetime") .. "   /   " .. lic.status .. "   /   " .. (lic.ends and date(lic.ends) or "No expiry")
            labels.Profiles.Text = string.format("Profiles   ·   %d/%d used   ·   %d free", account.used, lic.slots, lic.slots-account.used)
            labels["Active profile"].Text = "Active profile   ·   " .. account.profile
            labels.Device.Text = "Connected   ·   " .. tostring(account.device)
            labels.Expires.Text = "Device expires   ·   " .. date(account.expires)
            labels["Last contact"].Text = "Last contact   ·   " .. date(account.seen)
        end
        refresh()
        local checks=0
        local renewAt=0
        local attempt = 0
        local function watch(session)
            session.onDenied=function(reason)
                if session~=device or closed or disconnected then return end
                attempt+=1
                generation+=1
                stopStatistics()
                disconnected,available,busy=true,false,false
                account=nil
                for _,label in labels do label.Text="" end
                labels.Device.Text=reason
                f.Refresh()
                profile.Refresh()
                session.forget()
            end
        end
        watch(device)
        local function run(logout, manual)
            if disconnected or closed or (busy and not logout) then return end
            busy = true
            attempt += 1
            local ticket = attempt
            local session = device
            if logout then
                stopStatistics()
                generation += 1
                available = false
                disconnected = true
            end
            labels.Device.Text = logout and "Disconnecting…" or "Checking permission…"
            local done = false
            local function finish(result, reason, code, denied, cleared)
                if done or ticket~=attempt or closed then return end
                done, busy = true, false
                if result and not logout and result.profile_id~=account.profile_id then
                    result,reason,denied=nil,"Profile changed · sign in again",true
                end
                -- Runtime entitlement denial ends this binding. Startup vault
                -- recovery still distinguishes entitlement from token validity.
                if code=="license_expired" or code=="license_revoked" or code=="no_license"
                    or code=="account_suspended" or code=="profile" then denied=true end
                available = not logout and result~=nil
                if not available then stopStatistics() end
                if logout or denied then
                    generation += 1
                    disconnected = true
                    if cleared==nil then cleared=session.forget() end
                    account = nil
                    for _,label in labels do label.Text="" end
                    labels.Device.Text = not cleared and "Clear device storage manually"
                        or logout and not result and "Revocation unconfirmed · check the website"
                        or reason or "Disconnected · sign in again"
                elseif result then
                    account = result
                    untilTime=deadlineFor(account)
                    if manual and stream and stream:stopped() then stream=nil end
                    syncStatistics()
                    if remembered and temporary and os.clock()>=renewAt and session.renew() then
                        renewAt=os.clock()+600
                    end
                    refresh()
                else
                    generation += 1
                    labels.Account.Text = "Access paused · refresh to retry"
                    labels.License.Text = reason or "Unable to verify license"
                    labels.Device.Text = "Disconnected · retrying"
                end
                f.Refresh()
                profile.Refresh()
            end
            if not logout and checks>=2 then finish(nil,"Network timeout · retry") return end
            task.delay(12, function() finish(nil,"Network timeout · retry") end)
            task.spawn(function()
                if logout then
                    local result, reason, problem, cleared = session.logout()
                    finish(result,reason,problem,false,cleared)
                else
                    checks+=1
                    local reply=table.pack(pcall(session.check))
                    checks-=1
                    if reply[1] then finish(table.unpack(reply,2,reply.n)) else finish(nil,"Network error") end
                end
            end)
        end
        local function heartbeat()
            if closed or not ui.window or ui.window.dead then return end
            run(false)
            task.delay(120,heartbeat)
        end
        task.delay(120,heartbeat)
        f.AddButton("Refresh connection", function() run(false,true) end)
        local function signIn()
            if busy or closed then return end
            if not disconnected and not localSession then
                ui.Notify("Sign out of this device before switching accounts.")
                return
            end
            busy=true
            local fresh, identity
            local workspaceFrame=ui.window.root.Parent
            local visible=workspaceFrame.Visible
            workspaceFrame.Visible=false
            local loginView=KartaUI.Account(host,function(d,a,persisted) fresh,identity,remembered=d,a,persisted end,ui.window)
            busy=false
            if not loginView then
                if not closed and not ui.window.dead then workspaceFrame.Visible=visible end
                return
            end
            if closed or ui.window.dead then
                task.spawn(fresh.logout)
                loginView.reveal(ui.window)
                return
            end
            generation+=1
            stopStatistics()
            localSession=false
            device,account=fresh,identity
            watch(device)
            untilTime=deadlineFor(account)
            disconnected,available=false,true
            syncStatistics()
            refresh()
            f.Refresh()
            profile.Refresh()
            loginView.reveal(ui.window)
        end
        f.AddButton(localSession and "Connect KK Account" or "Sign in again",signIn)
        local function visit(title,route)
            local view = ui.window
            local width = math.min(view.W-18, 412)
            local panel = view:Overlay(width, 152)
            view:label(panel, title .. " · " .. device.visit(route), 18, 8, width-36, 36, "SectionTitle")
            linkField(view, panel, 14, 49, width-28, device.link(route))
            view:Action(panel, "Done", width-107, 99, 90, function() view:Close() end, true)
        end
        for _, item in {{"Manage account", "account"}, {"Profiles", "profiles"},
            {"License", "license"}, {"Devices", "devices"}, {"Statistics", "stats"},
            {"Telegram", "telegram"}} do
            f.AddButton(item[1],function() visit(item[1],item[2]) end)
        end
        local function signOut()
            if localSession then
                signIn()
                return
            end
            ui.window:Modal({Title="Disconnect device?", Message="You can sign in again here. Other devices stay connected.",
                Confirm="Disconnect", Callback=function(ok) if ok then run(true) end end})
        end
        f.AddButton("Sign out of this device",signOut)
        profile.build=function(view,v)
            if disconnected or not account or localSession then
                view:label(v.host,localSession and "Offline · Statistics are off" or labels.Device.Text,0,0,v.width,38,"Body")
                view:Action(v.host,localSession and "Connect KK Account" or "Sign in again",0,46,math.min(v.width :: number,240),signIn,true)
                return
            end
            local a=table.clone(account)
            a.role,a.badges=roleName(account.role),account.badges or {}
            renderProfile(view,v,a,function(route)
                visit(route=="account" and "Open website" or "Open Telegram",route)
            end,signOut,remembered and "Remembered" or "Session only",available and os.clock()<untilTime)
        end
    end
    return api
end

end)

    return UI.Account({
        build = "c018083c", style = launchStyle(),
        -- Keep a local first launch and offer optional device pairing from Profile.
        localFirst = false,
        vault = clientVault(),
        request = http_request or request, copy = setclipboard,
    })
end)()
if not kk then _G.loading = false return end

local _kkFlow = _KKLoaderFlow({
    crypto = _KKCrypto,
    loaderModule = _KKLoaderModule,
    autoTamper = _KKAutoTamper,
    environment = _kkEnv,
    scan = _kkScan,
    kk = kk,
    game = game,
    compile = _kkCompile,
    request = _kkHttp,
    channel = "release",
    task = task,
})
_kkFlow.run()
