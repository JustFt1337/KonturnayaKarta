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
    local message, owned = toBuffer(value)
    if not message then error("sha256 input") end
    local h = {
        H0[1], H0[2], H0[3], H0[4], H0[5], H0[6], H0[7], H0[8],
    }
    local w = table.create(64)
    local function compress(buf, offset)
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
    local xa, xb, xc, xd = state[a], state[b], state[c], state[d]
    xa = band(xa + xb, MASK); xd = lrotate(bxor(xd, xa), 16)
    xc = band(xc + xd, MASK); xb = lrotate(bxor(xb, xc), 12)
    xa = band(xa + xb, MASK); xd = lrotate(bxor(xd, xa), 8)
    xc = band(xc + xd, MASK); xb = lrotate(bxor(xb, xc), 7)
    state[a], state[b], state[c], state[d] = xa, xb, xc, xd
end

function M.chacha20Xor(input, key, nonce, initialCounter)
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
