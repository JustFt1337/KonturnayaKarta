local S = require("../src/Settings")
local r = S.Registry.new()
local patch = {level = 2}
local calls = 0
r:Register({id = "on", default = false})
r:Register({id = "level", default = 1, min = 0, max = 3, validate = function(value)
	if value == 3 then
		r:Set("on", true)
		return false, "denied"
	end
	patch.level = 999
	return true
end})
r:Subscribe("*", function() calls += 1 end)
assert(not r:Batch({level = 3}))
assert(r.revision == 0 and not r:Get("on") and calls == 0, "nested write escaped rejected batch")
assert(r:Batch(patch))
assert(r:Get("level") == 2 and calls == 1, "caller changed validated patch")
for _,bad in {false, {[true] = 1}, {level = math.huge}, {level = 0/0}, {on = true, level = -1}} do
	assert(not r:Batch(bad))
end
assert(r.revision == 1 and calls == 1 and not r:Get("on"))
local draft = S.EditorSession.Open(r)
draft:Set("level", 1)
assert(r:Set("on", true))
assert(not draft:Apply() and r:Get("level") == 2)
r:Register({ id = "icon", default = false, image = "serverhop/sprout", icon = "Sprout" })
assert(r.defs.icon.image == "serverhop/sprout", "setting artwork metadata was lost")
assert(r.defs.icon.icon == "Sprout", "setting vector fallback metadata was lost")
print("Settings transactions OK")
