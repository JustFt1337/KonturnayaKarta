local V = {}
local function content(w, v, minHeight)
	local s = w:Scroll(v.host, 0, 0, v.width, v.height, minHeight)
	return s, v.width - 9
end
local function panel(w, p, x, y, a, h)
	return w:glass(p, x, y, a, h, 17, "Panel", "Panel", 0.14)
end
local function header(w, p, name, x, y, a)
	return w:label(p, name, x, y, a, 34, "SectionTitle")
end

function V.extend(api)
	local R = api.registry
	local settings = {
		{ "scale", "Scale", "S", 100, 75, 108 },
		{ "glass", "Transparency", "S", 12, 0, 55 },
		{ "blur", "Blur", "S", 3, 0, 3 },
		{ "density", "Density", "D", "Auto" },
		{ "motion", "Reduced Motion", "T", false },
		{ "perf", "Performance Mode", "T", false },
	}
	local appearance = {}
	for _, s in settings do
		table.insert(appearance, s[1])
		R:Register({
			id = s[1],
			name = s[2],
			kind = s[3],
			default = s[4],
			min = s[5],
			max = s[6],
			items = { "Auto", "Comfortable", "Compact" },
			path = "Home  /  Appearance",
			tab = 1,
			section = 3,
		})
	end

	api.appearance = appearance
	local function add(i, name, build)
		local sections = api.pages[i].sections
		table.insert(sections, { name = name, build = build })
		if name == "Pinned" then
			api.pinned = #sections
		end
	end
	add(1, "Pinned", function(w, v)
		v.resume = function()
			v.host:ClearAllChildren()
			local sc, a = content(w, v, 200)
			local y = 0
			local seen = {}
			for _, id in R.order do
				if R.pins[id] and not R.defs[id].hidden then
					seen[id] = true
					w:Setting(sc, id, 0, y, a, function()
						w:Jump(R.defs[id])
					end)
					y += 55
				end
			end
			header(w, sc, "Recently opened", 2, y + 10, a)
			y += 55
			for _, id in R.recent do
				if not seen[id] and not R.defs[id].hidden then
					w:Action(sc, R.defs[id].name, 0, y, a, function()
						w:Jump(R.defs[id])
					end)
					y += 46
				end
			end
			sc.CanvasSize = UDim2.fromOffset(0, y + 5)
		end
	end)
	add(1, "Appearance", function(w, v)
		local p, a = content(w, v, w.mobile and 630 or 288)
		local wide = w.mobile and a or math.floor(a * 0.53)
		local cw = math.floor((wide - 20) / 3)
		for i, name in w.themes.Names do
			local t = w.themes.Palettes[name]
			local b = w:box(p, (i - 1) % 3 * (cw + 9), math.floor((i - 1) / 3) * 144, cw, 137, 16, "White")
			local function sw(parent, x, y, xx, yy, r, c)
				local f = w:box(parent, x, y, xx, yy, r)
				f.BackgroundTransparency = 0
				f.BackgroundColor3 = t[c]
				return f
			end
			local g = Instance.new("UIGradient")
			g.Color = ColorSequence.new(t.Background, t.BackgroundEnd)
			g.Rotation = 40
			g.Parent = b
			sw(b, 9, 10, cw - 18, 15, 6, "Glass")
			sw(b, 14, 16, 21, 3, 2, "Text")
			sw(b, 9, 30, cw - 18, 54, 9, "Panel")
			for j = 1, 3 do
				local y = 39 + (j - 1) * 16
				sw(b, 16, y, cw * 0.34, 3, 2, "Muted")
				sw(b, cw - 37, y - 3, 20, 10, 5, j == 2 and "Inactive" or "Accent")
				sw(b, cw - (j == 2 and 35 or 26), y - 1, 6, 6, 3, "White")
			end
			sw(b, 9, 89, cw - 18, 14, 6, "Glass")
			sw(b, 14, 92, 16, 8, 4, "Active")
			for k = 1, 5 do
				sw(b, 31 + k * (cw - 53) / 5, 94, 4, 4, 2, "Muted")
			end
			w:label(b, name, 0, 106, cw, 30, "Body", function()
				return t.Text
			end, "Center")
			local stroke = w:rim(b)
			w:bind(stroke, function()
				stroke.Transparency = w.theme == name and 0.06 or 0.78
				stroke.Thickness = w.theme == name and 2 or 1
			end)
			w:button(b, 0, 0, cw, 142, function()
				w:SetTheme(name)
			end, 15)
		end
		local x = w.mobile and 0 or wide + 20
		for j, id in appearance do
			v.rows[id] = w:Setting(p, id, x, (w.mobile and 300 or 0) + (j - 1) * 48, a - x)
		end
	end)
	if api.BoostPage then
		local misc=1
		for index,page in api.pages do if page.name=="Misc" then misc=index break end end
		add(misc,"Boost Helper",api.BoostPage)
	end
end
function V.attach(api)
	local app, R, appearance = api.window, api.registry, api.appearance
	for _, id in appearance do
		R:Subscribe(id, function(v)
			if id == "scale" then
				app.appearance.Scale = v / 100
				app.afterDrag = function()
					app:resize()
				end
				task.defer(function()
					if not app.drag and not app.dead and app.afterDrag then
						app.afterDrag = nil
						app:resize()
					end
				end)
			elseif id == "density" then
				task.defer(function()
					if not app.dead then
						app:SetDensity(v)
					end
				end)
			else
				local key = ({ glass = "Transparency", blur = "Blur", motion = "ReducedMotion", perf = "Performance" })[id]
				app.appearance[key] = id == "glass" and v / 100 or v
				app:refresh()
			end
		end)
	end
	app.appearance.Transparency = 0.12
	app:refresh()
end
local function planterPicture(w, parent, x, y, side)
	local img, alt = w:Thumbnail(parent, nil, x, y, side, "")
	local previous
	return function(key)
		if previous == key then return end
		previous = key
		local spec = w.assets.manifest[key]
		w.assets:Bind(img, key, alt, spec and spec.tint, true)
	end
end

local function activePlanter(api, w, parent, y, width, card)
	local row = w:box(parent, 12, y, width, 80)
	local compact = width < 395
	local left = compact and 52 or 73
	local span = width - left - 6
	local pot = planterPicture(w, row, 0, compact and 12 or 5, compact and 46 or 60)
	local title = w:label(row, "", left, 0, span - (compact and 70 or 102), 30, compact and "Body" or "ControlLabel")
	local time = w:label(row, "", left + span - 100, 0, 100, 30, "Description", "Text", "Right")
	local stamp = planterPicture(w, row, left, 33, 23)
	local fieldWidth = compact and span - 109 or math.floor((span - 100) * 0.59)
	local field = w:label(row, "", left + 27, 31, fieldWidth, 27, "Description")
	local drop = planterPicture(w, row, left + fieldWidth + 32, 33, 22)
	local nectar = w:label(row, "", left + fieldWidth + 58, 31, math.max(0, span - fieldWidth - 104), 27, "Description")
	local percent = w:label(row, "", left + span - 46, 31, 46, 27, "Body", "Accent", "Right")
	local track = w:box(row, left, 65, span, 5, 3, "Inactive", 0.18)
	local fill = w:box(track, 0, 0, 0, 5, 3, "White")
	w:gradient(fill, "Accent", "Secondary")
	w:button(row, 0, 0, width, 80, function() w:Show(5, 2) end)
	return function()
		local active = card.track.Visible == true
		local kind = active and card.nectarName.Text or ""
		title.Text = card.title.Text or "No active planter"
		local fieldName = active and card.detail.Text or ""
		field.Text = compact and fieldName:gsub(" Field$", "") or fieldName
		nectar.Text = not compact and kind or ""
		percent.Text = active and (card.percentText or card.growth.Text) or ""
		local remaining = active and card.remaining or ""
		time.Text = compact and remaining:gsub(" left$", "") or remaining
		pot(api.env.image("planter", active and title.Text or "None"))
		stamp(api.env.image("field", fieldName))
		drop(api.env.image("nectar", kind))
		track.Visible = active
		fill.Size = active and card.fill.Size or UDim2.fromScale(0, 1)
	end
end

local function overview(api, w, v, f, stats, data)
	local p, a = content(w, v, w.mobile and 700 or 388)
	local width = w.mobile and a or math.floor(a * 0.57)
	local x = w.mobile and 0 or width + 21
	local y = w.mobile and 315 or 0
	local right = a - x
	local b = panel(w, p, 1, 1, width - 2, 287)
	header(w, b, "Active planters", 17, 8, width - 38)
	local tickers = {}
	for i, c in data.cards do
		table.insert(tickers, activePlanter(api, w, b, 44 + (i - 1) * 82, width - 24, c))
	end
	for i, s in stats.stats do
		local cell = right / 2
		local label = w:StatCard(p, s.name, "", x + (i - 1) % 2 * cell, y + math.floor((i - 1) / 2) * 68, cell - 4)
		table.insert(tickers, function()
			label.Text = tostring(s.value.Text)
		end)
	end
	for i, key in { "Comforting", "Motivating", "Satisfying", "Refreshing", "Invigorating" } do
		local top = y + 138 + (i - 1) * 29
		w:label(p, key, x, top, right - 100, 29, "Body", "Muted")
		local val = w:label(p, "", x + right - 100, top, 96, 29, "Body", "Text", "Right")
		table.insert(tickers, function()
			val.Text = data.nectars[key].Text
		end)
	end
	local bottom = w.mobile and 608 or 305
	local status = w:label(p, "", 5, bottom, a - 10, 32, "Description")
	table.insert(tickers, function()
		status.Text = api.status or ""
	end)
	bottom += 33
	p.CanvasSize = UDim2.fromOffset(0, bottom + 90)
	for _, row in f.rows do
		if row.d then
			v.rows[row.d.id] = w:Setting(p, row.d.id, 0, bottom, a)
			bottom += 48
		elseif row.label and row.text ~= "Active planters" then
			w:label(p, row.text, 0, bottom, a, 31, "Description")
			bottom += 31
		end
	end
	v.refreshName, v.refreshPeriod = "Overview", 0.5
	v.refreshLocal = function()
		for _, tick in tickers do tick() end
	end
	v.resume = v.refreshLocal
end
local function planterTimers(api, w, v, cards)
	local gap, height = 12, 258
	local stacked = v.width - 9 < 3 * 218 + 2 * gap
	local p, width = content(w, v, stacked and 3 * height + 2 * gap + 4 or height + 4)
	local size = stacked and width or math.floor((width - 2 * gap) / 3)
	local updates = {}
	for i, card in ipairs(cards) do
		local x = stacked and 0 or (i - 1) * (size + gap)
		local y = stacked and (i - 1) * (height + gap) or 0
		local b = panel(w, p, x + 1, y + 1, size - 2, height)
		local a = size - 2
		local pot = planterPicture(w, b, math.floor((a - 62) / 2), 6, 62)
		local stamp = planterPicture(w, b, 14, 101, 28)
		local drop = planterPicture(w, b, 14, 134, 28)
		local title = w:label(b, "", 5, 69, a - 10, 28, "SectionTitle", "Text", "Center")
		local field = w:label(b, "", 50, 100, a - 55, 30, "Body")
		local nectar = w:label(b, "", 50, 133, a - 55, 30, "Body")
		local eta = w:label(b, "", 14, 170, a - 84, 30, "ControlLabel")
		local percent = w:label(b, "", a - 70, 170, 56, 30, "SectionTitle", "Accent", "Right")
		local track = w:box(b, 14, 205, a - 28, 6, 3, "Inactive", 0.18)
		local fill = w:box(track, 0, 0, 0, 6, 3, "White")
		w:gradient(fill, "Accent", "Secondary")
		local goal = w:label(b, "", 14, 216, a - 28, 32, "Description")
		local empty = w:label(b, "No active planter", 4, 115, a - 8, 32, "Body", "Muted", "Center")
		updates[i] = function()
			local active = card.track.Visible == true
			empty.Visible = not active
			track.Visible = active
			title.Text = active and card.title.Text or "Slot " .. i
			field.Text = active and card.detail.Text or ""
			nectar.Text = active and card.nectarName.Text or ""
			pot(api.env.image("planter", active and title.Text or "None"))
			stamp(api.env.image("field", field.Text))
			drop(api.env.image("nectar", nectar.Text))
			eta.Text = active and card.remaining or ""
			percent.Text = active and card.percentText or ""
			goal.Text = active and card.goal or ""
			fill.Size = active and card.fill.Size or UDim2.fromScale(0, 1)
		end
	end
	v.refreshName, v.refreshPeriod = "PlanterTimers", 0.5
	v.refreshLocal = function()
		for _, update in updates do update() end
	end
	v.resume = v.refreshLocal
	v.refreshLocal()
end

function V.page(api, w, v, f)
	-- CreateApp may render the initial page before Mount returns.
	api.window = w
	if f.timerCards then
		return planterTimers(api, w, v, f.timerCards)
	end
	local rows, ids = {}, {}
	local nested = false
	local stats, data
	for _, row in f.rows do
		if not row.hidden or row.depth or row.localLayout then
			table.insert(rows, row)
			if row.stats then
				stats = row
			elseif row.cards then
				data = row
			elseif row.d then
				if row.depth or row.localLayout then nested = true end
				table.insert(ids, row.d.id)
			end
		end
	end
	if stats and data then
		return overview(api, w, v, f, stats, data)
	end
	local page = api.pages and api.pages[f.tab]
	if page and page.name == "Stats" and api.env.stats then
		local m = api.UI.CollectionModel.new(api.UI.EntitySource.new({}), false)
		for _, row in rows do
			if row.activate then
				v.rows[row.command.id] = w:Action(v.host, row.title, v.width - 132, 0, 132, row.activate).Parent
			end
		end
		local offset = w.mobile and 96 or 60
		local total = w:label(v.host, "", 0, w.mobile and 40 or 0, w.mobile and v.width or v.width - 138, 55, "Body")
		total.TextWrapped = true
		local width = math.max(515, v.width)
		local host = v.host
		if width > v.width then
			host = w:Scroll(v.host, 0, offset, v.width, v.height - offset, 0)
			host.ScrollingDirection = Enum.ScrollingDirection.X
			host.CanvasSize = UDim2.fromOffset(width, 0)
		end
		w:DataTable(host, 0, host == v.host and offset or 0, width, v.height - offset - 5, m, {
			filterName = "With pollen",
			filter = function(r)
				return r.pollen > 0
			end,
			columns = {
				{ title = "Field", key = "name", x = 0, w = 0.32, image = true },
				{
					title = "Pollen",
					key = "pollen",
					format = function(row)
						return tostring((api.env.format or tostring)(row.pollen))
					end,
					x = 0.32,
					w = 0.21,
					align = "Right",
				},
				{
					title = "Conversion",
					key = "conversion",
					format = function(row)
						return tostring((api.env.format or tostring)(row.conversion))
					end,
					x = 0.53,
					w = 0.25,
					align = "Right",
				},
				{
					title = "Tokens",
					key = "tokens",
					format = function(row)
						return tostring((api.env.format or tostring)(row.tokens))
					end,
					x = 0.78,
					w = 0.21,
					align = "Right",
				},
			},
		})
		v.host.Destroying:Once(function()
			m.source:Destroy()
		end)
		v.refreshName, v.refreshPeriod = "FieldStats", 1
		v.refreshLocal = function()
			local summary, list = api.env.stats()
			total.Text = summary
			if #list ~= #m.source.order then
				m.source:Replace(list)
				return
			end
			for i, r in list do
				local old = m.source.map[r.id]
				if not old or m.source.order[i] ~= r.id then
					m.source:Replace(list)
					return
				end
				if old.pollen ~= r.pollen or old.conversion ~= r.conversion or old.tokens ~= r.tokens then
					m.source:Update(r.id, { pollen = r.pollen, conversion = r.conversion, tokens = r.tokens })
				end
			end
		end
		v.resume = v.refreshLocal
		return
	end
	local R = api.registry
	local function inspect(id)
		local d = R.defs[id]
		R:Visit(id)
		local a = math.min(w.W - 30, 480)
		local b = w:Overlay(a, 238)
		w:label(b, d.path, 20, 12, a - 40, 30, "Description")
		local title = w:label(b, d.name, 20, 43, a - 40, 60, "SectionTitle")
		title.TextWrapped = true
		w:Setting(b, id, 17, 107, a - 34)
		w:Action(b, R.pins[id] and "Unpin" or "Pin", 18, 178, 108, function()
			R:Pin(id, not R.pins[id])
			w:Close()
		end, true)
		w:Action(b, "Done", a - 126, 178, 108, function()
			w:Close()
		end)
	end
	if not nested and #ids == #rows and #ids > 0 then
		w:RuleGroup(v, ids, inspect)
		return
	end
	local b = panel(w, v.host, 0, 0, v.width, v.height)
	local sc = w:Scroll(b, 14, 7, v.width - 28, v.height - 14)
	local a, y = v.width - 34, 0
	local O = UDim2.fromOffset
	local groups, owners = {}, {}
	local parent, group, prefix = sc, nil, 0
	local segments, offsets = {}, {}
	local function layout(animated)
		local function move(node, props)
			w:animate(node,props,animated and "Normal" or 0)
		end
		local removed = 0
		local section
		for _, segment in ipairs(segments) do
			if section ~= segment.group then
				section, removed = segment.group, 0
			end
			local top = segment.y - removed
			if segment.inline then
				move(segment.body,{Position=O(0,top), Size=O(a,segment.height)})
				removed+=segment.initial-segment.height
			elseif segment.clip then
				local h = segment.height
				local size = segment.row.hidden and 0 or h
				move(segment.clip,{Position=O(0,top), Size=O(a,size)})
				segment.body.Position=O(0,0)
				segment.clip.Interactable = size > 0
				removed += h - size
			else
				move(segment.body,{Position=O(0,top)})
			end
			offsets[section or sc] = removed
			segment.top = top
		end
		local top = prefix - (offsets[sc] or 0)
		for _,g in ipairs(groups) do
			local folded = g.row.collapsed
			if not folded and g.row.content and not g.loaded then
				g.loaded = true
				g.height = g.row.content(g.body,a)
				if not g.body.Parent then return end
				g.body.Size = O(a,g.height)
				g.body.Position = O(0,0)
				folded = g.row.collapsed
			end
			local size = folded and 0 or g.height - (offsets[g] or 0)
			top += 7
			move(g.bar,{Position=O(0,top)})
			move(g.arrow,{Rotation=folded and 0 or 90})
			top += 46
			move(g.clip,{Position=O(0,top), Size=O(a,size)})
			-- Reveal from the top. Sliding a tall list through a shrinking clip
			-- used to flash unrelated rows at the end of the group.
			g.body.Size=O(a,math.max(g.height,size))
			g.clip.Interactable = not folded
			g.top = top
			top += size
		end
		move(sc,{CanvasSize=O(0,top+3)})
	end
	local function finish()
		if group then
			group.height = y
			group.body.Size = O(a,y)
		else
			prefix = y
		end
	end
	-- Keep nested controls mounted. Each clip slides its contents from behind
	-- the parent while the following block moves by the same distance.
	local tail, locations = nil, {}
	for _, row in rows do
		local outer, start = parent, y
		if row.group then
			tail = nil
		elseif row.depth or (row.localLayout and row.d) then
			local h = w.compact and 44 or 48
			local clip = w:box(parent,0,y,a,h)
			clip.ClipsDescendants = true
			parent = w:box(clip,0,0,a,h)
			local segment = {row=row,group=group,clip=clip,body=parent,y=y,height=h}
			table.insert(segments,segment)
			locations[row.d.id] = segment
			y, tail = 0, true
		elseif tail and not row.localLayout then
			if tail == true then
				tail = {group=group,body=w:box(parent,0,y,a,0),y=y}
				table.insert(segments,tail)
			end
			parent, y = tail.body, y - tail.y
			if row.d then locations[row.d.id] = tail end
			if row.command then locations[row.command.id] = tail end
		end
		if row.group then
			finish()
			y = 0
			local bar = w:box(sc,0,0,a,42,11,"Surface",0.22)
			local inset = row.header and row.header(bar,a) or 0
			if not row.header then w:label(bar,row.group,14,0,a-60,42,"SectionTitle","Accent") end
			local arrow = w:box(bar,a-38-inset,11,20,20)
			for i,angle in ipairs({45,-45}) do
				w:box(arrow,5,i == 1 and 6 or 12,11,2,1,"Accent").Rotation = angle
			end
			local clip = w:box(sc,0,0,a,0)
			clip.ClipsDescendants = true
			parent = w:box(clip,0,0,a,0)
			group = {row=row,bar=bar,clip=clip,body=parent,arrow=arrow}
			table.insert(groups,group)
			w:RowHover(bar)
			w:button(bar,0,0,a-inset,42,function()
				row.collapsed = not row.collapsed
				layout(true)
			end,11,true)
		elseif row.inline and row.localLayout then
			local host=w:box(parent,0,y,a,0)
			local part={inline=true,group=group,body=host,y=y}
			table.insert(segments,part)
			local function redraw(height)
				if v.disposed or not host.Parent then return end
				if height then
					part.height=height
				else
					host:ClearAllChildren()
					part.height=row.inline(host,0,a,v,redraw)
				end
				if part.initial then layout(true) end
			end
			redraw()
			part.initial=part.height
			host.Size=O(a,part.height)
			y+=part.height
			tail=true
		elseif row.inline then
			y += row.inline(parent, y, a, v)
		elseif row.d then
			local id = row.d.id
			owners[id] = group
			local inset = math.min((row.depth or 0) * 24, math.max(0, a - 180))
			if inset >= 16 then
				w:box(parent, inset - 15, y + 11, 2, 12, 1, "Accent")
				w:box(parent, inset - 15, y + 21, 10, 2, 1, "Accent")
			end
			v.rows[id] = w:Setting(parent, id, inset, y, a - inset, function()
				inspect(id)
			end)
			y += w.compact and 44 or 48
		elseif row.label then
			local h = math.max(row.Size and row.Size.Y.Offset or 0, 38, 22 * math.ceil(#row.text * 8 / a))
			local l = w:label(parent, row.text, 5, y, a - 10, h, "Body")
			l.TextWrapped = true
			row.targets[l] = function()
				l.Text = row.text
			end
			y += h
		elseif row.space then
			y += row.space
		elseif row.activate then
			owners[row.command.id] = group
			local width = math.min(a - 8, 380)
			v.rows[row.command.id] = w:Action(parent, row.title, (a - width) / 2, y + 10, width, row.activate).Parent
			y += 56
		end
		if row.depth or (row.localLayout and row.d) then
			parent, y = outer, start + y
		elseif tail and not row.group and not row.localLayout then
			tail.body.Size = O(a,y)
			parent, y = outer, tail.y + y
		end
	end
	finish()
	if nested then v.reflow = layout end
	if #groups > 0 or nested then
		layout(false)
		v.reveal = function(id)
			local g = owners[id]
			local segment = locations[id]
			if not g and not segment then return end
			if g then g.row.collapsed = false end
			layout(false)
			sc.CanvasPosition = Vector2.new(0,math.max(0,(g and g.top or 0)+(segment and segment.top or 0)+v.rows[id].Position.Y.Offset-52)*w.scale.Scale)
		end
	else
		sc.CanvasSize = O(0,y+3)
	end
	if #rows == 0 then
		w:EmptyState(sc, "No entries", 0, 8, a)
	end
end
return V
