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
			w:button(b, 0, 0, cw, 137, function()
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
local function planterPicture(w, parent, x, y, side, phase)
	local img, alt = w:Thumbnail(parent, nil, x, y, side, "")
	if phase then w:FloatArt(img,0,phase,3.8) end
	local previous
	return function(key)
		if previous == key then return end
		previous = key
		local spec = w.assets.manifest[key]
		w.assets:Bind(img, key, alt, spec and spec.tint, true)
	end
end

local function overview(api, w, v, f, stats, data)
	for _,row in f.rows do
		if row.d and row.d.name=="Stop Everything" then
			w:SessionHome(v,api,stats,data,row.d)
			return
		end
	end
end
local function planterTimers(api, w, v, cards)
	local stacked = v.width-9 < 660
	local compact = stacked or w.low
	local gap = stacked and 8 or 12
	local height = if stacked then math.clamp(math.floor((v.height-gap-4)/2), 156, 168)
		elseif w.low then 186 else math.min(281,v.height-4)
	local total = if stacked then #cards*height + (#cards-1)*gap+4 else height+4
	local p,width = content(w,v,total)
	local size = stacked and width or math.floor((width-2*gap)/3)
	local updates = {}
	if w.low then
		-- The outer scroll host is taller than its viewport on landscape phones.
		v.host.Size=UDim2.fromOffset(v.width,total)
		v.host.Parent.CanvasSize=UDim2.fromOffset(0,total)
		p.Size=UDim2.fromOffset(v.width,total)
		p.ScrollingEnabled=false
	end
	for i,card in ipairs(cards) do
		local x = stacked and 0 or (i-1)*(size+gap)
		local y = stacked and (i-1)*(height+gap) or 0
		local a = size-2
		local plate = panel(w,p,x+1,y+1,a,height)
		local blank = w:box(plate,0,0,a,height)
		local mid = math.floor(a/2)
		w:icon(blank,"Planters",mid-11,height/2-41,22,"Muted")
		w:label(blank,"Slot "..i,6,height/2-7,a-12,31,"SectionTitle","Text","Center")
		w:label(blank,"No active planter",6,height/2+21,a-12,28,"Body","Muted","Center")
		local b = w:box(plate,0,0,a,height,17,"White")
		b.Name="Planter "..i
		local side = compact and 61 or 79
		local cx = compact and a-49 or mid
		local cy = compact and 46 or 62
		local art = w:box(b,cx-side/2,cy-side/2,side,side)
		local finish = api.editors.cardFinish(w,b,"",art,cx,cy,side,i*0.23)
		finish.connect(b)
		local pot = planterPicture(w,art,0,0,side,i*0.23)
		local textWidth = compact and a-103 or a-16
		local title = w:label(b,"",compact and 12 or 8,compact and 5 or 111,textWidth,
			compact and 40 or 29,"SectionTitle","White",compact and "Left" or "Center")
		title.TextWrapped=true
		w:setTextSize(title,compact and 17 or 19)
		local fieldY = compact and 46 or 142
		local stamp = planterPicture(w,b,12,fieldY,23)
		local field = w:label(b,"",41,fieldY-1,textWidth-31,25,"Body","White")
		local drop = planterPicture(w,b,12,fieldY+24,23)
		local nectar = w:label(b,"",41,fieldY+23,textWidth-31,25,"Body","White")
		w:setTextSize(field,compact and 15 or 17)
		w:setTextSize(nectar,compact and 15 or 17)
		local barY = height-(compact and 31 or 42)
		local eta = w:label(b,"",14,barY-28,a-84,26,"SectionTitle","White")
		w:setTextSize(eta,compact and 16 or 18)
		local percent = w:label(b,"",a-68,barY-28,54,26,"SectionTitle","White","Right")
		local track = w:box(b,14,barY,a-28,6,3,"White",0.73)
		local fill = w:box(track,0,0,0,6,3,"White")
		local goal = w:label(b,"",14,barY+6,a-28,compact and 23 or 32,"Description","White")
		goal.TextTransparency=0.11
		local oldKey,oldSize
		updates[i]=function()
			local active = card.track.Visible == true
			b.Visible,blank.Visible=active,not active
			if not active then oldKey,oldSize=nil,nil return end
			title.Text=card.title.Text
			local fieldName=card.detail.Text
			field.Text=compact and fieldName:gsub(" Field$","") or fieldName
			nectar.Text=card.nectarName.Text
			local key=title.Text.."@"..fieldName
			if oldKey~=key then
				pot(api.env.image("planter",title.Text))
				stamp(api.env.image("field",fieldName))
				finish.recolor(fieldName)
				w:cancel(fill)
				fill.Size=UDim2.fromScale(0,1)
				oldKey,oldSize=key,nil
			end
			drop(api.env.image("nectar",nectar.Text))
			eta.Text=card.remaining or ""
			percent.Text=card.percentText or ""
			goal.Text=card.goal or ""
			if oldSize~=card.fill.Size then
				w:animate(fill,{Size=card.fill.Size},oldSize and "Normal" or "Expressive")
				oldSize=card.fill.Size
			end
		end
	end
	v.refreshName,v.refreshPeriod="PlanterTimers",0.5
	v.refreshLocal=function()
		for _,update in updates do update() end
	end
	v.resume=v.refreshLocal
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
		local width = math.max(675, v.width)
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
		local a = math.min(w.W - 30, 430)
		local width = a-40
		local service = game:GetService("TextService")
		local function textHeight(text, size, font, room)
			local bounds = service:GetTextSize(text,size,font,Vector2.new(room,100000))
			return math.ceil(bounds.Y*1.16)+4
		end
		local reserve = (d.kind=="T" and 68 or d.kind=="S" and 87 or 0) + ((d.icon or d.image) and 36 or 0)
		local titleH = math.max(38,textHeight(d.name,19,Enum.Font.BuilderSansBold,width-reserve-6))
		local rowH = titleH + (d.kind=="T" and 0 or d.kind=="S" and 31 or 44)
		local note = type(d.description)=="string" and d.description:match("^%s*(.-)%s*$") or ""
		if note==d.name then note="" end
		local noteH = note~="" and textHeight(note,16,Enum.Font.BuilderSansMedium,width-10) or 0
		local shown = math.min(noteH,math.max(44,w.H-rowH-174))
		local noteY = 36+rowH+(d.kind=="T" and 2 or 8)
		local bottom = noteY+shown+14
		local b = w:Overlay(a,bottom+56)
		local path = tostring(d.path or ""):gsub("%s*/%s*","  ›  ")
		w:label(b,path,20,12,width,23,"Caption","Accent")
		w:Setting(b,id,20,36,width,nil,rowH,true)
		if shown>0 then
			local content = w:Scroll(b,20,noteY,width,shown,noteH)
			local description = w:label(content,note,0,0,width-8,noteH,"Description","Text")
			description.TextWrapped=true
			description.TextYAlignment=Enum.TextYAlignment.Top
		end
		local buttonWidth=math.floor((width-10)/2)
		local function pinText() return R.pins[id] and "Unpin" or "Pin to Home" end
		local pin
		pin=w:Action(b,pinText(),20,bottom,buttonWidth,function()
			R:Pin(id, not R.pins[id])
			pin.Text=pinText()
		end)
		w:Action(b,"Done",a-20-buttonWidth,bottom,buttonWidth,function()
			w:Close()
		end,true)
	end
	if not nested and #ids == #rows and #ids > 0 then
		w:RuleGroup(v, ids, inspect)
		return
	end
	-- Short settings groups use two independent columns. Keep source order
	-- within each column so expanded cards never push the other side around.
	local paired = page and not w.low and (page.name=="RBC" or page.name=="Farming") and v.width>=696
		and rows[1] and rows[1].group~=nil
	local count,initial=0,{}
	if paired then
		for _,row in rows do
			if row.header or row.inline or row.content or row.label or row.space then paired=false break end
			if row.group then
				count+=1
				initial[count]=0
			elseif not row.hidden then initial[count]+=1 end
		end
		paired=paired and count>=2
	end
	local first=math.max((initial[1] or 0)+(initial[3] or 0),(initial[2] or 0)+(initial[4] or 0))
	local gap=8
	local pitch=math.clamp(math.floor((v.height-78)/math.max(1,first)),36,41)
	local heading=math.clamp(math.floor((v.height-gap-first*pitch)/2),33,41)
	-- Preserve the first two controls and the order inside each column.
	-- On long pages exchange one pair if this saves a full row or more.
	-- Keep the assignment stable when a player expands or collapses a group.
	local columns={}
	if paired then
		local delta=0
		for i,rowsInGroup in initial do
			columns[i]=i%2==1 and 1 or 2
			delta+=(columns[i]==1 and 1 or -1)*(heading+gap+rowsInGroup*pitch)
		end
		if count>=5 and math.abs(delta)>pitch then
			local best,one,two=math.abs(delta)
			for i=3,count,2 do
				for j=4,count,2 do
					local difference=math.abs(delta-2*pitch*(initial[i]-initial[j]))
					if difference<best then best,one,two=difference,i,j end
				end
			end
			if one and math.abs(delta)-best>=pitch then columns[one],columns[two]=2,1 end
		end
	end
	local b = paired and v.host or panel(w, v.host, 0, 0, v.width, v.height)
	local margin = paired and 0 or 14
	local sc = w:Scroll(b, margin, margin/2, v.width-2*margin, v.height-margin)
	local a, y = paired and math.floor((v.width-18)/2)-24 or v.width-34, 0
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
		local columnEnd={top,top}
		for idx,g in ipairs(groups) do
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
			if paired then
				local column=columns[idx]
				local base=columnEnd[column]
				local x=(column-1)*(a+34)
				move(g.card,{Position=O(x,base), Size=O(a+24,heading+size)})
				move(g.clip,{Position=O(12,heading-3), Size=O(a,size)})
				columnEnd[column]=base+heading+gap+size
				g.top=base+heading-3
			else
				top += 7
				move(g.bar,{Position=O(0,top)})
				top += 46
				move(g.clip,{Position=O(0,top), Size=O(a,size)})
				g.top=top
				top+=size
			end
			move(g.arrow,{Rotation=folded and 0 or 90})
			-- Reveal from the top. Sliding a tall list through a shrinking clip
			-- used to flash unrelated rows at the end of the group.
			g.body.Size=O(a,math.max(g.height,size))
			g.clip.Interactable = not folded
		end
		move(sc,{CanvasSize=O(0,paired and math.max(columnEnd[1],columnEnd[2])-gap or top+3)})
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
	local function rowHeight(row)
		return w.mobile and row.d and row.d.kind=="S" and 76 or paired and pitch or w.compact and 44 or 48
	end
	local tail, locations = nil, {}
	for _, row in rows do
		local outer, start = parent, y
		if row.group then
			tail = nil
		elseif row.depth or (row.localLayout and row.d) then
			local h = rowHeight(row)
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
			local card=paired and panel(w,sc,0,0,a+24,heading)
			local bar=paired and w:box(card,6,1,a+12,heading-5,11) or w:box(sc,0,0,a,42,11,"Surface",0.22)
			local barH=paired and heading-5 or 42
			local inset = row.header and row.header(bar,a) or 0
			if not row.header then w:label(bar,row.group,paired and 8 or 14,0,a-42,barH,"SectionTitle","Accent") end
			local arrow = w:box(bar,a-(paired and 16 or 38)-inset,(barH-20)/2,20,20)
			for i,angle in ipairs({45,-45}) do
				w:box(arrow,5,i == 1 and 6 or 12,11,2,1,"Accent").Rotation = angle
			end
			local clip = w:box(card or sc,0,0,a,0)
			clip.ClipsDescendants = true
			parent = w:box(clip,0,0,a,0)
			group = {row=row,bar=bar,clip=clip,body=parent,arrow=arrow,card=card}
			table.insert(groups,group)
			w:RowHover(bar)
			w:button(bar,0,0,a-inset+(paired and 12 or 0),barH,function()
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
			end, rowHeight(row))
			y += rowHeight(row)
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
			v.rows[row.command.id] = w:Action(parent, row.title, (a-width)/2, y+(paired and 3 or 10),width,row.activate,false,paired and pitch-6 or 38).Parent
			y += paired and pitch or 56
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
