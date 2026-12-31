-- Passive client observations only. No movement, collection or item use.
local smile="5877939956"
local bears={"1472425802","1472580249","1472532912","2032949183","1472491940","1489734171","1837410537"}
local tokens={
	[smile]="Smiley",["8173559749"]="Target Practice",["2000457501"]="Inspire",
	["1472256444"]="Baby Love",["1629547638"]="Link",["1442859163"]="Red Boost",
	["1629649299"]="Focus",["253828517"]="Melody",["4519549299"]="Inferno",
}
for _,id in bears do tokens[id]="Bear Morph" end
local buffs={
	{"Precision","8172818074",60,10,"Super-crit chance"},
	{"Precise Mark","8173559749",nil,3,"Crit + super-crit chance"},
	{"Red Boost","1442859163",15,10,"Red pollen"},
	{"Red Petal","79506050397237",10,100,"Red pollen · preservation","f92222"},
	{"Pink Petal","79506050397237",10,100,"Bee gather · preservation","ff82c9"},
	{"Field Corruption",smile,nil,1000,"Dupe pollen + conversion"},
	{"Dark Heat","4097473201",nil,100,"Super-crit power · red IC","e30000"},
	{"Flame Heat","4097473201",nil,nil,"Red pollen · conversion","fadb09"},
	{"Focus","1629649299",20,nil,"Critical chance"},
	{"Baby Love","1472256444",30,nil,"×2 pollen · +50% luck"},
	{"Inspire","2000457501",5,50,"Pollen bonus"},
	{"Bear Morph",bears[1],nil,nil,"Morph · pollen bonus"},
	{"Honey Mark","2499514197",nil,3,"Links + production rate"},
	{"Coconut Combo","17362698291",30,nil,"Instant conversion"},
	{"Haste","65867881",20,nil,"Movement speed"},
	{"Melody","253828517",30,nil,"Critical power"},
}
local byName={}
for _,d in buffs do byName[d[1]]=d end
local function asset(value)
	return tostring(value or ""):match("%d+")
end
local function positive(v)
	local n=tonumber(v)
	if n and n>0 and n<math.huge then return n end
end
local function isSmile(source)
	local s=tostring(source):lower():gsub("%s+","")
	return s=="smiletoken" or s=="smiley" or s=="smileytoken"
end
local Extra={buffs=buffs,tokenIds={}}
-- Both the HUD and an opted-in account observer use this same event decoder.
-- Only numeric credits and their classification leave the callback.
local function sourceKind(s): number
	local key=tostring(s):lower():gsub("%s+","")
	if key=="gummystar" or key=="gummystartoken" then return 2 end
	if key=="honeytoken" or key=="honeytokens" then return 1 end
	return 0
end
function Extra.honeyReceivers(smileCredit,gummyCredit,packages)
	local function credit(value,source,visible,isAlert)
		local amount=positive(value)
		if not amount then return end
		if isSmile(source) or isSmile(visible) then
			if smileCredit then smileCredit(amount,isAlert) end
		elseif gummyCredit then
			local actual,display=sourceKind(source),sourceKind(visible)
			local tag=if actual>display then actual else display
			if tag>0 then gummyCredit(amount,tag==2) end
		end
	end
	local function pack(p)
		if type(p)=="table" and (p.Category or p.C)=="Honey" then
			credit(p.Amount or p.A,p.Source or p.S,p.VisibleSource or p.V,false)
		end
	end
	local function receive(action,p)
		if action=="Give" then pack(p)
		elseif action=="GiveBatch" and type(p)=="table" then
			for _,entry in ipairs(p) do pack(entry) end
		end
	end
	local function alert(label)
		if not label:IsA("TextLabel") then return end
		local s=label.Text:gsub("<[^>]*>","")
		local amount,source=s:match("^%s*%+([%d, ]+)%s+Honey%s+%(from ([^%)]+)%)%s*$")
		if amount and (isSmile(source) or not packages()) then credit((amount:gsub("[, ]","")),source,nil,true) end
	end
	return receive,alert
end
for id,name in tokens do Extra.tokenIds[name]=id end
Extra.tokenIds["Bear Morph"]=bears[1]
-- Buffs and BeeAbilityDefs. Use the live tile when available.
local tileColors={
	Precision="8f4eb4",["Precise Mark"]="e7e7e7",["Red Boost"]="90ff8e",["Red Petal"]="fc9191",
	["Pink Petal"]="ffc1e4",["Field Corruption"]="000000",["Dark Heat"]="8f4eb4",["Flame Heat"]="e81a06",
	Focus="28ff09",["Baby Love"]="8de4f3",Inspire="5f4c62",["Bear Morph"]="f8f6ff",
	["Honey Mark"]="3d713b",["Coconut Combo"]="88633e",Haste="f0f0f0",Melody="f0f0f0",
}
function Extra.cropBear(img,size)
	img.Position=UDim2.fromOffset(0,0)
	img.Size=UDim2.fromOffset(size,size)
	img.ScaleType=Enum.ScaleType.Crop
	local corner=Instance.new("UICorner")
	corner.CornerRadius=UDim.new(0,5)
	corner.Parent=img
end
function Extra.tileStyle(name,id)
	local d=byName[name]
	if name=="Inspire" then return Color3.fromHex(tileColors.Inspire),Color3.fromHex("fcfd0a") end
	local color=name=="Bear Morph" and id=="1837410537" and "f281ff" or tileColors[name]
	local dark=name=="Precision" or name=="Focus" or name=="Melody"
	return Color3.fromHex(color),Color3.fromHex(d[6] or (dark and "141414" or name=="Field Corruption" and "ff00ff" or "ffffff"))
end

local coreCount=#buffs
local groups,extraTokens,byIcon={},{},{}
local function extend(catalog,palette,env)
	local function add(name,id,group,color,tint)
		if byName[name] then return end
		local duration=nil
		if env.buffInfo and group~="Fields" and group~="Blooms" then
			local ok,data=pcall(env.buffInfo,name)
			if ok and type(data)=="table" then
				id=asset(data.Icon) or id
				duration=positive(data.Duration)
				if typeof(data.Color)=="Color3" then color=data.Color:ToHex() end
			end
		end
		local d={name,id,duration,nil,"",tint}
		byName[name],groups[name],tileColors[name]=d,group,color or "666666"
		table.insert(buffs,d)
	end
	local names={}
	for name in palette or {} do table.insert(names,name) end
	table.sort(names)
	for _,name in names do
		add(name.." Petal","79506050397237","Blooms",env.petalBackgrounds and env.petalBackgrounds[name] or palette[name],palette[name]:lower())
	end
	for _,entry in {{"Blue Boost","1442863423"},{"White Boost","3877732821"},{"Rage","1442700745"},{"Pollen Mark","2499540966"},{"Baby Love","1472256444"},{"Pop Star Aura","5101328809"},{"Gummy Star Aura","5101329457"},{"Scorching Star Aura","5101329167"},{"Bubble Bloat","5144723635"}} do
		add(entry[1],entry[2],"Abilities")
	end
	for _,entry in {{"Stinger","2314214749"},{"Super Smoothie","5144657109"},{"Red Extract","2495935291"},{"Blue Extract","2495936060"},{"Oil","2545746569"},{"Enzymes","2584584968"},{"Glue","2504978518"},{"Tropical Drink","3835877932"},{"Purple Potion","4935580111"},{"Marshmallow Bee","3027672238"}} do
		add(entry[1],entry[2],"Materials")
	end
	local fields={}
	for id,name in env.fieldIcons or {} do table.insert(fields,{name,id}) end
	table.sort(fields,function(a,b) return a[1]<b[1] end)
	for _,entry in fields do add(entry[1],entry[2],"Fields","ffe451") end
	-- Include additional game definitions only if the tile can identify them.
	if type(env.buffTypes)=="function" and type(env.buffInfo)=="function" then
		local ok,types=pcall(env.buffTypes)
		if ok and type(types)=="table" then
			local candidates,used={},{}
			for _,d in buffs do used[d[2]]=true end
			for key,v in types do
				local name=type(key)=="string" and key or type(v)=="string" and v or type(v)=="table" and v.Name
				if type(name)=="string" and not byName[name] then table.insert(candidates,name) end
			end
			table.sort(candidates)
			for _,name in candidates do
				local valid,data=pcall(env.buffInfo,name)
				local id=valid and type(data)=="table" and asset(data.Icon)
				if id and id~="0" and not used[id] then
					used[id]=true
					add(name,id,"Abilities")
				end
			end
		end
	end
	table.clear(byIcon)
	for i,d in buffs do
		d.rank=i
		byIcon[d[2]]=byIcon[d[2]] or {}
		table.insert(byIcon[d[2]],d)
	end
	for name,d in catalog or {} do
		if d.category=="resource" then continue end
		local id=asset(d.id)
		if not id then continue end
		local key=tokens[id] or name
		if not tokens[id] then
			tokens[id],Extra.tokenIds[name]=name,id
			table.insert(extraTokens,name)
		end

		local texture=asset(d.texture)
		if texture and not tokens[texture] then tokens[texture]=key end
	end
	table.sort(extraTokens)
end
function Extra.category(kind,name)
	if kind=="Tokens" then return Extra.tokenIds[name] and "Abilities" end
	return groups[name] or (name:match(" Petal$") and "Blooms" or "Abilities")
end
function Extra.settings(fields,catalog,palette,env)
	extend(catalog,palette,env or {})
	local function add(...) table.insert(fields,{...}) end
	add("Token Overlay")
	add("tokens","Token icons",false)
	add("timers","Expiry timers",true)
	add("distance","Distance in studs",false)
	add("tokenNames","Token names",false)
	add("radius","View distance",200,10,500)
	add("size","Icon size",50,22,86)
	add("lift","Height in studs",6,0,12)
	add("limit","Maximum icons",16,1,48)
	add("alpha","Icon opacity (%)",96,20,100)
	add("urgent","Urgent below (s)",3,1,10)
	add("Token types")
	for _,name in {"Smiley","Target Practice","Bear Morph","Inspire","Baby Love","Link","Red Boost","Focus","Melody","Inferno"} do
		table.insert(fields,{"regular"..name,"Regular",true,custom=true})
		table.insert(fields,{"dupe"..name,"Duplicated",true,custom=true})
		add("token"..name,name,name~="Focus" and name~="Melody" and name~="Inferno")
	end
	for _,name in extraTokens do
		table.insert(fields,{"regular"..name,"Regular",true,custom=true})
		table.insert(fields,{"dupe"..name,"Duplicated",true,custom=true})
		add("token"..name,name,false)
	end
	add("Smiley Tracker")
	add("smile","Show Smiley logs",true)
	add("smilePopup","Payout alerts",true)
	add("alertSource","Use alert text only",false)
	add("smileDuration","Alert duration (s)",3,1,10)
	add("smileRows","Visible rows",5,2,18)
	add("smileLimit","History limit",20,1,100)
	add("smileStats","Average and best",true)
	add("smileMinT","Minimum honey (T)",1,1,999)
	add("Buff Overlay")
	add("buffs","Show active buffs",true)
	add("cards","Movable buff cards",true)
	add("columns","Grid columns",4,1,8)
	add("buffTime","Time remaining",true)
	add("buffBar","Progress bars",true)
	add("buffRows","Visible buffs",5,1,12)
	add("buffLow","Urgent below (s)",5,1,20)
	add("Buff types")
	for i,d in buffs do
		table.insert(fields,{"order"..d[1],"Card position",i,1,#buffs,custom=true})
		add("buff"..d[1],d[1],i<=coreCount)
		table.insert(fields,{"missing"..d[1],"Missing card",0,0,4,custom=true})
		table.insert(fields,{"ending"..d[1],"Expiring card",0,0,3,custom=true})
		table.insert(fields,{"warn"..d[1],"Expiry warning",false,custom=true})
		table.insert(fields,{"lead"..d[1],"Seconds left",math.min(5,d[3] or 5),1,86400,custom=true})
	end
end

-- Keep the slider normalised so a live duration change never leaves an
-- out-of-range knob. Variable-duration effects wait for a measured lifetime.
function Extra.warningEditor(w,p,width,o,set,instance,index)
	local name=buffs[index][1]
	local panel=w:box(p,0,0,width,60)
	w:label(panel,"Notify before expiry",2,0,width-68,34,"Description","Text")
	local split=math.floor(width*.46)
	local value=w:label(panel,"",2,34,split-4,24,"Description","Accent")
	local rail=w:box(panel,split,34,width-split,26)
	local function key(prefix) return prefix..buffs[index][1] end
	local function duration()
		local e=instance()
		local d=buffs[index]
		local seconds=e and e.durations[d[1]] or d[3]
		return seconds and math.floor(seconds) or 0
	end
	local function get() return o[key("warn")] end
	local toggle=w:Toggle(panel,width-54,4,get,function(v) set(key("warn"),v) end,true)
	local function fraction()
		local limit=duration()
		return limit>1 and (math.min(o[key("lead")],limit)-1)/(limit-1) or 0
	end
	local modes={"Off","Pulse","Sticker","Both"}
	local absent={"Hide","Pulse","Sticker","Both","Show only"}
	local function option(prefix,title,y)
		local row=w:box(p,0,y,width,38)
		w:label(row,title,2,0,width-130,38,"Description","Text")
		local label
		local choices=prefix=="missing" and absent or modes
		local function update() label.Text=choices[o[key(prefix)]+1] end
		label=w:Action(row,title,width-118,1,118,function()
			set(key(prefix),(o[key(prefix)]+1)%#choices)
			update()
		end,false,36)
		return function(visible)
			row.Visible=visible
			row.Position=UDim2.fromOffset(0,name=="Precise Mark" and 0 or y)
			update()
		end
	end
	local missing=option("missing","Card if missing",62)
	local ending=option("ending","Card near expiry",103)
	local position
	local render
	local function refresh()
		local limit=duration()
		position.Text=o[key("order")].." / "..#buffs
		local timed=name~="Precise Mark"
		panel.Visible=timed
		missing(true)
		ending(timed)
		rail.Visible=limit>1
		value.Size=UDim2.fromOffset(rail.Visible and split-4 or width-4,24)
		value.Text=limit>0 and ("Warn at "..math.min(o[key("lead")],limit).."s") or "Waiting for a timed buff"
		if toggle then toggle(get(),"initial") end
		if render then render(fraction()) end
	end
	render=w:Slider(rail,10,9,width-split-20,0,1,0.0001,fraction,function(v)
		local limit=duration()
		if limit>1 then set(key("lead"),1+math.round(v*(limit-1))) refresh() end
	end,24)
	local orderY=name=="Precise Mark" and 42 or 144
	w:label(p,"Grid position",2,orderY,width-180,38,"Description","Text")
	position=w:label(p,"",width-128,orderY,82,38,"Description","Text","Center")
	local function move(delta)
		local old=o[key("order")]
		local target=math.clamp(old+delta,1,#buffs)
		if target==old then return end
		for _,other in buffs do
			local k="order"..other[1]
			if o[k]==target then o[k]=old break end
		end
		set(key("order"),target)
		refresh()
	end
	w:Action(p,"↑",width-174,orderY,46,function() move(-1) end,false,36)
	w:Action(p,"↓",width-46,orderY,46,function() move(1) end,false,36)
	refresh()
	return function()
		if p.Parent then refresh() end
	end
end

function Extra.new(api,env,o,w,h,notify)
	local e={durations={}}
	local warned={}
	local world=env.world
	local money=api.env.format
	local records,active,connections={},{},{}
	local history,labels={},{}
	local count,total,activations=0,0,0
	local dirty=true
	local function text(p,s,x,y,a,height,theme,align)
		return w:label(p,s,x,y,a,height,"Caption",theme or "Text",align)
	end
	local function image(p,x,y,size)
		local img=w:box(p,x,y,size,size,size==26 and 5 or nil,nil,nil,"ImageLabel")
		img.ScaleType=Enum.ScaleType.Fit
		return img
	end
	local log=h.smiley.live
	w:box(log,12,10,24,24,12,"White")
	local face=image(log,12,10,24)
	face.Image="rbxassetid://"..smile
	face.ImageColor3=Color3.fromHex("000000")
	w:label(log,"Smiley Logs",43,7,158,30,"SectionTitle","Text")
	w:box(log,12,42,186,1,nil,"Muted",0.65)
	local tally=w:label(log,"",12,46,188,24,"Body","Accent")
	local caption=text(log,"",12,68,188,20,"Muted")
	local list=w:Scroll(log,12,94,187,88,0)
	list.Active=true
	local footer=text(log,"",12,175,187,22,"Muted")
	local function refreshLog()
		if not dirty then return end
		dirty=false
		if w.setTextSize then w:setTextSize(tally,count==0 and (w.compact and 17 or 18) or 15,true) end
		tally.Text=count==0 and "Waiting for Smiley" or string.format("%d payouts  ·  %s",count,money(total))
		caption.Visible=count>0
		caption.Text=string.format("%d activated  ·  %s",activations,e.source or "waiting")
		local n=math.min(o.smileLimit,#history)
		local sum,peak=0,0
		for i=1,n do
			local r=history[#history+1-i]
			sum+=r.amount
			peak=math.max(peak,r.amount)
			local y=(i-1)*22
			if not labels[i] then
				labels[i]={text(list,"",0,y,72,22,"Muted"),w:label(list,"",60,y,116,22,"Body","Accent","Right")}
			end
			labels[i][1].Text="#"..r.id
			labels[i][2].Text="+"..money(r.amount)
		end
		for i,row in labels do row[1].Visible=i<=n row[2].Visible=i<=n end
		list.CanvasSize=UDim2.fromOffset(0,n*22)
		footer.Visible=o.smileStats
		footer.Text=n>0 and "Avg "..money(sum/n).."   Best "..money(peak) or "No complete smileys"
	end
	function e.clear()
		table.clear(history)
		count,total,activations=0,0,0
		dirty=true
		h.smileyAlert:SetVisible(false)
		refreshLog()
	end
	local function payout(amount)
		amount=positive(amount)
		if not amount or not o.smile or not o.enabled then return end
		count+=1
		total+=amount
		if #history>=100 then table.remove(history,1) end
		table.insert(history,{id=count,amount=amount})
		dirty=true
		if o.smilePopup and amount>=o.smileMinT*1e12 then
			notify("smileyAlert","+"..money(amount),"#"..count.."  ·  Total "..money(total))
		end
	end
	local function white()
		return o.enabled and o.tracker and o.preset==3
	end
	local receive,alert=Extra.honeyReceivers(function(amount,isAlert)
		if isAlert or not o.alertSource then payout(amount) end
	end,function(amount,tagged)
		if white() and env.gummyCredit then env.gummyCredit(amount,tagged) end
	end,function() return e.packages end)

	-- The two token systems use different clocks. Never start a lifetime at first sight.
	local function timeLeft(row,now)
		if not row.expires then return end
		now=now or env.time(row.dupe)
		-- An unknown clock domain cannot establish a deadline.
		if now and math.abs(row.expires-now)<600 then return row.expires-now end
	end
	local boards,parts,roots={},{},{}
	local function drop(part)
		local b=boards[part]
		if b then b.gui:Destroy() boards[part]=nil end
	end
	-- A collected body can keep moving for the entire pickup animation.
	-- Bind the terminal event to that instance until removal or a new spawn.
	local retired=setmetatable({},{__mode="k"})
	local function bodyKey(part)
		local id=part:GetAttribute("CollectibleID") or part.Name:match("^Collectible_(.+)$")
		return id and "n"..id
	end
	local function spawn(p,dupe)
		if type(p)~="table" or p.ID==nil then return end
		local id=asset(p.Icon)
		if not tokens[id] or (id~=smile and not p.IsSmileToken and not (o.tokens and o["token"..tokens[id]])) or type(p.ID)~="string" and type(p.ID)~="number" then return end
		local endAt=positive(p.EndTime)
		if not endAt and positive(p.SpawnTime) and positive(p.Dur) then endAt=p.SpawnTime+p.Dur end
		local key=(dupe and "d" or "n")..p.ID
		records[key]={key=key,id=id,dupe=dupe,pos=p.Pos,expires=endAt,
			created=env.clock(),smile=p.IsSmileToken==true or id==smile}
	end
	local function retire(id,dupe,collected)
		if type(id)=="table" then id=id.ID end
		if type(id)~="string" and type(id)~="number" then return end
		local key=(dupe and "d" or "n")..id
		local row=records[key]
		if row and row.dead then return end
		if not row then
			-- The preview may have started after this collectible spawned.
			if dupe or not o.tokens then return end
			row={key=key,created=env.clock()}
			records[key]=row
		end
		row.dead=env.clock()
		for part,b in boards do
			if b.key==key or (not dupe and not b.dupe and bodyKey(part)==key) then
				retired[part]=row
				drop(part)
			end
		end
		if dupe and row.smile and collected==true and o.smile then activations+=1 dirty=true end
	end
	local function collectible(action,data)
		if type(action)~="string" then return end
		local function one(p)
			if action=="Spawn" or action=="SpawnMany" then spawn(p,false)
			elseif action=="Collect" or action=="CollectMany" or action=="Destroy" or action=="DestroyMany" then retire(p,false) end
		end
		if action:sub(-4)=="Many" and type(data)=="table" then
			for _,p in ipairs(data) do one(p) end
		else one(data) end
	end
	local function buffEvent(action,name,start,dur,combo)
		if action=="RemoveAll" or action=="RemoveLostOnDeath" then table.clear(active) table.clear(warned) return end
		if not byName[name] and not (type(name)=="string" and name:find("Bear Morph",1,true)) then return end
		if action=="Apply" or action=="Continue" then
			active[name]={dur=positive(dur),start=positive(start),combo=positive(combo)}
		elseif action=="Remove" then active[name]=nil warned[name]=nil
		elseif active[name] then
			if action=="ChangeStartTime" then active[name].start=positive(start)
			elseif action=="ChangeCombo" then
				active[name].start=env.time(false)
				active[name].combo=positive(combo)
			end
		end
	end
	local function bind(key,signal,fn)
		local old=connections[key]
		if old and old.signal==signal then return end
		if old then old.link:Disconnect() connections[key]=nil end
		if signal then
			local entry={signal=signal}
			connections[key]=entry
			entry.link=signal:Connect(function(...)
				if connections[key]~=entry or w.dead or not o.enabled then return end
				local ok,err=pcall(env.dispatch,fn,...)
				if not ok and not entry.failed then warn("Boost Helper · "..key.." · "..tostring(err)) entry.failed=true end
			end)
		end
	end
	local nextListen=0
	local function listen()
		nextListen=env.clock()+1
		local function remote(key,on,fn)
			local signal=on and env.signal(key) or nil
			bind(key,signal,fn)
			return signal
		end
		local dup=o.smile or o.tokens
		remote("DupedTokenCreate",dup,function(p) spawn(p,true) end)
		remote("DupedTokenDestroy",dup,function(id,got) retire(id,true,got) end)
		remote("CollectibleEvent",o.tokens,collectible)
		remote("ServerBuffEvent",o.buffs,buffEvent)
		local packages=remote("ServerItemPackEvent",white() or o.smile and not o.alertSource,receive)
		e.packages=packages
		local alerts=((white() and not packages) or (o.smile and (o.alertSource or not packages))) and env.alerts and env.alerts() or nil
		bind("alerts",alerts and alerts.ChildAdded,alert)
		local source=packages and not o.alertSource and "events" or alerts and "alerts" or "no feed"
		if e.source~=source then e.source=source dirty=true end
	end

	local function track(index,root)
		local old=roots[index]
		if old and old.root==root then return end
		if old then
			old.add:Disconnect()
			old.remove:Disconnect()
			for part,v in parts do if v==index then drop(part) parts[part]=nil retired[part]=nil end end
			roots[index]=nil
		end
		if root then
			local function add(part)
				if part:IsA("BasePart") then parts[part]=index end
			end
			roots[index]={root=root,add=root.ChildAdded:Connect(add),remove=root.ChildRemoved:Connect(function(part)
				if parts[part]==index then parts[part]=nil retired[part]=nil drop(part) end
			end)}
			for _,part in root:GetChildren() do add(part) end
		end
	end
	local function board(part,bear)
		local gui=Instance.new("BillboardGui")
		gui.Name="KartaToken"
		gui.Adornee=part
		gui.LightInfluence=0
		gui.AlwaysOnTop=true
		gui.MaxDistance=math.huge
		gui.ClipsDescendants=false
		local disk=w:box(gui,0,0,1,1,100)
		disk.AnchorPoint=Vector2.new(0.5,0.5)
		disk.Position=UDim2.fromScale(0.5,0.5)
		local ring=w:rim(disk,0.15)
		ring.Thickness=2
		local img=w:box(disk,0,0,1,1,bear and 100 or nil,nil,nil,"ImageLabel")
		img.ScaleType=bear and Enum.ScaleType.Crop or Enum.ScaleType.Fit
		img.Size=UDim2.fromScale(bear and 1 or 0.82,bear and 1 or 0.82)
		img.Position=UDim2.fromScale(bear and 0 or 0.09,bear and 0 or 0.09)
		local badge=w:box(gui,0,0,1,1,9,"Panel",0.05)
		badge.AnchorPoint=Vector2.new(0.5,0)
		local timer=text(badge,"",0,0,1,20,"Text","Center")
		timer.Size=UDim2.fromScale(1,1)
		local name=text(gui,"",0,0,144,20,"Text","Center")
		name.TextStrokeTransparency=0.2
		gui.Parent=env.playerGui
		local b={bear=bear,gui=gui,disk=disk,img=img,badge=badge,timer=timer,name=name,ring=ring}
		boards[part]=b
		return b
	end
	-- Bin by horizontal position. Check neighbouring cells at boundaries, then
	-- keep the exact distance and ambiguity checks for stacked tokens.
	local function cell(x,z)
		return x*65536+z
	end
	local function match(part,dupe,id,spatial)
		local key=not dupe and bodyKey(part)
		if key then
			local r=records[key]
			if r and (r.dead or r.id==id) then return r end
			return
		end
		local index=spatial[id]
		if not index then return end
		local found
		local p=part.Position
		local z=p.Z or 0
		for x=math.floor(p.X-0.5),math.floor(p.X+0.5) do
			for y=math.floor(z-0.5),math.floor(z+0.5) do
				local bucket=index[cell(x,y)]
				if not bucket then continue end
				for _,r in bucket do
					if r.dupe==dupe and (r.pos-p).Magnitude<0.5 then
						if found then return end
						found=r
					end
				end
			end
		end
		return found
	end
	local urgent=Color3.fromRGB(255,118,105)
	local function timeText(left)
		if left>=60 then return string.format("%d:%02d",math.floor(left/60),math.floor(left%60)) end
		return string.format("%.1fs",left)
	end
	local function tokenTime(b,left)
		local ticks=math.max(0,math.round(left*10))
		if b.ticks==ticks then return end
		b.ticks=ticks
		b.timer.Text=timeText(ticks/10)..b.suffix
		b.timer.TextColor3=left<=o.urgent and urgent or w.colors.Text
	end
	-- Cache only texture classification. Bodies can be pooled and change texture.
	local textures,countTextures={},0
	local function classify(texture)
		local cached=textures[texture]
		if cached~=nil then return cached end
		local id=asset(texture)
		local name=tokens[id]
		local info=name and {id=id,name=name,enabled="token"..name,regular="regular"..name,dupe="dupe"..name} or false
		if texture then
			if countTextures>=512 then table.clear(textures) countTextures=0 end
			textures[texture]=info
			countTextures+=1
		end
		return info
	end
	local function clearBoards()
		for part in boards do drop(part) end
	end
	local function drawTokens()
		local camera=o.tokens and not env.dupes and env.camera()
		track(1,not env.collectibles and o.tokens and world:FindFirstChild("Collectibles") or nil)
		track(2,not env.dupes and o.tokens and camera and camera:FindFirstChild("DupedTokens") or nil)
		local now=env.clock()
		local spatial={}
		local clocks={}
		local origin=o.tokens and not w.editingHud and w.gui.Enabled and env.position()
		for key,r in records do
			if r.expires and not clocks[r.dupe] then clocks[r.dupe]=env.time(r.dupe) end
			local left=timeLeft(r,clocks[r.dupe])
			-- Replicated clocks may repeat a sample. Never wind a token timer backwards.
			if left then
				r.deadline=math.min(r.deadline or math.huge,now+left)
				left=r.deadline-now
			end
			r.left=left
			if r.dead and now-r.dead>2 or left and left< -3 or now-r.created>300 then
				records[key]=nil
			elseif origin and typeof(r.pos)=="Vector3" then
				spatial[r.id]=spatial[r.id] or {}
				local index=spatial[r.id]
				local key=cell(math.floor(r.pos.X),math.floor(r.pos.Z or 0))
				if not index[key] then index[key]={} end
				table.insert(index[key],r)
			end
		end
		local candidates,shown={},{}
		-- Keep the nearest icons within each priority tier. Sorting the entire
		-- field allocates a row for every token, even with a small icon limit.
		local limit=o.limit
		local function precedes(a,b)
			return a.priority<b.priority or a.priority==b.priority and a.distance<b.distance
		end
		if origin then
			local function consider(part,index)
				local decal=part:FindFirstChild("FrontDecal")
				local info=decal and classify(decal.Texture)
				if not info or not o[info.enabled] then return end
				local id,name=info.id,info.name
				local dupe=index==2
				if name~="Smiley" and not o[dupe and info.dupe or info.regular] then return end
				local distance=(origin-part.Position).Magnitude
				if distance>o.radius then return end
				local priority=id==smile and 0 or dupe and 1 or 2
				local worst=candidates[limit]
				if worst and (priority>worst.priority or priority==worst.priority and distance>=worst.distance) then return end
				if not part.Parent then return end
				local old=retired[part]
				if old then
					local current=records[old.key]
					if (not current or current==old) and (dupe or not bodyKey(part) or bodyKey(part)==old.key) then return end
					retired[part]=nil
				end
				local row=match(part,dupe,id,spatial)
				if row and row.dead then retired[part]=row return end
				if row and row.left and row.left<=0 then return end
				local candidate=worst or {}
				if worst then candidates[limit]=nil end
				candidate.part,candidate.id,candidate.name,candidate.distance=part,id,name,distance
				candidate.dupe,candidate.priority,candidate.decal,candidate.row=dupe,priority,decal,row
				local i=#candidates+1
				while i>1 and precedes(candidate,candidates[i-1]) do
					candidates[i]=candidates[i-1]
					i-=1
				end
				candidates[i]=candidate
			end
			for part,index in parts do consider(part,index) end
			if env.dupes then
				for part in env.dupes() do
					if part:IsA("BasePart") then consider(part,2) end
				end
			end
			if env.collectibles then
				local regular,links,collected=env.collectibles()
				for _,set in {regular,links} do
					for part in set do
						if typeof(part)=="Instance" and not collected[part] then consider(part,1) end
					end
				end
			end
		end
		for _,r in candidates do
			local row=r.row
			r.left=row and row.left
			shown[r.part]=true
			local bear=r.name=="Bear Morph"
			if boards[r.part] and boards[r.part].bear~=bear then drop(r.part) end
			local b=boards[r.part] or board(r.part,bear)
			b.dupe=r.dupe
			b.key=row and row.key or (not r.dupe and bodyKey(r.part))
			local size=o.size
			b.gui.Size=UDim2.fromOffset(144,size+44)
			b.gui.StudsOffsetWorldSpace=Vector3.new(0,o.lift,0)
			b.disk.Size=UDim2.fromOffset(size,size)
			b.img.Image="rbxassetid://"..r.id
			local background,tint=r.part.Color or w.colors.Panel,r.decal.Color3
			if r.id==smile then background,tint=Color3.fromHex("ffffff"),Color3.fromHex("000000")
			elseif bear then tint=Color3.fromHex("ffffff")
			elseif r.name=="Inspire" then background,tint=Extra.tileStyle(r.name)
			end
			b.img.ImageColor3=tint
			b.disk.BackgroundColor3=background
			b.img.ImageTransparency=1-o.alpha/100
			b.disk.BackgroundTransparency=bear and 1 or 1-o.alpha/100
			b.ring.Color=r.dupe and w.colors.Accent or w.colors.Text
			b.name.Visible=o.tokenNames
			b.name.Text=(r.dupe and "Dupe · " or "")..r.name
			local dist=o.distance and tostring(math.round(r.distance)) or ""
			b.left=o.timers and r.left
			b.ticks=nil
			b.badge.Visible=b.left~=nil and b.left~=false or dist~=""
			b.badge.Position=UDim2.new(0.5,0,0,size+21)
			b.badge.Size=UDim2.fromOffset(b.left and dist~="" and 112 or 62,21)
			if b.left then
				b.suffix=dist~="" and " · "..dist or ""
				tokenTime(b,b.left)
			else
				b.timer.Text=dist
				b.timer.TextColor3=w.colors.Text
			end
		end
		for part in boards do if not shown[part] then drop(part) end end
	end

	local buffRows={}
	local buffList=w:Scroll(h.buffs.live,0,6,220,86,0)
	local demoBuffs={}
	local function demos()
		h.buffs:SetPreviewRows(o.buffRows)
		local n=math.max(0,o.buffRows-2)
		for i=1,n do
			if not demoBuffs[i] then
				local d=buffs[i+2]
				local p=w:box(h.buffs.preview,0,92+(i-1)*40,220,40)
				local img=image(p,12,4,30)
				img.Image="rbxassetid://"..d[2]
				if d[1]=="Inspire" then
					img.BackgroundTransparency=0
					img.BackgroundColor3,img.ImageColor3=Extra.tileStyle(d[1])
				elseif d[1]=="Bear Morph" then img.ScaleType=Enum.ScaleType.Crop
				elseif d[6] then img.ImageColor3=Color3.fromHex(d[6]) end
				text(p,d[1],49,0,136,38)
				demoBuffs[i]=p
			end
		end
		for i,p in demoBuffs do p.Visible=i<=n end
		h.smiley:SetPreviewRows(o.smileRows,o.smileStats)
	end
	local function definition(id,icon)
		if table.find(bears,id) then return byName["Bear Morph"] end
		local choices=byIcon[id]
		if not choices then return end
		local tint
		for _,d in choices do
			if not d[6] then return d end
			tint=tint or icon.ImageColor3:ToHex():lower()
			if tint==d[6] then return d end
		end
	end
	local estimates=setmetatable({},{__mode="k"})
	local function readBuffs()
		local out={}
		local grid=env.grid()
		if not grid or not grid.Parent or not grid.Visible then return out end
		local now=env.time(false)
		for _,tile in grid:GetChildren() do
			local bg=tile:FindFirstChild("BG")
			local icon=bg and bg:FindFirstChild("Icon")
			if not icon or not tile.Visible or not bg.Visible or not icon.Visible or icon.ImageTransparency>=1 then continue end
			local id=asset(icon.Image)
			local d=definition(id,icon)
			if not d then continue end
			local label=bg:FindFirstChild("Text")
			local raw=label and label.Visible and label.Text or ""
			local bar=bg:FindFirstChild("Bar")
			if groups[d[1]]=="Fields" and (not bar or bar.BackgroundColor3~=Color3.fromRGB(255,228,81)) then continue end
			local fraction=bar and bar.Visible and math.clamp(bar.Size.Y.Scale,0,1) or nil
			local a=active[d[1]]
			if d[1]=="Bear Morph" then
				for name,data in active do
					if name:find("Bear Morph",1,true) and env.bearId(name)==id then a=data break end
				end
			end
			local seconds
			local mark=d[1]=="Precise Mark"
			local duration=a and a.dur or d[3]
			if mark then duration=nil end
			if e.durations[d[1]]~=duration then
				e.durations[d[1]]=duration
				if env.refreshWarnings then env.refreshWarnings() end
			end
			if not o["buff"..d[1]] then continue end
			if a and a.start and a.dur and now then
				local left=a.start+a.dur-now
				if left>0 and left<=a.dur+1 then seconds=left end
			end
			-- Keep one deadline for both bars even if the game repeats a sample.
			local stamp=env.clock()
			local prev=estimates[tile]
			local start=a and a.start
			local rawLeft=seconds or (fraction and duration and fraction*duration)
			if rawLeft then
				local deadline=stamp+rawLeft
				if prev and prev.name==d[1] and prev.duration==duration and prev.start==start and rawLeft<=prev.raw+0.4 then
					deadline=math.min(prev.deadline,deadline)
				end
				estimates[tile]={name=d[1],raw=rawLeft,deadline=deadline,duration=duration,start=start}
				seconds=math.max(0,deadline-stamp)
				fraction=math.clamp(seconds/duration,0,1)
			else
				estimates[tile]=nil
			end
			local stacks=tonumber(raw:match("^[xX]?(%d+)$")) or a and a.combo
			if not stacks and raw=="" and label and label.Visible and d[4] then stacks=1 end
			if mark then
				stacks=tonumber(raw:match("^(%d+)/3$")) or stacks or 1
				if stacks<=0 then continue end
				stacks=math.min(3,stacks)
				seconds,fraction=nil,nil
			end
			local value=raw
			if stacks and not raw:find("%%") then
				value=d[4] and stacks.."/"..d[4] or "×"..stacks
			end
			table.insert(out,{rank=d.rank,name=d[1],icon=icon.Image,tint=icon.ImageColor3,
				value=value,left=seconds,fraction=fraction,duration=duration,start=a and a.start,
				background=bg.BackgroundColor3,fill=not mark and bar and bar.BackgroundColor3 or Extra.tileStyle(d[1],id)})
		end
		table.sort(out,function(a,b)
			return o["order"..a.name]<o["order"..b.name]
		end)
		return out
	end
	-- Cards share one buff sample with the list. Each keeps its own layout key.
	local cards={}
	local function cardFace(p,d,i)
		local bg=w:box(p,17,5,48,48,5)
		local fill=w:box(bg,0,48,48,48,4)
		fill.AnchorPoint=Vector2.new(0,1)
		local color,tint=Extra.tileStyle(d[1])
		bg.BackgroundColor3=color
		bg.BackgroundTransparency=0
		fill.BackgroundColor3=bg.BackgroundColor3
		fill.BackgroundTransparency=0
		local img=image(bg,1,1,46)
		img.ZIndex=2
		img.Image="rbxassetid://"..d[2]
		img.ImageColor3=tint
		if d[1]=="Bear Morph" then
			-- A single rounded image layer avoids square corners and fill bleed.
			bg.BackgroundTransparency=1
			fill.Visible=false
			Extra.cropBear(img,48)
		end
		local badge=w:box(p,42,4,36,18,8,"Active",0.02)
		local count=text(badge,"×3",1,0,34,18,"Text","Center")
		count.TextScaled=true
		badge.Visible=d[4]~=nil and d[1]~="Precise Mark"
		local time=w:label(p,d[1]=="Precise Mark" and "2/3" or "12.5s",1,53,80,20,"Body","Accent","Center")
		local name=text(p,d[1],2,74,78,16,"Text","Center")
		name.TextScaled=true
		local track=w:box(p,7,92,68,3,2,"Inactive",0.48)
		local progress=w:box(track,0,0,68,3,2,"White")
		if w.gradient then w:gradient(progress,"Accent","Secondary") end
		track.Visible=d[1]~="Precise Mark"
		return {img=img,bg=bg,fill=fill,badge=badge,count=count,time=time,name=name,
			bar=progress,track=track}
	end
	local function signalCard(card,mode)
		local motion=mode>0 and (not w.duration or w:duration("Fast")>0)
		if card.mode==mode and card.motion==motion then return end
		card.mode,card.motion=mode,motion
		if card.tween then card.tween:Cancel() card.tween:Destroy() card.tween=nil end
		if card.edge then card.edge.Enabled=false end
		if card.swing then card.swing:Cancel() card.swing:Destroy() card.swing=nil end
		if card.flag then card.flag.Visible=false end
		if mode==0 then return end
		local root=card.panel.live
		if mode>=2 then
			if not card.flag then
				local flag=image(root,8,7,42)
				flag.AnchorPoint=Vector2.new(0.5,0.5)
				flag.Image="rbxassetid://15482489782"
				flag.ZIndex=5
				card.flag=flag
			end
			-- Triple Exclamation follows StickerInspector's rocking motion.
			card.flag.Visible=true
			card.flag.Rotation=motion and -7 or 0
			if motion then
				card.swing=game:GetService("TweenService"):Create(card.flag,
					TweenInfo.new(0.8,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Rotation=4})
				card.swing:Play()
			end
		end
		if mode%2==1 then
			if not card.edge then
				local border=w:box(root,1,1,80,96,13)
				local edge=Instance.new("UIStroke")
				edge.Color=Color3.fromHex("ff455e")
				edge.Thickness=2
				edge.Parent=border
				card.edge=edge
			end
			card.edge.Enabled=true
			card.edge.Transparency=motion and 0.08 or 0.25
			if motion then
				card.tween=game:GetService("TweenService"):Create(card.edge,
					TweenInfo.new(0.72,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Transparency=0.84})
				card.tween:Play()
			end
		end
	end
	local function prepareCards()
		local layoutChanged=false
		h.buffs:SetEditable(not o.cards)
		for i,d in buffs do
			local enabled=o.cards and o["buff"..d[1]]
			local card=cards[i]
			if enabled and (o.enabled or w.editingHud or env.layoutPreview) and not card then
				layoutChanged=true
				local panel=w:CreateOverlay({Id="boost.card."..d[1],Title=d[1],Width=82,Height=98,BaseScale=1.39,Card=o["order"..d[1]],
					Layout={x=0.015,y=0.54,opacity=0.88},Preview=function(p) cardFace(p,d,i) end})
				card=cardFace(panel.live,d,i)
				card.panel=panel
				cards[i]=card
			end
			if card then
				if card.panel.card~=o["order"..d[1]] then layoutChanged=true end
				card.panel.card=o["order"..d[1]]
				card.panel:SetEditable(enabled)
				if not (enabled and o.enabled and o.buffs) then
					signalCard(card,0)
					if card.panel.visible then card.panel:SetVisible(false) end
				end
			end
		end
		if o.cards then
			h.buffs:SetVisible(false)
			if layoutChanged then w:SetHudScale(o.scaleAuto and 0 or o.hudScale,o.columns) end
		end
	end
	local timed={}
	local function paintProgress(row,ratio)
		-- One clock drives the text and both fills. Only repaint a pixel that
		-- changed; a tween per countdown sample would fight the next reading.
		local width=math.round(row.width*ratio)
		if row.bar.Visible and row.pixels~=width then
			row.pixels=width
			row.bar.Size=UDim2.fromOffset(width,3)
		end
		if row.fill and row.fill.Visible then
			local height=math.round(48*ratio)
			if row.height~=height then
				row.height=height
				row.fill.Size=UDim2.fromOffset(48,height)
			end
		end
	end
	local function trackTimer(row,v,width)
		row.width=width
		paintProgress(row,v.fraction or 1)
		if not (v.left and v.duration) then return end
		row.seconds,row.duration=v.left,v.duration
		table.insert(timed,row)
	end
	local function drawCards(values)
		local byRank={}
		for _,v in values do byRank[v.rank]=v end
		for i,card in cards do
			local v=byRank[i]
			local name=buffs[i][1]
			local mode=0
			if not v then mode=o["missing"..name]
			elseif v.left and v.left>0 and v.left<=o["lead"..name] then mode=o["ending"..name] end
			local show=o["buff"..name] and (v~=nil or mode>0)
			signalCard(card,show and mode<4 and not w.editingHud and mode or 0)
			if card.panel.visible~=show then card.panel:SetVisible(show) end
			local refreshed=v and (not card.active or v.start and card.start~=v.start)
			card.active,card.start=v~=nil,v and v.start
			if not show then continue end
			if refreshed and not w.editingHud and w.duration and w:duration("Fast")>0 then
				-- Lift the tile inside the saved bounds, never the draggable surface.
				w:animate(card.bg,{Position=UDim2.fromOffset(17,8)},0)
				w:animate(card.bg,{Position=UDim2.fromOffset(17,5)},"Entrance")
			end
			card.bg.BackgroundTransparency=name=="Bear Morph" and 1 or v and 0 or 0.72
			card.fill.Visible=v~=nil and name~="Bear Morph"
			card.img.ImageTransparency=(v or name=="Precise Mark") and 0 or 0.72
			card.name.TextTransparency=v and 0 or 0.42
			if not v then
				card.badge.Visible=false
				card.track.Visible=false
				card.time.Text=name=="Precise Mark" and "0/3" or "None"
				card.time.TextColor3=w.colors.Accent
				if name=="Precise Mark" then
					card.bg.BackgroundColor3=Color3.fromHex("848484")
					card.bg.BackgroundTransparency=0
				end
				continue
			end
			card.img.Image=v.icon
			card.img.ImageColor3=name=="Precise Mark" and Color3.fromHex("ffffff") or v.tint
			if v.background then card.bg.BackgroundColor3=v.background end
			if v.fill then card.fill.BackgroundColor3=v.fill end
			local timer=o.buffTime and v.left
			card.time.Text=timer and timeText(timer) or (v.value~="" and v.value or "Active")
			card.time.TextColor3=timer and timer<=o.buffLow and urgent or w.colors.Accent
			card.badge.Visible=timer~=nil and timer~=false and v.value~=""
			card.count.Text=v.value:gsub("^(%d+)/%d+$","×%1")
			card.track.Visible=o.buffBar and v.fraction~=nil
			card.bar.Visible=card.track.Visible
			trackTimer(card,v,68)
		end
	end
	function e.animate(dt)
		for _,b in boards do
			if b.left then tokenTime(b,b.left-dt) end
		end
		for _,row in timed do
			local left=math.max(0,row.seconds-dt)
			if o.buffTime then
				row.time.Text=timeText(left)
				row.time.TextColor3=left<=o.buffLow and urgent or w.colors.Accent
			end
			paintProgress(row,math.clamp(left/row.duration,0,1))
		end
	end
	local function drawBuffs()
		table.clear(timed)
		local panel=h.buffs
		local values={}
		local current={}
		local alerts={}
		for _,v in readBuffs() do
			if v.name=="Inspire" then
				v.fill,v.tint=Extra.tileStyle(v.name)
				v.background=v.fill
			end
			if o["buff"..v.name] then table.insert(values,v) end
			local k=v.name
			if v.left and env.buffRenewed then env.buffRenewed(v) end
			if not (o.notifications and o["buff"..k] and o["warn"..k] and v.left and v.left>0 and v.duration) then continue end
			local threshold=math.min(v.duration,o["lead"..k])
			if v.left>threshold then continue end
			local old=warned[k]
			current[k]={start=v.start,left=v.left}
			if not old or v.start~=old.start or v.left>old.left+0.5 then table.insert(alerts,v) end
		end
		if not w.editingHud then warned=current end
		if #alerts>0 and not w.editingHud then
			local v=alerts[1]
			v.at=env.clock()
			local names={}
			for _,row in alerts do table.insert(names,row.name) end
			notify("expiryAlert",#alerts>1 and (#alerts.." buffs expiring") or v.name,
				#alerts>1 and table.concat(names,", ") or "Expires in "..timeText(v.left),false,v)
		end
		if o.cards then drawCards(values) return end
		local n=math.min(#values,o.buffRows)
		local height=40
		if panel.visible~=(n>0) then panel:SetVisible(n>0) end
		if not w.editingHud then
			panel:SetHeight(math.max(98,12+height*(n>0 and n or o.buffRows)))
		end
		buffList.Size=UDim2.fromOffset(220,math.max(1,n*height))
		buffList.CanvasSize=UDim2.fromOffset(0,#values*height)
		for i=1,#values do
			local v=values[i]
			if not buffRows[i] then
				local p=w:box(buffList,0,0,220,40)
				buffRows[i]={p=p,img=image(p,9,4,26),name=text(p,"",40,0,112,30),
					time=text(p,"",145,0,66,30,"Accent","Right"),
					bar=w:box(p,10,50,200,3,2,"Accent")}
			end
			local row=buffRows[i]
			row.p.Visible=true
			row.p.Position=UDim2.fromOffset(0,(i-1)*height)
			row.img.Image,row.img.ImageColor3=v.icon,v.tint
			row.img.BackgroundTransparency=v.name=="Inspire" and 0 or 1
			if v.name=="Inspire" then row.img.BackgroundColor3=v.fill end
			row.img.ScaleType=v.name=="Bear Morph" and Enum.ScaleType.Crop or Enum.ScaleType.Fit
			local showTime=o.buffTime and v.left
			row.name.Size=UDim2.fromOffset((showTime or v.value~="") and 111 or 168,30)
			row.name.Text=v.name
			row.time.Text=showTime and timeText(v.left) or v.value
			row.time.TextColor3=showTime and v.left<=o.buffLow and urgent or w.colors.Accent
			row.name.TextTruncate=Enum.TextTruncate.AtEnd
			row.bar.Visible=o.buffBar and v.fraction~=nil
			row.bar.Position=UDim2.fromOffset(10,height-7)
			trackTimer(row,v,200)
		end
		for i=#values+1,#buffRows do buffRows[i].p.Visible=false end
	end
	function e.resize()
		local height=122+math.max(o.smileRows,o.lines)*22
		h.smiley:SetHeight(height)
		h.buffs:SetHeight(math.max(98,12+40*o.buffRows))
		demos()
		list.Size=UDim2.fromOffset(187,(o.smileRows+(o.smileStats and 0 or 1))*22)
		footer.Position=UDim2.fromOffset(12,height-26)
		dirty=true
	end
	function e.sync()
		table.clear(timed)
		prepareCards()
		local enabled=o.enabled
		if not enabled or not o.notifications or not o.buffs then
			table.clear(warned)
			h.expiryAlert:SetVisible(false)
		end
		h.smiley:SetVisible(enabled and o.smile)
		if not enabled or not o.smile or not o.smilePopup or not o.notifications then h.smileyAlert:SetVisible(false) end
		if not enabled or not o.buffs then h.buffs:SetVisible(false) table.clear(active) table.clear(estimates) end
		if not enabled or not o.tokens then
			track(1,nil)
			track(2,nil)
			clearBoards()
		end
		if not enabled or not (o.smile or o.tokens) then table.clear(records) end
		if enabled and (o.tokens or o.smile or o.buffs or white()) then listen() else
			for k in connections do bind(k,nil) end
		end
		e.resize()
	end
	function e.tick(safe)
		if not (o.tokens or o.smile or o.buffs or white()) then return end
		if not env.requireTile or env.clock()>=nextListen then safe(listen,"feedError") end
		if o.tokens or o.smile then safe(drawTokens,"tokensError") end
		if o.smile then safe(refreshLog,"smileyError") end
		if o.buffs then safe(drawBuffs,"buffsError") end
	end
	function e.destroy()
		clearBoards()
		for _,card in cards do signalCard(card,0) end
		track(1,nil)
		track(2,nil)
		for k in connections do bind(k,nil) end
	end
	return e
end
return Extra
