local O = UDim2.fromOffset

-- Compare in screen pixels so UIScale cancels out.
local function reveal(scroll, card)
	if not card or scroll.ClassName ~= "ScrollingFrame" then return end
	local y = card.AbsolutePosition.Y - scroll.AbsolutePosition.Y
	local overflow = y + card.AbsoluteSize.Y - scroll.AbsoluteSize.Y
	local delta = y < 0 and y - 2 or overflow > 0 and overflow + 2 or 0
	if delta ~= 0 then
		scroll.CanvasPosition = Vector2.new(0, math.max(0, scroll.CanvasPosition.Y + delta))
	end
end

-- The preview keeps its own palette throughout a window theme blend.
local function grid(w, make, parent, names, width, cols, compact, callback)
	local gap = compact and 6 or 9
	local height = compact and 84 or 137
	local cell = math.floor((width - gap * (cols - 1)) / cols)
	local stride = height + gap
	for i, name in names do
		local t = w.themes.Palettes[name]
		local x = (i - 1) % cols * (cell + gap)
		local y = 2 + math.floor((i - 1) / cols) * stride
		local radius = compact and 10 or 16
		local card = w:box(parent, x, y, cell, height, radius, "White")
		card.Name = name
		make("UIGradient", card, { Color = ColorSequence.new(t.Background, t.BackgroundEnd), Rotation = 40 })
		local function tile(x, y, a, h, r, color, alpha)
			local f = w:box(card, x, y, a, h, r)
			f.BackgroundColor3 = color
			f.BackgroundTransparency = alpha or 0
		end

		local pad = compact and 6 or 9
		local head = compact and 10 or 17
		tile(pad, head - (compact and 5 or 7), cell - 2 * pad, compact and 10 or 15, 6, t.Glass)
		tile(pad + 5, head - 1, cell * 0.17, 3, 2, t.Text)
		if name == "Festive" then
			for j = 1, 3 do
				local cx = math.floor(cell * (0.36 + j * 0.15))
				local cy = head + (j == 2 and 2 or 0)
				tile(cx - 4, cy - 4, 8, 8, 4, t.Accent, 0.79)
				tile(cx - 2, cy - 2, 4, 4, 2, j == 2 and t.Text or t.Accent)
			end
		end
		if compact then
			tile(pad, 18, cell - 2 * pad, 24, 6, t.Panel)
			tile(11, 23, cell * 0.36, 3, 2, t.Muted)
			tile(11, 32, cell * 0.26, 3, 2, t.Muted)
			tile(cell - 24, 22, 12, 6, 3, t.Accent)
			tile(cell - 24, 31, 12, 6, 3, t.Inactive)
			tile(pad, 45, cell - 2 * pad, 9, 5, t.Glass)
			tile(cell * 0.35, 46, 12, 6, 3, t.Accent)
		else
			tile(9, 30, cell - 18, 54, 9, t.Panel)
			for j = 1, 3 do
				local cy = 39 + (j - 1) * 16
				tile(16, cy, cell * 0.34, 3, 2, t.Muted)
				tile(cell - 37, cy - 3, 20, 10, 5, j == 2 and t.Inactive or t.Accent)
				tile(cell - (j == 2 and 35 or 26), cy - 1, 6, 6, 3, j == 2 and t.White or t.Panel)
			end
			tile(9, 89, cell - 18, 14, 6, t.Glass)
			tile(14, 92, 16, 8, 4, t.Active)
			for k = 1, 5 do
				tile(31 + k * (cell - 53) / 5, 94, 4, 4, 2, t.Muted)
			end
		end
		local caption = compact and 27 or 31
		w:text(card, name, 0, height - caption, cell, caption, compact and 12 or 16, function()
			return t.Text
		end, true, Enum.TextXAlignment.Center)
		local stroke = make("UIStroke", card, { BorderStrokePosition = Enum.BorderStrokePosition.Inner })
		w:bind(stroke, function()
			local selected = w.theme == name
			stroke.Color = selected and t.Accent or t.Text
			stroke.Transparency = selected and 0.04 or 0.78
			stroke.Thickness = selected and 2 or 1
		end)
		w:button(card, 0, 0, cell, height, function()
			reveal(compact and parent.Parent or parent, card)
			w:SetTheme(name)
			if callback then
				callback(name)
			end
		end, radius)
	end
	return math.ceil(#names / cols) * stride + 2
end

return function(w, make, Node, row)
	if not Node then
		function w:AppearancePage(v, settings)
			local height = v.height
			if self.low then
				-- Only the inner columns should scroll in landscape.
				local outer = v.host.Parent
				height = outer.Size.Y.Offset
				outer.ScrollingEnabled = false
				outer.CanvasSize = O(0, height)
				v.host.Size = O(v.width, height)
			end
			local width = self.mobile and v.width or math.floor(v.width * 0.53)
			local cols = self.mobile and width < 360 and 2 or 3
			local themes = self:Scroll(v.host, 0, 0, width, height)
			themes.Name = "ThemePicker"
			themes.ClipsDescendants = true
			local bottom = grid(self, make, themes, self.themes.Names, width - 9, cols, false)
			local step = self.compact and 44 or 48
			local controls = themes
			local top = bottom
			if not self.mobile then
				themes.CanvasSize = O(0, bottom)
				local x = width + 14
				width = v.width - x
				controls = self:Scroll(v.host, x, 0, width, height)
				controls.ClipsDescendants = true
				top = 0
			end
			-- Portrait uses one continuous scroll, with settings after the last row.
			for j, id in settings do
				v.rows[id] = self:Setting(controls, id, 0, top + (j - 1) * step, width - 9)
			end
			controls.CanvasSize = O(0, top + #settings * step + 3)
			v.resume = function()
				-- Run after Workspace restores the previous offsets on rotation.
				task.defer(function()
					if self.current == v and not v.disposed and themes.Parent then
						reveal(themes, themes:FindFirstChild(self.theme))
					end
				end)
			end
		end
		return
	end

	function Node:AddThemePicker(o)
		local names = o.Names or w.themes.Names
		local n, width, frame = row(self, "ThemePicker", o, 0)
		-- Classic already has a scrolling section with automatic canvas height.
		local previous
		local function layout()
			local cols = o.Columns or math.clamp(math.floor(width * math.min(1, w.scale.Scale) / 86), 1, 3)
			if previous == cols then return end
			if previous then frame:ClearAllChildren() end
			previous = cols
			frame.Size = O(width, grid(w, make, frame, names, width, cols, true, o.Callback))
			self:arrange()
			task.defer(function()
				if not n.dead and frame.Parent then reveal(self.content, frame:FindFirstChild(w.theme)) end
			end)
		end
		layout()
		if not o.Columns then
			local resize = w.scale:GetPropertyChangedSignal("Scale"):Connect(layout)
			frame.Destroying:Once(function() resize:Disconnect() end)
		end
		return n
	end
	function Node:AddAppearance()
		self.layout = "Split"
		local cards = self:AddSection({ Name = "Themes" })
		cards.content.ClipsDescendants = true
		cards:AddThemePicker({ Name = "Theme" })
		local panel = self:AddSection({ Name = "Appearance", Column = 2 })
		local controls = {}
		local defaults = { Scale = 1, Transparency = 0.07, Blur = 3, Animations = true, Performance = false }
		local function add(key, label, min, max, step)
			local args = {
				Name = label,
				Compact = true,
				Default = w.appearance[key],
				Min = min,
				Max = max,
				Increment = step,
				Callback = function(v)
					w.appearance[key] = v
					if key == "Scale" then
						w:resize()
					else
						w:refresh()
					end
				end,
			}
			controls[key] = if min then panel:AddSlider(args) else panel:AddToggle(args)
		end
		add("Scale", "Scale", 0.55, 1.8, 0.05)
		add("Transparency", "Transparency", 0, 0.55, 0.01)
		add("Blur", "Blur", 0, 3, 1)
		add("Animations", "Animations")
		add("Performance", "Performance")
		panel:AddButton({
			Name = "Reset appearance",
			Callback = function()
				for key, v in defaults do
					controls[key]:Set(v, true)
					w.appearance[key] = v
				end
				w:SetTheme("Aurora")
				w:resize()
			end,
		})
		return controls
	end
end
