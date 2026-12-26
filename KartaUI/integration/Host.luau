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
			if id=="2000457501" then
				img.BackgroundTransparency=0
				img.BackgroundColor3=Color3.fromHex("5f4c62")
				img.ImageColor3=Color3.fromHex("fcfd0a")
			end
			if id == petal then img.ImageColor3 = Color3.fromHex("ff82c9") end
			return img
		end
		local function add(id,name,x,y,a,b,preview,fixed,alert)
			local helper=id=="lineup" or id=="bag"
			local logs=id=="scorch" or id=="smiley"
			local base=helper and 1.15 or logs and 1.16 or alert and 1.24 or 1
			-- Keep both columns aligned when the viewport or global scale changes.
			local function dock(width,height,s,auto)
				local unit=s/base
				local row=math.max(232,panels.scorch and panels.scorch.height or 232)*1.16
				local column=210*1.16+16
				local tools=220*1.15+24
				local bagY=((panels.lineup and panels.lineup.height or 98)*1.15+18)
				local function fit(cols,rows)
					local span=math.max(rows*row+(rows-1)*24,bagY+66*1.15)
					return math.min(unit,width/(cols*column+tools),height/(span+12))
				end
				-- A wide, short viewport can fit two full histories side by side
				-- at their normal size. Prefer the stack whenever both layouts fit.
				local stack,wide=fit(1,2),fit(2,1)
				local split=wide>stack
				if auto then unit=math.max(stack,wide) end
				local bottom=math.max(split and row or row*2+24,bagY+66*1.15)
				local top=math.min(height*0.217,math.max(0,height-(bottom+12)*unit))
				local left=width-(24+210*1.16)*unit
				if helper then left-=(220*1.15+16+(split and column or 0))*unit end
				if id=="scorch" then
					if split then left-=column*unit else top+=(row+24)*unit end
				end
				if id=="bag" then top+=bagY*unit end
				return left,top,unit*base
			end
			panels[id] = w:CreateOverlay({
				Id="boost."..id, Title=name, Width=a, Height=b, Preview=preview, Fixed=fixed, Alert=alert,
				BaseScale=base,DefaultPosition=(helper or logs) and dock or nil,
				Layout={x=x,y=y,opacity=0.84},
			})
		end
		local function log(id,name,image,y,last,values,headline,sub,summary)
			local rows={}
			local footer,preview
			add(id,name,0.975,y,210,166,function(p)
				preview=p
				local img=icon(p,image,12,10,24)
				local title=w:label(p,name,43,7,163,30,"SectionTitle","Text")
				if id=="scorch" then
					api.starPreview=function(asset,text) img.Image=asset title.Text=text end
				end
				w:box(p,12,42,186,1,nil,"Muted",0.65)
				w:label(p,headline,12,46,184,24,"Body","Accent")
				w:label(p,sub,12,70,184,20,"Caption","Muted")
				-- The editor's bottom-right 30 px belong to its resize handle.
				footer=w:label(p,summary,12,139,164,22,"Caption","Muted")
			end)
			local panel=panels[id]
			function panel:SetPreviewRows(count,stats)
				for i=1,count do
					if not rows[i] then
						local top=94+(i-1)*22
						local value=values[(i-1)%#values+1]
						rows[i]=w:box(preview,12,top,164,22)
						w:label(rows[i],"#"..(last-i+1),0,0,52,22,"Caption","Muted")
						w:label(rows[i],value,54,0,110,22,"Body","Accent","Right")
					end
				end
				for i,row in rows do row.Visible=i<=count end
				footer.Position=UDim2.fromOffset(12,self.height-27)
				footer.Visible=stats
			end
			panel:SetPreviewRows(2,true)
		end
		log("scorch","Scorch Star Logs",scorch,0.67,21,{"+162T","+105T","+67.1T","+34.9T","+68.1T"},
			"#22   +101.9T","15.0s   ·   ×3.5   ·   Full 7.0s","Avg 87.4T   Best 162T")
		log("smiley","Smiley Logs",smiley,0.18,60,{"+22.85T","+3.71T","+8.15T","+493.8B","+2.11T"},
			"60 payouts  ·  176.1T","60 activated  ·  events","Avg 2.94T   Best 22.85T")
		local notices={}
		local function notice(id,image,headline,detail)
			local function content(p,preview)
				local amount=id=="smileyAlert"
				local track=w:box(p,16,63,preview and 198 or 220,3,2,"Inactive",0.48)
				local life=w:box(track,0,0,preview and 152 or 220,3,2,"White")
				if w.gradient then w:gradient(life,"Accent","Secondary") end
				track.Visible=preview==true
				return {
					track=track,life=life,
					main=w:label(p,preview and headline or "",67,7,175,29,amount and "NumericValue" or "SectionTitle",amount and "Accent" or "Text"),
					sub=w:label(p,preview and detail or "",67,34,preview and 150 or 175,23,"Description","Accent"),
				}
			end
			add(id,"Notifications",0.5,0.41,252,72,function(p)
				icon(p,image,14,15,42)
				content(p,true)
			end,false,true)
			local panel=panels[id]
			panel.notice=content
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
			local examples={}
			add(id,name,0.025,y,220,98,function(p)
				local step=id=="lineup" and 32 or 40
				for i,row in rows do
					local slot=w:box(p,0,5+(i-1)*step,220,step)
					icon(slot,row[1],12,math.floor((step-28)/2),28)
					w:label(slot,row[2],47,0,92,step,"Caption","Text")
					w:label(slot,row[3],139,0,46,step,"Caption","Accent","Right")
					examples[i]=slot
				end
			end)
			panels[id].SetPreviewRows=function(_,count)
				for i,row in examples do row.Visible=i<=count end
			end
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
	-- END BOOST HUD
	-- BEGIN LOCAL CONSOLE
	local logs, rows = {}, {}
	local panel, scroll, layout, activity, counter, followButton
	local width, height, x, y = 410, 410, 12, 64
	local following, order = true, 0
	local lastStatus, phase, field, detail, seen
	local limit = 120
	local dirty, unread, resetRows = false, 0, false
	local size, origin = Vector2.zero, Vector2.zero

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
		size, origin = Vector2.new(width,height), Vector2.new(x,y)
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
		local color = entry.level == "Warn" and Color3.fromRGB(255,209,111)
			or entry.level == "Error" and Color3.fromRGB(255,144,148)
			or entry.level == "Activity" and Color3.fromRGB(130,224,204) or nil
		local row
		if #rows == limit then
			row = rows[1]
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
		row:SetAttribute("Ink", color)
		row.TextColor3 = color or w.colors.Text
		if #rows == limit then table.remove(rows,1) end
		table.insert(rows,row)
	end
	-- Worker-facing calls only update data. Even reading Visible can require
	-- capabilities that the worker does not have.
	function api.PushLog(text, _, level)
		if api.closed then return end
		if #logs == limit then table.remove(logs,1) end
		table.insert(logs,{text=text, level=level})
		unread = math.min(unread+1, limit)
		dirty = true
	end
	function api.UpdateConsole(paused, enabled, alive)
		if api.closed then return end
		local message = describe(paused,enabled,alive,os.clock())
		if message == lastStatus then return end
		lastStatus, dirty = message, true
		if phase==2 and message:match("^Leaving hive in %d+s$") then return end
		api.PushLog("["..os.date("%X").."] "..message,nil,"Activity")
	end
	local function clear()
		table.clear(logs)
		unread, resetRows, dirty = 0, true, true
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
		logger.visible, dirty = value, true
	end
	function logger.size()
		return size, origin
	end
	local function drawConsole(w)
		if not logger.visible then
			if panel and panel.Visible then panel.Visible = false end
			return
		end
		if not panel then build(w) end
		if resetRows then
			for _, row in ipairs(rows) do row:Destroy() end
			table.clear(rows)
			order, resetRows = 0, false
			follow(true)
		end
		if not panel.Visible then
			panel.Visible = true
			follow(true)
		end
		if lastStatus then activity.Text = lastStatus end
		while unread > 0 do
			append(logs[#logs-unread+1])
			unread -= 1
		end
		count()
		reflow()
	end
	-- Connect during mount on the UI owner. The window disconnects this listener
	-- on destruction. Never spawn the renderer from a producer's coroutine.
	function api.BindConsole(w)
		local retryAt = 0
		w:listen(RunService.Heartbeat, function()
			if w.dead or api.closed then return end
			if api.flushPending then api.flushPending() end
			if not dirty or os.clock() < retryAt then return end
			dirty = false
			local ok, err = pcall(drawConsole,w)
			if not ok then
				if retryAt == 0 then warn("Karta console render",err) end
				dirty, retryAt = true, os.clock()+1
			else
				retryAt = 0
			end
		end)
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
		api.BindConsole(w)
		logger.toggle(logger.visible or false)
		return w
	end
end
