local offset = UDim2.fromOffset
local function copy(v)
	return type(v) == "table" and table.clone(v) or v
end
local function equal(a, b)
	if a == b then
		return true
	end
	if type(a) ~= "table" or type(b) ~= "table" or #a ~= #b then
		return false
	end
	for i, v in a do
		if b[i] ~= v then
			return false
		end
	end
	return true
end
return function(w, make, Node)
	function Node:Get()
		return copy(self.value)
	end
	function Node:Set(value, silent)
		if self.dead then
			return self
		end
		if self.normalize then
			value = self.normalize(value)
		end
		local old = self.value
		if equal(old, value) then
			return self
		end
		self.value = copy(value)
		self.render()
		if self.callback and not silent then
			self.callback(copy(value), copy(old))
		end
		return self
	end
	local function row(parent, kind, o, height)
		local width = parent.width
		local frame = w:box(parent.content, 0, 0, width, height)
		local n = w:node(parent, kind, o.Name, frame, width)
		n.callback = o.Callback
		n.value = copy(o.Default)
		n.render = function() end
		if o.Tooltip then
			n:SetTooltip(o.Tooltip)
		end
		parent:arrange()
		return n, width, frame
	end
	local function caption(n, width, height)
		n.label = w:text(n.obj, n.name, 0, 0, width, height, 12, function(t)
			return n.selected and t.Accent or t.Text
		end)
	end
	function Node:AddLabel(o)
		local n, width = row(self, "Label", o, o.Height or 28)
		caption(n, width, o.Height or 28)
		return n
	end
	function Node:AddParagraph(o)
		local h = o.Height or 48
		local n, width, frame = row(self, "Paragraph", o, h)
		n.label = w:text(frame, n.name, 0, 0, width, h, 11, "Muted")
		n.label.TextWrapped = true
		n.label.TextYAlignment = Enum.TextYAlignment.Top
		n.label.TextTruncate = Enum.TextTruncate.None
		return n
	end
	function Node:AddSeparator()
		local n, width, frame = row(self, "Separator", {}, 11)
		w:box(frame, 0, 5, width, 1, nil, "Muted", 0.78)
		return n
	end
	function Node:AddButton(o)
		local n, width, frame = row(self, "Button", o, 38)
		local plate = w:box(frame, 0, 4, width, 30, 9, "Active", 0.35)
		n.label = w:text(plate, n.name, 5, 0, width - 10, 30, 12, "Text", true, Enum.TextXAlignment.Center)
		w:button(plate, 0, 0, width, 30, function()
			if o.Callback then
				o.Callback()
			end
		end)
		return n
	end
	function Node:AddToggle(o)
		local height = o.Compact and 29 or 38
		local n, width, frame = row(self, "Toggle", o, height)
		n.normalize = function(v)
			return v == true
		end
		n.value = o.Default == true
		caption(n, width - 48, height)
		if #self.children > 1 then
			w:box(frame, 0, 0, width, 1, nil, "Muted", 0.88)
		end
		local base = w:box(frame, width - 39, math.floor((height - 20) / 2), 37, 20, 10, "Inactive")
		local active = w:box(base, 0, 0, 37, 20, 10, "White")
		w:gradient(active, "Accent", "Secondary")
		local knob = w:box(base, 3, 3, 14, 14, 7, "White")
		n.render = function()
			w:animate(active, { BackgroundTransparency = n.value and 0 or 1 })
			w:animate(knob, { Position = offset(n.value and 20 or 3, 3) })
			w:animate(n.label, { TextColor3 = n.selected and w.colors.Accent or w.colors.Text })
		end
		n.render()
		w:button(frame, 0, 0, width - 48, height, function()
			n:Select()
		end)
		w:button(frame, width - 48, 0, 48, height, function()
			n:Select()
			n:Set(not n.value)
		end)
		return n
	end
	local function numeric(o)
		local low, high, step = o.Min or 0, o.Max or 100, o.Increment or 1
		assert(high > low and step > 0, "Invalid numeric limits")
		local function round(v)
			v = tonumber(v) or low
			if v >= high then
				return high
			end
			return math.clamp(tonumber(string.format("%.10f", low + math.round((v - low) / step) * step)), low, high)
		end
		return round, low, high
	end
	local function slider(parent, o, range, progress)
		local large = parent.kind == "Inspector" or o.Large
		local y = large and 62 or (o.Compact and 25 or 34)
		local n, width, frame = row(
			parent,
			progress and "ProgressBar" or range and "RangeSlider" or "Slider",
			o,
			large and 117 or (o.Compact and 36 or 51)
		)
		local round, low, high = numeric(o)
		n.normalize = function(v)
			if range then
				local a, b = round(v[1]), round(v[2])
				return { math.min(a, b), math.max(a, b) }
			end
			return round(v)
		end
		n.value = n.normalize(o.Default or (range and { low, high } or low))
		n.label = w:text(
			frame,
			n.name,
			0,
			large and 7 or 0,
			large and width or width * 0.59,
			large and 45 or 23,
			large and 11 or 12,
			large and "Muted" or "Text"
		)
		if large then
			n.label.TextWrapped = true
			n.label.TextYAlignment = Enum.TextYAlignment.Top
			n.label.TextTruncate = Enum.TextTruncate.None
		end
		local value = w:text(
			frame,
			"",
			large and 0 or width * 0.59,
			large and 76 or 0,
			large and width or width * 0.41,
			large and 30 or 23,
			large and 20 or 12,
			"Text",
			true,
			large and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right
		)
		local suffix = large and w:text(frame, o.Suffix or "", 0, 80, 74, 25, 11, "Muted")
		local track = w:box(frame, 6, y, width - 12, 4, 2, "Inactive", 0.22)
		local fill = w:box(track, 0, 0, 0, 4, 2, "White")
		w:gradient(fill, "Accent", "Secondary")
		local function handle()
			local dot = w:box(track, 0, 0, 12, 12, 6, "Accent")
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			return dot
		end
		local first = range and handle()
		local last = not progress and handle()
		local function fraction(v)
			return (v - low) / (high - low)
		end
		n.render = function()
			local a = range and fraction(n.value[1]) or 0
			local b = fraction(range and n.value[2] or n.value)
			local display = range and table.concat(n.value, " – ") or tostring(n.value)
			value.Text = display .. (not large and o.Suffix and " " .. o.Suffix or "")
			if suffix then
				suffix.Position = offset(#display * 12 + 10, 80)
			end
			fill.Position = UDim2.fromScale(a, 0)
			fill.Size = UDim2.fromScale(b - a, 1)
			if first then
				first.Position = UDim2.fromScale(a, 0.5)
			end
			if last then
				last.Position = UDim2.fromScale(b, 0.5)
			end
		end
		n.render()
		if not progress then
			local hit = w:box(frame, 0, y - 11, width, 26)
			hit.ZIndex = 2
			w:dragOn(hit, function(pos)
				local function read(p)
					return low
						+ math.clamp((p.X - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
							* (high - low)
				end
				local index = range and (read(pos) < (n.value[1] + n.value[2]) / 2 and 1 or 2)
				local function move(p)
					if n:IsDisabled() or n.dead then
						return
					end
					local v = read(p)
					if range then
						local pair = n:Get()
						pair[index] = index == 1 and math.min(v, pair[2]) or math.max(v, pair[1])
						n:Set(pair)
					else
						n:Set(v)
					end
				end
				move(pos)
				return move
			end)
		end
		return n
	end
	function Node:AddSlider(o)
		return slider(self, o, false, false)
	end
	function Node:AddRangeSlider(o)
		return slider(self, o, true, false)
	end
	function Node:AddProgressBar(o)
		return slider(self, o, false, true)
	end
	local function field(parent, kind, o)
		local n, width, frame = row(parent, kind, o, 39)
		local cut = math.floor(width * 0.49)
		caption(n, cut - 4, 39)
		local box = w:box(frame, cut, 5, width - cut, 29, 8, "Surface", 0.23)
		local edit = kind == "TextBox" or kind == "NumberInput"
		local text = w:text(box, "", 7, 0, width - cut - 14, 29, 11, "Text", false, Enum.TextXAlignment.Left, edit)
		if edit then
			text.PlaceholderText = o.Placeholder or ""
			if kind == "NumberInput" then
				n.normalize = numeric(o)
				n.value = n.normalize(o.Default)
			else
				n.value = o.Default or ""
			end
			n.render = function()
				text.Text = tostring(n.value)
			end
			local stroke = w:rim(box, 1)
			text.Focused:Connect(function()
				stroke.Transparency = 0.38
			end)
			text.FocusLost:Connect(function()
				stroke.Transparency = 1
				if not n.dead and not n.disabled and (kind == "TextBox" or tonumber(text.Text)) then
					n:Set(text.Text)
				end
				n.render()
			end)
		elseif kind == "Keybind" then
			n.value = o.Default or Enum.KeyCode.Unknown
			n.render = function()
				text.Text = w.capture == n and "Press a key…" or n.value.Name
			end
			w.keys[n] = o.OnTrigger or function() end
			w:button(box, 0, 0, width - cut, 29, function()
				local prev = w.capture
				w.capture = n
				if prev then
					prev.render()
				end
				n.render()
			end)
		elseif kind == "ColorPicker" then
			n.value = o.Default or w.colors.Accent
			local swatch = w:box(box, 6, 6, 17, 17, 5)
			text.Position = offset(28, 0)
			text.Size = offset(width - cut - 30, 29)
			n.render = function()
				swatch.BackgroundColor3 = n.value
				text.Text = "#" .. n.value:ToHex()
			end
			w:button(box, 0, 0, width - cut, 29, function()
				w:pickColor(n)
			end)
		else
			n.items = table.clone(o.Items or {})
			local multi = kind == "MultiDropdown"
			n.value = copy(o.Default or (multi and {} or n.items[1]))
			n.render = function()
				text.Text = (multi and table.concat(n.value, ", ") or n.value or "Select…")
			end
			w:text(box, "⌄", width - cut - 18, 0, 16, 26, 13, "Muted")
			text.Size = offset(width - cut - 27, 29)
			function n:SetItems(items)
				self.items = table.clone(items)
				if w.popupOwner == self then
					w:closePopup()
				end
			end
			function n:Open()
				w:choices(self, box, multi)
			end
			w:button(box, 0, 0, width - cut, 29, function()
				n:Open()
			end)
		end
		n.render()
		return n
	end
	for _, kind in { "TextBox", "NumberInput", "Keybind", "ColorPicker", "Dropdown", "MultiDropdown" } do
		Node["Add" .. kind] = function(self, o)
			return field(self, kind, o)
		end
	end
	return row
end
