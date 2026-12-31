local Core = require(script.Core)
local Themes = require(script.Themes)
local GlassMaterial = require(script.GlassMaterial)
local Icons = require(script.Icons)
local Layout = require(script.Layout)
local Controls = require(script.Controls)
local Overlays = require(script.Overlays)
local Search = require(script.Search)
local Appearance = require(script.Appearance)
local Motion = require(script.MotionEngine)
local S = require(script.Settings)
local Typography = require(script.Typography)
local Assets = require(script.Assets)
local WindowFold = require(script.WindowFold)
local Workspace = require(script.Workspace)
local Hud = require(script.Hud)
local Widgets = require(script.Widgets)
local Accents = require(script.Accents)
local Festive = require(script.Festive)
local Home = require(script.Home)
local Collections = require(script.Collections)
local Source, Model = require(script.Entities)(S)
local KartaUI = {
	SettingsRegistry = S.Registry,
	EditorSession = S.EditorSession,
	CollectionModel = Model,
	EntitySource = Source,
	AssetProvider = Assets,
	Compatibility = require(script.Compatibility)(S),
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
