local UI = require(game.ReplicatedStorage.KartaUI)
local r = UI.SettingsRegistry.new()
local calls = 0
r:Register({
	id = "enabled",
	name = "Тест",
	default = true,
	callback = function()
		calls += 1
	end,
})
r:Register({ id = "n", default = 4, min = 0, max = 5, depends = { enabled = true } })
r:Register({ id = "data", default = { a = { 1 } } })
local copy = r:Get("data")
copy.a[1] = 7
assert(r:Get("data").a[1] == 1)
assert(#r:Find("ТЕСТ") == 1)
local edit = UI.EditorSession.Open(r)
edit:Set("enabled", false)
edit:Set("n", 999)
assert(not edit:Apply() and r:Get("enabled") and calls == 0)
edit:Cancel()
edit = UI.EditorSession.Open(r)
edit:Set("n", 1)
r:Set("enabled", false)
assert(not edit:Validate() and not edit:Apply() and calls == 0)
assert(not r:Set("n", 2, "user"))
assert(r:Batch({ enabled = true, n = 0 }, "user"))
assert(calls == 1 and r:Get("n") == 0)
local old = { prefs = { flag = false, value = 3, other = { unknown = { true, 2 } } } }
local win = UI:CreateWindow()
local api = UI.Compatibility(win, old)
local folder = api.AddTab("Demo").AddFolder("General")
local sw = folder.AddSwitch("Switch", function()
	calls += 1
end, "prefs", "flag")
local slider = folder.AddSlider("Value", nil, 1, 5, "prefs", "value")
assert(slider.Get() == 3 and calls == 1)
sw.Set(true)
sw.Set(true)
assert(calls == 2 and old.prefs.flag)
old.prefs.flag = false
sw.Sync()
assert(not sw.Get() and calls == 2)
local menu = folder.AddDropdown("Items", { "a", "b" }, false)
menu.Add("c")
menu.Remove("b")
assert(menu.Node.items[2] == "c")
assert(folder.AddLabel("Test"):IsA("TextLabel"))
local snap = api.Export()
assert(snap.prefs.other.unknown[2] == 2 and snap.prefs.flag == false)
snap.prefs.other.unknown[1] = false
assert(old.prefs.other.unknown[1])
sw.Destroy()
win:Destroy()
local source = UI.EntitySource.new({ { id = "x", name = "X" }, { id = "y", name = "Y" } })
local m = UI.CollectionModel.new(source, true)
m:Select("x")
m:Focus("y")
m.query = "y"
assert(#m:Rows() == 1 and m.selection.x and not m.selection.y)
local single = UI.CollectionModel.new(source, false)
single:Select("x")
single:Select("y")
assert(not single.selection.x and single.selection.y)
local loads = 0
local assets = UI.AssetProvider.new({ a = { id = "rbxassetid://1" }, b = { id = "rbxassetid://2" } }, function(id)
	loads += 1
	task.wait(id == "rbxassetid://1" and 0.16 or 0.01)
	return true
end)
local f = Instance.new("Frame")
local img = Instance.new("ImageLabel")
img.Parent = f
local img2 = Instance.new("ImageLabel")
img2.Parent = f
assets:Bind(img, "a")
assets:Bind(img2, "a")
task.wait(0.02)
assets:Bind(img, "b")
task.wait(0.24)
assert(img.Image == "rbxassetid://2" and loads == 2)
assets:Bind(img, "bad")
assert(not img.Visible and img.Image == "")
f:Destroy()
task.wait()
assert(assets.leases == 0)
assets:Destroy()
r:Destroy()
print("Contracts passed")
