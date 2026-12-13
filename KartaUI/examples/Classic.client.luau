local KartaUI = require(game.ReplicatedStorage.KartaUI)
local window = KartaUI:CreateWindow({ Title = "KARTA", Theme = "Amethyst" })
local home = window:AddTab({ Name = "Home" })
home:AddAppearance()
local farming = window:AddTab({ Name = "Farming", Icon = "Sprout" })
local overview = farming:AddSubTab({ Name = "Overview" }):AddSection({ Name = "Session" })
local progress = overview:AddProgressBar({ Name = "Collection", Default = 68, Suffix = "%" })
overview:AddButton({
	Name = "Advance sample",
	Callback = function()
		progress:Set((progress:Get() + 10) % 101)
	end,
})
local farm = farming:AddSubTab({ Name = "Farm", Layout = "Split" })
local preferences = farm:AddSection({ Name = "Farm preferences" })
local blooms = preferences:AddToggle({ Name = "Farm Blooms", Default = true })
preferences:AddToggle({ Name = "Farm Petals", Default = true })
preferences:AddToggle({ Name = "Farm Bubbles", Default = false })
local precise = preferences:AddToggle({ Name = "Farm Precise", Default = true })
farm:AddInspector({ Title = "Farm Blooms", For = blooms })
	:AddDropdown({ Name = "Priority", Items = { "Nearest", "Largest" } })
local inspector = farm:AddInspector({ Title = "Farm Precise", For = precise, Selected = true })
local timeLeft = inspector:AddSlider({
	Name = "Minimum Time Left\nTo Farm Precise (secs)",
	Min = 0,
	Max = 60,
	Default = 30,
	Increment = 1,
	Suffix = "secs",
})
farming
	:AddSubTab({ Name = "Convert" })
	:AddSection({ Name = "Conversion" })
	:AddRangeSlider({ Name = "Capacity range", Default = { 25, 80 }, Suffix = "%" })
farming
	:AddSubTab({ Name = "Pattern" })
	:AddSection({ Name = "Pattern" })
	:AddDropdown({ Name = "Route", Items = { "Circle", "Line", "Spiral" } })
local function panel(name)
	return window:AddTab({ Name = name }):AddSection({ Name = name .. " settings" })
end
local combat = panel("Combat")
combat:AddMultiDropdown({ Name = "Show markers", Items = { "Near", "Far", "Selected" }, Default = { "Near" } })
combat:AddColorPicker({ Name = "Marker color" })
local quests = panel("Quests"):AddGroup({ Name = "Daily", Collapsed = true })
quests:AddToggle({ Name = "Daily reminders", Tooltip = "Show reminders during this session" })
quests:AddTextBox({ Name = "Note", Placeholder = "Add a note" })
panel("Planters"):AddNumberInput({ Name = "Slots", Min = 1, Max = 15, Default = 3 })
panel("Toys"):AddKeybind({
	Name = "Preview notification",
	Default = Enum.KeyCode.P,
	OnTrigger = function(key)
		window:Notify({ Title = "Shortcut", Text = key.Name })
	end,
})
local stats = panel("Stats")
stats:AddLabel({ Name = "Session summary" })
stats:AddSeparator()
stats:AddParagraph({ Name = "These examples use local values. No changes are saved." })
panel("RBC"):AddButton({
	Name = "Open dialog",
	Callback = function()
		window:Modal({ Title = "RBC", Text = "Local preview" })
	end,
})
local dashboard = window:AddTab({ Name = "Dashboard", Layout = "Double" })
for i, name in { "Collection", "Storage" } do
	local list = dashboard:AddScrollContainer({ Name = name, Column = i })
	for j = 1, 6 do
		list:AddCard({ Name = "Sample " .. j })
			:AddProgressBar({ Name = "Capacity", Default = 10 * j + i * 8, Suffix = "%" })
	end
end
panel("Config"):AddButton({
	Name = "Reset timer",
	Callback = function()
		window:ConfirmDialog({
			Title = "Reset timer",
			Text = "Restore the value to 30 seconds?",
			Callback = function(ok)
				if ok then
					timeLeft:Set(30)
				end
			end,
		})
	end,
})
window:AddTab({
	Name = "Debug",
	Build = function(tab)
		tab:AddSection({ Name = "Diagnostics" }):AddButton({
			Name = "Test notification",
			Callback = function()
				window:Notify({ Title = "KARTA", Text = window.theme })
			end,
		})
	end,
})
farm:Select()
