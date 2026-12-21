local O = UDim2.fromOffset
return function(w, make, S)
	local reg = w.registry
	local UIS = game:GetService("UserInputService")
	function w:Watch(parent, id, fn)
		local off = reg:Subscribe(id, function(...)
			if parent.Parent and not w.dead then
				fn(...)
			end
		end)
		parent.Destroying:Once(off)
		fn(reg:Get(id))
		return off
	end
	function w:Scroll(parent, x, y, a, h, height)
		local s = w:box(parent, x, y, a, h, nil, nil, nil, "ScrollingFrame")
		s.ScrollBarThickness = 3
		s.ScrollBarImageTransparency = 0.38
		s.CanvasSize = O(0, height or h)
		s.ScrollingDirection = Enum.ScrollingDirection.Y
		w:color(s, "ScrollBarImageColor3", "Accent")
		return s
	end
	function w:Segments(parent,width,names,current,change)
		local rail=self:box(parent,0,0,width,36,12,"Panel",0.08)
		local step=(width-8)/#names
		local function x(i) return math.floor(4+(i-1)*step) end
		local size=math.floor(step)
		local pill=self:box(rail,x(table.find(names,current) or 1),4,size,28,12,"Active",0.08)
		for i,name in names do
			local label=self:label(rail,name,x(i),4,size,28,"Body","Text","Center")
			if size<100 then self:setTextSize(label,14,true) end
			if size<84 then label.TextScaled=true end
			self:button(rail,x(i),4,size,28,function()
				if name==current or change(name)==false then return end
				current=name
				self:animate(pill,{Position=UDim2.fromOffset(x(i),4)},"Fast")
			end,12)
		end
	end
	function w:Action(p, name, x, y, a, fn, primary, h)
		h = h or 38
		local b = w:box(p, x, y, a, h, 13, primary and "Active" or "Surface", primary and 0.04 or 0.33)
		if primary then
			w:rim(b, 0.62)
		end
		local l = w:label(b, name, 4, 0, a - 8, h, "Body", primary and "Accent" or "Text", "Center")
		w:button(b, 0, 0, a, h, fn, 13)
		return l
	end
	function w:Thumbnail(p, key, x, y, size, alt, tint)
		local l = w:label(p, alt or "—", x, y, size, size, "Caption", "Muted", "Center")
		local img = w:box(p, x, y, size, size, nil, nil, nil, "ImageLabel")
		img.ScaleType = Enum.ScaleType.Fit
		w.assets:Bind(img, key, l, tint, true)
		return img, l
	end
	function w:Close()
		if self.hideTip then self.hideTip() end
		local old = self.popup
		if not old then
			return
		end
		self.popup = nil
		for obj, previous in pairs(self.modalPeers or {}) do
			if obj.Parent then obj.Interactable = previous end
		end
		self.modalPeers = nil
		old.Interactable = false
		if self.onDismiss then
			local f = self.onDismiss
			self.onDismiss = nil
			f()
		end
		for _, obj in old:GetDescendants() do
			if w.running[obj] then
				w:cancel(obj)
			end
		end
		w:animate(old, { GroupTransparency = 1 }, "Fast")
		task.delay(w:duration("Fast"), function()
			old:Destroy()
		end)
	end
	function w:Overlay(width, height)
		w:Close()
		local layer = w:box(w.root, 0, 0, w.W, w.H, 34, "Panel", 0.37, "CanvasGroup")
		layer.GroupTransparency = 1
		layer.ZIndex = 30
		w.popup = layer
		layer.Active = true
		w.modalPeers = {}
		for _, child in ipairs(w.root:GetChildren()) do
			if child ~= layer and child:IsA("GuiObject") then
				w.modalPeers[child] = child.Interactable
				child.Interactable = false
			end
		end
		local x, y = (w.W - width) / 2, (w.H - height) / 2
		-- Never put a dismiss button under sliders or other controls inside the panel.
		local function outside(left, top, a, h)
			if a <= 0 or h <= 0 then return end
			local close = make("TextButton", layer, {
				Text = "", Position = O(left, top), Size = O(a, h),
				BackgroundTransparency = 1, AutoButtonColor = false, Selectable = false,
			})
			close.Activated:Connect(function()
				if w.popup == layer and not w.drag then w:Close() end
			end)
		end
		outside(0, 0, w.W, y)
		outside(0, y + height, w.W, y)
		outside(0, y, x, height)
		outside(x + width, y, x, height)
		local p = w:glass(layer, x, y + 12, width, height, 22, "Glass", "Panel", 0)
		p.Active = true
		w:animate(layer, { GroupTransparency = 0 }, "Fast")
		w:animate(p, { Position = O(x, y) }, "Entrance")
		return p
	end
	function w:Modal(o)
		local a = math.min(w.W - 32, 402)
		local p = w:Overlay(a, 198)
		w:label(p, o.Title, 21, 15, a - 42, 37, "SectionTitle")
		local msg = w:label(p, o.Message or "", 21, 55, a - 42, 62, "Body")
		msg.TextWrapped = true
		for j, text in { o.Cancel or "Cancel", o.Confirm or "Apply" } do
			w:Action(p, text, 18 + (j - 1) * (a / 2 - 12), 139, a / 2 - 24, function()
				w:Close()
				if o.Callback then
					o.Callback(j == 2)
				end
			end, j == 2)
		end
		return p
	end
	function w:Notify(title, detail)
		if w.toast then w.toast:Destroy() end
		title=tostring(title or "")
		if detail==nil then
			local head,body=title:match("^(.-) · (.+)$")
			title,detail=head or "Karta",body or title
		end
		local width=math.min(w.W-38,348)
		local x=(w.W-width)/2
		local panel=w:box(w.root,x,w.H-98,width,78,17,"Surface")
		panel.Name="Notification"
		panel.ZIndex=50
		w.toast=panel
		w:rim(panel,0.82)
		local sticker=w:box(panel,11,10,56,56,nil,nil,nil,"ImageLabel")
		sticker.Image="rbxassetid://15460479124"
		sticker.Rotation=-8
		local textWidth=width-94
		local content=w:Scroll(panel,78,10,textWidth+6,50)
		local function line(text,top,role)
			local l=w:label(content,tostring(text),0,top,textWidth,24,role,"Text")
			l.TextWrapped=true
			l.TextTruncate=Enum.TextTruncate.None
			l.TextYAlignment=Enum.TextYAlignment.Top
			local size=game:GetService("TextService"):GetTextSize(l.Text,l.TextSize,l.Font,Vector2.new(textWidth-3,100000))
			local height=math.ceil(size.Y*l.LineHeight)+3
			l.Size=O(textWidth,height)
			return height
		end
		local header=line(title,0,"SectionTitle")
		local total=header+line(detail,header,"Description")
		local height=math.clamp(total+30,78,math.max(78,w.H-128))
		content.CanvasSize=O(0,total)
		content.Size=O(textWidth+6,height-30)
		content.ScrollingEnabled=total>height-30
		panel.Size=O(width,height)
		local rail=w:box(panel,78,height-13,textWidth,3,2,"Inactive")
		local bar=w:box(rail,0,0,textWidth,3,2,"Accent")
		local duration=math.clamp(4+(total-48)/22,4,14)
		w:animate(panel,{Position=O(x,w.H-98-height)},"Entrance")
		local timer=game:GetService("TweenService"):Create(bar,TweenInfo.new(duration,Enum.EasingStyle.Linear),{Size=O(0,3)})
		timer:Play()
		panel.Destroying:Connect(function() timer:Cancel() end)
		task.delay(duration,function()
			if w.dead or w.toast~=panel or not panel.Parent then return end
			w:animate(panel,{Position=O(x,w.H-98)},"Exit")
			task.delay(0.16,function()
				if w.toast==panel then w.toast=nil end
				panel:Destroy()
			end)
		end)
		return panel
	end
	function w:Choose(list, fn, title, search, command, observe, multiple)
		local a = math.min(w.W - 36, command and 540 or 410)
		search = search or #list > 9
		local top = search and 81 or 58
		local step = command and 57 or 47
		local h = math.min(w.H - 90, top + math.max(#list, 1) * step + 18)
		local p = w:Overlay(a, h)
		local field
		if search then
			local railWidth = a - (multiple and 110 or 30)
			if multiple then
				w:Action(p,"Done",a-88,20,72,function() w:Close() end,true,39)
			end
			local rail = w:box(p, 15, 16, railWidth, 47, 15, "Surface", 0.12)
			w:icon(rail, "Search", 14, 14, 18)
			field = w:label(rail, "", 43, 0, railWidth - 55, 47, "ControlLabel", "Text", nil, true)
			field.PlaceholderText = title
		else
			w:label(p, title, 19, 10, a - 36, 39, "SectionTitle")
		end
		local sc = w:Scroll(p, 12, top, a - 24, h - top - 12)
		local first
		local start = 1
		local function draw()
			sc:ClearAllChildren()
			sc.CanvasPosition = Vector2.zero
			local n = 0
			first = nil
			local q = S.fold(field and field.Text or "")
			for i, row in list do
				if i < start then
					continue
				end
				local d = type(row) == "table" and row or { name = tostring(row) }
				if string.find(d.index or S.fold(d.name), q, 1, true) then
					local y = n * step
					n += 1
					local sticker = list == w.pages and w:isTabSticker(d.icon or d.name)
					if sticker then
						w:icon(sc, d.icon or d.name, 14, y + 11, 24)
					elseif d.image or d.slot then
						if d.crop then
							local image = w:Thumbnail(sc, d.image, 12, y + 8, 30, tostring(d.value or d.name):sub(1,1), d.tint)
							image.ScaleType = Enum.ScaleType.Crop
							local corner = Instance.new("UICorner")
							corner.CornerRadius = UDim.new(0, 5)
							corner.Parent = image
						elseif d.background then
							local tile = w:box(sc, 12, y + 8, 30, 30, 5)
							tile.BackgroundColor3 = d.background
							tile.BackgroundTransparency = 0
							if d.face then
								local face=w:box(tile,0,0,30,30,5,nil,nil,"ImageLabel")
								face.Image=d.face
								face.ImageColor3=d.tint or Color3.new(1,1,1)
							else
								w:Thumbnail(tile, d.image, 2, 2, 26, tostring(d.value or d.name):sub(1,1), d.tint)
							end
						else
							w:Thumbnail(sc, d.image, 9, y + 5, 35, tostring(d.value or d.name):sub(1,1), d.tint)
						end
					elseif d.icon then
						w:icon(sc, d.icon, 14, y + 11, 24)
					end
					local x = (sticker or d.image or d.slot or d.icon) and 56 or 12
					w:label(sc, d.name, x, y, a - x - (multiple and 34 or 88), command and 30 or step, "ControlLabel")
					if command then
						w:label(sc, d.path, x, y + 26, a - x - 88, 25, "Caption")
						if not d.action then
							w:Action(sc, reg.pins[d.id] and "−" or "+", a - 78, y + 7, 39, function()
								reg:Pin(d.id, not reg.pins[d.id])
								draw()
							end, false)
						end
					end
					local function pick()
						if multiple then
							local position = sc.CanvasPosition
							local updated = fn(row,i)
							if updated and w.popup == p.Parent and p.Parent then
								list = updated
								draw()
								sc.CanvasPosition = position
							end
						else
							w:Close()
							fn(row, i)
						end
					end
					if not first then
						first = pick
					end
					local hit = w:button(sc, 0, y, a - (command and 86 or 28), step, pick, 11)
					if d.tip then w:Tooltip(hit, d.tip) end
					if d.grade then
						local mark = w:label(sc, d.grade, a - 72, y, 38, step, "ControlLabel", "Accent", "Center")
						mark.TextColor3 = d.color
					end
					if n >= 60 then
						if i < #list then
							w:Action(sc, "More results", 5, n * step, a - 44, function()
								start = i + 1
								draw()
							end)
							n += 1
						end
						break
					end
				end
			end
			if n == 0 then
				w:EmptyState(sc, "No matches", 0, 0, a - 28)
			end
			sc.CanvasSize = O(0, math.max(1, n) * step)
		end
		draw()
		if observe then
			observe(function(newItems)
				if w.popup == p.Parent and p.Parent then
					list = newItems
					start = 1
					draw()
				end
			end)
		end
		if field then
			field:GetPropertyChangedSignal("Text"):Connect(function()
				start = 1
				draw()
			end)
			field.FocusLost:Connect(function(enter)
				if enter and first and p.Parent == w.popup then
					first()
				end
			end)
			field:CaptureFocus()
		end
		return field
	end
	function w:Jump(d)
		if not d.action then
			reg:Visit(d.id)
		end
		local v = w:Show(d.tab, d.section)
		local function focus()
			if w.dead or v ~= w.current then
				return
			end
			if v.reveal then
				v.reveal(d.id)
				if v ~= w.current then v = w.current task.defer(focus) return end
			end
			local node = v.rows[d.id]
			if not node then
				if v.pending then
					task.delay(0.04, focus)
				end
				return
			end
			local parent = node.Parent
			if parent:IsA("ScrollingFrame") then
				parent.CanvasPosition = Vector2.new(0, math.max(0, node.Position.Y.Offset - 16) * w.scale.Scale)
			end
			local flash = w:box(node, 0, 0, node.Size.X.Offset, node.Size.Y.Offset, 12, "Accent", 0.67)
			w:animate(flash, { BackgroundTransparency = 1 }, 0.75)
			task.delay(0.8, function()
				flash:Destroy()
			end)
		end
		task.defer(focus)
	end
	function w:CommandPalette()
		local list = {}
		local seen = {}
		local function add(d)
			if d and not d.hidden and not seen[d.id] and d.tab then
				seen[d.id] = true
				table.insert(list, d)
			end
		end
		for _, id in reg.recent do
			add(reg.defs[id])
		end
		for id in reg.pins do
			add(reg.defs[id])
		end
		for _, d in reg:Find("") do
			add(d)
		end
		for _, d in w.commands or {} do
			add(d)
		end
		return w:Choose(list, function(d)
			w:Jump(d)
		end, "Find a setting…", true, true)
	end
	function w:Slider(p, x, y, a, min, max, step, get, set)
		assert(max > min and step > 0)
		local rail = w:box(p, x, y, a, 6, 3, "Inactive", 0.18)
		local fill = w:box(rail, 0, 0, a, 6, 3, "White")
		w:gradient(fill, "Accent", "Secondary")
		local knob = w:box(rail, 0, 3, 18, 18, 9, "Accent")
		knob.AnchorPoint = Vector2.new(0.5, 0.5)
		w:rim(knob, 0.4)
		local target = w:box(rail, -6, -18, a + 12, 42)
		local function update(v)
			local q = math.clamp((v - min) / (max - min), 0, 1)
			fill.Size = UDim2.new(q, 0, 1, 0)
			knob.Position = UDim2.new(q, 0, 0.5, 0)
		end
		w:dragOn(target, function(start)
			local origin, extent = rail.AbsolutePosition.X, math.max(1, rail.AbsoluteSize.X)
			local function move(pos)
				local t = math.clamp((pos.X - origin) / extent, 0, 1)
				local v = math.clamp(min + math.round(t * (max - min) / step) * step, min, max)
				set(v)
				update(get())
			end
			w:animate(knob, { Size = O(23, 23) }, "Micro")
			move(start)
			return move
		end)
		target.InputEnded:Connect(function()
			w:animate(knob, { Size = O(18, 18) }, "Fast")
		end)
		target.MouseEnter:Connect(function()
			w:animate(knob, { Size = O(21, 21) })
		end)
		update(get())
		return update
	end
	function w:Toggle(p, x, y, get, set, quiet)
		local ancestor=p
		while ancestor and ancestor:IsA("GuiObject") and not quiet do
			quiet=ancestor:GetAttribute("KartaRowHover")
			ancestor=ancestor.Parent
		end
		local base = w:box(p, x, y, 49, 26, 13, "Inactive")
		local active = w:box(base, 0, 0, 49, 26, 13, "White", 1)
		w:gradient(active, "Accent", "Secondary")
		local knob = w:box(base, 3, 3, 20, 20, 10, "White")
		local function render(v, init)
			init = init == "initial"
			w:animate(active, { BackgroundTransparency = v and 0 or 1 }, init and 0 or "Fast")
			w:animate(knob, { Position = O(v and 26 or 3, 3) }, init and 0 or "Spring")
		end
		render(get(), "initial")
		local pad = quiet and 2 or 9
		w:button(base, -6, -pad, 61, 26 + 2 * pad, function()
			set(not get())
			render(get())
		end, 15, quiet)
		return render
	end
	function w:Tooltip(obj, message)
		local ticket = 0
		local tip
		local function hide()
			ticket += 1
			if w.hideTip == hide then w.hideTip = nil end
			if tip then
				tip:Destroy()
				tip = nil
			end
		end
		obj.MouseLeave:Connect(hide)
		obj.Destroying:Once(hide)
		obj.MouseEnter:Connect(function()
			hide()
			if w.hideTip then w.hideTip() end
			w.hideTip = hide
			local stamp = ticket
			local page = w.current
			task.delay(0.36, function()
				if w.dead or not obj.Parent or ticket ~= stamp or w.current ~= page or w.popup and not obj:IsDescendantOf(w.popup) then
					return
				end
				local pos = (obj.AbsolutePosition - w.root.AbsolutePosition) / w.scale.Scale
				local width = math.min(340, w.W - 24)
				local height = math.max(52, 16 + 22 * math.ceil(#message * 8.7 / (width - 24)))
				local top = pos.Y - height - 6
				if top < 6 then top = pos.Y + obj.AbsoluteSize.Y / w.scale.Scale + 6 end
				tip = w:glass(
					w.root,
					math.clamp(pos.X, 12, w.W - 12 - width),
					math.clamp(top, 4, math.max(4, w.H - height - 4)),
					width,
					height,
					14,
					"Glass",
					"Panel",
					0
				)
				tip.ZIndex = 40
				tip.Active = false
				local l = w:label(tip, message, 12, 0, width - 24, height, "Description", "Text")
				l.TextWrapped = true
				l.TextTransparency = 1
				w:animate(l, { TextTransparency = 0 }, "Fast")

			end)
		end)
	end
	function w:RowHover(b)
		b:SetAttribute("KartaRowHover",true)
		local shade = self:box(b, 0, 0, b.Size.X.Offset, b.Size.Y.Offset, 9, "Accent", 1)
		shade.Active = false
		b.MouseEnter:Connect(function()
			if not w.popup or b:IsDescendantOf(w.popup) then w:animate(shade, {BackgroundTransparency=0.91}, "Fast") end
		end)
		b.MouseLeave:Connect(function() w:animate(shade, {BackgroundTransparency=1}, "Fast") end)
	end
	function w:Setting(p, id, x, y, a, focus)
		local d = reg.defs[id]
		local h = w.compact and 44 or 48
		local b = w:box(p, x, y, a, h)
		b.Name = id
		w:RowHover(b)
		w:box(b, 0, h - 1, a, 1, nil, "Muted", 0.84)
		local function get()
			return reg:Get(id)
		end
		local function set(v)
			if d.commit then
				d.commit(v)
				return
			end
			local ok, msg = reg:Set(id, v, "user")
			if not ok then
				w:Notify(msg)
			end
		end
		local cut = d.kind == "T" and 72 or math.min(a * 0.49, 218)
		local labelX = 5
		if d.image or d.icon then
			local alt = d.icon and "" or tostring(d.name):sub(1, 1)
			local tile
			if d.background then
				tile = w:box(b, 2, (h - 28) / 2, 28, 28, 5)
				tile.BackgroundColor3 = d.background
				tile.BackgroundTransparency = 0
			end
			if d.icon then
				local parent = tile or b
				w:icon(parent, d.icon, 2, tile and 2 or (h - 28) / 2, tile and 24 or 28, "Accent")
			end
			if d.image then
				if tile then
					w:Thumbnail(tile, d.image, 2, 2, 24, alt, d.tint)
				else
					w:Thumbnail(b, d.image, 2, (h - 28) / 2, 28, alt, d.tint)
				end
			end
			labelX = 36
		end
		local l = w:label(b, d.name, labelX, 0, a - cut - labelX - 10, h, "ControlLabel", function(t)
			return reg:Enabled(id) and t.Text or t.Muted
		end)
		l.TextWrapped = true
		if focus then
			w:button(b, 0, 0, a - cut, h, focus, 7, true)
		end
		local render
		if d.kind == "T" then
			render = w:Toggle(b, a - 57, (h - 26) / 2, get, set)
		elseif d.kind == "S" then
			local value = w:label(b, "", a - 56, 0, 51, h, "Body", "Accent", "Right")
			local draw = w:Slider(b, a - cut + 7, h / 2 - 3, cut - 75, d.min or 0, d.max or 100, d.step or 1, get, set)
			render = function(v)
				value.Text = tostring(v) .. (d.unit or "")
				draw(v)
			end
		elseif d.kind == "X" then
			local edit = w:label(b, "", a - cut, 0, cut - 6, h, "Body", "Accent", "Right", true)
			edit.PlaceholderText = "Enter value"
			local function display(v)
				return d.secret and v ~= "" and "••••••••" or tostring(v)
			end
			local before
			local placeholder = edit.PlaceholderText
			local cancelled = false
			edit.Focused:Connect(function()
				before = tostring(get())
				cancelled = false
				w.textEditing = edit
				w.textCancel = function()
					if not edit.Parent then return end
					cancelled = true
					edit.Text = display(before or get())
					edit:ReleaseFocus()
				end
				edit.PlaceholderText = d.secret and "Enter new value" or display(before)
				edit.Text = ""
			end)
			edit.FocusLost:Connect(function(enter)
				if edit.Parent and b.Parent and not w.dead and before then
					local cancel = cancelled or (not enter and (UIS:IsKeyDown(Enum.KeyCode.Escape) or edit.Text == ""))
					if enter or not cancel then
						set(edit.Text)
					end
					if cancel then
						w.textCancelGuard = os.clock()
					end
					before = nil
					edit.Text = display(get())
				end
				cancelled = false
				if w.textEditing == edit then
					w.textEditing = nil
					w.textCancel = nil
				end
				edit.PlaceholderText = placeholder
			end)
			render = function(v)
				if not edit:IsFocused() then
					edit.Text = display(v)
				end
			end
		else
			local name = w:Action(b, "", a - cut, (h - 34) / 2, cut - 5, function()
				if d.open then
					d.open(w)
					return
				end
				w:Choose(d.items, function(v)
					if d.kind == "M" then
						local selected = get()
						local j = table.find(selected, v)
						if j then
							table.remove(selected, j)
						else
							table.insert(selected, v)
						end
						set(selected)
					else
						set(v)
					end
				end, d.name, true)
			end, false, 34)
			render = function(v)
				if d.format then
					name.Text = d.format(v) .. "  ›"
					return
				end
				name.Text = (type(v) == "table" and (#v == 0 and "None" or table.concat(v, ", ")) or tostring(v))
					.. "   ›"
			end
		end
		if d.description or l.TextBounds.X > l.AbsoluteSize.X and l.AbsoluteSize.X > 0 then
			w:Tooltip(b, d.description or d.name)
		end
		w:Watch(b, id, function(value) render(value) end)
		for dep in d.depends or {} do
			w:Watch(b, dep, function()
				b.Interactable = reg:Enabled(id)
				l.TextColor3 = b.Interactable and w.colors.Text or w.colors.Muted
			end)
		end
		return b
	end
	function w:RuleGroup(v, ids, focus)
		local a = v.width
		local h = w.compact and 44 or 48
		local panel = w:glass(v.host, 0, 0, a, v.height, 17, "Panel", "Panel", 0.16)
		local sc = w:Scroll(panel, 14, 7, a - 28, v.height - 14, h * #ids)
		local active = {}
		local function draw()
			if w.dead or v.disposed or w.current ~= (v.owner or v) then
				return
			end
			local from = math.max(1, math.floor(sc.CanvasPosition.Y / (h * w.scale.Scale)))
			local last = math.min(#ids, from + math.ceil(v.height / h) + 1)
			for i, b in active do
				if i < from or i > last then
					if b:FindFirstChildWhichIsA("TextBox") and b:FindFirstChildWhichIsA("TextBox"):IsFocused() then
						continue
					end
					active[i] = nil
					v.rows[ids[i]] = nil
					b:Destroy()
				end
			end
			for i = from, last do
				if not active[i] then
					local id = ids[i]
					local b = w:Setting(sc, id, 0, (i - 1) * h, a - 33, focus and function()
						focus(id)
					end)
					active[i] = b
					v.rows[id] = b
				end
			end
		end
		local view = v.owner or v
		view.reveal = function(id)
			local i = table.find(ids, id)
			if not i then
				return
			end
			sc.CanvasPosition = Vector2.new(0, math.max(0, (i - 1) * h - 8) * w.scale.Scale)
			draw()
		end
		sc:GetPropertyChangedSignal("CanvasPosition"):Connect(draw)
		v.resume = draw
		return sc
	end

	function w:SplitView(v, ratio)
		if w.mobile then
			return v, nil
		end
		local a = math.floor((v.width - 16) * (ratio or 0.6))
		local left = table.clone(v)
		left.owner = v
		left.width = a
		local right = w:glass(v.host, a + 16, 0, v.width - a - 16, v.height, 17, "Surface", "Glass", 0.26)
		return left, w:box(right, 0, 0, v.width - a - 16, v.height), v.width - a - 16
	end
	function w:EditorHost(title, build)
		local a = math.min(450, w.W - 32)
		local p = w:Overlay(a, 332)
		w:label(p, title, 20, 12, a - 40, 46, "SectionTitle")
		local draft = S.EditorSession.Open(reg)
		w.onDismiss = function()
			draft:Cancel()
		end
		local msg = w:label(p, "", 20, 226, a - 40, 32, "Description")
		build(p, draft, a)
		w:Action(p, "Cancel", 18, 272, 105, function()
			w:Close()
		end)
		w:Action(p, "Apply", a - 123, 272, 105, function()
			local ok, err = draft:Apply()
			if ok then
				w:Close()
			else
				msg.Text = err
			end
		end, true)
		return draft
	end
	function w:StatusIndicator(p, name, x, y, a, token)
		w:box(p, x, y + 11, 8, 8, 4, token or "Accent")
		return w:label(p, name, x + 18, y, a - 18, 30, "Description")
	end
	function w:InlineAlert(p, name, x, y, a)
		return w:StatusIndicator(p, name, x, y, a, "Secondary")
	end
	function w:EmptyState(p, name, x, y, a)
		return w:label(p, name or "No items", x, y, a, 50, "Body", "Muted", "Center")
	end
	function w:LoadingState(p, x, y, a)
		return w:EmptyState(p, "Loading…", x, y, a)
	end
	function w:StatCard(p, title, value, x, y, a)
		w:label(p, title, x, y, a, 23, "Description")
		return w:label(p, value, x, y + 23, a, 38, "NumericValue")
	end
	function w:ProgressCard(p, row, x, y, a, activate)
		local b = w:box(p, x, y, a, 80)
		local img, alt = w:Thumbnail(b, row.image, 3, 7, 60)
		local image = row.image
		local title = w:label(b, row.name, 77, 0, a - 147, 32, "ControlLabel")
		local detail = w:label(b, row.detail or "", 77, 30, a - 86, 25, "Description")
		local readout = w:label(b, "", a - 79, 0, 74, 32, "Body", "Accent", "Right")
		local track = w:box(b, 77, 65, a - 87, 5, 3, "Inactive", 0.18)
		local fill = w:box(track, 0, 0, 0, 5, 3, "White")
		w:gradient(fill, "Accent", "Secondary")
		local function update(v, status, name, desc, key)
			if name then
				title.Text = name
				detail.Text = desc or ""
				if key ~= image then
					image = key
					w.assets:Bind(img, key, alt, nil, true)
				end
			end
			local short, remaining = tostring(status or ""):match("^(%d+%%)%s+·%s+(.+)$")
			if remaining and desc then
				detail.Text = desc .. "   ·   " .. remaining
				status = short
			end
			local progress = if status then status elseif v ~= nil then tostring(math.round(v * 100)) .. "%" else "—"
			readout.Text = progress
			track.Visible = v ~= nil
			fill.Size = UDim2.fromScale(math.clamp(v or 0, 0, 1), 1)
		end
		update(row.value, row.status)
		if activate then
			w:button(b, 0, 0, a, 83, activate)
		end
		return update
	end
	function w:EntityCard(p, row, x, y, a, fn)
		local b = w:box(p, x, y, a, 79)
		w:Thumbnail(b, row.image, 4, 4, 69, row.alt)
		w:label(b, row.name, 87, 7, a - 96, 30, "SectionTitle")
		local detail = w:label(b, row.detail or row.rarity or "", 87, 37, a - 96, 29, "Description")
		if fn then
			w:button(b, 0, 0, a, 79, fn)
		end
		return detail
	end
	function w:EditableList(p, x, y, a, h, id)
		local list = w:Scroll(p, x, y, a, h)
		w:Watch(list, id, function(items)
			list:ClearAllChildren()
			local function save(candidate)
				local ok, err = reg:Set(id, candidate, "user")
				if not ok then
					w:Notify(err)
				end
				return ok
			end
			for i, s in items do
				local yy = (i - 1) * 47
				local field = w:label(list, s, 8, yy, a - 72, 42, "Body", "Text", nil, true)
				field.FocusLost:Connect(function()
					if field.Parent and s ~= field.Text then
						local candidate = table.clone(items)
						candidate[i] = field.Text
						if not save(candidate) and field.Parent then
							field.Text = s
						end
					end
				end)
				w:Action(list, "−", a - 54, yy, 43, function()
					local candidate = table.clone(items)
					table.remove(candidate, i)
					save(candidate)
				end)
			end
			w:Action(list, "Add", 0, #items * 47, 90, function()
				local candidate = table.clone(items)
				table.insert(candidate, "")
				save(candidate)
			end, true)
			list.CanvasSize = O(0, (#items + 1) * 47)
		end)
	end
	w.ProfilePicker = w.Choose
	w.SearchableDropdown = w.Choose
	w.ImageDropdown = w.Choose
end
