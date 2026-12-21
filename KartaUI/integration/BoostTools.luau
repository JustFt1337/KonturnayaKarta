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
local lookup={}
for i,item in items do lookup[item[1]]=i end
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
		{"Macro Hotbar"},{"hotbar","Inline macro controls",false},
		{"spacing","Gap between items (0.1s)",5,2,30},
	} do table.insert(fields,spec) end
	for _,item in items do
		for _,spec in rules(item) do spec.custom=true table.insert(fields,spec) end
	end
end

function Tools.new(env,o,w,h,notify,persist)
	local T={}
	local armed,character,field,selected=false,nil,nil,{}
	local attempts,last,pending={},{},{}
	local cursor,nextUse,busy=1,0,false
	local status,summary,choose,refreshEditor
	local running={}
	local inline={}
	local icons={}
	for _,item in items do
		local asset=w.assets and w.assets.manifest["item/"..item[1]]
		if asset and asset.id then icons[asset.id:match("%d+")]=item[1] end
	end
	local function message(s)
		if status and status.Parent then status.Text=s end
	end
	local function pick()
		if armed then return end
		selected={}
		for _,item in items do if o[item[1]] then table.insert(selected,item[1]) end end
		if summary and summary.Parent then summary.Text="Selected ("..#selected.."/7)  "..table.concat(selected,", ") end
	end
	local slots={}
	local bar=h.hotbar.live
	local halt=w:box(bar,0,0,60,26)
	local function showStop()
		halt.Visible=armed==true
		h.hotbar.surface.Visible=armed==true or w.editingHud==true
	end
	showStop()
	local hint=w:label(bar,"",0,-25,245,23,"Caption","Accent")
	hint.Visible=false
	local untilTime=0
	local function explain(reason)
		hint.Text=reason
		hint.Visible=true
		untilTime=env.clock()+3
	end
	local function settings(k)
		local requested=lookup[k]
		for tab,page in w.pages do
			for index,section in page.sections do
				if section.name=="Boost Helper" then
					if w.minimized then w:Minimize(false) end
					w:Show(tab,index)
					task.defer(function()
						if not w.dead and choose then choose(requested) end
					end)
					return
				end
			end
		end
	end
	local function stop(reason)
		armed,character,field=false,nil,nil
		table.clear(running)
		table.clear(inline)
		if reason then explain(reason) end
		showStop()
		message(reason or "Stopped")
		pick()
	end
	T.stop=stop
	w:Action(halt,"STOP",0,0,60,function() stop() end,false,26)
	local function start(single)
		if armed or busy then return end
		pick()
		if single then selected={single} end
		if not o.enabled or not o.hotbar then stop("Enable Boost Helper and hotbar") return end
		if #selected==0 or #selected>7 then stop("Choose 1–7 items") return end
		if w.dead or w.editingHud or w.gui.Enabled==false then return end
		local c,f=env.manual()
		if not c or not f then stop("Stop Everything + stand in a field") return end
		armed,character,field=true,c,f
		hint.Visible=false
		if single then inline[single]=true end
		attempts,cursor={},1
		for _,k in selected do running[k]=true end
		showStop()
		message("Running in "..f.Name)
	end
	T.start=start
	local function valid()
		if not armed or w.dead or w.gui.Enabled==false or w.editingHud or not o.enabled or not o.hotbar then return false end
		local c,f=env.manual()
		return c==character and f==field
	end
	-- Inline switches affect this session only. The saved batch is independent.
	local function toggle(k)
		if not lookup[k] or w.editingHud or w.dead or not o.enabled or not o.hotbar then return end
		if not armed then start(k) return end
		if not valid() then stop() return end
		if running[k] then
			running[k],inline[k]=nil,nil
			table.remove(selected,table.find(selected,k))
			if #selected==0 then stop() end
		elseif #selected<7 then
			table.insert(selected,k)
			running[k],inline[k]=true,true
		else
			explain("Seven items already active")
		end
	end
	local function custom(k)
		return o[k.."Star"] or o[k.."Bag"]>0
	end
	local function editDelay(k,raw)
		if not lookup[k] or custom(k) then return end
		local rule=rules(items[lookup[k]])[2]
		local value=tonumber(raw:match("^%s*(%d+)%s*[sS]?%s*$"))
		if not value then return end
		value=math.clamp(value,rule[4],rule[5])
		if value==o[rule[1]] then return end
		o[rule[1]]=value
		if persist then persist() end
		if refreshEditor then refreshEditor() end
	end
	local function paint(slot)
		local k=slot.key
		if not k then return end
		local locked=custom(k)
		local on=armed and running[k]==true
		slot.lamp.BackgroundTransparency=on and 0.6 or 0.82
		slot.label.TextColor3=w.colors.Text
		slot.label.Text=on and "ON" or "OFF"
		slot.edit.Visible=not locked
		slot.link.Visible=locked
		slot.custom.Visible=locked
		if not slot.focus then slot.edit.Text=o[k.."Delay"].."s" end
	end
	local function makeSlot(i)
		local p=w:box(bar,0,0,70,28,7,"Panel",0)
		p.Name="MacroSlot"..i
		p.Active=true
		local slot={root=p}
		slot.lamp=w:box(p,2,2,25,24,6,"Accent",0.82)
		slot.label=w:label(p,"OFF",4,5,21,18,"Caption","Text","Center")
		slot.label.TextScaled=true
		local edit=w:label(p,"",29,5,38,18,"Caption","Text","Center",true)
		slot.edit=edit
		edit.TextScaled=true
		edit.ClearTextOnFocus=false
		local link=w:label(p,"Custom",29,6,39,16,"Caption","Accent","Center")
		link.TextScaled=true
		slot.link=w:button(p,28,0,42,28,function() if slot.key then settings(slot.key) end end,6)
		slot.link.Visible=false
		slot.custom=link
		w:button(p,0,0,28,28,function()
			if not slot.key then return end
			toggle(slot.key)
			paint(slot)
		end,6)
		edit.Focused:Connect(function()
			slot.focus=slot.key
			if slot.focus then edit.Text=tostring(o[slot.focus.."Delay"]) end
		end)
		edit.FocusLost:Connect(function()
			local k=slot.focus
			slot.focus=nil
			if k and k==slot.key and o.enabled and o.hotbar and not w.editingHud and not w.dead then
				editDelay(k,edit.Text)
			end
			paint(slot)
		end)
		slots[i]=slot
		return slot
	end
	local function hide(slot)
		slot.key=nil
		if slot.focus then slot.focus=nil slot.edit:ReleaseFocus() end
		slot.root.Visible=false
	end
	local function hideSlots()
		for _,slot in slots do hide(slot) end
	end
	-- Draw in KartaUI above the native OFF control, without changing game instances.
	-- Native ON remains clickable and takes priority over our scheduler.
	local function dock(order)
		local root=env.gameBar and env.gameBar()
		local frames,auto,present={},{},{}
		if root then
			for _,v in root:GetChildren() do
				if v.Name=="ProtoSlot" and v:IsA("GuiObject") and v.AbsoluteSize.X>0 then table.insert(frames,v) end
			end
			table.sort(frames,function(a,b) return a.AbsolutePosition.X<b.AbsolutePosition.X end)
		end
		local panel=h.hotbar
		local layer=panel.frame.Parent
		local first=frames[1]
		local origin=first and root.Visible and layer and layer.AbsolutePosition
		local x,y
		if origin then
			local start=first.AbsolutePosition-origin
			x=math.max(0,math.round(start.X-67))
			y=math.clamp(math.round(start.Y+first.AbsoluteSize.Y+1),0,math.max(0,layer.AbsoluteSize.Y-26))
			if start.X<65 then y=math.max(0,start.Y-28) end
			panel.frame.Position=UDim2.fromOffset(x,y)
		else
			panel.frame.Position=UDim2.fromOffset(panel.x,panel.y)
		end
		for i=1,7 do
			local v=frames[i]
			local k=order[i]
			local slot=slots[i]
			local tile=v and v:FindFirstChild("ProtoTile")
			local stage=tile and tile:FindFirstChild("Stage")
			local icon=stage and stage:FindFirstChild("IconLabel")
			if icon then
				k=icons[icon.Image:match("%d+")]
			elseif env.requireTile then k=nil end
			local holder=tile and tile:FindFirstChild("AutoButton")
			local label=holder and holder:FindFirstChild("AutoButton")
			if label and holder.Visible and k and label.Text:upper():match("AUTO:%s*ON") then auto[k]=true end
			if not origin or not v or not v.Visible or not lookup[k] or auto[k] or w.editingHud then
				if slot then hide(slot) end
				continue
			end
			present[k]=true
			slot=slot or makeSlot(i)
			if slot.key~=k then hide(slot) slot.key=k end
			local pos=v.AbsolutePosition-origin
			local scale=math.min(1.2,v.AbsoluteSize.X/68)
			local top=math.min(pos.Y+v.AbsoluteSize.Y+1,layer.AbsoluteSize.Y-28*scale)
			if not slot.zoom then slot.zoom=Instance.new("UIScale",slot.root) end
			slot.zoom.Scale=scale
			slot.root.Position=UDim2.fromOffset(math.round(pos.X+v.AbsoluteSize.X/2-35*scale)-x,math.round(top)-y)
			slot.root.Visible=true
			paint(slot)
		end
		if not w.editingHud then
			for k in inline do
				if not present[k] then
					stop("Slot changed: "..k)
					break
				end
			end
		end
		return auto
	end
	function T.preview()
		showStop()
		hideSlots()
		dock({})
	end
	local frame
	local function run()
		if hint.Visible and env.clock()>=untilTime then hint.Visible=false end
		if armed and not valid() then stop("Session ended") end
		showStop()

		local now=env.time()
		local counts,times,order,confirmed=env.inventory(selected)
		confirmed=confirmed or {}
		local automatic=dock(order)
		if not armed then return end
		local ready,details={},{}
		local exhausted=true
		local pct=env.percent()
		local active
		for i,k in selected do
			local n=counts[k] or 0
			if (attempts[k] or 0)<o[k.."Limit"] or pending[k] then exhausted=false end
			local used=math.max(times[k] or 0,last[k] or 0)
			local wait=used+o[k.."Delay"]-now
			local request=pending[k]
			if request and (n<request.stock or (confirmed[k] or 0)>request.stamp) then pending[k]=nil end
			local text
			if pending[k] and now-request.time<3 then text="..."
			elseif pending[k] then
				pending[k]=nil
				stop("Unconfirmed: "..k)
				return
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
			table.insert(details,k.." · "..text)
		end
		if armed and summary and summary.Parent then summary.Text=table.concat(details,"   ") end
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
	local eta,rateText
	function T.animate(dt)
		if eta then speed.Text=rateText..string.format("   ~%.1fs to full",math.max(0,eta-dt)) end
	end
	local function overfill()
		eta=nil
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
		if rate>0 and p<100 then eta,rateText=(100-p)/rate,speed.Text T.animate(0) end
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
		if not o.enabled or not o.hotbar then stop() hint.Visible=false end
		hideSlots()
		showStop()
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
			if not ok then hideSlots() stop("No item data") end
			safe(function() if not ok then error(err) end end,"macroError")
		end
	end
	function T.page(parent,y,width,set)
		local col=math.floor((width-8)/2)
		w:Action(parent,"Start macros",0,y,col,function() start() end,true)
		w:Action(parent,"Stop macros",col+8,y,col,function() stop() end)
		status=w:label(parent,armed and "Running in "..field.Name or "Stopped",6,y+40,width-12,30,"Body","Accent")
		local info=w:label(parent,"OFF starts one item. Start macros runs the saved batch. Requires Stop Everything and a field. Ready items are used immediately.",6,y+72,width-12,74,"Description")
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
		refreshEditor=function()
			if name.Parent then change(0) end
		end
		choose=function(item)
			if not name.Parent then return end
			if item then index=item change(0) end
			local outer=parent.Parent
			local anchor=item and name or parent
			outer.CanvasPosition=Vector2.new(0,math.max(0,outer.CanvasPosition.Y+anchor.AbsolutePosition.Y-outer.AbsolutePosition.Y-6))
		end
		change(0)
		return y
	end
	return T
end
return Tools
