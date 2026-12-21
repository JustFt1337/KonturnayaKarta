-- Manual boost HUD and opt-in consumables. No dependency on farm ownership, Auto Dig or LocalFX.
return function(api, env)
	local store = api.env.store
	local prefs = store.prefs
	local fields = {
		{"General"},
		{"enabled","Enable Boost Helper",false},
		{"notifications","Notifications",true},
		{"scaleAuto","Auto HUD scale",true},
		{"hudScale","Global HUD Scale (%)",100,60,160},
		{"duration","Scorch alerts (s)",3,1,10},
		{"pinkDuration","Pink alerts (s)",3,1,10},
		{"Scorch Tracker"},
		{"tracker","Track Scorching Star",true},
		{"logs","Show Scorch logs",true},
		{"lines","Visible rows",5,2,18},
		{"history","History limit",20,1,100},
		{"partial","Include partial stars",true},
		{"summary","Average and best",true},
		{"start","Notify on Scorch start",true},
		{"finish","Notify on Scorch end",true},
		{"Pink Bloom Helper"},
		{"pink","Watch pink blooms",true},
		{"field","Current field only",true},
		{"bloomAlert","Bloom appeared",true},
		{"cooldown","Repeat delay (s)",3,1,15},
		{"plants","Highlight blooms",true},
		{"petals","Highlight flying petals",true},
		{"through","Show through objects",true},
		{"fill","Highlight fill (%)",32,0,100},
		{"outline","Outline opacity (%)",95,0,100},
	}
	local divider=#fields
	if env.extras then env.extras.settings(fields) end
	local lobNames={"Inspire","Focus","Rage","White Boost","Red Boost","Honey Gift","Colorless Pulse",
		"Inferno","Glob","Buzz Bomb","Buzz Bomb+","Blue Bomb","Blue Bomb+","Red Bomb","Red Bomb+","Snowflake"}
	local lobIcons={["2000457501"]="Inspire",["1442859163"]="Red Boost",["3877732821"]="White Boost",
		["1442700745"]="Rage",["1629649299"]="Focus",["4519549299"]="Inferno",["177997841"]="Glob",
		["1472135114"]="Honey Gift",["1952683491"]="Honey Gift",["6087969886"]="Snowflake"}
	local function lobType(decal)
		local id=decal.Texture:match("%d+")
		local c=decal.Color3
		if id=="1442725244" or id=="1442764904" then
			local color=c.R>c.B+0.25 and "Red" or c.B>c.R+0.25 and "Blue" or "Buzz"
			return color.." Bomb"..(id=="1442764904" and "+" or "")
		end
		if id=="1874564120" and math.abs(c.R-90/255)<0.02 and math.abs(c.G-c.R)<0.02 and math.abs(c.B-c.R)<0.02 then
			return "Colorless Pulse"
		end
		return lobIcons[id]
	end
	table.insert(fields,{"Lob Helper"})
	table.insert(fields,{"lobs","Watch selected lobs",false})
	table.insert(fields,{"lobGlow","Highlight selected lobs",true})
	table.insert(fields,{"lobAlert","Notify on selected lobs",true})
	table.insert(fields,{"lobDuration","Lob alerts (s)",2,1,10})
	for i,name in lobNames do
		if i==7 then table.insert(fields,{"More lob types"}) end
		table.insert(fields,{"lob"..name,name.." lob",name=="Inspire" or name=="Inferno"})
	end
	if env.tools then env.tools.settings(fields) end
	local extra,tools
	local previous = type(prefs.boostHelperV1)=="table" and prefs.boostHelperV1 or {}
	-- Upgrade the former default once. Preserve custom radii and future manual choices.
	if previous.front~=nil and previous.radius==80 then
		previous=table.clone(previous)
		previous.radius=nil
	end
	if not previous.tokenStyleV2 and (previous.size==42 or previous.lift==3) then
		previous=table.clone(previous)
		if previous.size==42 then previous.size=nil end
		if previous.lift==3 then previous.lift=nil end
	end
	if not previous.tokenLiftV3 and previous.lift==4.5 then
		previous=table.clone(previous)
		previous.lift=nil
	end
	local options = {}
	for _,spec in fields do
		local key,_,default,lo,hi = table.unpack(spec)
		if default == nil then continue end
		local value = previous[key]
		if type(value) ~= type(default) or value ~= value then value = default end
		options[key] = lo and math.clamp(key=="lift" and math.round(value*2)/2 or math.round(value),lo,hi) or value
	end
	-- Keep existing list layouts unless the user switches to cards.
	if env.extras and previous.cards==nil and next(previous) then options.cards=false end
	local w,panels,connection,session
	local B = {}
	api.boost = B
	local alerts,rows,last = {},{},{}
	local scroll,live,details,summary
	local demoRows={}
	local historyDirty,lastStar=true,nil
	local pink = Color3.fromRGB(255,130,201)
	local function icon(p,id,x,y,size)
		if id=="5877939956" then w:box(p,x,y,size,size,size/2,"White") end
		local img=w:box(p,x,y,size,size,nil,nil,nil,"ImageLabel")
		if id=="5877939956" then img.ImageColor3=Color3.fromHex("000000") end
		img.Image="rbxassetid://"..id
		img.ScaleType=Enum.ScaleType.Fit
		if id=="79506050397237" then img.ImageColor3=pink end
		return img
	end
	local scrollTop
	local function resize()
		if not panels then return end
		local count=options.lines
		local height=122+22*math.max(count,options.smileRows or 0)
		panels.scorch:SetHeight(height)
		scrollTop=nil
		scroll.Size=UDim2.fromOffset(187,22*(count+(options.summary and 0 or 1)))
		summary.Position=UDim2.fromOffset(12,height-27)
		for i=1,count-2 do
			if not demoRows[i] then
				local y=144+22*i
				local p=panels.scorch.preview
				demoRows[i]={
					w:label(p,"#"..(21+i),15,y,55,20,"Caption"),
					w:label(p,({"68.1T","77.8T","134T"})[(i-1)%3+1],74,y,100,20,"Caption","Text","Right"),
				}
			end
		end
		for i,row in demoRows do
			for _,label in row do label.Visible=i<=count-2 end
		end
	end
	local function setup()
		if panels then return end
		panels=api.BoostPanels()
		local p=panels.scorch.live
		icon(p,"5101327864",12,10,24)
		w:label(p,"Scorch Star Logs",43,7,163,30,"Body","Text")
		w:box(p,12,42,186,1,nil,"Muted",0.65)
		live=w:label(p,"Waiting for star",12,46,188,24,"Body","Accent")
		details=w:label(p,"",12,70,188,20,"Caption")
		scroll=w:Scroll(p,12,94,187,44,0)
		scroll.Active=true
		summary=w:label(p,"",12,139,188,22,"Caption")
		resize()
		for key,id in {lobAlert="2000457501",expiryAlert="8172818074",bagAlert="3012679515",lineAlert="5101327864",smileyAlert="5877939956",scorchAlert="5101327864",bloomAlert="79506050397237"} do
			local root=panels[key].live
			local bg,fill
			if key=="expiryAlert" then
				bg=w:box(root,14,15,42,42,5)
				fill=w:box(bg,0,0,42,42,4)
				bg.BackgroundTransparency,fill.BackgroundTransparency=0,0
			end
			local img=icon(bg or root,id,bg and 0 or 14,bg and 0 or 15,42)
			local compact=key=="expiryAlert" or key=="lobAlert"
			alerts[key]={img=img,bg=bg,fill=fill,
				main=compact and w:label(root,"",65,12,182,25,"SectionTitle","Text") or w:label(root,"",68,6,180,34,"NumericValue","Accent"),
				sub=compact and w:label(root,"",65,36,182,22,"Description","Accent") or w:label(root,"",69,38,180,24,"Caption","Text"),
			}
		end
	end
	local expiry,renewEdge,renewTween,flash
	local function stopRenewal()
		if renewTween then local old=renewTween renewTween=nil old:Cancel() old:Destroy() end
		if flash then flash.Visible=false end
	end
	env.buffRenewed=function(v)
		if not expiry or expiry.name~=v.name or not panels.expiryAlert.visible then return end
		if v.left<=expiry.left-(env.clock()-expiry.at)+0.4 and v.start==expiry.start then return end
		expiry=nil
		local panel=panels.expiryAlert
		if not panel.surface or not TweenInfo then panel:SetVisible(false) return end
		stopRenewal()
		if not flash then
			flash=w:box(panel.live,2,2,248,68,13)
			flash.BackgroundColor3=Color3.fromHex("27d982")
			flash.ZIndex=5
			renewEdge=Instance.new("UIStroke")
			renewEdge.Color=Color3.fromHex("6dffae")
			renewEdge.Thickness=2
			renewEdge.Parent=flash
		end
		flash.Visible=true
		flash.BackgroundTransparency=0.94
		local pulse=game:GetService("TweenService"):Create(flash,TweenInfo.new(0.32,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,0,true),{BackgroundTransparency=0.60})
		renewTween=pulse
		pulse.Completed:Once(function()
			if renewTween==pulse then flash.Visible=false end
		end)
		alerts.expiryAlert.sub.Text="Refreshed"
		panel:ShowFor(0.72)
		pulse:Play()
	end
	local function notify(key,title,sub,test,buff)
		if w.dead or w.editingHud or not test and not (options.enabled and options.notifications) then return end
		setup()
		local alert=alerts[key]
		if buff then
			stopRenewal()
			expiry=title==buff.name and buff or nil
			local height=math.round(42*(buff.fraction or 1))
			alert.bg.BackgroundColor3=buff.background or buff.fill
			alert.fill.BackgroundColor3=buff.fill
			alert.fill.Size=UDim2.fromOffset(42,height)
			alert.fill.Position=UDim2.fromOffset(0,42-height)
			alert.img.Image=buff.icon
			alert.img.ImageColor3=buff.tint
		end
		alert.main.Text,alert.sub.Text=title,sub
		panels[key]:ShowFor(key=="lobAlert" and options.lobDuration or (key=="bagAlert" or key=="lineAlert") and options.toolDuration or key=="smileyAlert" and options.smileDuration or key=="bloomAlert" and options.pinkDuration or options.duration)
	end
	local function honey(v)
		if not v then return "—" end
		return (v>0 and "+" or "")..api.env.format(v)
	end
	local function render()
		if not panels then return end
		local show=options.enabled and options.tracker and options.logs
		if panels.scorch.visible~=show then panels.scorch:SetVisible(show) end
		if not show then return end
		local r=session.open
		local info=session.data.live or {}
		local status=r or #session.data.stars==0
		live.Visible=status and true or false
		details.Visible=r~=nil
		local top=r and 94 or status and 72 or 48
		if scrollTop~=top then
			scrollTop=top
			scroll.Position=UDim2.fromOffset(12,top)
			scroll.Size=UDim2.fromOffset(187,94-top+22*(options.lines+(options.summary and 0 or 1)))
		end
		if r then
			live.Text="#"..r.id.."   "..honey(r.honeyDelta)
			details.Text=string.format("%.1fs   ·   %s   ·   Full %.1fs",r.seconds,r.lastRaw or "?",r.fullSeconds)
		elseif status then
			live.Text="Waiting for Scorch"
		end
		local stars=session.data.stars
		-- Only the active readout changes on ordinary samples.
		if not historyDirty and lastStar==stars[#stars] then return end
		local total,best,n,count=0,nil,0,0
		for i=#stars,1,-1 do
			local star=stars[i]
			if count>=options.history then break end
			if star.complete then
				total+=star.honeyDelta
				best=math.max(best or -math.huge,star.honeyDelta)
				n+=1
			elseif not options.partial then continue end
			count+=1
			if not rows[count] then
				local y=(count-1)*22
				rows[count]={w:label(scroll,"",0,y,74,22,"Caption"),w:label(scroll,"",60,y,118,22,"Body","Accent","Right")}
			end
			local row=rows[count]
			row[1].Text="#"..star.id..(star.complete and "" or " *")
			row[2].Text=honey(star.honeyDelta)
		end
		for i,row in rows do
			row[1].Visible=i<=count
			row[2].Visible=i<=count
		end
		if scroll.CanvasSize.Y.Offset~=count*22 then scroll.CanvasSize=UDim2.fromOffset(0,count*22) end
		summary.Visible=options.summary
		summary.Text=n>0 and ("Avg "..api.env.format(total/n).."   Best "..api.env.format(best)) or "No complete scorches"
		lastStar,historyDirty=stars[#stars],false
	end
	local frame
	local function sample()
		local A=env.analytics
		if not session then
			session=A.new()
			session.hudOnly=true
		end
		local old=session.open
		frame=A.read(true)
		A.step(session,frame)
		local current=session.open
		if old~=current then
			if old and old.reason=="ended" and options.finish and (old.complete or options.partial) then
				notify("scorchAlert","Scorch #"..old.id,honey(old.honeyDelta)..(old.complete and "  ·  "..(math.abs(old.seconds-45)<1 and "45s" or string.format("%.1fs",old.seconds)) or "  ·  Partial"))
			end
			if current and not current.partialStart and options.start then
				notify("scorchAlert","Scorch #"..current.id,"Has just started!")
			end
		end
		render()
	end

	-- Both folders can be replaced on a map refresh. Index petals and lob balls
	-- and inspect the small set of live blooms for late or recolored petals.
	local particles,added,removed,folder
	local flying,seen,lights={},{},{}
	local function detach()
		if added then added:Disconnect() removed:Disconnect() end
		added,removed,particles=nil,nil,nil
		table.clear(flying)
	end
	local function clearPink()
		detach()
		for _,obj in lights do obj:Destroy() end
		if folder then folder:Destroy() folder=nil end
		table.clear(lights)
		table.clear(seen)
		table.clear(last)
	end
	local function watch(root)
		if particles==root then return end
		detach()
		particles=root
		if not root then return end
		local function insert(item)
			if (item.Name=="PetalPart" or item.Name=="Ball") and item:IsA("BasePart") then flying[item]=true end
		end
		added=root.ChildAdded:Connect(insert)
		removed=root.ChildRemoved:Connect(function(item) flying[item]=nil end)
		for _,item in root:GetChildren() do insert(item) end
	end
	local function isPink(part)
		return part:IsA("BasePart") and part.Color:ToHex():lower()=="ff82c9"
	end
	local function scan()
		local lobs=options.lobs and (options.lobGlow or options.notifications and options.lobAlert)
		if not (lobs or options.pink and (options.plants or options.petals or options.notifications and options.bloomAlert)) then
			if particles or folder then clearPink() end
			return
		end
		local world=env.world
		local current=env.field()
		local happenings=world:FindFirstChild("Happenings")
		local plants=happenings and happenings:FindFirstChild("PoppablePlants")
		watch((lobs or options.pink and options.petals) and world:FindFirstChild("Particles") or nil)
		local now,active,targets=env.clock(),{},{}
		local hits={}
		local function addBloom(item,part)
			local field=env.fieldAt(part.Position)
			if options.field and (not current or current~=field) then return end
			active[item]=true
			if current and field==current and not seen[item] and options.bloomAlert then hits.bloomAlert=field.Name end
		end
		if options.pink and plants and (options.plants or options.notifications and options.bloomAlert) then
			for _,plant in plants:GetChildren() do
				local stem=plant:FindFirstChild("Stem",true)
				if not stem or not stem:IsA("BasePart") then continue end
				for _,part in plant:GetDescendants() do
					if part.Name=="Petal" and isPink(part) then
						if not active[plant] then addBloom(plant,stem) end
						if not active[plant] or not options.plants or w.editingHud then break end
						targets[part]=true
					end
				end
			end
		end
		local lobHit,lobCount=nil,0
		for part in flying do
			if part.Parent~=particles then continue end
			if part.Name=="Ball" then
				if not lobs or not current or part.Transparency>=1 then continue end
				local decal=part:FindFirstChild("FrontDecal")
				local name=decal and lobType(decal)
				if not name or not options["lob"..name] or env.fieldAt(part.Position)~=current then continue end
				active[part]=true
				if options.lobGlow then targets[part]=part.Color end
				if not seen[part] then
					lobCount+=1
					lobHit={name=name,decal=decal}
				end
			elseif options.pink and options.petals and isPink(part) and (not options.field or current and env.fieldAt(part.Position)==current) then
				targets[part]=true
			end
		end
		seen=active
		if hits.bloomAlert and (not last.bloomAlert or now-last.bloomAlert>=options.cooldown) then
			last.bloomAlert=now
			notify("bloomAlert","Pink Bloom",hits.bloomAlert)
		end
		if lobHit and options.lobAlert and options.notifications and not w.editingHud then
			local icon=alerts.lobAlert.img
			icon.Image=lobHit.decal.Texture
			icon.ImageColor3=lobHit.decal.Color3
			notify("lobAlert",lobHit.name,"Lob  ·  "..current.Name..(lobCount>1 and "  +"..(lobCount-1) or ""))
		end
		if w.editingHud then table.clear(targets) end
		local count=0
		for item,light in lights do
			if not targets[item] or light.Parent~=folder then
				light:Destroy()
				lights[item]=nil
			else count+=1 end
		end
		for item in targets do
			local light=lights[item]
			if not light then
				if count>=24 then continue end
				if not folder then
					folder=Instance.new("Folder")
					folder.Name="KartaBloomHighlights"
					folder.Parent=world
				end
				light=Instance.new("Highlight")
				light.Adornee=item
				local lob=targets[item]~=true
				light.FillColor=lob and targets[item] or pink
				light.OutlineColor=lob and Color3.fromRGB(255,246,150) or Color3.fromRGB(255,221,246)
				light.Parent=folder
				lights[item]=light
				count+=1
			end
			light.FillTransparency=1-options.fill/100
			light.OutlineTransparency=1-options.outline/100
			light.DepthMode=options.through and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
		end
	end

	local function safe(fn,key)
		local ok,err=pcall(fn)
		if not ok then
			if key=="pinkError" then
				clearPink()
			elseif key=="scorchError" and live then
				live.Text,details.Text="Waiting for HUD","Scorch data unavailable"
			end
		end
		if not ok and not B[key] then warn("Boost Helper · "..key.." · "..tostring(err)) end
		B[key]=not ok or nil
	end
	local testTimer
	local elapsed=0
	local midSample=false
	-- Refresh timers once between the 5 Hz world scans.
	local function animateTimers()
		if elapsed>0 then
			if extra then extra.animate(elapsed) end
			if tools and options.overfill then tools.animate(elapsed) end
		end
		local r=session and session.open
		if r and panels.scorch.visible then
			local full=r.fullSeconds+(frame and frame.full and elapsed or 0)
			details.Text=string.format("%.1fs   ·   %s   ·   Full %.1fs",r.seconds+elapsed,r.lastRaw or "?",full)
		end
		if expiry and panels.expiryAlert.visible then
			local item=alerts.expiryAlert
			local left=math.max(0,expiry.left-(env.clock()-expiry.at))
			item.sub.Text=left>=60 and string.format("Expires in %d:%02d",math.floor(left/60),math.floor(left%60)) or string.format("Expires in %.1fs",left)
			local height=42*math.clamp(left/expiry.duration,0,1)
			item.fill.Size=UDim2.fromOffset(42,height)
			item.fill.Position=UDim2.fromOffset(0,42-height)
			if left<=0 then panels.expiryAlert:SetVisible(false) expiry=nil end
		end
	end
	local function tick(dt)
		if w.dead or not options.enabled then return end
		elapsed+=dt
		if elapsed<0.2 then
			if not midSample and elapsed>=0.1 then
				midSample=true
				if not w.editingHud then safe(animateTimers,"timerError") end
			end
			return
		end
		elapsed=0
		midSample=false
		frame=nil
		if options.tracker then safe(sample,"scorchError") end
		if options.pink or options.lobs then safe(scan,"pinkError") end
		if extra then extra.tick(safe) end
		if tools then tools.tick(safe,frame) end
		if expiry and panels.expiryAlert.visible then safe(animateTimers,"timerError") end
	end
	local function persist()
		prefs.boostHelperV1=table.clone(options)
		prefs.boostHelperV1.tokenStyleV2=true
		prefs.boostHelperV1.tokenLiftV3=true
		store.queue("ui")
	end
	local function ensureTools()
		if not tools then
			setup()
			tools=env.tools.new(env,options,w,panels,notify,persist)
		end
	end
	function B.disarm()
		if tools then tools.stop() end
	end
	local function sync()
		w:SetHudScale(options.scaleAuto and 0 or options.hudScale,options.columns)
		if not options.enabled or not (options.pink or options.lobs) then clearPink() end
		if not options.enabled or not options.tracker then
			-- Preserve completed rows across pauses. Never bridge a disabled interval.
			if session and session.last then
				local nextSession=env.analytics.new()
				nextSession.hudOnly=true
				nextSession.data.stars=session.data.stars
				nextSession.serial=session.serial
				session=nextSession
			end
		end
		local extended=options.tokens or options.buffs or options.smile
		local manual=env.tools and (options.hotbar or options.lineup or options.overfill)
		local running=options.enabled and (options.tracker or options.pink or options.lobs or extended or manual)
		if manual and running then ensureTools() end
		if tools then tools.sync() end
		if (options.enabled and extended or options.cards and panels) and not extra then
			setup()
			extra=env.extras.new(api,env,options,w,panels,notify)
		end
		if extra then extra.sync() end
		if running then
			setup()
			if not connection then connection=env.heartbeat:Connect(tick) end
		elseif connection then
			connection:Disconnect()
			connection=nil
		end
		if panels then
			if not options.enabled or not options.notifications or not options.tracker or not (options.start or options.finish) then panels.scorchAlert:SetVisible(false) end
			if not options.enabled or not options.notifications or not options.pink or not options.bloomAlert then panels.bloomAlert:SetVisible(false) end
			if not options.enabled or not options.notifications or not options.lobs or not options.lobAlert then panels.lobAlert:SetVisible(false) end
			if not options.enabled or not options.tracker or not options.logs then panels.scorch:SetVisible(false) end
		end
		elapsed=0.2
	end
	function B.start()
		if w then return end
		w=api.window
		local shutdown=w.shutdown
		function w:shutdown()
			stopRenewal()
			if testTimer then task.cancel(testTimer) testTimer=nil end
			if connection then connection:Disconnect() connection=nil end
			clearPink()
			B.disarm()
			if extra then extra.destroy() end
			if shutdown then shutdown(self) end
		end
		sync()
	end
	local function set(key,value)
		if options[key]==value then return end
		B.disarm()
		options[key]=value
		historyDirty=true
		if key=="lines" or key=="summary" or key=="smileRows" then resize() end
		persist()
		sync()
	end
	function api.BoostPage(app,v)
		local outer=app:Scroll(v.host,0,0,v.width,v.height,v.height)
		outer.Active=true
		outer.ScrollBarThickness=6
		outer.ScrollingEnabled=true
		local width=v.width-10
		local two=width>=600
		local col=two and math.floor((width-12)/2) or width
		local gap=two and col+12 or 0
		local y=0
		local function button(text,x,top,size,fn,primary)
			app:Action(outer,text,x,top,size,fn,primary,38)
		end
		button("Configure Positions",0,0,two and col or width,function()
			setup()
			if options.cards and not extra then
				extra=env.extras.new(api,env,options,w,panels,notify)
				extra.sync()
			end
			if extra then extra.resize() end
			B.disarm()
			app:ConfigurePositions()
			if tools then tools.preview() end
		end,true)
		local half=math.floor((col-8)/2)
		button("Test alerts",gap,two and 0 or 46,half,function()
			if env.tools then
				if testTimer then task.cancel(testTimer) end
				w.hudLayer.ZIndex=6
				testTimer=task.delay(math.max(options.duration,options.smileDuration or 0,options.toolDuration,options.pinkDuration),function()
					testTimer=nil
					if not w.dead then w.hudLayer.ZIndex=1 end
				end)
				notify("bagAlert","Near full","Test  ·  92%",true)
				notify("lineAlert","Both near ready","Test  ·  28/30  ·  24/25",true)
			end
			notify("smileyAlert","+22.85T","Test  ·  #60",true)
			notify("scorchAlert","Scorch #21","Test  ·  +162T",true)
			notify("bloomAlert","Pink Bloom","Test  ·  Pepper Patch",true)
		end)
		button("Clear logs",gap+half+8,two and 0 or 46,half,function()
			if extra then extra.clear() end
			if session then table.clear(session.data.stars) historyDirty=true render() end
		end)
		y=two and 46 or 92
		local description=app:label(outer,env.standalone and "Macros use real items when started. * Partial stars are excluded from averages and records." or "Works during Stop Everything. * Partial stars are excluded from averages and records.",4,y,width-8,two and 50 or 88,"Description")
		description.TextWrapped=true
		y+=two and 56 or 94
		local nav=y
		if env.tools then y+=92 elseif env.extras then y+=46 end
		local top=y
		local left=0
		local endLeft=0
		local headings={}
		local autoSwitch
		local function shortcut(name,key,x,row)
			local columns=row and 4 or 3
			local a=math.floor((width-6*(columns-1))/columns)
			app:Action(outer,name,(a+6)*x,nav+(row or 0),a,function()
				local heading=headings[key]
				local target=outer.CanvasPosition.Y+heading.AbsolutePosition.Y-outer.AbsolutePosition.Y
				outer.CanvasPosition=Vector2.new(0,math.max(0,target-6))
			end,false,36)
		end
		for index,spec in fields do
			if spec.custom then continue end
			local key,name,default,lo,hi=table.unpack(spec)
			if not name then
				if key=="Lob Helper" or index==divider+1 or key=="Smiley Tracker" or key=="Lineup HUD" or key=="Macro Hotbar" then
					left,y=0,math.max(endLeft,y)+8
					top=y
				end
				if key=="Lob Helper" and env.tools then shortcut("Lobs",key,3,46) end
				if key=="Lineup HUD" then shortcut("Lineup",key,0,46) end
				if key=="Equipped passives" then
					ensureTools()
					tools.selector(app:box(outer,left,y,col,216),col,set)
					y+=224
					continue
				end
				if key=="Overfill Helper" then shortcut("Overfill",key,1,46) end
				if key=="Macro Hotbar" then shortcut("Macros",key,2,46) end
				if key=="Token Overlay" then shortcut("Tokens",key,0) end
				if key=="Smiley Tracker" then shortcut("Smiley",key,1) end
				if two and (key=="More lob types" or key=="Pink Bloom Helper" or key=="Token types" or key=="Buff Overlay" or key=="Overfill Helper") then
					endLeft=y
					left,y=gap,top
				end
				if key=="Buff Overlay" then shortcut("Buffs",key,2) end
				if key=="Buff types" then
					local controls=app:box(outer,left,y,col,394)
					env.refreshWarnings=env.extras.warningEditor(app,controls,col,options,set,function() return extra end)
					y+=404
				end
				headings[key]=app:label(outer,key,left+6,y,col-12,42,"SectionTitle","Accent")
				y+=42
				continue
			end
			local function get() return options[key] end
			local function update(value)
				if key=="hudScale" and options.scaleAuto then
					B.disarm()
					options.scaleAuto=false
					if autoSwitch then autoSwitch(false) end
					if value==options.hudScale then persist() sync() return end
				end
				set(key,value)
			end
			local panel=app:glass(outer,left,y,col,lo and 76 or 48,12,"Panel","Panel",0.14)
			app:label(panel,name,12,0,col-84,lo and 38 or 48,"Description","Text")
			if lo then
				local label=app:label(panel,tostring(get()),col-63,0,48,38,"Body","Accent","Right")
				app:Slider(panel,20,52,col-40,lo,hi,key=="lift" and 0.5 or 1,get,function(value)
					update(value)
					label.Text=tostring(get())
				end)
				y+=82
			else
				local render=app:Toggle(panel,col-62,11,get,update)
				if key=="scaleAuto" then autoSwitch=render end
				y+=54
			end
		end
		if env.tools then
			ensureTools()
			local editor=app:box(outer,gap,two and top+42 or y,col,720)
			local bottom=tools.page(editor,0,col,set)
			y=math.max(y,(two and top+42 or y)+bottom)
		end
		outer.CanvasSize=UDim2.fromOffset(0,math.max(endLeft,y)+12)
	end
end
