-- Manual boost HUD and opt-in consumables. No dependency on farm ownership, Auto Dig or LocalFX.
return function(api, env)
	local store = api.env.store
	local prefs = store.prefs
	local fields = {
		{"General"},
		{"preset","Hive color",1,1,3,custom=true},
		{"enabled","Enable Boost Helper",false},
		{"notifications","Notifications",true},
		{"scaleAuto","Auto HUD scale",true},
		{"hudScale","Global HUD Scale (%)",100,60,160},
		{"duration","Alert duration (s)",3,1,10},
		{"pinkDuration","Alert duration (s)",3,1,10},
		{"Scorch Tracker"},
		{"tracker","Show Scorch logs",true},
		{"lines","Visible rows",5,2,18},
		{"history","History limit",20,1,100},
		{"partial","Incomplete stars (*)",true},
		{"summary","Average and best",true},
		{"start","Scorch started",true},
		{"finish","Scorch ended",true},
		{"Pink Bloom Helper"},
		{"pink","Watch blooms",true},
		{"field","Current field only",true},
		{"cooldown","Same color cooldown (s)",3,1,15},
		{"through","Show through objects",true},
		{"fill","Highlight fill (%)",32,0,100},
		{"outline","Outline opacity (%)",95,0,100},
	}
	local palette=env.petalColors or {Pink="ff82c9",Red="f92222",Blue="2142f9",White="f9f9f9",Green="23e805",Black="0b0b0b",Yellow="eecc4f",Scarlet="ab1313",Cyan="1dc4de",Grey="7f7f7f",Violet="5e26b1",Merigold="daa81c",Periwinkle="969cec"}
	local colors,byHex={},{}
	for name,hex in palette do
		table.insert(colors,name)
		byHex[hex:lower()]=name
		table.insert(fields,{"bloom"..name,"Track color",name=="Pink",custom=true})
		table.insert(fields,{"glow"..name,"Highlight",true,custom=true})
		table.insert(fields,{"alert"..name,"Notify on bloom",true,custom=true})
	end
	table.sort(colors,function(a,b) return a~=b and (a=="Pink" or b~="Pink" and a<b) end)
	if env.extras then env.extras.settings(fields,api.env.tokenCatalog,palette,env) end
	local lobNames=env.lobNames or {"Inspire","Focus","Rage","White Boost","Red Boost","Honey Gift","Colorless Pulse",
		"Inferno","Glob","Buzz Bomb","Buzz Bomb+","Blue Bomb","Blue Bomb+","Red Bomb","Red Bomb+","Snowflake"}
	local lobIcons={["2000457501"]="Inspire",["1442859163"]="Red Boost",["3877732821"]="White Boost",
		["1442700745"]="Rage",["1629649299"]="Focus",["4519549299"]="Inferno",["177997841"]="Glob",
		["1472135114"]="Honey Gift",["1952683491"]="Honey Gift",["6087969886"]="Snowflake"}
	local function lobType(decal)
		if env.identifyLob then return env.identifyLob({Icon=decal.Texture,IconColor=decal.Color3}) end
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
	table.insert(fields,{"lobDuration","Lob alerts (s)",2,1,10})
	for i,name in lobNames do
		table.insert(fields,{"lobLight"..name,"Highlight",true,custom=true})
		table.insert(fields,{"lobNotice"..name,"Notify on appearance",true,custom=true})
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
		if key=="smileMinT" and value==nil and type(previous.smileMin)=="number" then value=previous.smileMin/1000 end
		if key:sub(1,7)=="missing" then
			local old=previous["display"..key:sub(8)]
			if old==2 or value==5 then value=0
			elseif old==1 or previous.dimCards and value==0 then value=value and value>0 and value or 4 end
		end
		if key:sub(1,4)=="glow" and previous.plants==false and previous.petals~=true then value=false end
		if key:sub(1,5)=="alert" and key~="alertSource" and previous.bloomAlert==false then value=false end
		if key:sub(1,8)=="lobLight" and previous.lobGlow==false then value=false end
		if key:sub(1,9)=="lobNotice" and previous.lobAlert==false then value=false end
		if key=="tracker" and previous.logs==false or key=="smile" and previous.smileLog==false then value=false end
		if type(value) ~= type(default) or value ~= value then value = default end
		options[key] = lo and math.clamp(key=="lift" and math.round(value*2)/2 or math.round(value),lo,hi) or value
	end
	-- Keep existing list layouts unless the user switches to cards.
	if env.extras and previous.cards==nil and next(previous) then options.cards=false end
	local presets={{"Red","Scorch","5101327864"},{"Blue","Pop","5101169717","5101328809"},{"White","Gummy","5101328118","5101329457"}}
	local preset=presets[options.preset]
	local starIcon,starTitle
	local sessions={}
	local w,panels,connection,session
	local assist,helperRunning
	local B = {}
	api.boost = B
	local alerts,rows,last = {},{},{}
	local scroll,live,details,summary
	local historyDirty,lastStar=true,nil
	local payout
	-- A confirmed end lags the first missing aura sample. Capture the first
	-- payouts during that gap, then discard them if the tile reappears.
	env.gummyCredit=function(amount,tagged)
		if not payout or env.clock()>payout.ends then return end
		if tagged then payout.tagged+=amount else payout.generic+=amount end
		historyDirty=true
	end
	local pink = Color3.fromRGB(255,130,201)
	local function icon(p,id,x,y,size)
		if id=="5877939956" then w:box(p,x,y,size,size,size/2,"White") end
		local img=w:box(p,x,y,size,size,id=="8172818074" and 5 or nil,nil,nil,"ImageLabel")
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
		local changed=panels.scorch.height~=height
		panels.scorch:SetHeight(height)
		if changed and B.scale~=nil then w:SetHudScale(B.scale,B.columns) end
		scrollTop=nil
		scroll.Size=UDim2.fromOffset(187,22*(count+(options.summary and 0 or 1)))
		summary.Position=UDim2.fromOffset(12,height-27)
		panels.scorch:SetPreviewRows(count,options.summary)
	end
	local function updateStar()
		local image="rbxassetid://"..preset[3]
		starTitle.Text=preset[2].." Star Logs"
		starIcon.Image=image
		panels.scorch.name=starTitle.Text
		if api.starPreview then api.starPreview(image,starTitle.Text) end
	end
	local function setup()
		if panels then return end
		panels=api.BoostPanels()
		local p=panels.scorch.live
		starIcon=icon(p,preset[3],12,10,24)
		starTitle=w:label(p,preset[2].." Star Logs",43,7,163,30,"SectionTitle","Text")
		w:box(p,12,42,186,1,nil,"Muted",0.65)
		updateStar()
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
				fill=w:box(bg,0,42,42,42,4)
				fill.AnchorPoint=Vector2.new(0,1)
				bg.BackgroundTransparency,fill.BackgroundTransparency=0,0
			end
			local img=icon(bg or root,id,bg and 0 or 14,bg and 0 or 15,42)
			if key=="scorchAlert" then img.Image="rbxassetid://"..preset[3] end
			local alert=panels[key].notice(root)
			alert.img,alert.bg,alert.fill=img,bg,fill
			alerts[key]=alert
		end
	end
	local function present(key,duration)
		local alert=alerts[key]
		local life=alert.life
		local motion=w.duration and w:duration("Fast")>0
		alert.track.Visible=motion==true
		if w.cancel then w:cancel(life) end
		if motion then
			life.Size=UDim2.fromOffset(220,3)
			w:animate(life,{Size=UDim2.fromOffset(0,3)},duration,"Linear")
		end
		panels[key]:ShowFor(duration)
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
		alerts.expiryAlert.sub.Text="Refreshed"
		present("expiryAlert",0.72)
		if w.duration and w:duration("Fast")==0 then return end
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
			local bear=buff.name=="Bear Morph"
			alert.bg.BackgroundTransparency=bear and 1 or 0
			alert.fill.Visible=not bear
			alert.img.ScaleType=bear and Enum.ScaleType.Crop or Enum.ScaleType.Fit
			alert.img.Image=buff.icon
			alert.img.ImageColor3=buff.tint
		end
		alert.main.Text,alert.sub.Text=title,sub
		present(key,key=="lobAlert" and options.lobDuration or (key=="bagAlert" or key=="lineAlert") and options.toolDuration or key=="smileyAlert" and options.smileDuration or key=="bloomAlert" and options.pinkDuration or options.duration)
	end
	local function honey(v)
		if not v then return "—" end
		return (v>0 and "+" or "")..api.env.format(v)
	end
	local function render()
		if not panels then return end
		local show=options.enabled and options.tracker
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
			live.Text="#"..r.id.."   "..(options.preset==3 and "Active" or honey(r.honeyDelta))
			details.Text=string.format("%.1fs   ·   %s   ·   Full %.1fs",r.seconds,r.lastRaw or "?",r.fullSeconds)
		elseif status then
			live.Text="Waiting for "..preset[2]
		end
		local stars=session.data.stars
		-- Only the active readout changes on ordinary samples.
		if not historyDirty and lastStar==stars[#stars] then return end
		local total,best,n,count=0,nil,0,0
		for i=#stars,1,-1 do
			local star=stars[i]
			if count>=options.history then break end
			if star.complete and not star.collecting then
				total+=star.honeyDelta
				best=math.max(best or -math.huge,star.honeyDelta)
				n+=1
			elseif not star.complete and not options.partial then continue end
			count+=1
			if not rows[count] then
				local y=(count-1)*22
				rows[count]={w:label(scroll,"",0,y,74,22,"Caption"),w:label(scroll,"",60,y,118,22,"Body","Accent","Right")}
			end
			local row=rows[count]
			row[1].Text="#"..star.id..(star.complete and "" or " *")
			row[2].Text=star.collecting and "Collecting" or (star.estimated and "≈" or "")..honey(star.honeyDelta)
		end
		for i,row in rows do
			row[1].Visible=i<=count
			row[2].Visible=i<=count
		end
		if scroll.CanvasSize.Y.Offset~=count*22 then scroll.CanvasSize=UDim2.fromOffset(0,count*22) end
		summary.Visible=options.summary
		summary.Text=n>0 and ("Avg "..api.env.format(total/n).."   Best "..api.env.format(best)) or (options.preset==1 and "No complete scorches" or "No complete stars")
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
		local observe=tools and options.lineup and env.passiveGrid and tools.beginPassives()
		frame=A.read(true,observe)
		if observe then frame.passiveSample=true end
		local reading=frame
		if preset[4] then
			-- Keep the original Scorch sample for macro conditions.
			reading=table.clone(frame)
			reading.raw,reading.active=nil,nil
			local grid=env.grid and env.grid()
			if grid and grid.Visible then
				reading.active=false
				for _,tile in grid:GetChildren() do
					local bg=tile:FindFirstChild("BG")
					local img=bg and bg:FindFirstChild("Icon")
					if img and tile.Visible and bg.Visible and img.Visible and img.Image:match("%d+")==preset[4] then
						local label=bg:FindFirstChild("Text")
						reading.active=true
						reading.raw=label and label.Text
						break
					end
				end
			end
		end
		if options.preset==3 then
			if old and reading.active==false and not payout then
				payout={star=old,ends=env.clock()+10,tagged=0,generic=0}
			elseif payout and payout.star==old and reading.active~=false then
				payout=nil
			end
			reading.honey=0
		end
		A.step(session,reading)
		if payout then
			local star=payout.star
			if star.reason and star.reason~="ended" then
				payout=nil
			elseif star.reason=="ended" then
				star.collecting=true
				if env.clock()>=payout.ends or session.open then
					star.collecting=false
					star.estimated=payout.tagged==0
					star.honeyDelta=star.estimated and payout.generic or payout.tagged
					if options.finish and (star.complete or options.partial) then
						notify("scorchAlert","Gummy #"..star.id,(star.estimated and "≈" or "")..honey(star.honeyDelta).." · Honey Tokens")
					end
					payout=nil
					historyDirty=true
				end
			end
		end
		local current=session.open
		if old~=current then
			if options.preset~=3 and old and old.reason=="ended" and options.finish and (old.complete or options.partial) then
				notify("scorchAlert",preset[2].." #"..old.id,honey(old.honeyDelta)..(old.complete and "  ·  "..(options.preset==1 and math.abs(old.seconds-45)<1 and "45s" or string.format("%.1fs",old.seconds)) or "  ·  Partial"))
			end
			if current and not current.partialStart and options.start then
				notify("scorchAlert",preset[2].." #"..current.id,"Has just started!")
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
	local function petal(part)
		local name=part:IsA("BasePart") and byHex[part.Color:ToHex():lower()]
		if name and options["bloom"..name] then return name end
	end
	local function scan()
		local lobs=options.lobs
		if not (lobs or options.pink) then
			if particles or folder then clearPink() end
			return
		end
		local world=env.world
		local current=env.field and env.field()
		local wantPlants=options.pink
		local root=world:FindFirstChild("Particles")
		if not env.particles then watch((lobs or options.pink) and root or nil) end
		local now,active,targets=env.clock(),{},{}
		local hits={}
		local function inspect(plant)
			local stem=plant:FindFirstChild("Stem",true)
			if not stem or not stem:IsA("BasePart") then return end
			local field=env.fieldAt(stem.Position)
			if options.field and (not current or current~=field) then return end
			for _,part in plant:GetDescendants() do
				local color=part.Name=="Petal" and petal(part)
				if not color then continue end
				active[plant]=true
				if current and field==current and not seen[plant] and options["alert"..color] then
					hits[color]=field.Name
				end
				if options["glow"..color] then targets[part]=color end
			end
		end
		if wantPlants then
			if env.blooms then
				for plant in env.blooms() do inspect(plant) end
			else
				local happenings=world:FindFirstChild("Happenings")
				local plants=happenings and happenings:FindFirstChild("PoppablePlants")
				if plants then for _,plant in plants:GetChildren() do inspect(plant) end end
			end
		end
		local lobHit,lobCount=nil,0
		local function particle(part)
			if not root or part.Parent~=root or not part:IsA("BasePart") then return end
			if part.Name=="Ball" then
				if not lobs or not current or part.Transparency>=1 then return end
				local decal=part:FindFirstChild("FrontDecal")
				local name=decal and lobType(decal)
				if not name or not options["lob"..name] or env.fieldAt(part.Position)~=current then return end
				active[part]=true
				if options["lobLight"..name] then targets[part]=true end
				if not seen[part] and options["lobNotice"..name] then
					lobCount+=1
					lobHit={name=name,decal=decal}
				end
			elseif options.pink then
				local color=petal(part)
				if color and options["glow"..color] and (not options.field or current and env.fieldAt(part.Position)==current) then
					targets[part]=color
				end
			end
		end
		if env.particles then
			if lobs then for part in env.particles("lobBalls") do particle(part) end end
			if options.pink then
				for part in env.particles("petals") do if typeof(part)=="Instance" then particle(part) end end
			end
		else
			for part in flying do particle(part) end
		end
		seen=active
		local matched={}
		for _,color in colors do
			if hits[color] and (not last[color] or now-last[color]>=options.cooldown) then
				last[color]=now
				table.insert(matched,color)
			end
		end
		if #matched>0 then
			local color=matched[1]
			alerts.bloomAlert.img.ImageColor3=Color3.fromHex(palette[color])
			notify("bloomAlert",color.." Bloom",hits[color]..(#matched>1 and "  +"..(#matched-1) or ""))
		end
		if lobHit and options.notifications and not w.editingHud then
			local icon=alerts.lobAlert.img
			icon.Image=lobHit.decal.Texture
			icon.ImageColor3=lobHit.decal.Color3
			icon.BackgroundTransparency=1
			if env.extras and lobHit.name=="Inspire" then
				icon.BackgroundColor3,icon.ImageColor3=env.extras.tileStyle("Inspire")
				icon.BackgroundTransparency=0
			end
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
				local lob=targets[item]==true
				light.FillColor=item.Color
				light.OutlineColor=lob and Color3.fromRGB(255,246,150) or Color3.fromRGB(255,255,255)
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
				live.Text,details.Text="Waiting for HUD",preset[2].." data unavailable"
			end
		end
		if not ok and not B[key] then warn("Boost Helper · "..key.." · "..tostring(err)) end
		B[key]=not ok or nil
	end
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
			local height=math.round(42*math.clamp(left/expiry.duration,0,1))
			item.fill.Size=UDim2.fromOffset(42,height)
			if left<=0 then panels.expiryAlert:SetVisible(false) expiry=nil end
		end
	end
	local function update(dt)
		if w.dead then return end
		if assist and assist.enabled() then assist.tick(dt) end
		if not helperRunning then return end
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
	-- A slow inventory read must not overlap a second world pass or outlive shutdown.
	local updating=false
	local function tick(dt)
		if updating then return end
		updating=true
		local ok,reason=pcall(update,dt)
		updating=false
		if not ok and not B.updateError then warn("Boost Helper · update · "..tostring(reason)) end
		B.updateError=not ok or nil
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
	local function cancelPayout()
		if payout and payout.star.collecting then
			payout.star.collecting=false
			payout.star.complete=false
			payout.star.estimated=true
			payout.star.honeyDelta=payout.tagged>0 and payout.tagged or payout.generic
		end
		payout=nil
	end
	-- The session-only adviser shares one heartbeat. It must not enable tools,
	-- activate watchers, or write a new preference when toggled independently.
	local function syncHeartbeat()
		if helperRunning or (assist and assist.enabled()) then
			if not connection then connection=env.heartbeat:Connect(tick) end
		elseif connection then
			connection:Disconnect()
			connection=nil
		end
	end
	local function sync()
		if not options.enabled or not options.tracker then cancelPayout() end
		local scale=options.scaleAuto and 0 or options.hudScale
		if B.scale~=scale or B.columns~=options.columns then
			w:SetHudScale(scale,options.columns)
			B.scale,B.columns=scale,options.columns
		end
		if env.watchDupes then env.watchDupes(options.enabled and options.tokens) end
		if env.watchBlooms then env.watchBlooms(options.enabled and options.pink) end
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
		local extended=options.tokens or options.buffs or options.smile or env.extras and options.tracker and options.preset==3
		local manual=env.tools and (options.hotbar or options.lineup or options.overfill)
		local running=options.enabled and (options.tracker or options.pink or options.lobs or extended or manual)
		if manual and running then ensureTools() end
		if tools then tools.sync() end
		if options.enabled and extended and not extra then
			setup()
			extra=env.extras.new(api,env,options,w,panels,notify)
		end
		if extra then extra.sync() end
		if expiry and (not options.enabled or not options.notifications or not options.buffs
			or not options["buff"..expiry.name] or not options["warn"..expiry.name]) then
			stopRenewal()
			expiry=nil
			panels.expiryAlert:SetVisible(false)
		end
		if running then setup() end
		helperRunning=running
		syncHeartbeat()
		if panels then
			if not options.enabled or not options.notifications or not options.tracker or not (options.start or options.finish) then panels.scorchAlert:SetVisible(false) end
			if not options.enabled or not options.notifications or not options.pink then panels.bloomAlert:SetVisible(false) end
			if not options.enabled or not options.notifications or not options.lobs then panels.lobAlert:SetVisible(false) end
			if not options.enabled or not options.tracker then panels.scorch:SetVisible(false) end
		end
		elapsed=0.2
	end
	function B.start()
		if w then return end
		w=api.window
		if env.assist then assist=env.assist(api,env) end
		local shutdown=w.shutdown
		function w:shutdown()
			if assist then assist.destroy() end
			if env.watchBlooms then env.watchBlooms(false) end
			if env.watchDupes then env.watchDupes(false) end
			stopRenewal()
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
		if key=="preset" then
			cancelPayout()
			if session then sessions[options.preset]={data=session.data.stars,serial=session.serial} end
			preset=presets[value]
			session=nil
			if sessions[value] then
				session=env.analytics.new()
				session.hudOnly=true
				session.data.stars,session.serial=sessions[value].data,sessions[value].serial
			end
			if panels then
				updateStar()
				alerts.scorchAlert.img.Image=starIcon.Image
				panels.scorchAlert:SetVisible(false)
			end
		end
		options[key]=value
		historyDirty=true
		if key=="lines" or key=="summary" or key=="smileRows" then resize() end
		persist()
		sync()
	end
	local section,subsection,chosen="General",{},{}
	local specs,types={},{}
	local heading
	for _,spec in fields do
		if not spec[2] then heading=spec[1] types[heading]={}
		else
			specs[spec[1]]=spec
			if not spec.custom then table.insert(types[heading],spec[2]) end
		end
	end
	local function hudActions()
		setup()
		if options.cards and not extra then
			extra=env.extras.new(api,env,options,w,panels,notify)
		end
		if extra then
			env.layoutPreview=true
			extra.sync()
			env.layoutPreview=nil
		end
		B.disarm()
		w:ConfigurePositions()
		if tools then tools.preview() end
	end
	local function clear()
		cancelPayout()
		table.clear(sessions)
		if extra then extra.clear() end
		if session then table.clear(session.data.stars) historyDirty=true render() end
	end
	function api.BoostPage(app,v)
		local width,height=v.width,v.height or 470
		if not app.SetHudScale then return end
		if not w then api.window=app B.start() end
		if env.tools then ensureTools() end
		local pages={"General","Trackers"}
		table.insert(pages,"Tokens")
		if env.extras then table.insert(pages,"Buffs") end
		if tools then table.insert(pages,"Macros") end
		local primaryScale
		local pane
		local function scroll(parent,x,y,a,h)
			local p=app:Scroll(parent,x,y,a,h,h)
			p.Active,p.ScrollingEnabled=true,true
			p.ScrollBarThickness=4
			return p
		end
		local function tabs(parent,names,current,change)
			if not app.mobile or width>=430 or #names<5 then
				app:Segments(parent,width,names,current,change)
				return
			end
			local short={General="Main",Trackers="Logs",Overfill="Bag"}
			local labels,lookup={},{}
			for i,name in names do
				labels[i]=short[name] or name
				lookup[labels[i]]=name
			end
			app:Segments(parent,width,labels,short[current] or current,function(label)
				return change(lookup[label])
			end)
		end
		local function control(p,y,a,key,text,changed,iconId)
			local spec=assert(specs[key],key)
			local lo,hi=spec[4],spec[5]
			local row=app:box(p,0,y,a,lo and 49 or 34)
			local master=p.Name=="Master"
			local inset=iconId and 36 or 2
			if iconId then
				local img=app:box(row,2,4,26,26,nil,nil,nil,"ImageLabel")
				img.Image="rbxassetid://"..iconId
			end
			local label=app:label(row,text or (iconId and spec[2] or spec[2]:gsub("Scorch",preset[2])),inset,0,a-(lo and 66 or 58)-inset,lo and 26 or 34,master and "SectionTitle" or "Description",master and "Accent" or "Text")
			label.TextTruncate=Enum.TextTruncate.AtEnd
			if app.Tooltip and key=="partial" then
				app:Tooltip(label,"Stars observed for only part of their duration. Excluded from average and best.")
			elseif app.Tooltip and key=="autoSaw" then
				app:Tooltip(label,"Use a Stinger every 10 seconds during an active star while Star Saw is ready.")
			elseif app.Tooltip and key=="cooldown" then
				app:Tooltip(label,"Minimum gap between alerts for different blooms of the same color.")
			elseif app.Tooltip and a<244 and #label.Text>17 then app:Tooltip(label,label.Text) end
			local function get() return options[key] end
			local function update(value)
				if key=="hudScale" and options.scaleAuto then
					set("scaleAuto",false)
					if primaryScale then primaryScale(false,"initial") end
				end
				set(key,value)
				if changed then changed() end
			end
			if lo then
				local entry=app:box(row,a-62,1,60,25,8,"Surface",0.12)
				local function formatNumber()
					return tostring(get())
				end
				local n=app:label(entry,formatNumber(),2,0,56,25,"Description","Accent","Center",true)
				n.ClearTextOnFocus=false
				local render=app:Slider(row,10,34,a-20,lo,hi,key=="lift" and 0.5 or 1,get,function(value)
					update(value)
					n.Text=formatNumber()
				end,24)
				local function refresh()
					n.Text=formatNumber()
					render(get())
				end
				n.FocusLost:Connect(function()
					if not row.Parent or n.Text==formatNumber() then return end
					local value=tonumber((n.Text:gsub(",",".")))
					if value and math.abs(value)<math.huge then
						local step=key=="lift" and 0.5 or 1
						update(math.clamp(math.round(value/step)*step,lo,hi))
					end
					refresh()
				end)
				return y+49,refresh
			end
			local render=app:Toggle(row,a-54,4,get,update,true)
			if key=="scaleAuto" then primaryScale=render end
			return y+34
		end
		local function block(parent,x,y,a,title,keys,footer)
			local box=app:box(parent,x,y,a,10,14,"Panel",0.14)
			app:label(box,title,12,4,a-24,28,"SectionTitle","Accent")
			local body=app:box(box,10,34,a-20,1)
			local dy=0
			for _,key in keys do dy=control(body,dy,a-20,key) end
			if footer then dy=footer(body,dy,a-20) end
			body.Size=UDim2.fromOffset(a-20,dy)
			box.Size=UDim2.fromOffset(a,dy+42)
			return y+dy+52,box
		end
		local function columns(parent,a,h,groups)
			local cols=math.min(#groups,math.max(1,math.floor((a+10)/254)))
			local cw=math.floor((a+10)/cols)-10
			local ys,panels=table.create(cols,0),{}
			for i,g in groups do
				local col=(i-1)%cols+1
				ys[col],panels[i]=block(parent,(col-1)*(cw+10),ys[col],cw,g[1],g[2],g[3])
			end
			local target=math.max(0,table.unpack(ys))-10
			-- A single row shares a baseline. Never stretch a short group up
			-- to a tall, scrollable neighbour or over another row.
			if cols==#groups and target<=h then
				for _,panel in panels do panel.Size=UDim2.fromOffset(cw,h) end
				return h
			end
			return target
		end
		local function actions(p,y,a)
			if assist then
				local row=app:box(p,0,y,a,34)
				local name=app:label(row,"Red Manual Assist",2,0,a-58,34,"Description","Text")
				name.TextTruncate=Enum.TextTruncate.AtEnd
				if app.Tooltip then app:Tooltip(name,"Read-only Red Boost advice. Independent of other helpers. Resets on reload.") end
				app:Toggle(row,a-54,4,assist.enabled,function(value)
					if w.dead or w.editingHud then return end
					if value then setup() end
					assist.setEnabled(value)
					syncHeartbeat()
				end,true)
				y+=40
				app:Action(p,"Assist Report",0,y,a,function()
					app:Close()
					api.ShowScheduler(assist.report(),"Red Manual Assist")
				end,false,34)
				y+=40
			end
			local cycle
			cycle=app:Action(p,"Hive: "..preset[1],0,y,a,function()
				set("preset",options.preset%3+1)
				cycle.Text="Hive: "..preset[1]
				subsection.Trackers=nil
			end,false,34)
			y+=40
			for i,pair in {{"Configure Positions",hudActions},{"Clear logs",clear}} do
				app:Action(p,pair[1],0,y,a,pair[2],i==1,34)
				y+=40
			end
			return y
		end
		local function icon(parent,kind,name,index)
			local id,tint,bg
			if kind=="Buffs" then
				id=env.extras.buffs[index][2]
				bg,tint=env.extras.tileStyle(name,id)
			elseif kind=="Blooms" then
				id,tint="79506050397237",Color3.fromHex(palette[name])
			elseif kind=="Macros" then
				local asset=app.assets and app.assets.manifest["item/"..name]
				id=asset and asset.id
			else
				local entry=kind=="Lobs" and env.lobIcons and env.lobIcons[name] or api.env.tokenCatalog and api.env.tokenCatalog[name]
				if entry then id,tint,bg=entry.texture or entry.id,entry.tint,entry.background end
				id=id or env.extras and env.extras.tokenIds[name]
				if not id then for key,value in lobIcons do if value==name then id=key break end end end
				if not id then id=name=="Colorless Pulse" and "1874564120" or name:find("+",1,true) and "1442764904" or "1442725244" end
			end
			if name=="Honey Gift" then id="1472135114" end
			local tile=app:box(parent,7,5,26,26,7,"Surface",0.2)
			if env.extras and (name=="Inspire" or name=="Bear Morph") then bg,tint=env.extras.tileStyle(name,id) end
			if name=="Bear Morph" then tile.BackgroundTransparency=1
			elseif bg then
				local color=app:box(tile,0,0,26,26,7)
				color.BackgroundColor3,color.BackgroundTransparency=bg,0
			end
			if id then
				local img=app:box(tile,1,1,24,24,name~="Bear Morph" and 5 or nil,nil,nil,"ImageLabel")
				img.Image="rbxassetid://"..tostring(id):match("%d+")
				if tint then img.ImageColor3=tint end
				if name=="Bear Morph" then env.extras.cropBear(img,26) end
			end
		end
		local filters={}
		local function browser(parent,a,h,kind,names,prefix)
			local slim=a<560
			local left=slim and a or math.clamp(math.floor(a*0.34),196,310)
			local x=slim and 0 or left+10
			local cw=a-x
			local rail=app:box(parent,0,0,left,h,14,"Panel",0.12)
			local master=({Tokens="tokens",Lobs="lobs",Blooms="pink",Buffs="buffs",Macros="hotbar"})[kind]
			local title=({Tokens="Token icons",Lobs="Lob helper",Blooms="Bloom helper",Buffs="Buff overlay",Macros="Macro hotbar"})[kind]
			local top=app:box(rail,9,4,left-18,34)
			top.Name="Master"
			control(top,0,left-18,master,title)
			app:box(rail,10,41,left-20,1,nil,"Muted",0.7)
			local startY=46
			local categories=kind=="Buffs" and {"All","Abilities","Blooms","Materials","Fields"}
			if categories then startY+=32 end
			if kind=="Macros" then
				app:Action(rail,"Stop all",6,45,left-12,function() tools.stop() end,false,28)
				startY+=32
			end
			local free=math.max(36,h-startY-5)
			local count=math.max(1,math.floor(free/37))
			local stride=math.clamp(math.floor(free/count),36,44)
			local viewport=math.min(free,count*stride)
			local list=scroll(rail,5,startY,left-10,viewport)
			local right=app:box(parent,x,0,cw,h)
			right.Visible=not slim
			local margin=slim and 48 or 12
			local header=app:box(right,0,0,cw,42,12,"Panel",0.11)
			header.Name="DetailHeader"
			if slim then
				app:Action(header,"‹",4,4,36,function()
					right.Visible=false
					rail.Visible=true
				end,false,34)
			end
			local available=h-48
			local editor=app:box(right,0,48,cw,available,13,"Panel",0.14)
			-- Inset scrollers keep their thumb and child hover bounds fully
			-- inside the surface. The shared page is built once per catalog.
			local main=scroll(editor,2,2,cw-4,available-4)
			local other=scroll(editor,2,2,cw-4,available-4)
			local rows,content,head={},nil,nil
			local function reveal(body)
				if not app.duration or app:duration("Fast")==0 then return end
				app:animate(body,{Position=UDim2.fromOffset(19,0)},0)
				app:animate(body,{Position=UDim2.fromOffset(10,0)},"Glide")
			end
			local otherTitle=({Buffs="All buffs",Tokens="All tokens",Lobs="All lobs",Blooms="All colors",Macros="Stars"})[kind]
			local common=({Buffs={"cards","columns","buffTime","buffBar","buffLow","buffRows"},
				Tokens={"radius","limit","timers","distance","tokenNames","size","lift","alpha","urgent"},
				Blooms={"field","cooldown","pinkDuration"},Lobs={"lobDuration"}})[kind]
			local size=cw-28
			local function sectionBody(host)
				local body=app:box(host,10,0,size,1)
				host.CanvasPosition=Vector2.new(0,0)
				return body
			end
			local function fit(host,body,dy)
				body.Size=UDim2.fromOffset(size,dy)
				host.CanvasSize=UDim2.fromOffset(0,dy)
			end
			local shared
			if common then
				shared=sectionBody(other)
				local dy=0
				for _,key in common do dy=control(shared,dy,size,key) end
				fit(other,shared,dy)
			end
			local function paint()
				for i,row in rows do
					row.box.BackgroundTransparency=chosen[kind]==i and 0.12 or 1
					if row.dot then row.dot.Visible=kind=="Macros" and tools.running(names[i]) or options[prefix..names[i]]==true end
				end
			end
			local starBody
			local function selectItem(index,keepStars)
				if not right.Parent then return end
				env.refreshWarnings=nil
				chosen[kind]=index
				paint()
				if content then content:Destroy() end
				if head then head:Destroy() end
				if starBody then starBody:Destroy() starBody=nil end
				local name=names[index]
				local key=prefix..name
				head=app:box(header,margin,0,cw-margin-5,42)
				content=sectionBody(main)
				main.Visible,other.Visible=true,false
				local macro=kind=="Macros"
				local stars=macro and tools.stars() or {}
				local hasPage=common or #stars>0
				local showSwitch=macro or kind=="Buffs"
				local pageWidth=hasPage and (macro and 76 or 96) or 0
				local bodyWidth=cw-margin-5-pageWidth
				local caption=showSwitch and bodyWidth>=316
				local titleWidth=bodyWidth-(caption and 130 or showSwitch and 62 or 6)
				local title=app:label(head,name,0,0,titleWidth,42,"SectionTitle","Accent")
				title.TextTruncate=Enum.TextTruncate.AtEnd
				if titleWidth<185 then
					app:setTextSize(title,16)
					if app.Tooltip then app:Tooltip(title,name) end
				end
				local switch
				if showSwitch then
					switch=app:box(head,bodyWidth-122,0,122,42)
					app:label(switch,macro and "Run" or "Enabled",0,0,60,42,"Description","Text","Right").Visible=caption
					if macro then
						tools.switch(switch,122,name,paint)
					else
						app:Toggle(switch,68,8,function() return options[key] end,function(on)
							set(key,on)
							paint()
						end,true)
					end
				end
				local autoSaw=false
				if #stars>0 then
					starBody=sectionBody(other)
					app:label(starBody,"Star conditions",2,4,size-4,28,"SectionTitle","Accent")
					local dy=36
					for _,star in stars do
						dy=control(starBody,dy,size,name..star[1],nil,nil,star[2])
						if name=="Stinger" and star[1]=="Saw" then
							dy=control(starBody,dy,size,"autoSaw",nil,function() selectItem(index,true) end)
							autoSaw=options.autoSaw
						end
					end
					fit(other,starBody,dy+4)
				end
				if hasPage then
					local nav
					local function flip()
						other.Visible=not other.Visible
						main.Visible=not other.Visible
						if switch and not macro then switch.Visible=main.Visible end
						title.Text=other.Visible and not macro and otherTitle or name
						nav.Text=other.Visible and "‹ Back" or otherTitle.." ›"
						reveal(main.Visible and content or starBody or shared)
					end
					nav=app:Action(head,otherTitle.." ›",bodyWidth,4,pageWidth,flip,false,34)
					app:setTextSize(nav,16)
					if keepStars then flip() end
				end
				local function detail(body,dy,size)
					if kind=="Buffs" then
						env.refreshWarnings=env.extras.warningEditor(app,body,size,options,set,function() return extra end,index)
						return name=="Precise Mark" and 80 or 182
					end
					if not macro then
						dy=control(body,dy,size,key,kind=="Blooms" and "Track color" or "Enabled",paint)
					end
					local more={}
					if kind=="Tokens" and name~="Smiley" then more={"regular"..name,"dupe"..name}
					elseif kind=="Lobs" then more={"lobLight"..name,"lobNotice"..name}
					elseif kind=="Blooms" then more={"glow"..name,"alert"..name}
					elseif kind=="Macros" then more={name.."Delay",name.."Limit",name.."Bag"}
						if autoSaw then
							table.remove(more,1)
							app:label(body,"Auto Star Saw  ·  10s interval",2,dy,size-4,34,"Description","Accent")
							dy+=34
						end
						if not env.tools.needsField[name] then table.insert(more,name.."Field")
						else app:label(body,"Requires a field",2,dy,size,26,"Description","Text") dy+=26 end
					end
					local refresh
					for _,k in more do
						local update
						if kind=="Macros" and k==name.."Limit" then
							local stock=tools.stock(name)
							local row=app:box(body,0,dy,size,49)
							local title=app:label(row,"Use up to",2,0,size-92,26,"Description","Text")
							local box=app:box(row,size-86,1,84,25,8,"Surface",0.12)
							local n=app:label(box,"",2,0,80,25,"Description","Accent","Center",true)
							n.ClearTextOnFocus=false
							local function amount() return math.min(stock,options[k]) end
							local function fraction() return stock>1 and (amount()-1)/(stock-1) or 0 end
							local draw
							local function refreshLimit()
								if not row.Parent then return end
								stock=tools.stock(name)
								title.Text="Use up to ("..stock.." owned)"
								n.Text=tostring(amount())
								n.TextEditable=stock>0
								if draw then draw(fraction()) end
							end
							local function commit(value)
								stock=tools.stock(name)
								if stock>0 and value then set(k,math.clamp(math.round(value),1,stock)) end
								refreshLimit()
							end
							n.FocusLost:Connect(function() commit(tonumber(n.Text)) end)
							draw=app:Slider(row,10,34,size-20,0,1,0.000001,fraction,function(v)
								commit(1+v*(stock-1))
							end,24)
							refreshLimit()
							tools.watchStock(row,function()
								if not n:IsFocused() and tools.stock(name)~=stock then refreshLimit() end
							end)
							dy+=49
						else
							dy,update=control(body,dy,size,k)
						end
						if k==name.."Delay" then refresh=update end
					end
					if kind=="Macros" then tools.editing(body,refresh) end
					return dy
				end
				local dy=detail(content,0,size)
				fit(main,content,dy)
			end
			for i,name in names do
				local row=app:box(list,0,(i-1)*stride,left-16,36,10,"Active",1)
				icon(row,kind,name,i)
				local label=app:label(row,name=="Target Practice" and "Target Practice (Precise)" or name,40,0,left-78,36,"Description","Text")
				label.TextTruncate=Enum.TextTruncate.AtEnd
				local dot=app:box(row,left-34,14,8,8,4,"Accent")
				app:button(row,0,0,left-16,36,function()
					selectItem(i)
					if slim then rail.Visible=false right.Visible=true end
					reveal(content)
				end,10)
				rows[i]={box=row,dot=dot}
			end
			local function filter()
				local category=categories and categories[filters[kind] or 1] or "All"
				local index,y,offset=nil,0,0
				for i,name in names do
					local row=rows[i].box
					local tag=categories and env.extras.category(kind,name)
					row.Visible=category=="All" or category==tag
					if row.Visible then
						row.Position=UDim2.fromOffset(0,y)
						if not index or i==chosen[kind] then index,offset=i,y end
						y+=stride
					end
				end
				list.CanvasSize=UDim2.fromOffset(0,y)
				right.Visible=not slim and index~=nil
				if index then selectItem(index) end
				list.CanvasPosition=Vector2.new(0,math.max(0,offset+stride-viewport))
			end
			if categories then
				local label
				label=app:Action(rail,"Filter: "..categories[filters[kind] or 1],6,45,left-12,function()
					filters[kind]=(filters[kind] or 1)%#categories+1
					label.Text="Filter: "..categories[filters[kind]]
					filter()
				end,false,28)
			end
			filter()
		end
		local function show(name)
			local switching=pane~=nil
			section=name
			if pane then pane:Destroy() end
			primaryScale,env.refreshWarnings=nil,nil
			pane=app:box(v.host,0,42,width,height-42)
			local modes
			if name=="Trackers" then
				modes=tools and {preset[2],"Smiley","Lineup","Overfill","Blooms"} or {preset[2],"Smiley","Blooms"}
			elseif name=="Tokens" then
				modes=env.extras and {"Tokens","Lobs"} or {"Lobs"}
			end
			local area
			local function build(mode)
				subsection[name]=mode
				if area then area:Destroy() end
				env.refreshWarnings=nil
				local y=modes and 42 or 0
				local h=height-42-y
				local animate=(switching or area~=nil) and app.revealPanel and app:duration("PanelIn")>0
				area=app:box(pane,0,y,width,h,nil,nil,nil,animate and "CanvasGroup" or nil)
				if animate then app:revealPanel(area) end
				if mode=="Tokens" and env.extras then browser(area,width,h,mode,types["Token types"],"token") return end
				if mode=="Lobs" then browser(area,width,h,mode,lobNames,"lob") return end
				if mode=="Blooms" then browser(area,width,h,mode,colors,"bloom") return end
				if mode=="Buffs" then browser(area,width,h,mode,types["Buff types"],"buff") return end
				if mode=="Macros" then
					local names={}
					for _,item in env.tools.items do table.insert(names,item[1]) end
					browser(area,width,h,mode,names,"")
					return
				end
				local outer=scroll(area,0,0,width,h)
				local groups={}
				if mode=="General" then
					groups={{"General",{"enabled","notifications","scaleAuto","hudScale",tools and "toolDuration" or nil}},{"Highlights",{"through","fill","outline"}},{"Actions",{},actions}}
				elseif mode==preset[2] then
					groups={{preset[2].." Tracker",{"tracker","partial","summary"}},{"History",{"lines","history"}},{"Alerts",{"start","finish","duration"}}}
				elseif mode=="Smiley" then
					groups={{"Smiley",{"smile","smileStats","alertSource"}},{"History",{"smileRows","smileLimit"}},{"Alerts",{"smilePopup","smileMinT","smileDuration"}}}
				elseif mode=="Overfill" then
					groups={{"Backpack",{"overfill","bagRate","bagWindow"}},{"Alerts",{"bagAlert","bagWarn"}}}
				elseif mode=="Lineup" then
					groups={{"Lineup HUD",{"lineup","remaining","lineHint"}},{"Alerts",{"lineAlert","lineWindow"}},{"Passives",{},function(p,dy,a)
						local height=43
						local mounted=false
						tools.selector(p,a,set,function(n)
							height=n
							if not mounted then return end
							local box=p.Parent
							p.Size=UDim2.fromOffset(a,n)
							box.Size=UDim2.fromOffset(a+20,n+42)
							local bottom=0
							for _,frame in outer:GetChildren() do
								if frame:IsA("Frame") then bottom=math.max(bottom,frame.Position.Y.Offset+frame.Size.Y.Offset) end
							end
							if width>=761 and bottom<=h then box.Size=UDim2.fromOffset(a+20,h) end
							outer.CanvasSize=UDim2.fromOffset(0,math.max(h,bottom))
						end)
						mounted=true
						return height
					end}}
				end
				outer.CanvasSize=UDim2.fromOffset(0,columns(outer,width-9,h,groups))
			end
			local active=modes and (subsection[name] or modes[1]) or name
			if modes then tabs(pane,modes,active,build) end
			build(active)
		end
		local nav=app:box(v.host,0,0,width,36)
		local function mount()
			tabs(nav,pages,section,show)
			show(section)
		end
		env.openMacro=function(index)
			if v.disposed or not nav.Parent then return end
			chosen.Macros=index or chosen.Macros
			section="Macros"
			nav:ClearAllChildren()
			mount()
		end
		if tools then tools.navigate(env.openMacro) end
		mount()
	end
end
