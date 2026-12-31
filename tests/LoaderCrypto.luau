-- Pure Luau reference vectors for the standalone loader crypto module.
local Crypto = require("../KartaUI/account/Crypto")

local function hex(value)
    return Crypto.bytesToHex(value)
end

local function bytes(value)
    return Crypto.hexToBytes(value)
end

local function check(name, actual, expected)
    assert(actual == expected, name .. ": " .. tostring(actual) .. " ~= " .. tostring(expected))
end

-- FIPS 180-4 SHA-256 examples.
check("sha256 abc", Crypto.sha256Hex("abc"),
    "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
check("sha256 empty", Crypto.sha256Hex(""),
    "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")
check("sha256 long", Crypto.sha256Hex("abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq"),
    "248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1")
local hexValue, raw = Crypto.sha256("abc")
check("sha256 raw length", buffer.len(raw), 32)
check("sha256 raw bytes", Crypto.bytesToHex(raw), hexValue)
buffer.fill(raw, 0, 0)
check("sha256 zero", buffer.readu8(raw, 0), 0)

-- RFC 4231 HMAC-SHA256 vectors.
check("hmac vector 1", Crypto.hmacSha256(string.rep("\11", 20), "Hi There"),
    "b0344c61d8db38535ca8afceaf0bf12b881dc200c9833da726e9376c2e32cff7")
check("hmac vector 2", Crypto.hmacSha256("Jefe", "what do ya want for nothing?"),
    "5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843")
-- Keys longer than one SHA-256 block are hashed first.
check("hmac long key", Crypto.hmacSha256(string.rep("\170", 131), "Test Using Larger Than Block-Size Key - Hash Key First"),
    "60e431591ee0b67f0d8a26aacbf5b77f8e0bc6213728c5140546040f0ee37f54")

-- Base64 fixtures, including all byte values.
for _, pair in {
    {"", ""}, {"f", "Zg=="}, {"fo", "Zm8="}, {"foo", "Zm9v"},
    {"foob", "Zm9vYg=="}, {"fooba", "Zm9vYmE="}, {"foobar", "Zm9vYmFy"},
} do
    local value, encoded = pair[1], pair[2]
    local decoded = Crypto.base64Decode(encoded)
    check("base64 " .. encoded, buffer.tostring(decoded), value)
    buffer.fill(decoded, 0, 0)
end
local all = buffer.create(256)
for i = 0, 255 do buffer.writeu8(all, i, i) end
local encoded = "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8gISIjJCUmJygpKissLS4vMDEyMzQ1Njc4OTo7PD0+P0BBQkNERUZHSElKS0xNTk9QUVJTVFVWV1hZWltcXV5fYGFiY2RlZmdoaWprbG1ub3BxcnN0dXZ3eHl6e3x9fn+AgYKDhIWGh4iJiouMjY6PkJGSk5SVlpeYmZqbnJ2en6ChoqOkpaanqKmqq6ytrq+wsbKztLW2t7i5uru8vb6/wMHCw8TFxsfIycrLzM3Oz9DR0tPU1dbX2Nna29zd3t/g4eLj5OXm5+jp6uvs7e7v8PHy8/T19vf4+fr7/P3+/w=="
local round = Crypto.base64Decode(encoded)
check("base64 all bytes", buffer.tostring(round), buffer.tostring(all))
buffer.fill(round, 0, 0)
check("hex decode", Crypto.bytesToHex(Crypto.hexToBytes("00ff10")), "00ff10")

-- RFC 8439 section 2.4.2, 128-bit key, counter 1, partial final block.
local key = bytes("000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f")
local nonce = bytes("000000000000004a00000000")
local plain = bytes(
    "4c616469657320616e642047656e746c656d656e206f662074686520636c617373"
    .. "206f66202739393a204966204920636f756c64206f6666657220796f75206f6e"
    .. "6c79206f6e652074697020666f7220746865206675747572652c2073756e7363"
    .. "7265656e20776f756c642062652069742e")
local expected = "6e2e359a2568f98041ba0728dd0d6981e97e7aec1d4360c20a27afccfd9fae0b"
    .. "f91b65c5524733ab8f593dabcd62b3571639d624e65152ab8f530c359f0861d8"
    .. "07ca0dbf500d6a6156a38e088a22b65e52bc514d16ccf806818ce91ab7793736"
    .. "5af90bbf74a35be6b40b8eedf2785e42874d"
local cipher = Crypto.chacha20Xor(plain, key, nonce, 1)
check("chacha20 rfc8439", hex(cipher), expected)
local back = Crypto.chacha20Xor(cipher, key, nonce, 1)
check("chacha20 reverse", buffer.tostring(back), buffer.tostring(plain))
check("chacha20 leaves caller key", Crypto.bytesToHex(key), "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f")
check("chacha20 leaves caller nonce", Crypto.bytesToHex(nonce), "000000000000004a00000000")
assert(not pcall(Crypto.chacha20Xor, plain, bytes("00"), nonce, 1))
assert(not pcall(Crypto.chacha20Xor, plain, key, bytes("00"), 1))
buffer.fill(cipher, 0, 0)
buffer.fill(back, 0, 0)
buffer.fill(plain, 0, 0)
buffer.fill(key, 0, 0)
buffer.fill(nonce, 0, 0)
buffer.fill(all, 0, 0)

-- Caller-owned temporary buffers can be cleared with buffer.fill.
local scratch = buffer.create(16)
buffer.writeu8(scratch, 0, 0x7f)
Crypto.zero(scratch)
check("zero helper", buffer.readu8(scratch, 0), 0)

print("LoaderCrypto OK")
