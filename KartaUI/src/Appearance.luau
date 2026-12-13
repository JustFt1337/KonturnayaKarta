return function(w, make, Node, row)
	function Node:AddThemePicker(o)
		local names = o.Names or w.themes.Names
		local cols = o.Columns or 3
		local n, width, frame = row(self, "ThemePicker", o, math.ceil(#names / cols) * 88)
		local cell = math.floor(width / cols)
		for i, name in names do
			local theme = w.themes.Palettes[name]
			local b = w:button(frame, (i - 1) % cols * cell, math.floor((i - 1) / cols) * 88, cell - 6, 84, function()
				w:SetTheme(name)
				if o.Callback then
					o.Callback(name)
				end
			end)
			local mini = w:box(b, 4, 4, cell - 14, 57, 9)
			mini.BackgroundColor3 = theme.White
			mini.BackgroundTransparency = 0
			make(
				"UIGradient",
				mini,
				{ Color = ColorSequence.new(theme.Background, theme.BackgroundEnd), Rotation = 35 }
			)
			local function tile(x, y, a, h, color)
				local obj = w:box(mini, x, y, a, h, 4)
				obj.BackgroundTransparency = 0.04
				obj.BackgroundColor3 = color
			end
			local size = cell - 14
			tile(6, 5, size - 12, 9, theme.Glass)
			tile(6, 17, size - 12, 24, theme.Panel)
			tile(11, 22, size * 0.4, 3, theme.Muted)
			tile(11, 30, size * 0.3, 3, theme.Muted)
			tile(size - 24, 21, 12, 6, theme.Accent)
			tile(size - 24, 30, 12, 6, theme.Inactive)
			tile(6, 44, size - 12, 8, theme.Glass)
			tile(size * 0.35, 45, 12, 6, theme.Accent)
			local stroke = w:rim(mini)
			w:bind(stroke, function()
				stroke.Transparency = w.theme == name and 0.04 or 0.86
			end)
			w:text(b, name, 0, 62, cell - 6, 20, 11, function(t)
				return w.theme == name and t.Accent or t.Text
			end, true, Enum.TextXAlignment.Center)
		end
		return n
	end
	function Node:AddAppearance()
		self.layout = "Split"
		local cards = self:AddSection({ Name = "Themes" })
		cards:AddThemePicker({ Name = "Theme", Names = table.move(w.themes.Names, 1, 6, 1, {}) })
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
