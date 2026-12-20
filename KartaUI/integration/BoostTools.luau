-- Manual boost session. Only rules are persisted. Arm state belongs to this window.
local Tools={}
-- Display name, default interval, minimum interval, minimum bag %, attempts per start.
local items={
	{"Stinger",30,1,0,10},{"Gumdrops",2,1,0,100},{"Coconut",5,3,0,30},
	{"Jelly Beans",30,30,0,5},{"Snowflake",5,3,0,20},{"Cloud Vial",60,1,0,3},
	{"Micro-Converter",10,4,98,3},{"Glitter",900,900,0,1},{"Super Smoothie",1200,1200,0,1},
	{"Red Extract",600,600,0,1},{"Blue Extract",600,600,0,1},{"Oil",600,600,0,1},
	{"Enzymes",600,600,0,1},{"Glue",600,600,0,1},{"Tropical Drink",600,600,0,1},
	{"Purple Potion",600,600,0,1},
}
local function rules(item)
	local k=item[1]
	return {
		{k,"Include in macro",false},
		{k.."Delay","Interval (s)",item[2],item[3],math.max(120,item[2]*2)},
		{k.."Keep","Keep in stock",0,0,500},
		{k.."Limit","Attempts per start",item[5],1,500},
		{k.."Bag","Minimum bag (%)",item[4],item[4]>0 and 1 or 0,100},
		{k.."Star","During Scorch only",false},
	}
end
function Tools.settings(fields)
	for _,spec in {
		{"Lineup HUD"},{"lineup","Show Scorch and X-Flame",true},
		{"remaining","Show remaining charges",false},{"lineHint","Show lineup hint",true},
		{"lineWindow","Near ready (charges)",3,0,10},{"lineAlert","Notify when both are close",false},
		{"Overfill Helper"},{"overfill","Show backpack",true},{"bagRate","Fill speed and ETA",true},
		{"bagWindow","Sample window (s)",3,1,10},{"bagWarn","Warning at (%)",90,50,100},
		{"bagAlert","Notify on threshold",true},{"toolDuration","Helper alerts (s)",3,1,10},
		{"Macro Hotbar"},{"hotbar","Show selected items",false},{"stock","Show stock",true},
		{"slotOrder","Follow game slot order",true},{"spacing","Gap between items (0.1s)",5,2,30},
	} do table.insert(fields,spec) end
	for _,item in items do
		for _,spec in rules(item) do spec.custom=true table.insert(fields,spec) end
	end
end

function Tools.new(env,o,w,h,notify)
	local T={}
	local armed,character,field,selected=false,nil,nil,{}
	local attempts,last,pending={},{},{}
	local cursor,nextUse,busy=1,0,false
	local status,summary
	local function message(s)
		if status and status.Parent then status.Text=s end
	end
	local function pick()
		selected={}
		for _,item in items do if o[item[1]] then table.insert(selected,item[1]) end end
		if summary and summary.Parent then summary.Text="Selected ("..#selected.."/7)  "..table.concat(selected,", ") end
	end
	local slots={}
	local bar=h.hotbar.live
	local halt
	local function stop(reason)
		armed,character,field=false,nil,nil
		halt.Text="OFF"
		message(reason or "Stopped")
	end
	T.stop=stop
	halt=w:Action(bar,"OFF",4,14,60,function() stop() end,false,36)
	local function start()
		if armed or busy then return end
		pick()
		if not o.enabled or not o.hotbar then stop("Enable Boost Helper and hotbar") return end
		if #selected==0 or #selected>7 then stop("Choose 1–7 items") return end
		if w.dead or w.editingHud or w.gui.Enabled==false then return end
		local c,f=env.manual()
		if not c or not f then stop("Stop Everything + stand in a field") return end
		armed,character,field=true,c,f
		attempts,cursor={},1
		halt.Text="STOP"
		message("Running in "..f.Name)
	end
	T.start=start
	local function valid()
		if not armed or w.dead or w.gui.Enabled==false or w.editingHud or not o.enabled or not o.hotbar then return false end
		local c,f=env.manual()
		return c==character and f==field
	end
	-- Use the same screen coordinates for both ScreenGuis, including top inset.
	-- The game can rebuild the slot frames after a resize or character change.
	local function dock(order)
		local root=env.gameBar and env.gameBar()
		local frames,auto,rank={},{},{}
		for i,k in order do if type(i)=="number" and k~="nil" then rank[k]=i end end
		if root then
			for _,v in root:GetChildren() do
				if v.Name=="ProtoSlot" and v:IsA("GuiObject") and v.AbsoluteSize.X>0 then table.insert(frames,v) end
			end
			table.sort(frames,function(a,b) return a.AbsolutePosition.X<b.AbsolutePosition.X end)
			for i,v in frames do
				local tile=v:FindFirstChild("ProtoTile")
				local holder=tile and tile:FindFirstChild("AutoButton")
				local label=holder and holder:FindFirstChild("AutoButton")
				if label and holder.Visible and order[i] and label.Text:upper():match("AUTO:%s*ON") then
					auto[order[i]]=true
				end
			end
		end
		local panel=h.hotbar
		local first=frames[1]
		local align=o.slotOrder and first and #frames<=7 and (w.editingHud or #selected>0)
		if align and not w.editingHud then
			for _,k in selected do if not frames[rank[k]] then align=false break end end
		end
		if o.slotOrder then
			table.sort(selected,function(a,b)
				local x,y=rank[a] or 99,rank[b] or 99
				if x==y then return a<b end
				return x<y
			end)
		end
		local layer=panel.frame.Parent
		if first and root.Visible and layer then
			local size=layer.AbsoluteSize
			local pitch=frames[2] and frames[2].AbsolutePosition.X-first.AbsolutePosition.X or 78
			local scale=math.min(size.X/panel.width,size.Y/panel.height,align and pitch/78 or 1)
			if scale>0 then
				local start=first.AbsolutePosition-layer.AbsolutePosition
				local x=align and start.X+first.AbsoluteSize.X/2-109*scale or (size.X-panel.width*scale)/2
				local y=start.Y-panel.height*scale-5
				panel.zoom.Scale=scale
				panel.frame.Position=UDim2.fromOffset(math.clamp(x,0,math.max(0,size.X-panel.width*scale)),math.max(0,y))
			end
		elseif env.gameBar then
			panel.frame.Position=UDim2.fromOffset(panel.x,panel.y)
			panel.zoom.Scale=math.min(1,layer.AbsoluteSize.X/panel.width,layer.AbsoluteSize.Y/panel.height)
		end
		for i,k in selected do
			if slots[i] and not w.editingHud then slots[i].root.Position=UDim2.fromOffset(70+((align and rank[k] or i)-1)*78,0) end
		end
		return auto
	end
	function T.preview()
		if env.gameBar then dock({}) end
	end
	local frame
	local function run()
		if armed and not valid() then stop("Session ended") end
		halt.Text=armed and "STOP" or "OFF"
		if #selected==0 or #selected>7 then dock({}) return end
		local now=env.time()
		local counts,times,order,confirmed=env.inventory(selected)
		confirmed=confirmed or {}
		local automatic=dock(order)
		local ready={}
		local exhausted=true
		local pct=env.percent()
		local active
		for i,k in selected do
			local slot=slots[i]
			if slot.name~=k then
				slot.name=k
				for name,img in slot.images do img.Visible=name==k end
				if not slot.images[k] then
					local root=w:box(slot.root,21,4,36,36)
					slot.images[k]=root
					w:Thumbnail(root,"item/"..k,0,0,36,k:sub(1,2))
					w:Tooltip(root,k)
				end
			end
			local n=counts[k] or 0
			if (attempts[k] or 0)<o[k.."Limit"] or pending[k] then exhausted=false end
			local used=math.max(times[k] or 0,last[k] or 0)
			local wait=used+o[k.."Delay"]-now
			local request=pending[k]
			if request and (n<request.stock or (confirmed[k] or 0)>request.stamp) then pending[k]=nil end
			local text
			if pending[k] and now-request.time<3 then text="..."
			elseif pending[k] then
				if armed then stop("Unconfirmed: "..k) end
				pending[k]=nil
				text="Check"
			elseif automatic[k] then text="Auto"
			elseif n<=o[k.."Keep"] then text="Keep"
			elseif armed and (attempts[k] or 0)>=o[k.."Limit"] then text="Limit"
			elseif wait>0 then text=math.ceil(wait).."s"
			elseif o[k.."Bag"]>0 and (not pct or pct<o[k.."Bag"]) then text="Bag"
			else
				if o[k.."Star"] and active==nil then active=(frame or env.analytics.read(true)).active==true end
				if o[k.."Star"] and not active then text="Star"
				else text="Ready" ready[i]=true end
			end
			slot.timer.Text=text
			slot.badge.Visible=o.stock
			slot.count.Text=o.stock and tostring(n) or ""
		end
		if armed and exhausted then stop("Attempt limits reached") end
		if not armed or now<nextUse then return end
		for offset=0,#selected-1 do
			local i=(cursor+offset-1)%#selected+1
			if not ready[i] then continue end
			local k=selected[i]
			if not valid() then stop() return end
			cursor=i%#selected+1
			nextUse=now+o.spacing/10
			last[k]=now
			attempts[k]=(attempts[k] or 0)+1
			pending[k]={time=now,stock=counts[k],stamp=confirmed[k] or 0}
			if not env.use(k) then stop("Failed: "..k) end
			break
		end
	end

	local charges={}
	for i,row in {{"Scorch","5101327864"},{"X-Flame","2594637519"}} do
		local y=5+(i-1)*32
		local img=w:box(h.lineup.live,12,y,28,28,nil,nil,nil,"ImageLabel")
		img.Image="rbxassetid://"..row[2]
		w:label(h.lineup.live,row[1],47,y,90,28,"Body","Text")
		charges[i]=w:label(h.lineup.live,"—",135,y,70,28,"Body","Accent","Right")
	end
	local hint=w:label(h.lineup.live,"",10,67,200,26,"Caption","Text","Center")
	local near=false
	local function lineup()
		local c=frame and frame.counters or env.charges()
		local a,b=c.scorch,c.x
		local function display(n,max)
			if not n then return "—" end
			return o.remaining and tostring(max-n).." left" or n.."/"..max
		end
		charges[1].Text,charges[2].Text=display(a,30),display(b,25)
		local both=a and b and math.max(30-a,25-b)<=o.lineWindow
		local text="Waiting for counters"
		if a and b then
			if both then text="Both near ready"
			elseif 30-a==25-b then text="Equal charges left"
			else text=(30-a<25-b and "Scorch" or "X-Flame").." closer by "..math.abs(5-a+b) end
		end
		hint.Text=o.lineHint and text or ""
		if both and not near and o.lineAlert then notify("lineAlert",text,charges[1].Text.."  ·  "..charges[2].Text) end
		if a and b then near=both end
	end
	local bag=h.bag.live
	local percent=w:label(bag,"—",105,3,100,28,"Body","Accent","Right")
	local title=w:label(bag,"Backpack",12,3,100,28,"Body","Text")
	w:box(bag,12,32,196,6,3,"Inactive")
	local fill=w:box(bag,12,32,0,6,3,"Accent")
	local speed=w:label(bag,"",12,39,196,24,"Caption","Text")
	local history,high,capacity={},false,nil
	local function overfill()
		local p,cap=env.percent()
		local t=env.clock()
		local prev=history[#history]
		if not p or capacity~=cap or prev and (p<prev.p or t-prev.t>1) then table.clear(history) end
		capacity=cap
		fill.Size=UDim2.fromOffset(math.round(196*math.clamp(p or 0,0,100)/100),6)
		percent.Text=p and string.format("%.1f%%",p) or "—"
		title.Text=p and p>=100 and "FULL" or p and p>=o.bagWarn and "Near full" or "Backpack"
		speed.Text=""
		if not p then high=false return end
		if p>=o.bagWarn and not high then
			high=true
			if o.bagAlert then notify("bagAlert",title.Text,percent.Text.."  ·  Backpack") end
		elseif p<o.bagWarn-3 then high=false end
		if not o.bagRate then table.clear(history) return end
		table.insert(history,{p=p,t=t})
		while #history>1 and (#history>55 or t-history[1].t>o.bagWindow) do table.remove(history,1) end
		local dt=t-history[1].t
		if dt<0.4 then return end
		local rate=(p-history[1].p)/dt
		speed.Text=string.format("+%.1f%%/s",rate)
		if rate>0 and p<100 then speed.Text..=string.format("   ~%.1fs to full",(100-p)/rate) end
	end
	local empty=w:label(bar,"",73,3,375,42,"Caption","Text")
	for i=1,7 do
		local p=w:box(bar,70+(i-1)*78,0,78,64)
		local badge=w:box(p,47,1,30,17,8,"Panel",0.04)
		badge.ZIndex=3
		local count=w:label(badge,"",1,0,28,17,"Caption","Text","Center")
		count.TextScaled=true
		slots[i]={root=p,images={},timer=w:label(p,"",1,39,76,23,"Caption","Accent","Center"),count=count,badge=badge}
	end
	function T.sync()
		pick()
		h.lineup:SetVisible(o.enabled and o.lineup)
		h.bag:SetVisible(o.enabled and o.overfill)
		h.hotbar:SetVisible(o.enabled and o.hotbar)
		if not (o.enabled and o.notifications and o.lineup and o.lineAlert) then h.lineAlert:SetVisible(false) end
		if not (o.enabled and o.notifications and o.overfill and o.bagAlert) then h.bagAlert:SetVisible(false) end
		if not o.enabled or not o.overfill then history,high={},false end
		if not o.enabled or not o.lineup then near=false end
		if not o.enabled or not o.hotbar then stop() end
		local ok=#selected>0 and #selected<=7
		empty.Text=ok and "" or "Choose 1–7 items in Boost Helper"
		for i,slot in slots do slot.root.Visible=ok and i<=#selected end
		halt.Text=armed and "STOP" or "OFF"
	end
	function T.tick(safe,sample)
		frame=sample
		if o.lineup then safe(lineup,"lineError") end
		if o.overfill then safe(overfill,"bagError") end
		if w.editingHud then
			if armed then stop() end
			safe(T.preview,"dockError")
		elseif o.hotbar and not busy then
			busy=true
			local ok,err=pcall(run)
			busy=false
			if not ok then stop("No item data") end
			safe(function() if not ok then error(err) end end,"macroError")
		end
	end
	function T.page(parent,y,width,set)
		local col=math.floor((width-8)/2)
		w:Action(parent,"Start macros",0,y,col,start,true)
		w:Action(parent,"Stop macros",col+8,y,col,function() stop() end)
		status=w:label(parent,armed and "Running in "..field.Name or "Stopped",6,y+40,width-12,30,"Body","Accent")
		local info=w:label(parent,"Choose 1–7 items. Start in a field with Stop Everything on. Ready items are used immediately. Editing settings stops macros.",6,y+72,width-12,74,"Description")
		info.TextWrapped=true
		summary=w:label(parent,"",6,y+148,width-12,58,"Caption","Text")
		summary.TextWrapped=true
		pick()
		y+=212
		local index,refresh=1,{}
		local name=w:label(parent,"",55,y,width-110,38,"Body","Accent","Center")
		local function change(step)
			index=(index+step-1)%#items+1
			name.Text=index.." / "..#items.."   "..items[index][1]
			for _,fn in refresh do fn() end
		end
		w:Action(parent,"<",0,y,50,function() change(-1) end)
		w:Action(parent,">",width-50,y,50,function() change(1) end)
		y+=46
		for i,spec in rules(items[1]) do
			local range=spec[4]
			local p=w:glass(parent,0,y,width,range and 76 or 48,12,"Panel","Panel",0.14)
			w:label(p,spec[2],12,0,width-85,range and 38 or 48,"Description","Text")
			local function current() return rules(items[index])[i] end
			if range then
				local label=w:label(p,"",width-72,0,60,38,"Body","Accent","Right")
				local function get()
					local r=current()
					local v=o[r[1]]
					label.Text=tostring(v)
					return (v-r[4])/(r[5]-r[4])
				end
				local render=w:Slider(p,20,52,width-40,0,1,0.0001,get,function(t)
					local r=current()
					set(r[1],math.round(r[4]+t*(r[5]-r[4])))
				end)
				refresh[i]=function() render(get()) end
			else
				local function get() return o[current()[1]] end
				local render=w:Toggle(p,width-62,11,get,function(v) set(current()[1],v) end)
				refresh[i]=function() render(get(),"initial") end
			end
			y+=range and 82 or 54
		end
		change(0)
		return y
	end
	return T
end
return Tools
