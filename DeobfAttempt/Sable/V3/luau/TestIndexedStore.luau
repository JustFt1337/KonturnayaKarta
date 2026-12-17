-- Run only against the independent module using the standalone Luau CLI.
local Store = require("./IndexedStore")

local a = Store.new()
assert(a.set("a", "initial") and a.set("b", false) and a.set("c", 0))
assert(not a.set("b", "updated") and a.get("b") == "updated")
assert(table.concat(a.keys(), ",") == "a,b,c")
assert(a.remove("a") == "initial")
assert(table.concat(a.keys(), ",") == "c,b")
local firstKey, firstValue = a.entryAt(1)
assert(firstKey == "c" and firstValue == 0 and a.entryAt(90) == nil)
assert(not pcall(a.entryAt, 0) and not pcall(a.entryAt, math.huge))
assert(a.get("c") == 0 and a.remove("b") == "updated")
assert(a.remove("b") == nil and a.get("missing") == nil)
assert(a.set("false", false) and a.get("false") == false)
assert(a.remove("false") == false and a.get("false") == nil)
local snapshot = a.keys()
snapshot[1] = "changed"
assert(a.keys()[1] == "c")
assert(not pcall(a.set, "empty payload", nil) and not pcall(a.get, ""))
assert(not pcall(a.remove, 1))

-- These are public fixture literals, not live settings. No Karta module imported.
-- KonturnayaKarta e71df5c, KartaUI/tests/Transactions.luau: on=false, level=1, icon=false.
local settings = Store.new()
assert(settings.set("on", false) and settings.set("level", 1) and settings.set("icon", false))
assert(not settings.set("level", 2))
assert(settings.remove("on") == false and settings.get("on") == nil)
assert(settings.get("icon") == false and settings.get("level") == 2)

-- A simple dictionary independently models membership and values across rewrites.
local generated = Store.new()
local expected = {}
local state = 617
local function choose(n)
    state = (state * 48271) % 2147483647
    return state % n
end
for _ = 1, 1500 do
    local key = "box:" .. tostring(choose(25) + 1)
    if choose(3) == 0 then
        local previous = expected[key]
        assert(generated.remove(key) == previous)
        expected[key] = nil
    else
        local val = if choose(4) == 0 then false else choose(41) - 20
        assert(generated.set(key, val) == (expected[key] == nil))
        expected[key] = val
    end
    local keys = generated.keys()
    local seen = {}
    assert(#keys == generated.size())
    for slot, k in keys do
        local keyAtSlot, valueAtSlot = generated.entryAt(slot)
        assert(keyAtSlot == k and valueAtSlot == expected[k])
        assert(not seen[k] and expected[k] ~= nil and generated.get(k) == expected[k])
        seen[k] = true
    end
    for k in expected do
        assert(seen[k])
    end
end
print("IndexedStore: boundary cases, 3 public fixture keys, 1500 operations passed")
