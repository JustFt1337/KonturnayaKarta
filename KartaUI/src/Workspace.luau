local O = UDim2.fromOffset
local input = game:GetService("UserInputService")
return function(w, make, o)
	local gui = w.gui
	-- Only the reveal frame changes size. The window keeps its final text metrics.
	local reveal = w:box(gui, 0, 0, 0, 0)
	reveal.Name = "WindowReveal"
	reveal.AnchorPoint = Vector2.new(0.5, 0.5)
	reveal.Position = UDim2.fromScale(0.5, 0.5)
	reveal.Size = UDim2.fromScale(1, 1)
	local root = w:glass(reveal, 0, 0, 960, 608, 34, "Background", "BackgroundEnd", 0.015, true)
	w.root = root
	root.Name = "Window"
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	w.scale = make("UIScale", root)
	w.cache = {}
	w.history = {}
	w.sections = {}
	w.pages = o.Pages
	w.SetTheme = w.Blend
	local contours = w:box(root, 0, 0, 0, 0)
	contours.Size = UDim2.fromScale(1, 1)
	contours.ZIndex = 0
	w:contours(contours)
	local header, body, dock, cap, slots, nav, parts
	local positions = {}
	local function remember(view)
		local saved = {}
		for _, node in view.frame:GetDescendants() do
			if node:IsA("ScrollingFrame") then
				table.insert(saved, node.CanvasPosition / w.scale.Scale)
			end
		end
		positions[view.key] = saved
	end
	local function discard(view)
		if not positions[view.key] then
			remember(view)
		end
		view.disposed = true
		view.frame:Destroy()
		w.cache[view.key] = nil
	end
	function w:Invalidate(tab, section)
		local cached = w.cache[tab .. "/" .. section]
		if not cached then
			return
		end
		if cached == w.current then
			w:Show(tab, section, true)
		else
			discard(cached)
		end
	end
	function w:Show(tab, section, reset)
		local page = assert(w.pages[tab])
		section = section or w.sections[tab] or 1
		if page.sections[section] and page.sections[section].hidden then
			for i, s in page.sections do
				if not s.hidden then
					section = i
					break
				end
			end
		end
		local sub = assert(page.sections[section])
		local key = tab .. "/" .. section
		local prev = w.current
		if prev and prev.key == key and not reset then
			w:Close()
			return prev
		end
		w:Close()
		if w.minimized and prev then
			w:Minimize(false)
		end
		local direction = prev and (prev.tab > tab or prev.tab == tab and prev.section > section) and -1 or 1
		if prev then
			remember(prev)
			prev.ticket += 1
			prev.frame.Interactable = false
			if reset and prev.key == key then
				discard(prev)
				prev = nil
			else
				local stamp = prev.ticket
				w:animate(prev.frame, { GroupTransparency = 1, Position = O(-direction * 19, w.top) }, "Fast")
				task.delay(w:duration("Fast"), function()
					if prev.ticket == stamp and not prev.disposed then
						prev.frame.Visible = false
					end
				end)
			end
		end
		w.sections[tab] = section
		if w.tab ~= tab or reset then
			if nav then
				local old = nav
				old.Interactable = false
				w:animate(old, { GroupTransparency = 1, Position = O(-direction * 13, 0) }, "Fast")
				task.delay(w:duration("Fast"), function()
					old:Destroy()
				end)
			end
			nav = w:box(body, 0, 0, w.bw, w.top, nil, nil, nil, "CanvasGroup")
			nav.GroupTransparency = 1
			local left = w.mobile and 15 or 24
			w:icon(nav, page.icon or page.name, left, 19, 27)
			w:label(nav, page.name, left + 39, 7, w.bw - left - 46, 49, "PageTitle")
			local list = page.sections
			parts = {}
			local edge = left
			if w.low then
				left = 192
			end
			local barY = w.low and 8 or 54
			local lengths = {}
			local total = 0
			for i, s in list do
				if s.hidden then
					continue
				end
				local tw = game:GetService("TextService")
					:GetTextSize(s.name, 18, Enum.Font.BuilderSans, Vector2.new(2000, 44)).X
				local width = math.max(w.mobile and 86 or 106, tw + 32)
				lengths[i] = width
				total += width + 7
			end
			local overflow = total > w.bw - left - edge
			local inset = overflow and 33 or 0
			local available = w.bw - left - edge - inset * 2
			local strip = w:box(nav, left + inset, barY, available, 41, nil, nil, nil, "ScrollingFrame")
			strip.ScrollBarThickness = 0
			strip.ScrollBarImageTransparency = 1
			strip.CanvasSize = O(total, 0)
			strip.ScrollingDirection = Enum.ScrollingDirection.X
			strip.ClipsDescendants = true
			w.strip = strip
			local x = 0
			for i, s in list do
				if s.hidden then
					continue
				end
				local width = lengths[i]
				local plate = w:box(strip, x, 2, width, 36, 12, "Active", 1)
				local caption = w:label(plate, s.name, 4, 0, width - 8, 36, "Body", function(t)
					return parts[i] and parts[i].on and t.Text or t.Muted
				end, "Center")
				parts[i] = { box = plate, label = caption, x = x, width = width }
				w:button(plate, 0, 0, width, 36, function()
					w:Show(tab, i)
				end, 12)
				x += width + 7
			end
			if overflow then
				for _, sign in { -1, 1 } do
					local xx = sign < 0 and left - 6 or w.bw - edge - 27
					w:label(nav, sign < 0 and "‹" or "›", xx, barY - 2, 32, 42, "NumericValue", "Accent", "Center")
					w:button(nav, xx, barY - 2, 32, 42, function()
						local goal = math.clamp(
							strip.CanvasPosition.X + sign * available * 0.74 * w.scale.Scale,
							0,
							math.max(0, strip.AbsoluteCanvasSize.X - strip.AbsoluteSize.X)
						)
						w:animate(strip, { CanvasPosition = Vector2.new(goal, 0) }, "Normal")
					end)
				end
			end
			nav.Position = O(direction * 17, 0)
			w:animate(nav, { Position = O(0, 0), GroupTransparency = 0 }, "Entrance")
		end
		w.tab = tab
		for i, item in parts do
			item.on = section == i
			if item.on then
				local rail = w.strip
				local width = rail.Size.X.Offset
				local pos = rail.CanvasPosition.X / w.scale.Scale
				local target = math.clamp(pos, math.max(0, item.x + item.width - width), item.x)
				w:animate(rail, { CanvasPosition = Vector2.new(target * w.scale.Scale, 0) }, "Normal")
			end
			w:animate(item.box, { BackgroundTransparency = item.on and 0.02 or 0.79 }, "Normal")
			w:animate(item.label, { TextColor3 = item.on and w.colors.Text or w.colors.Muted })
		end
		local active = slots[tab] or slots[0]
		if active then
			if prev and prev.tab ~= tab then
				local stroke = cap:FindFirstChildOfClass("UIStroke")
				stroke.Transparency = 0.21
				w:animate(stroke, { Transparency = 0.55 }, "Expressive")
			end
			w:animate(cap, { Position = O(active.x, 5), Size = O(active.a, 54) }, prev and "Normal" or 0)
			for idx, s in slots do
				local on = s == active
				s.on = on
				w:animate(s.name, { TextColor3 = on and w.colors.Text or w.colors.Muted })
				for _, path in s.icon:GetChildren() do
					if not path:IsA("Path2D") then
						continue
					end
					w:animate(path, { Color3 = on and w.colors.Accent or w.colors.Muted })
				end
				w:animate(s.icon, { Position = O(s.a / 2, on and s.activeY or s.centerY) }, on and "Spring" or "Fast")
			end
		end
		local view = w.cache[key]
		if view and sub.dynamic then
			discard(view)
			view = nil
		end
		if not view then
			local frame = w:box(body, 0, w.top, w.bw, w.bh - w.top, nil, nil, nil, "CanvasGroup")
			frame.Name = key
			frame.GroupTransparency = 1
			view = {
				frame = frame,
				tab = tab,
				section = section,
				key = key,
				ticket = 0,
				width = w.bw - 2 * w.pad,
				height = w.bh - w.top - 14,
				rows = {},
			}
			if w.low then
				local host = w:Scroll(frame, w.pad, 0, view.width, view.height, 294)
				view.width -= 6
				view.height = 294
				view.host = w:box(host, 0, 0, view.width, view.height)
			else
				view.host = w:box(frame, w.pad, 0, view.width, view.height)
			end
			w.cache[key] = view
			w.current = view
			-- Never reuse an invisible, partially built section after a render error.
			local ok, err = xpcall(sub.build, debug.traceback, w, view)
			if not ok then
				if w.current == view then w.current = nil end
				if w.cache[key] == view then w.cache[key] = nil end
				view.disposed = true
				frame:Destroy()
				error(err, 0)
			end
			if view.disposed or w.current ~= view or w.dead then return view end
			local saved = positions[key]
			if saved then
				task.defer(function()
					if view.disposed or w.current ~= view or w.dead then
						return
					end
					local i = 0
					for _, node in view.frame:GetDescendants() do
						if node:IsA("ScrollingFrame") then
							i += 1
							if saved[i] then
								node.CanvasPosition = saved[i] * w.scale.Scale
							end
						end
					end
				end)
			end
		else
			w.current = view
		end
		view.ticket += 1
		view.frame.Interactable = true
		view.frame.Visible = true
		view.frame.ZIndex = 2
		if prev then
			prev.frame.ZIndex = 1
		end
		if view.frame.GroupTransparency > 0.98 then
			view.frame.Position = O(direction * 18, w.top)
		end
		w:animate(view.frame, { Position = O(0, w.top), GroupTransparency = 0 }, "Entrance")
		if view.resume then
			view.resume()
		end
		local index = table.find(w.history, key)
		if index then
			table.remove(w.history, index)
		end
		table.insert(w.history, 1, key)
		if #w.history > (o.CacheSize or 4) then
			local gone = table.remove(w.history)
			if w.cache[gone] then
				discard(w.cache[gone])
			end
		end
		return view
	end
	local function buildDock()
		dock = w:glass(root, 16, w.H - 79, w.W - 32, 64, 23, "Glass", "Panel", 0.105)
		dock.Name = "Dock"
		w.dock = dock
		slots = {}
		cap = w:glass(dock, 7, 5, 70, 54, 18, "Active", "Active", 0.015)
		w.capsule = cap
		local stripe = w:box(cap, 0, 48, 21, 2, 1, "White")
		stripe.AnchorPoint = Vector2.new(0.5, 0)
		stripe.Position = UDim2.new(0.5, 0, 0, 48)
		w:gradient(stripe, "Accent", "Secondary")
		local total = 0
		local items = {}
		local small = w.low or w.mobile or #w.pages * 68 > w.W - 46
		for i, p in w.pages do
			if small and i > math.min(4, math.floor((w.W - 46) / 68) - 1) then
				break
			end
			local weight = math.max(76, #p.name * 8 + 27)
			total += weight
			table.insert(items, { i, p, weight })
		end
		if #items < #w.pages then
			table.insert(items, { 0, { name = "All", icon = "All" }, 76 })
			total += 76
		end
		local x = math.max(7, (w.W - 32 - math.min(w.W - 46, #items * 140)) / 2)
		for _, entry in items do
			local i, p, weight = unpack(entry)
			local a = math.min(140, math.floor((w.W - 46) * weight / total))
			local slot = w:box(dock, x, 5, a, 54)
			local isSticker = i ~= 0 and w:isTabSticker(p.icon or p.name)
			local s = { a = a, x = x, centerY = isSticker and 15 or 17, activeY = isSticker and 15 or 14 }
			slots[i] = s
			s.icon = w:icon(slot, p.icon or p.name, 0, 0, 22, function(t)
				return s.on and t.Accent or t.Muted
			end)
			s.icon.AnchorPoint = Vector2.new(0.5, 0.5)
			s.icon.Position = O(a / 2, s.centerY)
			s.name = w:label(slot, p.name, 0, isSticker and 32 or 27, a, isSticker and 16 or 20, "NavigationLabel", function(t)
				return s.on and t.Text or t.Muted
			end, "Center")
			local b = w:button(slot, 0, 0, a, 54, function()
				if i == 0 then
					w:Choose(w.pages, function(_, idx)
						w:Show(idx)
					end, "All")
				else
					w:Show(i)
				end
			end, 17)
			local scale = make("UIScale", s.icon)
			local hovering = false
			local function zoom(pressed)
				w:animate(scale, { Scale = pressed and 0.93 or hovering and 1.09 or 1 }, "Micro")
			end
			b.MouseEnter:Connect(function() hovering = true zoom(false) end)
			b.MouseLeave:Connect(function() hovering = false zoom(false) end)
			b.MouseButton1Down:Connect(function() zoom(true) end)
			b.MouseButton1Up:Connect(function() zoom(false) end)
			x += a
		end
	end
	-- One themed restore target, outside the Roblox top bar and independent of window scale.
	local anchor = UDim2.new(0,38,0.5,0)
	local launcher = w:glass(gui,0,0,52,52,17,"Background","Panel",0.02)
	launcher.Name = "RestoreKarta"
	launcher.AnchorPoint = Vector2.new(0.5,0.5)
	launcher.Position = anchor
	launcher.ZIndex = 6
	launcher.Visible = false
	local fallback = w:icon(launcher,"Map",10,10,32,"Accent")
	if w.assets and w.assets.manifest["button/Restore"] then
		local image = w:box(launcher,0,0,52,52,nil,nil,nil,"ImageLabel")
		image.ScaleType = Enum.ScaleType.Fit
		w.assets:Bind(image,"button/Restore",fallback,nil,true)
	end
	local moved = false
	local hit = w:button(launcher,0,0,52,52,function()
		if not moved then w:Minimize(false) end
	end,17)
	-- Store the position as a fraction of the available travel, excluding the edges.
	local function axis(value, size)
		local margin = math.min(30, size/2)
		local travel = size - 2*margin
		local fraction = travel > 0 and math.clamp((value-margin)/travel,0,1) or 0.5
		return fraction, margin*(1-2*fraction)
	end
	w:dragOn(hit,function(start)
		moved = false
		local size = gui.AbsoluteSize
		local x = anchor.X.Scale*size.X + anchor.X.Offset
		local y = anchor.Y.Scale*size.Y + anchor.Y.Offset
		return function(pos)
			local dx,dy = pos.X-start.X,pos.Y-start.Y
			if not moved and dx*dx+dy*dy < 36 then return end
			moved = true
			local sx,ox = axis(x+dx,size.X)
			local sy,oy = axis(y+dy,size.Y)
			anchor = UDim2.new(sx,ox,sy,oy)
			launcher.Position = anchor
			reveal.Position = anchor
		end
	end)
	local origin, targetScale, ticket = reveal.Position,1,0
	function w:Minimize(value,instant)
		if value == w.minimized and not instant then return end
		w:Close()
		ticket += 1
		local id = ticket
		if value and not w.minimized then origin = reveal.Position end
		w.minimized = value
		w.drag = nil
		local motion = instant and 0 or "Normal"
		-- Use even dimensions so the center stays on a whole pixel at rest.
		local expanded = O(2*math.ceil(w.W*targetScale/2)+4, 2*math.ceil(w.H*targetScale/2)+4)
		local folded = O(52,52)
		if not reveal.ClipsDescendants then
			reveal.Size = value and expanded or folded
		end
		reveal.ClipsDescendants = true
		root.Visible = true
		root.Interactable = false
		launcher.Visible = false
		w:animate(w.scale,{Scale=targetScale},0)
		w:animate(reveal,{Position=value and anchor or origin,Size=value and folded or expanded},motion)
		local function finish()
			if w.dead or ticket ~= id then return end
			root.Visible = not value
			root.Interactable = not value
			reveal.ClipsDescendants = false
			launcher.Visible = value
		end
		local slots = w.running[reveal]
		local pending = 0
		local function completed()
			pending -= 1
			if pending == 0 then finish() end
		end
		for _,tween in pairs(slots or {}) do
			pending += 1
			tween.Completed:Once(completed)
		end
		if pending == 0 then finish() end
	end
	function w:DragWindow(handle)
		w:dragOn(handle, function(start)
			local delta = reveal.Position
			return function(pos)
				local bounds = (gui.AbsoluteSize - root.AbsoluteSize) / 2
				reveal.Position = UDim2.new(
					0.5,
					math.clamp(delta.X.Offset + pos.X - start.X, -math.abs(bounds.X), math.abs(bounds.X)),
					0.5,
					math.clamp(delta.Y.Offset + pos.Y - start.Y, -math.abs(bounds.Y), math.abs(bounds.Y))
				)
			end
		end)
	end
	function w:resize()
		local v = o.Viewport or gui.AbsoluteSize
		local mobile = v.Y > v.X or (v.X < 730 and v.Y > v.X * 0.74)
		local low = not mobile and v.Y < 500
		local W = low and 804
			or mobile and math.clamp(v.X - 26, 346, 430)
			or (o.Size and math.max(850, o.Size.X) or 864)
		local H = low and 444
			or mobile and math.clamp(v.Y - 100, 590, 714)
			or (o.Size and math.max(570, o.Size.Y) or 584)
		local fit = math.min((v.X - 16) / W, (v.Y - 32) / H)
		local base = math.min(1, fit * (mobile and 0.93 or 0.92))
		local target = math.max(0.15, math.min(fit, base * w.appearance.Scale))
		targetScale = target
		self:setTextScale(target)
		if self.drag then
			self.drag = nil
		end
		local folded = w.minimized
		if folded then
			origin = UDim2.fromScale(0.5,0.5)
			w:Minimize(true,true)
		elseif reveal.ClipsDescendants then
			origin = UDim2.fromScale(0.5,0.5)
			w:Minimize(false,true)
		elseif w.W and w.W == W and w.H == H then
			w:animate(self.scale, { Scale = target }, "Normal")
		else
			self.scale.Scale = target
		end
		local compact = w.density == "Compact" or w.density == "Auto" and H < 580 and not mobile
		if w.W == W and w.H == H and w.compact == compact then
			return
		end
		local tab = w.tab or 1
		if w.current then
			remember(w.current)
		end
		w:Close()
		for _, view in table.clone(w.cache) do
			discard(view)
		end
		w.history = {}
		w.current = nil
		w.tab = nil
		if header then
			header:Destroy()
			body:Destroy()
			dock:Destroy()
			nav = nil
		end
		w.low = low
		w.W = W
		w.H = H
		w.compact = compact
		w.mobile = mobile
		w.pad = mobile and 10 or 21
		root.Size = O(W, H)
		local m = mobile and 9 or 23
		header = w:glass(root, m, 15, W - 2 * m, 60, 20, "Glass", "Panel", 0.09)
		local a = W - 2 * m
		w:label(header, o.Title or "KARTA", mobile and 12 or 22, 0, a - 120, 60, "Brand")
		local searchWidth = mobile and 40 or 218
		local sx = a - searchWidth - 113
		local drag = w:box(header, 0, 0, sx, 60)
		w:DragWindow(drag)
		local search = w:box(header, sx, 11, searchWidth, 38, 18, "Surface", 0.33)
		w:rim(search, 0.74)
		w:icon(search, "Search", 11, 10, 18, "Muted")
		if not mobile then
			w:label(search, "Find a setting…", 40, 0, 150, 38, "Description")
		end
		w:button(search, 0, 0, searchWidth, 38, function()
			w:CommandPalette()
		end, 18)
		for j, name in { "Min", "Close" } do
			local x = a - 100 + (j - 1) * 45
			w:icon(header, name, x + 12, 21, 18, "Text")
			w:button(header, x, 9, 42, 42, function()
				if j == 1 then
					w:Minimize(not w.minimized)
				else
					w:Destroy()
				end
			end, 13)
		end
		w.bw = W - m * 2
		w.bh = H - 180
		w.top = low and 60 or 99
		body = w:glass(root, m, 87, w.bw, w.bh, 23, "Surface", "Panel", 0.095)
		w.body = body
		buildDock()
		w:Show(tab)
		if folded then
			w:Minimize(true,true)
		end
	end
	function w:SetDensity(mode)
		w.density = mode
		w:resize()
	end
	function w:SetViewport(v)
		o.Viewport = v
		reveal.Position = UDim2.fromScale(0.5, 0.5)
		w:resize()
	end
	w:listen(gui:GetPropertyChangedSignal("AbsoluteSize"), function()
		if not w.dead then
			reveal.Position = UDim2.fromScale(0.5, 0.5)
			w:resize()
		end
	end)
	w:listen(input.InputBegan, function(key, handled)
		if w.editingHud then return end
		if key.KeyCode == Enum.KeyCode.Escape then
			local editing = w.textEditing
			if editing and editing.Parent then
				if w.textCancel then
					pcall(w.textCancel)
				end
				return
			end
			if (w.textCancelGuard and os.clock() - w.textCancelGuard < 0.25) or input:GetFocusedTextBox() then
				return
			end
			w.textEditing = nil
			w.textCancel = nil
			w:Close()
			return
		end
		if handled or input:GetFocusedTextBox() then
			return
		end
		if w.minimized then return end
		if key.KeyCode == Enum.KeyCode.K and input:IsKeyDown(Enum.KeyCode.LeftControl) then
			w:CommandPalette()
		elseif key.KeyCode == Enum.KeyCode.Tab and not w.popup then
			w:Show((w.tab - 1 + (input:IsKeyDown(Enum.KeyCode.LeftShift) and -1 or 1)) % #w.pages + 1)
		end
	end)
	w:resize()
end
