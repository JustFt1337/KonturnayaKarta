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

local schema = {misc = {anonymous = false, dapperslots = 5}, toys = {route = false}, rbc = {beepriorities = {}}}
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
print("Profile validation OK")
