local O = UDim2.fromOffset
return function(w)
	function w:GridSelector(p, x, y, a, h, model, cols, rows, fn)
		local gap = 6
		local size = math.floor(
			math.min(
				62,
				(a - gap * (cols - 1) - 8) / cols,
				math.max(w.mobile and 48 or 52, (h - gap * (rows - 1)) / rows)
			)
		)
		local stride = size + gap
		local sc = w:Scroll(p, x, y, a, h, rows * stride)
		local nodes = {}
		local function draw(init)
			for id, n in nodes do
				local on = model.selection[id] == true
				local focus = model.focus == id
				if n.on ~= on or n.focus ~= focus then
					n.on, n.focus = on, focus
					local duration = init == true and 0 or "Switch"
					w:animate(n.rim, { Transparency = focus and 0 or 0.86, Thickness = focus and 2 or 1 }, duration)
					w:animate(n.base, { BackgroundTransparency = on and 0.02 or 0.6 }, duration)
					w:animate(n.mark, { BackgroundTransparency = on and 0 or 1, Size = O(on and 13 or 4, 4) }, duration)
				end
			end
		end
		for row = 1, rows do
			for col = 1, cols do
				local id = col .. "," .. (rows - row + 1)
				local item = model.source.map[id]
				local b = w:box(
					sc,
					math.floor((a - cols * stride + gap) / 2) + (col - 1) * stride + 1,
					3 + (row - 1) * stride,
					size,
					size,
					10,
					"Active",
					0.6
				)
				b.Name = id
				local mark = w:box(b, 3, size - 7, 13, 4, 2, "Accent")
				mark.BackgroundTransparency = 1
				mark.ZIndex = 4
				nodes[id] = { base = b, rim = w:rim(b), mark = mark }
				if item and not item.empty then
					w:Thumbnail(b, item.image, 1, 1, size - 2, item.alt)
					if item.level then
						local tag = w:box(b, size - 21, size - 20, 21, 16, 6, "Panel", 0.05)
						w:label(tag, tostring(item.level), 0, 0, 21, 16, "Caption", "Text", "Center")
					end
					if item.gifted then
						local d = w:box(b, 3, 3, 7, 7, 2, "Secondary")
						d.Rotation = 45
					end
					if item.mutation then
						w:box(b, size - 9, 3, 6, 6, 3, "Text")
					end
					w:button(b, 0, 0, size, size, function()
						model:Focus(id)
						draw()
						if fn then
							fn(item, draw)
						end
					end, 10)
				end
			end
		end
		draw(true)
		local off = model.source:Subscribe(function(id)
			if sc.Parent then
				sc:Destroy()
				w:GridSelector(p, x, y, a, h, model, cols, rows, fn)
			end
		end)
		sc.Destroying:Once(off)
		return sc, draw
	end
	function w:Collection(p, x, y, a, h, model, options)
		local cols = options.columns
		local stride = cols and (w.compact and 44 or 52) or 92
		local count = cols and 1 or math.max(1, math.floor((a - 5) / stride))
		local span = math.floor((a - 5) / count)
		local top = cols and 87 or 51
		local panel = w:box(p, x, y, a, h)
		local rail = w:box(panel, 0, 0, a - 165, 38, 13, "Panel", 0.22)
		w:icon(rail, "Search", 11, 10, 17, "Muted")
		local search = w:label(rail, model.query, 36, 0, a - 210, 38, "Body", "Text", nil, true)
		local outline = w:rim(rail, 0.89)
		search.Focused:Connect(function() w:animate(outline, { Transparency = 0.47 }, "Fast") end)
		search.FocusLost:Connect(function() w:animate(outline, { Transparency = 0.89 }, "Fast") end)
		search.PlaceholderText = "Search"
		local sc = w:Scroll(panel, 0, top, a, h - top)
		local list, pool = {}, {}
		local render, refresh
		local function sort(key)
			model.desc = model.sort == key and not model.desc
			model.sort = key
			refresh()
		end
		if cols then
			for _, c in cols do
				local cx = 1 + math.floor((span - 5) * c.x)
				local width = math.floor((span - 5) * c.w)
				w:label(panel, c.title, cx + 5, 43, width - 10, 39, "Description", nil, c.align)
				w:button(panel, cx, 43, width, 39, function()
					sort(c.key)
				end)
			end
		else
			w:Action(panel, "A–Z", a - 66, 0, 65, function()
				sort("name")
			end)
		end
		local filter = w:Action(panel, options.filterName or "Selected", a - 156, 0, cols and 155 or 84, function()
			model.filter = not model.filter and (options.filter or function(_, on)
				return on
			end) or nil
			refresh()
		end)
		local empty = w:EmptyState(panel, "No matches", 0, top, a)
		local function makeSlot()
			local b = w:box(sc, 0, 0, span - 5, stride - 5, 13, "Surface", 0.85)
			local u = { base = b, labels = {}, rim = w:rim(b, 0.95) }
			if not cols then
				u.image, u.placeholder = w:Thumbnail(b, nil, math.floor((span - 75) / 2), 7, 70)
				u.mark = w:box(b, span - 17, 12, 10, 10, 5, "Accent")
				u.mark.AnchorPoint = Vector2.new(0.5, 0.5)
				w:button(b, 0, 0, span - 5, stride - 5, function()
					if u.id then
						model:Focus(u.id)
						render(true)
						if options.focus then
							options.focus(model.source.map[u.id], refresh)
						end
					end
				end)
			else
				for j, c in cols do
					local x0 = math.floor((span - 5) * c.x)
					local wide = math.floor((span - 5) * c.w)
					local pad = c.image and 48 or 5
					if c.image then
						u.image, u.placeholder = w:Thumbnail(b, nil, x0 + 4, 2, stride - 10)
					end
					local l = w:label(
						b,
						"",
						x0 + pad,
						0,
						math.max(1, wide - pad - 6),
						stride - 5,
						"Body",
						c.edit and "Accent" or "Text",
						c.align,
						c.edit ~= nil
					)
					u.labels[j] = l
					if c.edit then
						l.Focused:Connect(function()
							u.editing = u.id
							model:Focus(u.id)
						end)
						l.FocusLost:Connect(function()
							local id = u.editing
							u.editing = nil
							if id and b.Parent and model.source.map[id] then
								c.edit(model.source.map[id], l.Text)
								refresh()
							end
						end)
					else
						w:button(b, x0, 0, wide, stride - 5, function()
							model:Focus(u.id)
							render(true)
							if options.focus then
								options.focus(model.source.map[u.id], refresh)
							end
						end)
					end
				end
			end
			table.insert(pool, u)
			return u
		end
		render = function(force)
			local first = math.max(0, math.floor(sc.CanvasPosition.Y / (stride * w.scale.Scale)) - 1) * count
			for i = 1, (math.ceil((h - top) / stride) + 3) * count do
				local index = first + i
				local item = list[index]
				local u = pool[i]
				if u and u.editing and (not item or u.editing ~= item.id) then
					for _, l in u.labels do
						if l:IsA("TextBox") then
							l:ReleaseFocus()
						end
					end
				end
				if u and u.editing then
					continue
				end
				if not item then
					if u then
						u.base.Visible = false
						u.id = nil
						if u.image and w.assets.owners[u.image] then
							w.assets.owners[u.image]()
						end
					end
					continue
				end
				u = u or makeSlot()
				if force or u.id ~= item.id then
					local same = u.id == item.id
					u.id = item.id
					u.base.Visible = true
					u.base.Position = O((index - 1) % count * span + 1, math.floor((index - 1) / count) * stride + 1)
					local t = same and "Fast" or 0
					w:animate(u.rim, { Transparency = model.focus == item.id and 0 or 0.95 }, t)
					w:animate(u.base, { BackgroundTransparency = model.selection[item.id] and 0.15 or (cols and 0.8 or 0.48) }, t)
					if u.mark then
						local selected = model.selection[item.id] == true
						w:animate(u.mark, {
							BackgroundTransparency = selected and 0 or 1,
							Size = selected and O(10, 10) or O(4, 4),
						}, t)
					end
					if u.image and (u.key ~= item.image or not w.assets.owners[u.image]) then
						u.key = item.image
						u.placeholder.Text = item.alt or "—"
						w.assets:Bind(u.image, u.key, u.placeholder, nil, true)
					end
					for j, l in u.labels do
						local c = cols[j]
						l.Text = tostring(c.format and c.format(item) or item[c.key] or "")
					end
				end
			end
		end
		refresh = function()
			list = model:Rows()
			empty.Visible = #list == 0
			filter.TextColor3 = model.filter and w.colors.Accent or w.colors.Text
			sc.CanvasSize = O(0, math.ceil(#list / count) * stride + 3)
			render(true)
		end
		search:GetPropertyChangedSignal("Text"):Connect(function()
			model.query = search.Text
			sc.CanvasPosition = Vector2.zero
			refresh()
		end)
		sc:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
			render(false)
		end)
		local off = model.source:Subscribe(function(id)
			if panel.Parent then
				if id and not model.filter and not model.sort and model.query == "" then
					render(true)
				else
					refresh()
				end
			end
		end)
		panel.Destroying:Once(off)
		refresh()
		return sc, refresh
	end
	function w:DataTable(p, x, y, a, h, m, o)
		assert(o.columns)
		return self:Collection(p, x, y, a, h, m, o)
	end
	function w:ImageGrid(p, x, y, a, h, m, o)
		return self:Collection(p, x, y, a, h, m, o or {})
	end
end
