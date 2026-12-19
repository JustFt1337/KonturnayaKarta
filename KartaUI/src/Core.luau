local Input = game:GetService("UserInputService")
local Core = {}
local offset = UDim2.fromOffset
function Core.make(class, parent, props)
	local obj = Instance.new(class)
	for k, v in props or {} do
		obj[k] = v
	end
	obj.Parent = parent
	return obj
end
function Core.new(themes, options, motion)
	local w = {
		themes = themes,
		theme = options.Theme or "Aurora",
		bindings = {},
		running = {},
		nodes = {},
		tabs = {},
		keys = {},
		connections = {},
		appearance = {
			Scale = options.Scale or 1,
			Transparency = 0.07,
			Blur = 3,
			Animations = true,
			Performance = false,
		},
	}
	w.colors = assert(themes.Palettes[w.theme], "Unknown theme")
	local make = Core.make
	motion(w)
	function w:bind(obj, fn)
		if not self.bindings[obj] then
			self.bindings[obj] = {}
			obj.Destroying:Once(function()
				self.bindings[obj] = nil
				for _, tw in self.running[obj] or {} do
					tw:Cancel()
				end
				self.running[obj] = nil
			end)
		end
		table.insert(self.bindings[obj], fn)
		fn(self.colors, true)
	end
	function w:color(obj, prop, token)
		self:bind(obj, function(t, first)
			local color = if type(token) == "function" then token(t) else t[token]
			if first or self.blending then
				obj[prop] = color
			else
				self:animate(obj, { [prop] = color }, 0.18)
			end
		end)
	end
	function w:refresh()
		for _, list in self.bindings do
			for _, fn in list do
				fn(self.colors, false)
			end
		end
	end
	function w:SetTheme(name)
		self.colors = assert(themes.Palettes[name], "Unknown theme")
		self.theme = name
		self:refresh()
	end
	function w:box(parent, x, y, width, height, radius, color, alpha, class)
		local obj = make(class or "Frame", parent, {
			Position = offset(x, y),
			Size = offset(width, height),
			BorderSizePixel = 0,
			BackgroundTransparency = color and (alpha or 0) or 1,
		})
		if color then
			self:color(obj, "BackgroundColor3", color)
		end
		if radius then
			make("UICorner", obj, { CornerRadius = UDim.new(0, radius) })
		end
		return obj
	end
	-- Remember design sizes so shrinking and restoring a window is reversible.
	local sizes=setmetatable({}, {__mode="k"})
	local scale=1
	local function applySize(label,base,secondary)
		label.TextSize=if w.hudLayer and label:IsDescendantOf(w.hudLayer) then base else math.max(base,math.ceil((secondary and 12 or 13)/scale))
	end
	function w:setTextSize(label,base,secondary)
		sizes[label]=secondary and -base or base
		applySize(label,base,secondary)
	end
	function w:setTextScale(target)
		if scale==target then return end
		scale=target
		for label,base in pairs(sizes) do
			if label.Parent then applySize(label,math.abs(base),base<0) else sizes[label]=nil end
		end
	end
	function w:text(parent, label, x, y, width, height, size, color, bold, align, edit)
		local obj = self:box(parent, x, y, width, height, nil, nil, nil, edit and "TextBox" or "TextLabel")
		obj.Text = label or ""
		obj.Font = bold and Enum.Font.BuilderSansBold or Enum.Font.BuilderSans
		self:setTextSize(obj, math.max(15, math.round(size * (size >= 24 and 1.18 or 1.14))))
		obj.TextTruncate = Enum.TextTruncate.AtEnd
		obj.TextXAlignment = align or Enum.TextXAlignment.Left
		self:color(obj, "TextColor3", color or "Text")
		if edit then
			obj.ClearTextOnFocus = false
			self:color(obj, "PlaceholderColor3", "Muted")
		end
		return obj
	end
	function w:button(parent, x, y, width, height, fn, radius, quiet)
		local b = self:box(parent, x, y, width, height, radius or 7, "Accent", 1, "TextButton")
		b.AutoButtonColor = false
		b.Text = ""
		local function tint(a)
			if b.Interactable and not quiet then
				self:animate(b, { BackgroundTransparency = a })
			end
		end
		b.MouseEnter:Connect(function()
			tint(0.91)
		end)
		b.MouseLeave:Connect(function()
			tint(1)
		end)
		b.MouseButton1Down:Connect(function()
			tint(0.79)
		end)
		b.MouseButton1Up:Connect(function()
			tint(0.93)
		end)
		b.SelectionGained:Connect(function()
			tint(0.88)
		end)
		b.SelectionLost:Connect(function()
			tint(1)
		end)
		b.Activated:Connect(function(...)
			if not b.Parent or self.popup and not b:IsDescendantOf(self.popup) then return end
			fn(...)
		end)
		return b
	end
	function w:listen(event, fn)
		table.insert(self.connections, event:Connect(fn))
	end
	function w:dragOn(obj, start)
		obj.Active = true
		obj.InputBegan:Connect(function(input)
			local touch = input.UserInputType == Enum.UserInputType.Touch
			if self.popup and not obj:IsDescendantOf(self.popup) then return end
			if not self.drag and (touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
				self.drag = { obj = obj, input = input, touch = touch, move = start(input.Position) }
			end
		end)
	end
	w:listen(Input.InputChanged, function(input)
		local d = w.drag
		if
			d
			and d.move
			and d.obj.Parent
			and (input == d.input or (not d.touch and input.UserInputType == Enum.UserInputType.MouseMovement))
		then
			d.move(input.Position)
		end
	end)
	w:listen(Input.InputEnded, function(input)
		local d = w.drag
		if d and (input == d.input or (not d.touch and input.UserInputType == Enum.UserInputType.MouseButton1)) then
			w.drag = nil
			if w.afterDrag then
				local f = w.afterDrag
				w.afterDrag = nil
				f()
			end
		end
	end)
	w:listen(Input.InputBegan, function(input, handled)
		if w.editingHud or input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end
		local key = input.KeyCode
		if w.capture then
			local c = w.capture
			w.capture = nil
			if key ~= Enum.KeyCode.Escape and not c:IsDisabled() then
				c:Set(key)
			end
			c.render()
		elseif not handled and not Input:GetFocusedTextBox() and not w.popup then
			for c, fn in w.keys do
				if c.value == key and not c:IsDisabled() then
					fn(key)
				end
			end
		end
	end)
	function w:Destroy()
		if self.dead then
			return
		end
		self.dead = true
		if self.shutdown then
			self:shutdown()
		end
		for _, conn in self.connections do
			conn:Disconnect()
		end
		for _, slots in self.running do
			for _, tw in slots do
				tw:Cancel()
			end
		end
		for node in self.nodes do
			node.dead = true
		end
		if not self.guiDestroying and self.gui then
			self.gui:Destroy()
		end
		table.clear(self.tabs)
		table.clear(self.connections)
		self.tab = nil
		self.popup = nil
		self.popupOwner = nil
		table.clear(self.bindings)
		table.clear(self.nodes)
		table.clear(self.keys)
		table.clear(self.running)
		self.drag = nil
		self.capture = nil
	end
	return w
end
return Core
