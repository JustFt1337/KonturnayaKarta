-- App host. All data services come from release, no profile IO in the renderer.
return function(api, logger)
	-- BEGIN BOOST HUD
	-- Mock data is isolated from the live frames, analytics and item scheduler.
	function api.BoostPanels()
		if api.boostPanels then return api.boostPanels end
		local w,store = api.window,api.env.store
		local panels = {}
		local scorch,smiley,petal = "5101327864","5877939956","79506050397237"
		local function icon(p,id,x,y,size)
			if id==smiley then w:box(p,x,y,size,size,size/2,"White") end
			local img = w:box(p,x,y,size,size,nil,nil,nil,"ImageLabel")
			if id==smiley then img.ImageColor3=Color3.fromHex("000000") end
			img.ScaleType = Enum.ScaleType.Fit
			img.Image = "rbxassetid://"..id
			if id == petal then img.ImageColor3 = Color3.fromHex("ff82c9") end
		end
		local function add(id,name,x,y,a,b,preview,fixed,alert)
			local helper=id=="lineup" or id=="bag"
			local logs=id=="scorch" or id=="smiley"
			local base=helper and 1.15 or logs and 1.16 or alert and 1.24 or 1
			-- Keep both columns aligned when the viewport or global scale changes.
			local function dock(width,height,s)
				local unit=s/base
				local row=math.max(232,logs and panels[id] and panels[id].height or 232)*1.16*unit
				local top=math.min(height*0.217,math.max(0,height-2*row-36*unit))
				local left=width-24*unit-210*1.16*unit
				if helper then left-=(16+220*1.15)*unit end
				if id=="scorch" then top+=row+24*unit end
				if id=="bag" then top+=((panels.lineup and panels.lineup.height or 98)*1.15+18)*unit end
				return left,top
			end
			panels[id] = w:CreateOverlay({
				Id="boost."..id, Title=name, Width=a, Height=b, Preview=preview, Fixed=fixed, Alert=alert,
				BaseScale=base,DefaultPosition=(helper or logs) and dock or nil,
				Layout={x=x,y=y,opacity=0.84},
			})
		end
		local function log(id,name,image,y,first,values)
			add(id,name,0.975,y,210,166,function(p)
				icon(p,image,12,10,24)
				w:label(p,name,43,7,163,30,"Body","Text")
				w:box(p,12,42,186,1,nil,"Muted",0.65)
				for i,value in values do
					local row = 48+(i-1)*27
					w:label(p,"#"..(first+i-1),15,row,55,26,"Caption")
					w:label(p,value,74,row,100,26,"Body",i==#values and "Accent" or "Text","Right")
				end
			end)
		end
		log("scorch","Scorch Star Logs",scorch,0.67,18,{"34.9T","67.1T","105T","162T"})
		log("smiley","Smiley Logs",smiley,0.18,57,{"+493.8B","+8.15T","+3.71T","+22.85T"})
		local notices={}
		local function notice(id,image,headline,detail)
			add(id,"Notifications",0.5,0.41,252,72,function(p)
				icon(p,image,14,15,42)
				w:label(p,headline,68,6,175,34,"NumericValue","Accent")
				w:label(p,detail,69,38,152,24,"Caption","Text")
			end,false,true)
			local panel=panels[id]
			panel.anchor=notices[1]
			table.insert(notices,panel)
			notices[1].members=notices
		end
		notice("bloomAlert",petal,"Pink Bloom","Pepper Patch")
		notice("smileyAlert",smiley,"+22.85T","#60   ·   Total 176.1T")
		notice("scorchAlert",scorch,"Scorch #21","+162T   ·   Peak 10K")
		notice("lineAlert","5101327864","Both near ready","28/30  ·  24/25")
		notice("bagAlert","3012679515","Near full","92%  ·  Backpack")
		notice("lobAlert","2000457501","Inspire Lob","Pepper Patch")
		notice("expiryAlert","8172818074","Precision","Expires in 5s")
		local function pair(id,name,y,rows)
			add(id,name,0.025,y,220,98,function(p)
				for i,row in rows do
					local offset = 9+(i-1)*40
					icon(p,row[1],12,offset+4,30)
					w:label(p,row[2],50,offset,96,38,"Caption","Text")
					w:label(p,row[3],140,offset,57,38,"Caption","Accent","Right")
				end
			end)
		end
		pair("buffs","Buffs",0.21,{{"8172818074","Precision ×10","18.6s"},{"1442859163","Red Boost","×10"}})
		pair("lineup","Lineup",0.88,{{"5101327864","Scorch","24/30"},{"2594637519","X-Flame","21/25"}})
		add("bag","Backpack",0.025,0.98,220,66,function(p)
			w:label(p,"Backpack",14,5,120,32,"Body")
			w:label(p,"87%",135,5,52,32,"Body","Accent","Right")
			w:box(p,14,43,170,6,3,"Inactive")
			w:box(p,14,43,148,6,3,"Accent")
		end)
		add("hotbar","Macro controls",0.5,0.98,60,26,function(p)
			w:label(p,"Macros",0,0,60,26,"Caption","Accent","Center")
		end,true)
		-- Stay behind the menu, console, restore button and popovers.
		-- Configure Positions hides those surfaces itself.
		if w.root and w.root.Parent then
			w.hudLayer.ZIndex=1
			w.root.Parent.ZIndex=2
		end
		local prefs = store and store.prefs
		w:LoadOverlayLayout(prefs and prefs.boostHudV1,function(layout)
			if prefs then
				prefs.boostHudV1 = layout
				store.queue("ui")
			end
		end)
		api.boostPanels = panels
		return panels
	end
	function api.BoostPage(w,v)
		local width = v.width
		local panel = w:glass(v.host,0,0,width,242,17,"Panel","Panel",0.12)
		w:label(panel,"Boost Helper",18,10,width-36,40,"SectionTitle")
		local hint = w:label(panel,"Arrange sample panels and alerts over the game. Drag to move or use the corner to resize. Fill changes background opacity.",18,50,width-36,92,"Description")
		hint.TextWrapped = true
		w:Action(panel,"Configure Positions",18,151,math.min(236,width-36),function()
			api.BoostPanels()
			w:ConfigurePositions()
		end,true,42)
		w:label(panel,"Preview only   ·   Hotbar stays fixed",18,198,width-36,34,"Caption")
	end
	-- END BOOST HUD
	-- BEGIN LOCAL CONSOLE
	local logs, rows = {}, {}
	local panel, scroll, layout, activity, counter, followButton
	local width, height, x, y = 410, 410, 12, 64
	local following, order = true, 0
	local lastStatus, phase, field, detail, seen
	local limit = 120

	-- Keep the hot path independent of UI construction, Dashboard and network state.
	function api.ObserveActivity(kind, location, action)
		if kind == 1 and not location and not action then return end
		phase, field, detail, seen = kind, location, action, os.clock()
	end
	local function describe(paused, enabled, alive, now)
		if paused or not enabled or not alive then
			phase, field, detail, seen = nil, nil, nil, nil
			return paused and "Paused" or (not enabled and "Idle" or "Waiting for character")
		end
		if not seen or now - seen > 45 then return "Autofarm enabled" end
		local verb = detail or (phase == 1 and "Farming" or phase == 2 and "Converting honey" or "Running task")
		return field and (verb .. " · " .. tostring(field)) or verb
	end
	local function bounds(v, left, top, a, h)
		local maxW, maxH = math.max(1,v.X-12), math.max(1,v.Y-12)
		a = math.clamp(a, math.min(286,maxW), maxW)
		h = math.clamp(h, math.min(210,maxH), maxH)
		return math.clamp(left,6,6+maxW-a), math.clamp(top,6,6+maxH-h), a, h
	end
	local function fit(left, top, a, h)
		local viewport = api.window.gui.AbsoluteSize
		if viewport.X < 13 or viewport.Y < 13 then return end
		x,y,width,height = bounds(viewport,left,top,a,h)
		panel.Position = UDim2.fromOffset(x,y)
		panel.Size = UDim2.fromOffset(width,height)
	end
	local function bottom()
		return math.max(0, layout.AbsoluteContentSize.Y-scroll.AbsoluteSize.Y)
	end
	local function follow(on)
		following = on
		followButton.Text = on and "Live" or "Latest ↓"
	end
	local function reflow()
		if not scroll.Parent or not panel.Visible then return end
		local size = layout.AbsoluteContentSize.Y
		scroll.CanvasSize = UDim2.fromOffset(0,size)
		if following then scroll.CanvasPosition = Vector2.new(0,bottom()) end
	end
	local function count()
		counter.Text = string.format("%d / %d entries", #logs, limit)
	end
	local function append(entry)
		local w = api.window
		local row
		if #rows == limit then
			row = table.remove(rows,1)
			if not following then
				scroll.CanvasPosition = Vector2.new(0,math.max(0,scroll.CanvasPosition.Y-row.AbsoluteSize.Y-6))
			end
		else
			row = w:label(scroll,"",0,0,1,0,"Caption",function(t)
				return row and row:GetAttribute("Ink") or t.Text
			end)
			row.Size = UDim2.new(1,-10,0,0)
			row.AutomaticSize = Enum.AutomaticSize.Y
			row.TextWrapped = true
			row.TextTruncate = Enum.TextTruncate.None
			row.TextYAlignment = Enum.TextYAlignment.Top
			row.RichText = false
		end
		order += 1
		row.LayoutOrder = order
		row.Text = entry.text
		row:SetAttribute("Ink", entry.color)
		row.TextColor3 = entry.color or w.colors.Text
		table.insert(rows,row)
	end
	function api.PushLog(text, color, level)
		if api.window and api.window.dead then return end
		local entry = {text=text, color=level == "Warn" and Color3.fromRGB(255,209,111)
			or level == "Error" and Color3.fromRGB(255,144,148)
			or level == "Activity" and Color3.fromRGB(130,224,204) or nil}
		if #logs == limit then table.remove(logs,1) end
		table.insert(logs,entry)
		if panel and panel.Visible then
			append(entry)
			count()
		end
	end
	function api.UpdateConsole(paused, enabled, alive)
		local message = describe(paused,enabled,alive,os.clock())
		if message == lastStatus then return end
		lastStatus = message
		if activity then activity.Text = message end
		if phase==2 and message:match("^Leaving hive in %d+s$") then return end
		api.PushLog("["..os.date("%X").."] "..message,nil,"Activity")
	end
	local function clear()
		for _, row in ipairs(rows) do row:Destroy() end
		table.clear(rows)
		table.clear(logs)
		order = 0
		follow(true)
		count()
	end
	local function build(w)
		panel = w:glass(w.gui,x,y,width,height,17,"Glass","Panel",0.025)
		panel.Name = "KartaConsole"
		panel.ZIndex = 4
		panel.Active = true
		local icon = w:box(panel,13,9,30,30,nil,nil,nil,"ImageLabel")
		icon.Image = "rbxassetid://15482555065" -- StickerTypes: Forward Facing Aphid
		icon.ScaleType = Enum.ScaleType.Fit
		local bar = w:label(panel,"Console",50,0,1,48,"SectionTitle")
		bar.Size = UDim2.new(1,-180,0,48)
		w:dragOn(bar,function(pos)
			local left,top = x,y
			return function(now) fit(left+now.X-pos.X,top+now.Y-pos.Y,width,height) end
		end)
		local function action(name, offset, length, fn)
			local button = w:button(panel,0,8,length,32,fn,10)
			button.Position = UDim2.new(1,offset,0,8)
			return w:label(button,name,0,0,length,32,"Caption","Text","Center")
		end
		followButton = action("Live",-132,70,function()
			follow(true)
			reflow()
		end)
		action("Clear",-61,52,clear)
		local strip = w:box(panel,10,47,1,40,11,"Active",0.18)
		strip.Size = UDim2.new(1,-20,0,40)
		w:box(strip,12,16,8,8,4,"Accent")
		activity = w:label(strip,lastStatus or "Starting…",28,0,1,40,"Body","Text")
		activity.Size = UDim2.new(1,-36,0,40)
		scroll = w:Scroll(panel,15,99,1,1,0)
		scroll.Size = UDim2.new(1,-26,1,-134)
		layout = Instance.new("UIListLayout")
		layout.Padding = UDim.new(0,6)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = scroll
		layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(reflow)
		scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(reflow)
		scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
			follow(scroll.CanvasPosition.Y >= bottom()-5)
		end)
		counter = w:label(panel,"",0,0,140,30,"Caption")
		counter.Position = UDim2.new(0,15,1,-32)
		local reset = w:button(panel,0,0,92,28,function() fit(12,64,410,410) end,9)
		reset.Position = UDim2.new(1,-128,1,-32)
		w:label(reset,"Reset size",0,0,92,28,"Caption","Muted","Center")
		local grip = w:box(panel,0,0,32,32)
		grip.Position = UDim2.new(1,-33,1,-33)
		w:ResizeIcon(grip)
		w:dragOn(grip,function(pos)
			local a,h = width,height
			return function(now)
				local v = w.gui.AbsoluteSize
				fit(x,y,math.min(v.X-x-6,a+now.X-pos.X),math.min(v.Y-y-6,h+now.Y-pos.Y))
			end
		end)
		w:listen(w.gui:GetPropertyChangedSignal("AbsoluteSize"),function()
			if not w.dead then fit(x,y,width,height) end
		end)
		fit(x,y,width,height)
	end
	function logger.toggle(value)
		logger.visible = value
		local w = api.window
		if not w or w.dead then return end
		if value and not panel then build(w) end
		if not panel then return end
		if value and not panel.Visible then
			for _, row in ipairs(rows) do row:Destroy() end
			table.clear(rows)
			follow(true)
		end
		panel.Visible = value
		if value and #rows == 0 then
			for _, entry in ipairs(logs) do append(entry) end
			count()
			reflow()
		end
	end
	function logger.size()
		if panel then return panel.AbsoluteSize, panel.AbsolutePosition end
		return Vector2.zero, Vector2.zero
	end
	-- END LOCAL CONSOLE
	function api.ShowScheduler(sections,title)
		local w = api.window
		local a,h = math.min(490,w.W-32), math.min(495,w.H-32)
		local p = w:Overlay(a,h)
		w:label(p,title or "Scheduler Report",18,6,a-110,46,"SectionTitle")
		w:Action(p,"Close",a-90,10,76,function() w:Close() end,false,32)
		local list = w:Scroll(p,18,56,a-32,h-74,0)
		list.AutomaticCanvasSize = Enum.AutomaticSize.Y
		local layout = Instance.new("UIListLayout")
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Padding = UDim.new(0,7)
		layout.Parent = list
		for i, section in ipairs(sections) do
			local heading = w:label(list,section[1],0,0,a-48,24,"Body","Accent")
			heading.LayoutOrder = 2*i
			local body = w:label(list,section[2],0,0,a-48,0,"Caption","Text")
			body.LayoutOrder = 2*i+1
			body.AutomaticSize = Enum.AutomaticSize.Y
			body.TextTruncate = Enum.TextTruncate.None
			body.TextWrapped = true
		end
	end
	-- BEGIN SERVICE BINDING
	api.services = newLocalServices(RunService.Heartbeat, function(fps)
		local ok, ping = pcall(function() return localPlayer:GetNetworkPing() end)
		if api.UpdateConsole and cfg and state then
			api.UpdateConsole(state.stop, cfg.autofarm.enabled, localPlayer.Character ~= nil)
		end
		local location = currentFieldName and ("  |  " .. currentFieldName) or ""
		api.status = string.format("   Konturnaya Karta%s    ·    %d FPS    ·    %s", location, fps, ok and (math.floor(ping * 1000 + 0.5) .. " ms") or "—")
	end, function()
		local w = api.window
		return w and not w.dead and w.current or nil
	end, nil, api.retryDirty)
	-- END SERVICE BINDING
	local mount = api.Mount
	function api.Mount()
		local w = mount()
		local ok,screen = pcall(api.env.upgradeScreen or function() end)
		if ok and screen then
			local queued = false
			local function refresh()
				if queued or not screen.Visible then return end
				queued = true
				task.defer(function()
					queued = false
					if not w.dead then api.editors.captureUpgrade(screen,api.env.upgradeText) end
				end)
			end
			local function watch(node)
				if node:IsA("TextLabel") then
					w:listen(node:GetPropertyChangedSignal("ContentText"),refresh)
				end
			end
			w:listen(screen:GetPropertyChangedSignal("Visible"),refresh)
			w:listen(screen.DescendantAdded,function(node) watch(node) refresh() end)
			for _,node in ipairs(screen:GetDescendants()) do watch(node) end
			refresh()
		end
		logger.toggle(logger.visible or false)
		return w
	end
end
