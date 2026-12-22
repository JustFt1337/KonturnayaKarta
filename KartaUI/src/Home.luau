-- The four numbers and the stop switch use the same sources as the settings registry.
local O = UDim2.fromOffset
local mid = Vector2.new(.5,.5)
local function ink(w, p, x, y, a, h, text, size, bold, color)
	local label = w:label(p,text,x,y,a,h,"Body",color or "Text")
	label.Font = bold and Enum.Font.BuilderSansBold or Enum.Font.BuilderSansMedium
	w:setTextSize(label,size,size<=15)
	return label
end
local function surface(w, parent, x,y,a,h,from,to)
	local box = w:box(parent,x,y,a,h,17,"White")
	local gradient = Instance.new("UIGradient")
	gradient.Rotation, gradient.Parent = 23,box
	w:bind(gradient,function(t)
		local left,right
		if from then
			local mix=w.theme=="Obsidian" and .35 or .06
			left=Color3.fromHex(from):Lerp(t.BackgroundEnd,mix)
			right=Color3.fromHex(to):Lerp(t.Secondary,mix)
		else
			left=t.Panel
			right=t.Surface:Lerp(t.Accent,.23)
		end
		gradient.Color=ColorSequence.new({
			ColorSequenceKeypoint.new(0,left),
			ColorSequenceKeypoint.new(.48,left:Lerp(right,.24)),
			ColorSequenceKeypoint.new(1,right),
		})
	end)
	return box,w:rim(box,.67)
end
local function art(w, parent, key, cx, cy, dim, angle, phase)
	local wrap=w:box(parent,cx,cy,dim,dim)
	wrap.AnchorPoint=mid
	local img=w:box(wrap,0,0,dim,dim,nil,nil,nil,"ImageLabel")
	img.ScaleType=Enum.ScaleType.Fit
	img.Image=w.assets.manifest[key] and w.assets.manifest[key].id or ""
	w:FloatArt(img,angle,phase,4.2)
	return wrap,img
end
local function route(w,pageName,name)
	for i,page in w.pages do
		if page.name==pageName then
			for j,section in page.sections do
				if section.name==name and not section.hidden then return i,j end
			end
			return i,1
		end
	end
end
return function(w,v,api,stats,data,stop)
	local narrow=v.width<610
	local small=w.low or narrow and v.height<400
	local gap=small and 8 or 12
	local width=v.width-2
	local height=v.height-2
	local panel=v.host
	if w.low then
		height=187
		panel.Size=O(v.width,height+2)
		panel.Parent.CanvasSize=O(0,height+2)
	end
	local heroH=w.low and 96 or narrow and (small and 121 or 155) or 142
	local cardH=math.floor((height-heroH)/(narrow and 2 or 1))-gap
	local cardW=narrow and width or math.floor((width-gap)/2)
	local hero=surface(w,panel,1,1,width,heroH)
	hero.Name="Session"
	local pad=narrow and 13 or 20
	local second=narrow and math.floor(width/2)+3 or math.floor(width*.254)
	local top=small and 3 or narrow and 9 or 14
	local div=small and 51 or narrow and 66 or 81
	local values={}
	local names={"Session honey","Honey per hour","Session","Server"}
	local extent=narrow and width-2*pad or second*2-2*pad
	w:box(hero,pad,div,extent,1,nil,"Muted",.73)
	for i=1,2 do
		local x=i==1 and pad or second
		local span=(i==1 and second-x or pad+extent-x)-3
		ink(w,hero,x,top,span,21,names[i],narrow and 15 or 17,false)
		values[i]=ink(w,hero,x,top+19,span,small and 29 or narrow and 35 or 45,"",small and 25 or narrow and 30 or 39,true)
		local dy=div+(small and 0 or 6)
		local col=narrow and 56 or 65
		ink(w,hero,x,dy,col,small and 27 or 34,names[i+2],15,false,"Muted")
		values[i+2]=ink(w,hero,x+col,dy,span-col,small and 27 or 34,"",narrow and 14 or 17,true)
	end
	local sx=narrow and pad or second*2+8
	local sa=narrow and width-pad*2 or math.min(232,width-sx-123)
	local sh=narrow and (small and 34 or 42) or small and 48 or 58
	local sy=narrow and heroH-sh-(small and 6 or 10) or math.floor((heroH-sh)/2)
	local r=math.min(18,math.floor(sh/2))
	local track=w:box(hero,sx,sy,sa,sh,r,"Panel")
	track.Name=stop.id
	v.rows[stop.id]=track
	local wash=w:box(track,0,0,sa,sh,r,"White",.88)
	w:gradient(wash,"Accent","Secondary",24)
	local border=w:rim(track,.43)
	local icon=sa>=209
	if icon then
		local glyph=w:box(track,14,(sh-20)/2,20,20)
		local pts={}
		for i=0,24 do
			local a=math.rad(-52+284*i/24)
			pts[i+1]=Path2DControlPoint.new(UDim2.fromScale(.5+.405*math.cos(a),.54+.405*math.sin(a)))
		end
		local arc=Instance.new("Path2D")
		arc.Thickness=2
		arc:SetControlPoints(pts)
		arc.Parent=glyph
		w:color(arc,"Color3","Accent")
		w:box(glyph,9,0,2,10,1,"Accent")
	end
	local inset=icon and 43 or 12
	ink(w,track,inset,0,sa-inset-64,sh,stop.name,sa>=224 and 17 or 15,true)
	local function get() return w.registry:Get(stop.id) end
	local function set(value)
		if stop.commit then return stop.commit(value) end
		local ok,reason=w.registry:Set(stop.id,value,"user")
		if not ok then w:Notify(reason) end
	end
	local _,render,hover=w:switchTrack(track,sa-62,(sh-28)/2,50,28)
	local hot,down=false,false
	local function paint(value,init)
		render(value,init)
		local speed=init and 0 or "Switch"
		w:animate(wash,{BackgroundTransparency=down and .58 or (value and .73 or .91)-(hot and .07 or 0)},speed)
		w:animate(border,{Transparency=hot and .15 or value and .27 or .49},speed)
	end
	paint(get(),"initial")
	w:Watch(track,stop.id,function(value) paint(value) end)
	local hit=w:button(track,0,0,sa,sh,function() set(not get()) paint(get()) end,r,true)
	w:feedback(hit,function(on,pressed)
		hot,down=on,pressed
		hover(on,pressed)
		paint(get())
	end)
	if not narrow then
		if not w.appearance.Performance then
			for i=0,8 do
				local curve=Instance.new("Path2D")
				curve.Thickness=1
				curve.Parent=hero
				local pts={}
				for j=0,29 do
					local k=j/29
					local x=width-178+(120-3*i)*k+7*i+math.sin(5.5*k)*19
					table.insert(pts,Path2DControlPoint.new(UDim2.fromScale(math.min(width-6,x)/width,1-k)))
				end
				curve:SetControlPoints(pts)
				w:bind(curve,function(c)
					curve.Color3=c.Surface:Lerp(c.Accent,.29+.012*i)
					curve.Visible=not w.appearance.Performance
				end)
			end
		end
		local drop=art(w,hero,"token/Honey",width-69,heroH/2,small and 76 or 104,11,.05)
		w:Sparkle(hero,width-108,heroH*.26,17,.29)
		w:Sparkle(hero,width-21,heroH*.68,12,.07)
		hero.MouseEnter:Connect(function() w:animate(drop,{Rotation=-10},"Expressive") end)
		hero.MouseLeave:Connect(function() w:animate(drop,{Rotation=0},"Normal") end)
	end
	local function widget(idx,title,action,from,to,key,extra,target)
		local x=(idx==1 or narrow) and 1 or cardW+gap+1
		local y=1+heroH+gap+((idx==2 and narrow) and cardH+gap or 0)
		local box,edge=surface(w,panel,x,y,cardW,cardH,from,to)
		box.Name=title
		local m=narrow and 14 or 19
		local dim=math.min(math.floor(cardH*.76),math.floor(cardW*.29),108)
		local cx=cardW-dim*.62-(idx==1 and 2 or 12)
		local cy=cardH/2
		if not w.appearance.Performance then
			for i=1,math.floor((cardH-8)/16) do
				local dots=ink(w,box,math.floor(cardW*.43)+i%2*6,5+(i-1)*16,math.floor(cardW*.57)-12,16,string.rep("·   ",13),14,true,"White")
				dots.TextTruncate=Enum.TextTruncate.None
				dots.TextTransparency=.84
				dots.ClipsDescendants=true
				w:bind(dots,function() dots.Visible=not w.appearance.Performance end)
			end
		end
		local cluster=w:box(box,cx,cy,dim,dim)
		cluster.AnchorPoint=mid
		local zoom=Instance.new("UIScale")
		zoom.Parent=cluster
		local _,picture=art(w,cluster,key,dim/2,dim/2,dim,idx==1 and -9 or 11,idx*.34)
		local chip,origin
		if extra then
			chip=art(w,cluster,extra,dim*.07,dim*.74,math.floor(dim*.44),-16,idx*.17)
			origin=chip.Position
		end
		w:Sparkle(box,cx-dim*.48,cy-dim*.32,15,idx*.23)
		w:Sparkle(box,cardW-18,cy+dim*.34,12,idx*.23+.48)
		local a=math.floor(cx-dim*.62)-m
		local hasTag=cardH>=111
		local labelTop=hasTag and 11 or math.floor((cardH-54)/2)
		ink(w,box,m,labelTop,a,28,title,narrow and 21 or 24,true,"White")
		local hint=ink(w,box,m,labelTop+29,a,22,"",narrow and 15 or 16,false,"White")
		local tag,arrow
		if hasTag then
			local tw=math.min(a,143)
			tag=w:box(box,m,cardH-44,tw,32,10,"White",.04)
			local tint=function() return Color3.fromHex(from) end
			ink(w,tag,14,0,tw-31,32,action,16,true,tint)
			arrow=ink(w,tag,tw-25,0,18,30,"›",22,true,tint)
		end
		local shine=w:Sheen(box,cardW,cardH,17)
		local function hover(on,pressed)
			w:animate(zoom,{Scale=pressed and .96 or on and 1.09 or 1},"Expressive")
			w:animate(cluster,{Rotation=on and (idx==1 and 8 or -9) or 0,Position=O(cx,cy-(on and 3 or 0))},"Expressive")
			if chip then w:animate(chip,{Position=origin+O(on and -3 or 0,on and 3 or 0)},"Normal") end
			w:animate(edge,{Transparency=on and .21 or .67},"Normal")
			if arrow then w:animate(arrow,{Position=O(tag.Size.X.Offset-(on and 20 or 25),0)},"Normal") end
			if on then shine() end
		end
		local btn=w:button(box,0,0,cardW,cardH,target,17,true)
		btn.Name="Open"
		w:feedback(btn,hover)
		return hint,picture
	end
	local planter,pot=widget(1,"Planters","View timers","502052","DF4089","planter/Petal Planter",nil,function()
		w:Show(route(w,"Planters","Planter Timers"))
	end)
	local helper=widget(2,"Boost Helper","Open helper","25265C","675DFF","item/Super Smoothie","token/Star Treat",function()
		w:Show(route(w,"Misc","Boost Helper"))
	end)
	local function sync()
		for i,label in values do label.Text=tostring(stats.stats[i].value.Text) end
		local lead,count=nil,0
		for _,c in data.cards do
			if c.track.Visible then
				count+=1
				if not lead or c.fill.Size.X.Scale>lead.fill.Size.X.Scale then lead=c end
			end
		end
		local kind=lead and w.assets.manifest["planter/"..tostring(lead.title.Text)] or w.assets.manifest["planter/Petal Planter"]
		pot.Image=kind and kind.id or ""
		local summary=lead and (lead.remaining or ""):gsub(" left$","") or ""
		planter.Text=lead and (count.." active"..(summary~="" and "  ·  "..summary or "")) or "No active planters"
		local prefs=api.env.store and api.env.store.prefs
		local cfg=prefs and prefs.boostHelperV1 or {}
		local preset=({"Red","Blue","White"})[cfg.preset or 1] or "Red"
		helper.Text=preset.." hive  ·  "..(cfg.enabled and "Active" or "Off")
	end
	v.refreshName,v.refreshPeriod="Overview",.5
	v.refreshLocal,v.resume=sync,sync
	sync()
end
