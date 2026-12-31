local O = UDim2.fromOffset
local input = game:GetService("UserInputService")
local textService = game:GetService("TextService")
local function measure(name, size)
	return math.ceil(textService:GetTextSize(name, size, Enum.Font.BuilderSansBold, Vector2.new(4000, 60)).X)
end
-- Keep manual scrolling independent from selection. Only expose the active
-- section on a navigation action, and only by the distance it needs.
local function revealSection(w, strip, item, instant)
	local pos = strip.CanvasPosition.X / w.scale.Scale
	local width = strip.Size.X.Offset
	local goal = math.clamp(pos, math.max(0, item.x + math.min(width, item.width) - width), item.x)
	w:animate(strip, { CanvasPosition = Vector2.new(goal * w.scale.Scale, 0) }, instant and 0 or "Glide")
end
return function(w, make, o, WindowFold)
	local gui = w.gui
	-- The host owns the resting position. Minimize never moves this frame.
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
	local header, body, dock, cap, slots, nav, parts, subPill
	local contentMotion, navMotion = w:panelMotion(), w:panelMotion()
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
		contentMotion.forget(view.frame)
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
			if parts[section] then revealSection(w, w.strip, parts[section]) end
			return prev
		end
		w:Close()
		if w.minimized and prev and prev.key ~= key then
			w:Minimize(false)
		end
		local replacing = prev and reset and prev.key == key
		local function shift(px)
			return UDim2.fromScale(px / w.bw, 0)
		end
		if prev then
			remember(prev)
			if replacing then
				discard(prev)
				prev = nil
			else
				local nextView = w.cache[key]
				contentMotion.leave(prev.frame, O(0, w.top) + shift(-6), false, nextView and nextView.frame)
			end
		end
		w.sections[tab] = section
		if w.tab ~= tab or reset then
			if nav then
				if replacing then
					navMotion.forget(nav)
					nav:Destroy()
				else
					navMotion.leave(nav, shift(-5), true)
				end
			end
			nav = w:box(body, 0, 0, w.bw, w.top, nil, nil, nil, "CanvasGroup")
			nav.GroupTransparency = 1
			local left = w.mobile and 15 or 24
			w:icon(nav, page.icon or page.name, left, 19, 27)
			w:label(nav, page.name, left + 39, 7, w.bw - left - 46, 49, "PageTitle")
			local list = page.sections
			parts = {}
			local currentParts = parts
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
				local width = math.max(w.mobile and 86 or 103, measure(s.name, 18) + 26)
				lengths[i] = width
				total += width + 7
			end
			total = math.max(0, total - 7)
			local overflow = total > w.bw - left - edge
			local inset = overflow and 33 or 0
			local available = w.bw - left - edge - inset * 2
			local stripParent = nav
			local stripX,stripY = left+inset, barY
			if overflow and not w.appearance.Performance then
				stripParent = w:box(nav,stripX,stripY,available,41,nil,nil,nil,"CanvasGroup")
				stripX,stripY = 0,0
			end
			local strip = w:box(stripParent, stripX, stripY, available, 41, nil, nil, nil, "ScrollingFrame")
			strip.ScrollBarThickness = 0
			strip.ScrollBarImageTransparency = 1
			strip.CanvasSize = O(total, 0)
			strip.ScrollingDirection = Enum.ScrollingDirection.X
			strip.ClipsDescendants = true
			w.strip = strip
			subPill = w:box(strip, 0, 2, 0, 36, 12, "Active", 0.02)
			subPill.Name = "SelectedSection"
			local x = 0
			for i, s in list do
				if s.hidden then
					continue
				end
				local width = lengths[i]
				local plate = w:box(strip, x, 2, width, 36, 12, "Active", 0.81)
				if i == section then
					subPill.Position = O(x, 2)
					subPill.Size = O(width, 36)
				end
				local caption = w:label(plate, s.name, 4, 0, width - 8, 36, "Body", function(t)
					return currentParts[i] and currentParts[i].on and t.Text or t.Muted
				end, "Center")
				parts[i] = { box = plate, label = caption, x = x, width = width }
				w:button(plate, 0, 0, width, 36, function()
					w:Show(tab, i)
				end, 12)
				x += width + 7
			end
			if overflow then
				-- Fade the clipped edges without changing the scroll position.
				if stripParent ~= nav then
					local mask = make("UIGradient",stripParent,{})
					local key = NumberSequenceKeypoint.new
					local edgeWidth = math.min(.12,24/available)
					local state
					local function edges()
						local x = strip.CanvasPosition.X
						local right = strip.AbsoluteCanvasSize.X - strip.AbsoluteSize.X - x
						local mode = (x>1 and 1 or 0) + (right>1 and 2 or 0)
						if mode==state then return end
						state=mode
						mask.Transparency = NumberSequence.new({
							key(0,x>1 and 1 or 0),key(edgeWidth,0),
							key(1-edgeWidth,0),key(1,right>1 and 1 or 0)
						})
					end
					strip:GetPropertyChangedSignal("CanvasPosition"):Connect(edges)
					strip:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(edges)
					edges()
				end
				local function manual(key)
					local kind = key.UserInputType
					if kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.MouseWheel then
						w:cancel(strip)
					end
				end
				strip.InputBegan:Connect(manual)
				strip.InputChanged:Connect(manual)
				for _, sign in { -1, 1 } do
					local xx = sign < 0 and left - 6 or w.bw - edge - 27
					w:label(nav, sign < 0 and "‹" or "›", xx, barY - 2, 32, 42, "NumericValue", "Accent", "Center")
					w:button(nav, xx, barY - 2, 32, 42, function()
						local goal = math.clamp(
							strip.CanvasPosition.X + sign * available * 0.74 * w.scale.Scale,
							0, math.max(0, strip.AbsoluteCanvasSize.X - strip.AbsoluteSize.X)
						)
						w:animate(strip, { CanvasPosition = Vector2.new(goal, 0) }, "Glide")
					end)
				end
			end
			navMotion.enter(nav, O(0, 0), shift(13), true, replacing)
		end
		w.tab = tab
		for i, item in parts do
			item.on = section == i
			if item.on then
				w:animate(subPill, { Position = O(item.x, 2), Size = O(item.width, 36) }, "Glide")
				revealSection(w, w.strip, item, not prev or prev.tab ~= tab)
			end
			item.label.Font = item.on and Enum.Font.BuilderSansBold or Enum.Font.BuilderSansMedium
			w:animate(item.label, { TextColor3 = item.on and w.colors.Text or w.colors.Muted })
		end
		local active = slots[tab] or slots[0]
		if active then
			if prev and prev.tab ~= tab and w:duration("Glide") > 0 then
				local stroke = cap:FindFirstChildOfClass("UIStroke")
				stroke.Transparency = 0.21
				w:animate(stroke, { Transparency = 0.55 }, "Expressive")
			end
			w:animate(cap, { Position = O(active.x + 1, 4), Size = O(active.a - 2, 56) }, prev and "Glide" or 0)
			for _, s in slots do
				local on = s == active
				if s.on == on then continue end
				s.on = on
				s.name.Font = on and Enum.Font.BuilderSansBold or Enum.Font.BuilderSansMedium
				s.update(prev == nil)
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
		view.frame.ZIndex = 2
		if prev then
			prev.frame.ZIndex = 1
		end
		contentMotion.enter(view.frame, O(0, w.top), shift(w.mobile and 9 or 17), false, replacing)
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
		-- Match the header and body edges. Size the cells from measured labels
		-- and distribute the remaining space without a trailing rounding gap.
		local margin = (w.W - w.bw) / 2
		dock = w:glass(root, margin, w.H - 79, w.bw, 64, 21, "Glass", "Panel", 0.045)
		dock.Name = "Dock"
		w.dock = dock
		slots = {}
		cap = w:glass(dock, 6, 4, 70, 56, 17, "Active", "Surface", 0)
		cap.Name = "CurrentPage"
		w.capsule = cap
		local glow = w:box(cap, 0, 0, 0, 0, 17, "White", 0.83)
		glow.Size = UDim2.fromScale(1, 1)
		w:gradient(glow, "Accent", "Secondary", 40)
		local items, total = {}, 0
		local available = w.bw - 12
		local fontSize = math.max(w.compact and 16 or 17, math.ceil(13 / w.scale.Scale))
		local function add(i, page, width)
			table.insert(items, {i, page, width})
			total += width
		end
		local minWidth = w.mobile and 60 or 55
		for i, page in w.pages do
			local width = math.max(minWidth, measure(page.name, fontSize) + 10)
			local reserve = i < #w.pages and minWidth or 0
			if total + width + reserve > available then
				add(0, { name = "All", icon = "All" }, minWidth)
				break
			end
			add(i, page, width)
		end
		local span = math.min(available, math.max(total, #items * 140))
		local x0 = math.floor((w.bw - span) / 2)
		local spare = (span - total) / #items
		local consumed, x = 0, x0
		for index, entry in items do
			local i, page, width = unpack(entry)
			consumed += width
			local right = x0 + math.round(consumed + spare * index)
			local a = right - x
			local slot = w:box(dock, x, 4, a, 56)
			slot.Name = page.name
			local key = page.icon or page.name
			local sticker = i ~= 0 and w:isTabSticker(key)
			local s = { a = a, x = x }
			slots[i] = s
			local function ink(t)
				return (s.on or s.hot) and t.Text or t.Muted:Lerp(t.Text, 0.26)
			end
			local function line(t)
				return (s.on or s.hot) and t.Accent or t.Muted
			end
			local shade = w:box(slot, 1, 0, a - 2, 56, 17, "Accent", 1)
			s.icon = w:icon(slot, key, 0, 0, sticker and 20 or 22, line)
			s.icon.AnchorPoint = Vector2.new(0.5, 0.5)
			s.icon.Position = O(a / 2, 18)
			s.name = w:label(slot, page.name, 1, 32, a - 2, 21, "NavigationLabel", ink, "Center")
			-- A scale-only resize keeps existing views. Bound the floor applied by
			-- setTextScale so long names cannot spill into a neighbour on resize.
			s.name.TextScaled = true
			make("UITextSizeConstraint", s.name, { MinTextSize = 11, MaxTextSize = math.min(fontSize, 19) })
			local scale = make("UIScale", s.icon)
			local image = s.icon:FindFirstChildOfClass("ImageLabel")
			local paths = {}
			for _, child in s.icon:GetChildren() do
				if child:IsA("Path2D") then table.insert(paths, child) end
			end
			function s.update(instant)
				local hot = s.hot or s.on
				local t = instant and 0 or s.down and "Micro" or "Fast"
				w:animate(shade, { BackgroundTransparency = s.down and 0.82 or s.hot and not s.on and 0.91 or 1 }, t)
				w:animate(s.name, { TextColor3 = ink(w.colors) }, t)
				for _, path in paths do
					w:animate(path, { Color3 = line(w.colors) }, t)
				end
				if image then
					w:animate(image, { ImageTransparency = hot and 0 or 0.13 }, t)
				end
				local animated = w:duration("Glide") > 0
				local rise = animated and hot and not s.down
				local move = rise and not instant and "Glide" or t
				w:animate(s.icon, {
					Position = O(a / 2, rise and 16 or 18),
					Rotation = sticker and s.hot and rise and -6 or 0,
				}, move)
				w:animate(scale, { Scale = not animated and 1 or s.down and 0.91 or s.hot and 1.09 or s.on and 1.04 or 1 }, move)
			end
			local hit = w:button(slot, 0, 0, a, 56, function()
				if i == 0 then
					w:Choose(w.pages, function(_, idx)
						w:Show(idx)
					end, "All")
				else
					w:Show(i)
				end
			end, 17, true)
			w:feedback(hit, function(hot, down)
				s.hot, s.down = hot, down
				s.update(false)
			end)
			x = right
		end
	end
	local fold = WindowFold(w, make, root, function() w:Minimize(not w.minimized) end)
	w.restoreButton = fold.launcher
	local targetScale = 1
	function w:Minimize(value,instant)
		if self.dead or self.editingHud or (value == self.minimized and not instant) then return end
		self:Close()
		self.minimized = value
		if self.syncDecor then self:syncDecor() end
		self:animate(self.scale,{Scale=targetScale},0)
		fold:Set(value,instant,targetScale)
	end
	function w:FinishFold()
		if fold.running then fold:Finish() end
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
		if folded or fold.running then
			w:FinishFold()
			w:animate(self.scale,{Scale=target},0)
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
			navMotion.forget(nav)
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
			end, 13).Name = j == 1 and "Minimize" or "Close"
		end
		w.bw = W - m * 2
		w.bh = H - 180
		w.top = low and 60 or 99
		body = w:glass(root, m, 87, w.bw, w.bh, 23, "Surface", "Panel", 0.095)
		w.body = body
		buildDock()
		w:Show(tab)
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
