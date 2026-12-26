local files = {}
for i=1,20 do files["atlas/Preset "..i..".json"] = true end
local function exists(path) return files[path] end
assert(Profiles.nextFile(exists) == "Preset 21.json")
files["atlas/Preset 11.json"] = nil
assert(Profiles.nextFile(exists) == "Preset 11.json")
assert(Profiles.name("atlas/p.json.json") == "p.json")
for _, path in {"atlas/a.json.bak", "atlas/default.json", "atlas/a/b.json", "atlas/xjson"} do
    assert(not Profiles.name(path))
end
for _, name in {"", "Default", "abc", "ABC","../x","a/b","a.", "a ", string.rep("a",51)} do
    assert(not Profiles.renameAllowed("abc",name))
end
assert(Profiles.renameAllowed("abc","Blue 2"))
local confirm = Profiles.confirmation()
assert(not confirm("A",0) and not confirm("B",1))
assert(confirm("B",2) and not confirm("B",3))
confirm()
assert(not confirm("B",4) and not confirm("B",9))
print("Profile selection OK")

local schema = {misc = {anonymous = false, dapperslots = 5}, toys = {route = false}, rbc = {beepriorities = {}, whirligig = false}}
local function decode(t) return Profiles.decode(schema, function() return t end, "{}") end
for _, bad in {false, {}, {{misc = {}}}, {unknown = {}}, {misc = 1},
	{misc = {anonymous = true}, toys = "bad"}, {misc = {dapperslots = 6}},
	{misc = {anonymous = "false"}}, {rbc = {beepriorities = {x = math.huge}}}} do
	assert(not decode(bad))
end
assert(not Profiles.decode(schema, error, "{"))
assert(not Profiles.read(schema, error, error, "broken"))
assert(not Profiles.decode(schema, function() return schema end, "[]"))
assert(decode({misc = {anonymous = false}, toys = {route = {"a"}}}))
assert(not schema.misc.anonymous and schema.toys.route == false)
local antSchema = {ant={enabled=false,antpass=false,waitforbees=false}}
for _,enabled in {true,false} do
	local data={ant={waitforbees=enabled}}
	assert(Profiles.decode(antSchema,function() return data end,"{}").ant.waitforbees==enabled)
end
for _,invalid in {1,"false",{}} do
	assert(not Profiles.validate(antSchema,{ant={waitforbees=invalid}}))
end
local migrated = {ant=table.clone(antSchema.ant)}
Profiles.merge(migrated, assert(Profiles.decode(antSchema,function() return {ant={enabled=true,antpass=true}} end,"{}")))
assert(migrated.ant.enabled and migrated.ant.antpass and migrated.ant.waitforbees==false)
local movement = {
    vars={walkspeedmethod="Flat", tweenmethod="Flat", walkspeedadaptivebonus=0, tweenadaptivebonus=0,
        glidertweencover=false, smartgliderdash=false},
    detected={fastcoconuttween=false, fastcombococonuttween=false},
}
local old = {vars={walkdynamic=true, walkspeed2=1.49},detected={rares={Ticket=true},fastraretween=true,background=true}}
local converted = assert(Profiles.decode(movement, function() return old end, "{}"))
assert(converted.vars.walkspeedmethod=="Recommended: Adaptive" and converted.vars.walkspeedadaptivebonus==49)
assert(converted.vars.walkdynamic==nil and converted.vars.walkspeed2==nil and next(converted.detected)==nil)
assert(old.vars.walkdynamic and old.detected.rares.Ticket)
for _,key in {"glidertweencover","smartgliderdash"} do
    for _,enabled in {true,false} do
        local source = {vars={walkdynamic=true,[key]=enabled}}
        local profile = assert(Profiles.decode(movement, function() return source end, "{}"))
        assert(profile.vars[key]==enabled and profile.vars.walkspeedmethod=="Recommended: Adaptive")
    end
    for _,bad in {0,1,"true","false",{}} do
        assert(not Profiles.validate(movement,{vars={[key]=bad}}), key.." must be boolean")
    end
end
for _,prefix in {"walkspeed","tween"} do
    local method,bonus=prefix.."method",prefix.."adaptivebonus"
    assert(Profiles.validate(movement,{vars={[method]="Recommended: Adaptive",[bonus]=50}}))
    assert(not Profiles.validate(movement,{vars={[method]="Dynamic"}}))
    for _,value in {-1,1.5,51,false,"1"} do assert(not Profiles.validate(movement,{vars={[bonus]=value}})) end
end
print("Profile validation OK")

Profiles.defaults = schema
local writes = 0
local function write(path, raw)
	assert(path == "atlas/Test.json" and raw == "{}")
	writes += 1
end
local function encode() return "{}" end
assert(not Profiles.save("Test", {misc = 1}, encode, write))
assert(not Profiles.save("Test", schema, error, write))
assert(not Profiles.save("Test", schema, encode, error))
assert(not Profiles.save("Test", schema, encode, function() return false end))
assert(writes == 0)
for i = 1, 45 do assert(Profiles.save("Test", schema, encode, write)) end
local stats = Profiles.log.snapshot()
assert(writes == 45 and stats.total == 49 and #stats.events == 40)
assert(stats.counts.Failed == 4 and stats.counts.Completed == 45)
assert(Profiles.errors.snapshot().events[4].detail == "Write failed")
assert(Profiles.status() == "Profiles · 45 OK · 4 failed")
print("Profile persistence and diagnostics OK")
assert(Profiles.trySave(function() end))
assert(Profiles.trySave(function() return true end))
assert(not Profiles.trySave(function() return false end))
assert(not Profiles.trySave(error))
print("Editor save contract OK")

local current = {misc = {anonymous = true, dapperslots = 5}, toys = {route = false}, rbc = {beepriorities = {a = 1}, whirligig = true}}
local stored = {rbc = {beepriorities = {a = 2}}, toys = {route = {"private"}}, extra = {key = "hidden"}}
local paths, details = Profiles.diff(Settings.Registry, current, stored, Settings.copy)
assert(table.concat(paths, ",") == "misc.anonymous,rbc.beepriorities,rbc.whirligig,toys.route")
assert(details["rbc.whirligig"]=="On → Off" and stored.rbc.whirligig==nil)
assert(#Profiles.diff(Settings.Registry, current, current, Settings.copy) == 0)
assert(current.rbc.beepriorities.a == 1 and not next(schema.rbc.beepriorities))
assert(stored.rbc.beepriorities.a == 2 and not stored.misc)
print("Read-only profile comparison OK")

-- Match the existing single-select controls and integer sliders.
local controls = {misc={follow=false, dapperslots=5}, hive={amount=5},
    rbc={preset="Blue",maxround=15,rerollupgmax=2,combobeemode="Off",combobeeprotect=3,
        combobeeminround=1,combobeeupgradesonly=false}, autofarm={fieldinterval=10}}
for _,mode in {"Off","Tie-Breaker","Complete First","Max Combos"} do
    assert(Profiles.validate(controls,{rbc={combobeemode=mode,combobeeprotect=0,combobeeminround=25,combobeeupgradesonly=true}}))
    assert(Profiles.validate(controls,{rbc={combobeemode=mode,combobeeprotect=10,combobeeminround=1,combobeeupgradesonly=false}}))
end
for key,values in {
    combobeemode={"", "Max", false, 1}, combobeeupgradesonly={"true", 1, {}},
    combobeeprotect={-1, 11, 0.5, false, "3"}, combobeeminround={0, 26, 1.5, false, "1"},
} do
    for _,value in values do
        assert(not Profiles.validate(controls,{rbc={[key]=value}}), key.." accepted "..tostring(value))
    end
end
assert(Profiles.validate(controls, {misc={follow="None"}}))
assert(Profiles.validate(controls, {misc={follow=false},rbc={preset="White",maxround=25}}))
for _, invalid in {
    {misc={dapperslots=1.5}}, {misc={follow={}}}, {hive={amount=2.2}},
    {rbc={preset="Missing"}}, {rbc={maxround=26}}, {rbc={rerollupgmax=-1}},
    {autofarm={fieldinterval=0}}, {misc={true}},
} do
    assert(not Profiles.validate(controls, invalid))
end
local newUpgrades={}
for _,name in ipairs({"Refactor","Autocomplete","DDoS","Monetize","Multi-Core"}) do
    newUpgrades[name]={true,false,1,{}}
end
assert(Profiles.validate(controls, {rbc={upgrades=newUpgrades}}))
print("Profile editor boundaries and new RBC upgrade rules OK")

for _, failure in {"read", "write", "verify", "activate", "delete", "ok"} do
    local storage = {A="original"}
    local active = "A"
    local function read(name)
        if failure == "read" then error("read error") end
        if name == "B" and failure == "verify" then return "truncated" end
        return storage[name]
    end
    local function put(name, raw)
        if failure == "write" then return false end
        storage[name] = raw
    end
    local function activate(name)
        if failure == "activate" then error("denied") end
        active = name
    end
    local function remove(name)
        assert(storage[active] == "original" and active == "B")
        if failure == "delete" then return false end
        storage[name] = nil
    end
    local changed, removed = Profiles.rename("A", "B", read, put, activate, remove)
    assert(changed == (failure == "ok" or failure == "delete"))
    assert((removed == true) == (failure == "ok"))
    assert((storage.A == nil) == (failure == "ok"))
    assert(storage[active] == "original")
end
assert(not Profiles.remove("B", error))
assert(not Profiles.remove("B", function() return false end))
print("Profile copy, verification and delete failures OK")

local E, labels = {}, {}
local w = {}
function w:label(_, text)
    table.insert(labels, text)
    return {}
end
function w:Tooltip(_, value) assert(type(value) == "string") end
function w:Scroll() return {} end
function w:EmptyState(_, value) table.insert(labels, value) end
renderers(E, function() return w, {}, 390, 350 end, {TextTruncate={AtEnd=1}})
Profiles.defaults = {misc={anonymous=false, dapperslots=5}, webhook={key=""}, toys={route=false}}
local names, values = Profiles.diff(Settings.Registry,
    {misc={anonymous=true,dapperslots=2},webhook={key="secret"},toys={route={"private"}}},
    {webhook={key="another secret"},toys={route={"hidden"}}}, Settings.copy)
assert(values["misc.anonymous"] == "On → Off" and values["misc.dapperslots"] == "2 → 5")
E.profileDiff({}, "B", names, values)
local rendered = table.concat(labels,"|")
assert(not rendered:find("secret") and not rendered:find("private") and not rendered:find("hidden"))
assert(#labels == 1 + #names * 2)
table.clear(labels)
E.profileDiff({}, "A", {}, {})
assert(labels[2] == "All known settings match")
for i=1,12 do Profiles.record("Read",tostring(i),"Invalid JSON") end
Profiles.record("Save","current")
table.clear(labels)
E.profileHistory({env={profiles=Profiles}}, true)
assert(#labels == 21 and labels[2]:find("Read · 12") and labels[21]:find("Invalid JSON"))
table.clear(labels)
E.profileHistory({env={profiles=Profiles}}, false)
assert(#labels == 81 and labels[2]:find("Save · current"))
print("Profile previews and history OK")
