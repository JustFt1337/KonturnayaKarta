-- Manual boost session. Only rules are persisted. Arm state belongs to this window.
local Tools={}
-- Display name, default interval, minimum interval, minimum bag %, uses per start.
local items={
	{"Stinger",30,1,0,10},{"Gumdrops",2,1,0,100},{"Coconut",5,3,0,30},
	{"Jelly Beans",30,30,0,5},{"Snowflake",5,3,0,20},{"Cloud Vial",60,1,0,3},
	{"Micro-Converter",10,4,98,3},{"Glitter",900,900,0,1},{"Super Smoothie",1200,1200,0,1},
	{"Red Extract",600,600,0,1},{"Blue Extract",600,600,0,1},{"Oil",600,600,0,1},
	{"Enzymes",600,600,0,1},{"Glue",600,600,0,1},{"Tropical Drink",600,600,0,1},
	{"Purple Potion",600,600,0,1},
}
local needsField={["Jelly Beans"]=true,["Cloud Vial"]=true,Glitter=true}
Tools.needsField=needsField
local lookup={}
for i,item in items do lookup[item[1]]=i end
local function rules(item)
	local k=item[1]
	return {
		{k.."Delay","Interval (s)",item[2],item[3],math.max(120,item[2]*2)},
		{k.."Limit","Use up to",item[5],1,1000000000},
		{k.."Bag","Minimum bag (%)",item[4],item[4]>0 and 1 or 0,100},
		{k.."Field","Only in a field",needsField[k]==true},
		{k.."Star","Scorching Star",false},
		{k.."Pop","Pop Star",false},
		{k.."Gummy","Gummy Star",false},
		{k.."Saw","Star Saw starts",false},
		{k.."Guiding","Guiding Star starts",false},
		{k.."Shower","Star Shower starts",false},
	}
end
-- Only display abilities represented by an equipped passive tile.
local passives={
	{"Scorch","5101327864",30},{"Pop Star","5101169717",30},{"Gummy Star","5101328118"},
	{"Star Saw","5101566678",3},{"Guiding Star","5101690723",250},{"Star Shower","5101364168",40},
	{"X-Flame","2594637519",25},{"Diamond Drain","2594637000",30},{"Gummy Morph","2594638214"},
	{"Coconut Combo","17354253598",20},
}
local lookupPassive={}
for _,d in passives do lookupPassive[d[2]]=d end
local function observe(result,tile,bg,icon)
	local spec=icon and lookupPassive[icon.Image:match("%d+")]
	if not spec or not tile.Visible or not bg.Visible or not icon.Visible then return end
	local label=bg:FindFirstChild("Text")
	local raw=label and label.Visible and label.Text:match("^%s*(.-)%s*$") or ""
	local cd=icon.ImageTransparency>=0.5 or raw:find("[smh:]")
	local count=not cd and tonumber(raw:match("^[xX]?(%d+)$") or raw:match("^(%d+)/%d+$"))
	local seconds=cd and tonumber(raw:match("^(%d+)s$"))
	if seconds and seconds>=60 then raw=string.format("%d:%02d",math.floor(seconds/60),seconds%60) end
	result[spec[1]]={raw=raw,count=count,cooldown=cd and true or false}
end
function Tools.passiveTiles(screen,primary)
	local result={}
	if not screen then return result end
	for _,grid in (primary and primary.Parent and {primary} or screen:GetChildren()) do
		if grid.Name~="TileGrid" then continue end
		for _,tile in grid:GetChildren() do
			local bg=tile:FindFirstChild("BG")
			local icon=bg and bg:FindFirstChild("Icon")
			if icon then observe(result,tile,bg,icon) end
		end
	end
	return result
end
Tools.items=items
function Tools.settings(fields)
	for _,spec in {
		{"Lineup HUD"},{"lineup","Show passives",true},
		{"remaining","Charges left",false},{"lineHint","Show lineup hint",true},
		{"lineWindow","Near ready (charges)",3,0,10},{"lineAlert","Both nearly ready",false},
		{"Equipped passives"},{"Overfill Helper"},{"overfill","Show backpack",true},{"bagRate","Fill speed and ETA",true},
		{"bagWindow","Average fill over (s)",3,1,10},{"bagWarn","Warning at (%)",90,50,100},
		{"bagAlert","Notify on threshold",true},{"toolDuration","Bag & lineup alerts (s)",3,1,10},
		{"Macro Hotbar"},{"autoSaw","Auto Star Saw",false,custom=true},{"hotbar","Inline macro controls",false},
	} do table.insert(fields,spec) end
	for _,d in passives do table.insert(fields,{"passive"..d[1],d[1],true,custom=true}) end
	for _,item in items do
		for _,spec in rules(item) do spec.custom=true table.insert(fields,spec) end
	end
end

function Tools.new(env,o,w,h,notify,persist)
	local T={}
	local armed,character,field,selected=false,nil,nil,{}
	local sent,last,pending={},{},{}
	local busy,revision=false,0
	local choose,refreshEditor,refreshRun
	local running={}
	local inline={}
	local icons={}
	for _,item in items do
		local asset=w.assets and w.assets.manifest["item/"..item[1]]
		if asset and asset.id then icons[asset.id:match("%d+")]=item[1] end
	end
	local slots={}
	local bar=h.hotbar.live
	local halt=w:box(bar,0,0,60,26)
	local function showStop()
		halt.Visible=armed==true
		h.hotbar.surface.Visible=armed==true or w.editingHud==true
	end
	showStop()
	local function explain(reason)
		if w.Notify then w:Notify("Boost Helper",reason) end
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
		revision+=1
		armed,character,field=false,nil,nil
		table.clear(running)
		table.clear(inline)
		if reason then explain(reason) end
		showStop()
		table.clear(selected)
		if refreshRun then refreshRun() end
	end
	T.stop=stop
	w:Action(halt,"STOP",0,0,60,function() stop() end,false,26)
	local function valid()
		if not armed or w.dead or w.gui.Enabled==false or w.editingHud or not o.enabled or not o.hotbar then return false end
		local c,f=env.manual()
		field=f
		return c==character
	end
	local budgets,previousCD={},{}
	local function onStart(k)
		return o[k.."Saw"] or o[k.."Guiding"] or o[k.."Shower"]
	end
	function T.stock(k)
		if not env.inventory then return 0 end
		local ok,counts=pcall(env.inventory,{k})
		return ok and counts and math.max(0,math.floor(tonumber(counts[k]) or 0)) or 0
	end
	local function toggle(k,fromSlot)
		local ticket=revision
		if not lookup[k] or w.editingHud or w.dead or w.gui.Enabled==false then return end
		if not o.enabled or not o.hotbar then explain("Enable Boost Helper and Macro hotbar first.") return end
		if armed and not valid() then stop() return end
		if not running[k] then
			local stock=T.stock(k)
			if ticket~=revision or w.dead or w.gui.Enabled==false or w.editingHud or not o.hotbar or not o.enabled then return end
			if stock==0 then explain(k.." is out of stock.") return end
			budgets[k]=math.min(stock,o[k.."Limit"])
		end
		if not armed then
			local c,f=env.manual()
			if ticket~=revision or w.dead or w.gui.Enabled==false or w.editingHud or not o.hotbar or not o.enabled then return end
			if not c then explain("Enable Stop Everything and finish other activities first.") return end
			armed,character,field=true,c,f
			table.clear(previousCD)
		end
		revision+=1
		if running[k] then
			running[k],inline[k]=nil,nil
			table.remove(selected,table.find(selected,k))
			if #selected==0 then stop() return end
		elseif #selected<7 then
			-- Keep the confirmation barrier on a quick restart, but don't
			-- fail a new session for an expired request from a previous one.
			if pending[k] and env.time()-pending[k].time>=3 then pending[k]=nil end
			table.insert(selected,k)
			running[k],inline[k],sent[k]=true,fromSlot,nil
		else
			explain("Seven items already active")
		end
		showStop()
		if refreshRun then refreshRun() end
	end
	function T.switch(parent,width,k,paint)
		-- A rejected request must leave the switch off. The scheduler, hotbar
		-- and Stop all can each change this value without a click in the editor.
		local function active() return running[k]==true end
		local render=w:Toggle(parent,width-54,8,active,function(value)
			if value~=active() then toggle(k) end
		end,true)
		refreshRun=function()
			if not parent.Parent then refreshRun=nil return end
			if render then render(active()) end
			paint()
		end
	end
	function T.running(k) return running[k]==true end
	T.toggle=toggle
	local function fieldOnly(k) return needsField[k] or o[k.."Field"] end
	local function custom(k)
		return onStart(k) or k=="Stinger" and o.autoSaw or o[k.."Star"] or o[k.."Pop"] or o[k.."Gummy"] or o[k.."Bag"]>0
	end
	local function editDelay(k,raw)
		if not lookup[k] or custom(k) then return end
		local rule=rules(items[lookup[k]])[1]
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
		local waiting=running[k] and fieldOnly(k) and not field
		local locked=waiting or custom(k)
		slot.custom.Text=waiting and "Field" or "Custom"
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
			toggle(slot.key,true)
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
			panel.slotPosition=UDim2.fromOffset(x,y)
			panel.frame.Position=panel.slotPosition
		else
			panel.slotPosition=nil
			panel.frame.Position=UDim2.fromOffset(panel.x,panel.y)
		end
		for i=1,7 do
			local v=frames[i]
			local k=order[i]
			local slot=slots[i]
			local tile=v and v:FindFirstChild("ProtoTile")
			local stage=tile and tile:FindFirstChild("Stage")
			local icon=stage and stage:FindFirstChild("IconLabel")
			local listed=k
			if icon then
				k=icons[icon.Image:match("%d+")]
			elseif env.requireTile then k=nil end
			local holder=tile and tile:FindFirstChild("AutoButton")
			local label=holder and holder:FindFirstChild("AutoButton")
			if label and holder.Visible and label.Text:upper():match("AUTO:%s*ON") then
				if k then auto[k]=true end
				if lookup[listed] then auto[listed]=true end
			end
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
	local readEquipped
	local refreshStock,lastStock
	local function run()
		local ticket=revision
		if armed and not valid() then stop("Manual control ended. Macros stopped.") end
		showStop()

		local now=env.time()
		if not armed and env.requireTile then dock({}) return end
		local counts,times,order,confirmed=env.inventory(selected)
		if ticket~=revision or w.dead then return end
		if not counts then if armed then stop("Inventory unavailable") end return end
		confirmed=confirmed or {}
		local automatic=dock(order)
		if not armed then return end
		local ready={}
		local finished={}
		local pct=env.percent()
		local active,pop,gummy
		local fired={}
		for _,k in selected do
			if not onStart(k) then continue end
			local tiles=readEquipped()
			for i,key in {"Saw","Guiding","Shower"} do
				local tile=tiles[passives[i+3][1]]
				fired[key]=tile and tile.cooldown and previousCD[key]==false
				previousCD[key]=if tile then tile.cooldown else nil
			end
			break
		end
		for _,k in selected do
			local n=counts[k] or 0
			local cap=math.min(budgets[k],o[k.."Limit"])
			local used=math.max(times[k] or 0,last[k] or 0)
			local saw=k=="Stinger" and o.autoSaw
			local wait=used+(saw and 10 or o[k.."Delay"])-now
			local request=pending[k]
			if request and (n<request.stock or (confirmed[k] or 0)>request.stamp) then pending[k]=nil end
			if pending[k] then
				if now-request.time<3 then continue end
				pending[k]=nil
				stop("Use not confirmed for "..k)
				return
			end
			if n<=0 or (sent[k] or 0)>=cap then
				table.insert(finished,k)
				continue
			end
			if automatic[k] or wait>0 then continue end
			if fieldOnly(k) and not field then continue end
			if o[k.."Bag"]>0 and (not pct or pct<o[k.."Bag"]) then continue end
			if saw then
				local tile=readEquipped()["Star Saw"]
				if not tile or tile.cooldown then continue end
			end
			if saw or onStart(k) or o[k.."Star"] or o[k.."Pop"] or o[k.."Gummy"] then
				if active==nil then
					active=(frame or env.analytics.read(true)).active==true
					if env.otherStars then pop,gummy=env.otherStars() end
				end
				local triggered=o[k.."Saw"] and fired.Saw or o[k.."Guiding"] and fired.Guiding or o[k.."Shower"] and fired.Shower
				local anyStar=saw and not (onStart(k) or o[k.."Star"] or o[k.."Pop"] or o[k.."Gummy"])
				if not (triggered or anyStar and (active or pop or gummy) or o[k.."Star"] and active or o[k.."Pop"] and pop or o[k.."Gummy"] and gummy) then continue end
			end
			table.insert(ready,k)
		end
		for _,k in finished do
			running[k],inline[k]=nil,nil
			table.remove(selected,table.find(selected,k))
		end
		if #selected==0 then stop() return end
		if #finished>0 and refreshRun then refreshRun() end
		for _,k in ready do
			if ticket~=revision then return end
			if not valid() then stop() return end
			if not running[k] or fieldOnly(k) and not field then continue end
			last[k]=now
			sent[k]=(sent[k] or 0)+1
			pending[k]={time=now,stock=counts[k],stamp=confirmed[k] or 0}
			if not env.use(k) then if ticket==revision then stop("Failed: "..k) end return end
		end
	end

	local equipped,refreshSelector={}
	local sampled={}
	function T.beginPassives()
		table.clear(sampled)
		return function(tile,bg,icon) observe(sampled,tile,bg,icon) end
	end
	readEquipped=function()
		if frame and frame.passiveSample and next(sampled) then return sampled end
		if env.screen then
			local grid=env.passiveGrid and env.passiveGrid()
			local screen=env.screen()
			local found=Tools.passiveTiles(screen,grid)
			if grid and not next(found) then return Tools.passiveTiles(screen) end
			return found
		end
		local c=frame and frame.counters or env.charges()
		local out={}
		if c.scorch then out.Scorch={count=c.scorch} end
		if c.x then out["X-Flame"]={count=c.x} end
		return out
	end
	function T.hasSaw() return readEquipped()["Star Saw"]~=nil end
	function T.stars()
		local available=readEquipped()
		local result={}
		for i,suffix in {"Star","Pop","Gummy","Saw","Guiding","Shower"} do
			local d=passives[i]
			if available[d[1]] then table.insert(result,{suffix,d[2]}) end
		end
		return result
	end
	function T.selector(parent,width,set,resize)
		local buttons={}
		local empty=w:label(parent,"Waiting for passive icons",6,0,width-12,32,"Caption")
		refreshSelector=function()
			if not parent.Parent then refreshSelector=nil return end
			local n=0
			for i,d in passives do
				local name=d[1]
				local key="passive"..name
				local button=buttons[i]
				if equipped[name] then
					if not button then
						local size=width
						local holder=w:box(parent,0,0,size,38)
						local face=w:box(holder,0,0,size,38,9,"Surface",0.25)
						local icon=w:box(face,7,5,28,28,nil,nil,nil,"ImageLabel")
						icon.Image="rbxassetid://"..d[2]
						local label=w:label(face,name,43,0,size-68,38,"Description","Text")
						label.TextTruncate=Enum.TextTruncate.AtEnd
						if size<154 and w.Tooltip then w:Tooltip(face,name) end
						local dot=w:box(face,size-19,15,8,8,4,"Accent")
						w:button(face,0,0,size,38,function()
							if readEquipped()[name] then set(key,not o[key]) refreshSelector() end
						end,9)
						button={holder=holder,dot=dot}
						buttons[i]=button
					end
					button.holder.Position=UDim2.fromOffset(0,n*43)
					button.dot.Visible=o[key]
					n+=1
				end
				if button then button.holder.Visible=equipped[name]~=nil end
			end
			empty.Visible=n==0
			resize(math.max(n,1)*43)
		end
		equipped=readEquipped()
		refreshSelector()
	end
	local rows={}
	local lineHint=w:label(h.lineup.live,"",10,67,200,26,"Caption","Text","Center")
	local near=false
	local signature
	local function lineup()
		equipped=readEquipped()
		local n,keys=0,""
		local a,b
		for i,d in passives do
			local name,id,cap=table.unpack(d)
			local v=equipped[name]
			if v then keys..="/"..i end
			if not v or not o["passive"..name] then continue end
			n+=1
			local row=rows[n]
			if not row then
				local root=w:box(h.lineup.live,0,5+(n-1)*32,220,28)
				row={root=root,img=w:box(root,12,0,28,28,nil,nil,nil,"ImageLabel"),
					name=w:label(root,"",47,0,114,28,"Body","Text"),
					value=w:label(root,"",148,0,62,28,"Body","Accent","Right")}
				rows[n]=row
			end
			row.root.Visible=true
			row.img.Image="rbxassetid://"..id
			row.name.Text=name
			local count=v.count
			if name=="Scorch" then a=count elseif name=="X-Flame" then b=count end
			local value=v.raw or ""
			if count and cap then value=o.remaining and tostring(math.max(0,cap-count)).." left" or count.."/"..cap end
			row.value.Text=value~="" and value or (v.cooldown and "CD" or "Ready")
		end
		for i=n+1,#rows do rows[i].root.Visible=false end
		if keys~=signature then signature=keys if refreshSelector then refreshSelector() end end
		if not o.lineup or w.editingHud then return end
		local both=a and b and math.max(30-a,25-b)<=o.lineWindow
		local text=""
		if a and b then
			if both then text="Both near ready"
			elseif 30-a==25-b then text="Equal charges left"
			else text=(30-a<25-b and "Scorch" or "X-Flame").." closer by "..math.abs(5-a+b) end
		end
		lineHint.Text=o.lineHint and text or ""
		lineHint.Position=UDim2.fromOffset(10,4+n*32)
		local height=math.max(42,10+n*32+(lineHint.Text~="" and 24 or 0))
		if n>0 and h.lineup.height~=height then
			h.lineup:SetHeight(height)
			h.lineup:SetPreviewRows(n)
			if h.bag.visible then h.bag:SetVisible(true) end
		end
		if h.lineup.visible~=(n>0) then h.lineup:SetVisible(n>0) end
		if both and not near and o.lineAlert then notify("lineAlert",text,a.."/30  ·  "..b.."/25") end
		near=both or false
	end
	local bag=h.bag.live
	local percent=w:label(bag,"—",105,3,100,28,"Body","Accent","Right")
	local title=w:label(bag,"Backpack",12,3,100,28,"Body","Text")
	w:box(bag,12,32,196,6,3,"Inactive")
	local fill=w:box(bag,12,32,0,6,3,"White")
	if w.gradient then w:gradient(fill,"Accent","Secondary") end
	local pixels
	local speed=w:label(bag,"",12,39,196,24,"Caption","Text")
	local history,high,capacity={},false,nil
	local eta,rateText
	function T.animate(dt)
		if eta then
			local left=math.max(0,eta-dt)
			local time=left>=60 and string.format("%d:%02d",math.floor(left/60),math.floor(left%60)) or string.format("%.1fs",left)
			speed.Text=rateText.."   ~"..time.." to full"
		end
	end
	local function overfill()
		eta=nil
		local p,cap=env.percent()
		local t=env.clock()
		local prev=history[#history]
		if not p or capacity~=cap or prev and (p<prev.p or t-prev.t>1) then table.clear(history) end
		capacity=cap
		local target=math.round(196*math.clamp(p or 0,0,100)/100)
		if target~=pixels then
			w:animate(fill,{Size=UDim2.fromOffset(target,6)},pixels and not w.editingHud and "Fast" or 0)
			pixels=target
		end
		percent.Text=p and p>0 and (p<0.1 and "<0.1%" or string.format("%.1f%%",p)) or ""
		title.Text=p and p>=100 and "FULL" or p and p>=o.bagWarn and "Near full" or "Backpack"
		speed.Text=o.bagRate and p and p<100 and "Waiting for boost" or ""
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
		if rate<0.05 or p>=100 or (100-p)/rate>3600 then return end
		speed.Text=string.format("+%.1f%%/s",rate)
		if rate>0 and p<100 then eta,rateText=(100-p)/rate,speed.Text T.animate(0) end
	end
	function T.sync()
		h.lineup:SetVisible(o.enabled and o.lineup)
		h.bag:SetVisible(o.enabled and o.overfill)
		h.hotbar:SetVisible(o.enabled and o.hotbar)
		if not (o.enabled and o.notifications and o.lineup and o.lineAlert) then h.lineAlert:SetVisible(false) end
		if not (o.enabled and o.notifications and o.overfill and o.bagAlert) then h.bagAlert:SetVisible(false) end
		if not o.enabled or not o.overfill then history,high={},false end
		if not o.enabled or not o.lineup then near=false end
		if not o.enabled or not o.hotbar then stop() hideSlots() end
		showStop()
	end
	function T.tick(safe,sample)
		frame=sample
		if refreshStock and (not lastStock or env.clock()-lastStock>=1) then
			lastStock=env.clock()
			safe(refreshStock,"stockError")
			if w.dead or not o.enabled then return end
		end
		if o.lineup or refreshSelector then safe(lineup,"lineError") end
		if o.overfill then safe(overfill,"bagError") end
		if w.editingHud then
			if armed then stop() end
			safe(T.preview,"dockError")
		elseif o.hotbar and not busy then
			busy=true
			local ok,err=pcall(run)
			busy=false
			if not ok then hideSlots() if armed then stop("No item data") end end
			safe(function() if not ok then error(err) end end,"macroError")
		end
	end
	function T.navigate(fn) choose=fn end
	function T.watchStock(parent,refresh)
		refreshStock=function()
			if not parent.Parent then refreshStock=nil return end
			if not w.minimized then refresh() end
		end
	end
	function T.editing(parent,refresh)
		refreshEditor=function()
			if parent.Parent and refresh then refresh() end
		end
	end
	return T
end
return Tools
