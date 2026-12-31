-- Place this LocalScript in StarterPlayerScripts, then use Play.
local UI = require(game.ReplicatedStorage.KartaUI)
local function run(useBlur)
	local win = UI:CreateWindow({ UseBlur = useBlur })
	local calls = 0
	local built = 0
	local tab = win:AddTab({ Name = "Tests", Layout = "Split" })
	local section = tab:AddSection({ Name = "Section" })
	local switch = section:AddToggle({
		Name = "Тест",
		Callback = function(value, previous)
			assert(value ~= previous)
			calls += 1
		end,
	})
	assert(win:Find("ТЕСТ")[1].Node == switch)
	switch:Set(true):Set(true):Set(false, true)
	assert(calls == 1 and not switch:Get())
	local inspector = tab:AddInspector({ Title = "Timer", For = switch })
	local slider = inspector:AddSlider({ Name = "Seconds", Min = -1, Max = 60, Increment = 0.25, Default = 30 })
	slider:Set(42.8)
	assert(slider:Get() == 42.75)
	slider:Set(100)
	assert(slider:Get() == 60)
	slider:Set(30)
	local range = section:AddRangeSlider({ Name = "Pair", Default = { 90, 10 } })
	local pair = range:Get()
	pair[1] = 0
	assert(range:Get()[1] == 10 and range:Get()[2] == 90)
	local group = section:AddGroup({ Name = "Advanced", Collapsed = true })
	local menu = group:AddDropdown({ Name = "Choice", Items = { "One", "Two" } })
	local multi = group:AddMultiDropdown({ Name = "Entries", Items = { "A", "B" }, Default = { "B" } })
	multi:Set({ "A", "B" })
	assert(#multi:Get() == 2)
	group:AddTextBox({ Name = "User" }):Set("value")
	local number = group:AddNumberInput({ Name = "Count", Min = 0, Max = 5 })
	number:Set(-5)
	assert(number:Get() == 0)
	local lazy = win:AddTab({
		Name = "Lazy",
		Build = function(page)
			built += 1
			page:AddSection({ Name = "Late" }):AddLabel({ Name = "Details" })
		end,
	})
	assert(built == 0)
	lazy:Select()
	tab:Select()
	lazy:Select()
	assert(built == 1)
	win:Reveal(win:Find("HoIc")[1].Node)
	assert(not group.collapsed and win.tab == tab)
	menu:Open()
	assert(win.popup ~= nil)
	menu:SetItems({ "Two", "Three" })
	assert(win.popup == nil)
	menu:Set("Two")
	win:ConfirmDialog({ Title = "Confirm", Text = "Check" })
	win:closePopup()
	win:Notify({ Title = "Smoke", Text = "Lifecycle", Duration = 0.2 })
	win:Minimize(true)
	win:Minimize(false)
	local appearance = win:AddTab({ Name = "Appearance" })
	appearance:AddAppearance()
	local themes = appearance.children[1]
	assert(themes.content.ClipsDescendants and themes.children[1].obj:FindFirstChild("Festive"))
	for _, name in win.themes.Names do
		win:SetTheme(name)
		assert(slider:Get() == 30 and menu:Get() == "Two" and win.theme == name)
		assert((win.root:FindFirstChild("Festive") ~= nil) == (name == "Festive"))
	end
	win:SetTheme("Aurora")
	assert(not win.root:FindFirstChild("Festive"))
	local count = 0
	for _, obj in win.gui:GetDescendants() do
		if obj.ClassName == "UIBlur" then
			count += 1
		end
	end
	if not useBlur then
		assert(count == 0)
	end
	switch:SetDisabled(true):SetVisible(false)
	assert(#win:Find("тест") == 0)
	switch:Destroy()
	switch:Destroy()
	assert(slider.dead and #win:Find("Seconds") == 0)
	local connections = table.clone(win.connections)
	win:Destroy()
	win:Destroy()
	for _, c in connections do
		assert(not c.Connected)
	end
	assert(not win.gui.Parent and not next(win.nodes))
	return count
end
local native = run(true)
local fallback = run(false)
print("KartaUI smoke passed", native, fallback)
