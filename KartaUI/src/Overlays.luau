local offset = UDim2.fromOffset
return function(w, make, Node)
	function w:closePopup()
		if self.popup then
			local old = self.popup
			self.popup = nil
			self.popupOwner = nil
			self.drag = nil
			old.Interactable = false
			if self.appearance.Animations and not self.appearance.Performance then
				self:animate(
					old.Panel,
					{ Position = old.Panel.Position + offset(0, 6), BackgroundTransparency = 1 },
					0.12
				)
				task.delay(0.12, function()
					old:Destroy()
				end)
			else
				old:Destroy()
			end
		end
	end
	function w:overlay(x, y, width, height, owner, dim)
		self:closePopup()
		local layer = self:box(self.root, -1500, -1500, 3720, 3510, nil, "Panel", dim and 0.44 or 1)
		layer.ZIndex = 20
		self.popup = layer
		self.popupOwner = owner
		local dismiss = self:box(layer, 0, 0, 3720, 3510, nil, nil, nil, "TextButton")
		dismiss.Text = ""
		dismiss.AutoButtonColor = false
		dismiss.Activated:Connect(function()
			self:closePopup()
		end)
		dismiss.Visible = not dim
		layer.Active = true
		local panel = self:glass(layer, x + 1500, y + 1493, width, height, 15, "Glass", "Panel", 0, true)
		panel.Name = "Panel"
		panel.Active = true
		panel.ZIndex = 2
		self:animate(panel, { Position = offset(x + 1500, y + 1500) })
		return panel
	end
	function w:choices(n, anchor, multi)
		local pos = (anchor.AbsolutePosition - self.root.AbsolutePosition) / self.scale.Scale
		local height = math.clamp(#n.items * 30 + 14, 44, 194)
		local panel = self:overlay(math.clamp(pos.X, 8, 508), math.min(pos.Y + 31, 500 - height), 204, height, n)
		local list = self:scroll(panel, 7, 7, 190, height - 14)
		for _, item in n.items do
			local function picked()
				return multi and table.find(n.value, item) or n.value == item
			end
			local caption
			local b = self:button(list, 0, 0, 186, 30, function()
				if multi then
					local nextValues = n:Get()
					local i = table.find(nextValues, item)
					if i then
						table.remove(nextValues, i)
					else
						table.insert(nextValues, item)
					end
					n:Set(nextValues)
					if not n.dead then
						caption.Text = (picked() and "✓  " or "") .. item
						caption.TextColor3 = picked() and self.colors.Accent or self.colors.Text
					end
				else
					self:closePopup()
					n:Set(item)
				end
			end)
			caption = self:text(b, (picked() and "✓  " or "") .. item, 8, 0, 171, 30, 12, function(t)
				return picked() and t.Accent or t.Text
			end)
		end
	end
	function w:dialog(title, height)
		local panel = self:overlay(180, (510 - height) / 2, 360, height, nil, true)
		self:text(panel, title, 18, 10, 285, 32, 17, "Text", true)
		local close = self:button(panel, 318, 11, 28, 28, function()
			self:closePopup()
		end)
		self:icon(close, "Close", 7, 7, 14, "Text")
		return panel
	end
	function w:Modal(o)
		local p = self:dialog(o.Title, 168)
		local message = self:text(p, o.Text, 18, 45, 324, 65, 13, "Muted")
		message.TextWrapped = true
		message.TextTruncate = Enum.TextTruncate.None
		local function action(x, name, result)
			local b = self:button(p, x, 119, 150, 33, function()
				self:closePopup()
				if o.Callback then
					o.Callback(result)
				end
			end)
			self:box(b, 0, 0, 150, 33, 9, "Active", 0.35)
			self:text(b, name, 0, 0, 150, 33, 13, "Text", true, Enum.TextXAlignment.Center)
		end
		if o.Confirm then
			action(18, o.CancelText or "Cancel", false)
		end
		action(192, o.AcceptText or "OK", true)
		return p
	end
	function w:ConfirmDialog(o)
		local args = table.clone(o)
		args.Confirm = true
		return self:Modal(args)
	end
	function w:pickColor(n)
		local p = self:dialog(n.name, 220)
		self.popupOwner = n
		local preview = self:box(p, 18, 49, 324, 29, 8)
		local values = { n.value:ToHSV() }
		local bars = {}
		local function draw()
			preview.BackgroundColor3 = Color3.fromHSV(unpack(values))
			for i, bar in bars do
				bar.dot.Position = UDim2.fromScale(values[i], 0.5)
			end
			bars[2].gradient.Color = ColorSequence.new(self.colors.White, Color3.fromHSV(values[1], 1, values[3]))
			bars[3].gradient.Color = ColorSequence.new(Color3.fromHSV(0, 0, 0), Color3.fromHSV(values[1], values[2], 1))
		end
		for i, label in { "Hue", "Saturation", "Value" } do
			local y = 91 + 38 * (i - 1)
			self:text(p, label, 19, y, 78, 26, 12, "Muted")
			local hit = self:box(p, 100, y, 238, 26)
			local track = self:box(hit, 0, 9, 238, 8, 4, "White")
			local g = make("UIGradient", track)
			if i == 1 then
				local keys = {}
				for k = 0, 6 do
					table.insert(keys, ColorSequenceKeypoint.new(k / 6, Color3.fromHSV(k / 6, 1, 1)))
				end
				g.Color = ColorSequence.new(keys)
			end
			local dot = self:box(track, 0, 0, 13, 13, 7, "White")
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			self:rim(dot)
			bars[i] = { gradient = g, dot = dot }
			self:dragOn(hit, function(pos)
				local function move(v)
					values[i] = math.clamp((v.X - hit.AbsolutePosition.X) / hit.AbsoluteSize.X, 0, 1)
					draw()
					n:Set(preview.BackgroundColor3)
				end
				move(pos)
				return move
			end)
		end
		draw()
	end
	function w:Notify(o)
		if self.toast then
			self.toast:Destroy()
		end
		local panel = self:glass(self.root, 418, 389, 267, 55, 13, "Glass", "Panel", 0, false)
		self.toast = panel
		panel.ZIndex = 30
		self:text(panel, o.Title, 13, 5, 241, 21, 13, "Text", true)
		self:text(panel, o.Text, 13, 25, 241, 23, 11, "Muted")
		self:animate(panel, { Position = offset(418, 381) })
		task.delay(o.Duration or 3, function()
			if self.toast == panel and not self.dead then
				panel:Destroy()
				self.toast = nil
			end
		end)
		return panel
	end
	function Node:SetTooltip(message)
		self.tip = message
		if self.tipBound then
			return
		end
		self.tipBound = true
		local function hide()
			if self.tooltip then
				self.tooltip:Destroy()
				self.tooltip = nil
			end
		end
		self.obj.MouseLeave:Connect(hide)
		self.obj.Destroying:Once(hide)
		self.obj.MouseEnter:Connect(function()
			if self.disabled or not self.tip then
				return
			end
			hide()
			local pos = (self.obj.AbsolutePosition - w.root.AbsolutePosition) / w.scale.Scale
			local p = w:glass(w.root, math.clamp(pos.X, 5, 455), pos.Y - 39, 250, 36, 9, "Glass", "Panel", 0, false)
			self.tooltip = p
			p.ZIndex = 12
			local t = w:text(p, self.tip, 9, 0, 232, 36, 11, "Text")
			t.TextWrapped = true
			t.TextTransparency = 1
			w:animate(t, { TextTransparency = 0 })
		end)
	end
end
