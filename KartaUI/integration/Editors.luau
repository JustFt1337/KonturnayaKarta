local E = {}
local function saveEdit(api)
	local env = api.env
	return (env.profiles and env.profiles.trySave or pcall)(env.store and env.store.commit or env.save)
end
local function model(api, rows)
	return api.UI.CollectionModel.new(api.UI.EntitySource.new(rows), false)
end
local function panel(api, title, width, height)
	local w = api.window
	local a, h = math.min(w.W - 28, width), math.min(w.H - 28, height)
	local p = w:Overlay(a, h)
	w:label(p, title, 19, 10, a - 100, 39, "SectionTitle")
	w:DragWindow(w:box(p, 0, 0, a-90, 54))
	w:Action(p, "Close", a - 84, 10, 70, function()
		w:Close()
	end)
	return w, p, a, h
end
-- BEGIN PROFILE VIEWS
local function profileRows(api, title, subtitle, empty, rows)
	local w, p, a, h = panel(api, title, 540, 510)
	local function line(parent, value, x, y, width, style)
		local label = w:label(parent, value, x, y, width, 25, style)
		label.TextTruncate = Enum.TextTruncate.AtEnd
		label.RichText = false
		w:Tooltip(label, value)
	end
	line(p, subtitle, 19, 53, a - 38, "Description")
	if #rows == 0 then
		w:EmptyState(p, empty, 16, 95, a - 32)
		return
	end
	local list = w:Scroll(p, 16, 88, a - 32, h - 106, #rows * 56)
	for i, row in ipairs(rows) do
		local y = (i - 1) * 56
		line(list, row[1], 4, y, a - 56, "Body")
		line(list, row[2], 4, y + 24, a - 56, "Description")
	end
end

function E.profileDiff(api, name, paths, details)
	local rows = {}
	for i, path in ipairs(paths) do rows[i] = {path, details[path]} end
	profileRows(api, "Differences (" .. #paths .. ")", "Current → " .. name,
		"All known settings match", rows)
end

function E.profileHistory(api, failedOnly)
	local Profiles = api.env.profiles
	local snapshot = (failedOnly and Profiles.errors or Profiles.log).snapshot()
	local rows = {}
	for i = #snapshot.events, 1, -1 do
		local event = snapshot.events[i]
		table.insert(rows, {"#" .. event.id .. "   " .. event.name,
			event.outcome .. (event.detail and " · " .. event.detail or "")})
	end
	profileRows(api, failedOnly and "Profile errors" or "Profile activity",
		Profiles.status() .. " · Last " .. #rows, "No events", rows)
end
-- END PROFILE VIEWS
function E.hive(api, config, key)
	local w, p, a, h = panel(api, "Select position", 362, 556)
	local m = model(api, api.env.hive())
	w.onDismiss = function()
		m.source:Destroy()
	end
	if m.source.map[config[key]] then
		m:Select(config[key])
	end
	w:GridSelector(p, 8, 56, a - 16, h - 72, m, 5, 10, function(row)
		local previous = config[key]
		config[key] = row.id
		if not saveEdit(api) then
			config[key] = previous
			w:Notify("Could not save position")
			return
		end
		w:Close()
	end)
end
-- The stored table contains exclusions. The editor shows the included ranges.
function E.roundText(excluded)
	local ranges, start = {}, nil
	for i=1,26 do
		if i <= 25 and not (excluded and excluded["Round "..i]) then
			start = start or i
		elseif start then
			table.insert(ranges,start == i-1 and tostring(start) or start.."-"..(i-1))
			start = nil
		end
	end
	return #ranges == 0 and "None" or table.concat(ranges,", ")
end
function E.parseRounds(text)
	local excluded = {}
	for i=1,25 do excluded["Round "..i] = true end
	if text:lower() == "none" then return excluded end
	for _,part in ipairs(string.split(text,",")) do
		local a,b = part:match("^%s*(%d+)%s*%-%s*(%d+)%s*$")
		if not a then a = part:match("^%s*(%d+)%s*$") b = a end
		a,b = tonumber(a),tonumber(b)
		if not a or a < 1 or b > 25 or a > b then return nil end
		for i=a,b do excluded["Round "..i] = nil end
	end
	return excluded
end
-- A session owns only the relevant fragment. Unrelated profile changes are allowed.
local function form(api, title, read, write, build, validate)
	local w, p, a, h = panel(api, title, 640, 620)
	local r = api.UI.SettingsRegistry.new()
	r:Register({ id = "fragment", default = read() })
	local session = api.UI.EditorSession.Open(r)
	local values = session:Get("fragment")
	w.onDismiss = function()
		session:Cancel()
		r:Destroy()
	end
	local sc = w:Scroll(p, 17, 59, a - 34, h - 127)
	local y, width = 0, a - 44
	local fields = {}
	function fields.toggle(name, t, k, invert)
		local function get()
			if invert then
				return not t[k]
			end
			return not not t[k]
		end
		local l = w:label(sc, name, 0, y, width - 64, 43, "Body")
		l.TextWrapped = true
		w:Tooltip(l, name)
		w:Toggle(sc, width - 54, y + 8, get, function(v)
			if invert then
				t[k] = not v or nil
			else
				t[k] = v
			end
		end)
		y += 43
	end
	function fields.slider(name, t, k, min, max, step)
		w:label(sc, name, 0, y, width - 76, 32, "Description")
		local label = w:label(sc, tostring(t[k] or min), width - 75, y, 74, 32, "Body", "Accent", "Right")
		if min < max then
			w:Slider(sc, 10, y + 44, width - 20, min, max, step or 1, function()
				return tonumber(t[k]) or min
			end, function(n)
				t[k] = math.round(n * 100000) / 100000
				label.Text = tostring(t[k])
			end)
		end
		y += 70
	end
	function fields.section(name)
		w:label(sc, name, 0, y, width, 42, "ControlLabel", "Accent").TextWrapped = true
		y += 42
	end
	function fields.rounds(selected, inverted, unavailable)
		local cell = math.floor(width / 5)
		for i = 1,25 do
			local key = "Round " .. i
			local x, top = (i-1)%5*cell, y + math.floor((i-1)/5)*42
			if unavailable and unavailable(key) then
				w:label(sc, "—", x, top, cell-4, 36, "Caption","Muted","Center")
			else
				local function on() return (not not selected[key]) ~= inverted end
				local b = w:box(sc, x, top, cell-4,36,9,"Accent",on() and 0.58 or 0.96)
				w:label(b, tostring(i),0,0,cell-4,36,"Body","Text","Center")
				w:button(b,0,0,cell-4,36,function()
					selected[key] = not selected[key] or nil
					b.BackgroundTransparency = on() and 0.58 or 0.96
				end)
			end
		end
		y += 216
	end
	build(fields, values)
	sc.CanvasSize = UDim2.fromOffset(0, y + 6)
	local errorLabel = w:label(p, "", 16, h - 56, a - 150, 42, "Description")
	errorLabel.TextWrapped = true
	w:Action(p, "Apply", a - 122, h - 55, 104, function()
		if next(r:Diff({ fragment = read() })) then
			errorLabel.Text = "Changed elsewhere. Reopen to edit."
			return
		end
		if validate then
			local problem = validate(values)
			if problem then
				errorLabel.Text = problem
				return
			end
		end
		session:Set("fragment", values)
		local ok, msg = session:Apply()
		if not ok then
			errorLabel.Text = msg
			return
		end
		local restore = write(r:Get("fragment"))
		local saved = saveEdit(api)
		if not saved then
			restore()
			w:Close()
			w:Notify("Could not save changes")
			return
		end
		w:Close()
	end, true)
end
local effects = {
	["Autocomplete"] = "One Bee option always continues a Hive Combo.",
	["Botnet"] = "+25% Bee Gather Pollen\n+1 Cog per round",
	["DDoS"] = "Bees with Bomb Abilities have a 10% chance to lob their Bomb when attacking and gathering.",
	["Monetize"] = "+1 Cog per round per active Hive Combo.",
	["Multi-Core"] = "Grants x1.04 Pollen and Capacity per active Hive Combo.",
	["Credit"] = "+2 Cogs per round",
	["Defragment"] = "×1.5 Capacity\n×0.9 Critical Power",
	["Homepage"] = "×1.25 Pollen from Sunflower Field\n×1.25 Pollen from Dandelion Field\n×1.25 Pollen from Mushroom Field\n×1.25 Pollen from Blue Flower Field",
	["Iterate"] = "×1.05 Pollen",
	["Overfit: Blue"] = "×1.25 Blue Pollen\n×0.95 Move speed\n-5% Bee speed",
	["Overfit: Red"] = "×1.25 Red Pollen\n×0.9 Capacity",
	["Overfit: White"] = "×1.25 White Pollen\n×0.9 Convert Rate",
	["Sharpen"] = "×1.2 Bee Attack\n×0.9 Capacity",
	["APM"] = "Collecting a Focus token multiplies Tool Speed and Tool Pollen by 1.03 for 20 seconds. Stacks up to 10 times.",
	["Blue Screen"] = "Collecting a Blue Boost token multiplies Attack and Blue Bee Attack by 1.03 for 15 seconds. Stacks up to 10 times.",
	["Crypto"] = "+3 Cogs per round\n×0.8 Pollen\n×0.8 Capacity",
	["Commit"] = "+5% Critical Chance\n-10% Instant Conversion\n-10% Instant Red Conversion\n-10% Instant White Conversion",
	["Multithread"] = "Bees can generate all ability tokens during combat\n−1 Cog per round",
	["Nullify"] = "×1.5 Critical Power\n×0.8 Pollen",
	["Outsource"] = "×1.5 Bee Gather Pollen\n×0.85 Tool Pollen",
	["RAM"] = "+75,000 Capacity\n+1 Cog per round",
	["Router"] = "×1.3 Strawberry pollen\n×1.3 Spider pollen\n×1.3 Bamboo pollen\n×1.3 Pineapple pollen",
	["Saturate"] = "×1.25 Blue Bee Attack\n×1.25 Colorless Bee Attack\n×0.8 Red Bee Attack",
	["SSD: Blue"] = "×2 Blue Field Capacity\n×1.5 Blue Bee Convert Rate\n-3% Critical Chance",
	["SSD: Red"] = "×2 Red Field Capacity\n×1.5 Red Bee Convert Rate\n×0.75 Bomb Pollen",
	["SSD: White"] = "×2 White Field Capacity\n×1.5 Colorless Bee Convert Rate\n×0.8 Bee Attack",
	["Subscribe"] = "+1 Cog per round\n×1.1 Event Bee Pollen",
	["Virus"] = "+1 Bee Attack\n+1% Critical Chance\n×0.9 Pollen",
	["VPN"] = "+10% Dodge Chance",
	["beeBay"] = "+1 Bee choices\n+1 Cog per round",
	["Bandwidth"] = "×1.25 Convert Rate At Hive\n×1.1 Mark Ability Pollen\n×3 Crimson and Cobalt Ability Pollen",
	["Base-15"] = "×1.25 Cactus pollen\n×1.25 Pumpkin pollen\n×1.25 Pine Tree Forest Pollen\n×1.25 Rose pollen",
	["Client-Side"] = "×1.25 Move speed\n×1.25 Tool Pollen\n×0.75 Convert Rate",
	["Demarcate"] = "Collecting a Mark token multiplies Critical Power by 1.03 for 15 seconds. Stacks up to 10 times.",
	["F5"] = "+1 Quest Reroll\n-3 Cogs per round",
	["Fission"] = "×4 Bomb Pollen\n+1 Cog per round\n+1 Bee Attack\n×0.75 Pollen",
	["FOV"] = "+1 Upgrade choices\n−2% Critical chance",
	["Furnace"] = "×1.5 Flame Pollen\n×1.5 Flame Duration\n×1.5 Flame Damage\n-4 Cogs per round",
	["HDD"] = "×3 Capacity\n×4 Convert Rate at Hive\n×0.5 Convert Rate\n×0 Instant Conversion\n×0.5 Goo Conversion",
	["Virtual Pet"] = "+10% Bee speed\n×1.5 Scratch Pollen\n×3 Fetch Pollen",
	["RGB"] = "+1% Critical Chance\n×1.25 Flame Pollen\n×1.25 Bubble Pollen\n×0.8 Bee Gather Pollen",
	["Synchronize"] = "×1.2 Bomb power\npermanent matching bomb sync with Crimson / Cobalt",
	["Torrent"] = "+10% Instant Conversion\n×1.5 Tornado Pollen\n×1.5 Beamstorm Pollen",
	["Trojan"] = "×1.25 Bee Attack\n-10% Bee speed",
	["Network"] = "×1.25 Mark Duration\n×1.5 Convert Rate\n×0.75 Bee Attack",
	["White Noise"] = "×1.1 White Pollen\n×1.5 Buzz Bomb Pollen\n-1 Cog per round",
	["Bluetooth"] = "×2 Blue Bee Attack\n×1.25 Blue Pollen",
	["Bruteforce"] = "+6% Super-Critical Chance\n×1.25 Red Pollen",
	["Codec"] = "+20% Instant Conversion\n×0.8 Attack",
	["Corrupt"] = "+1% Ability Duplication Chance\n×2 Duped Ability Pollen",
	["Fluid Simulation"] = "×1.25 Goo\n×1.25 White Pollen",
	["Optimize"] = "×1.1 Pollen\n×1.1 Convert Rate\n×1.1 Capacity",
	["Overclock"] = "+10% Bee speed\n+10% Bee Ability Rate\n×0.75 Capacity",
	["Pseudo-RNG"] = "+3% Critical Chance\n×1.25 Super-Critical Power\n×2 Clover pollen",
	["Reboot"] = "+1 Quest Reroll",
	["Stack Overflow"] = "+10 Cogs per round\n×0.75 Movespeed\n-25% Bee speed",
	["The Cloud"] = "×2.5 Capacity",
	["Wifi"] = "×1.5 Stump pollen\n×1.5 Mountain Top pollen\n×1.5 Coconut pollen\n×1.5 Pepper Patch Pollen",
	["Equalize"] = "+1 Bee Attack\n×1.25 Ungifted Bee Attack",
	["Dynamo"] = "×1.25 Bomb Pollen\n×0.9 Bee Gather Pollen",
	["Expansion"] = "×1.25 Capacity",
	["GPU"] = "×1.25 Pollen\n-4 Cogs per round",
	["Invert"] = "×4 Pollen from bubbles on red flowers and flames on blue flowers",
	["NFT"] = "+4 Cogs per round\n-3 Bee Attack",
	["Inject"] = "+2 Blue Bee Attack\n+1 Colorless Bee Attack\n×1.25 Impale Damage",
	["Malware"] = "+3 Bee Attack\n×0.75 Capacity\n×0.75 Convert Rate",
	["Normalize"] = "×2 Pollen\n×2 Bee Attack\n×0 Critical Chance",
	["Pop-Up"] = "×2 Bubble Pollen\n×1.5 Bubble Lifespan\n+3 Blue Bee Attack\n-4 Cogs per round",
	["Proxy"] = "Collecting a Haste token grants +2% Dodge Chance for 20 seconds. Stacks up to 10 times.",
	["Refactor"] = "Boosts Pollen from Bee Abilities by lowering Convert Rate.",
	["Refractor"] = "×1.1 Bee Ability Pollen\n×0.9 Convert Rate",
	["Respec: Blue"] = "×0.6 Blue Pollen\n×1.25 White Pollen\n×1.25 Red Pollen",
	["Respec: Red"] = "×0.6 Red Pollen\n×1.25 Blue Pollen\n×1.25 White Pollen",
	["Respec: White"] = "×0.6 White Pollen\n×1.25 Blue Pollen\n×1.25 Red Pollen",
}
effects.Refractor = effects.Refractor or effects.Refactor
function E.effectText(text)
	local lines = {}
	for line in (text.."\n"):gmatch("(.-)\n") do
		local raw = line:gsub("−","-"):gsub("×","x"):lower()
		local factor = tonumber(raw:match("^%s*x%s*([%d%.]+)") or raw:match("^%s*([%d%.]+)x") or raw:match("multiplies .- by ([%d%.]+)"))
		local loss = raw:match("^%s*%-") or factor and factor < 1
		local gain = raw:match("^%s*%+") or factor and factor > 1 or raw:find("grants +",1,true)
			or raw:find("bees can generate",1,true) or raw:find("permanent matching",1,true)
		local safe = line:gsub("&","&amp;"):gsub("<","&lt;"):gsub(">","&gt;")
		local color = loss and "#FF8896" or gain and "#72DFAF"
		table.insert(lines,color and '<font color="'..color..'">'..safe..'</font>' or safe)
	end
	return table.concat(lines,"\n")
end
local function tiers(rows)
	local result = {}
	for grade, names in pairs(rows) do
		for _, name in ipairs(string.split(names, "|")) do result[name] = grade end
	end
	return result
end
local upgradeGrades = {
	Red = tiers({
		S="Botnet|Credit|Homepage|Multithread|Multi-Core|Nullify|Outsource|Router|SSD: Red|Demarcate|Virtual Pet|Bruteforce|Corrupt|Pseudo-RNG|The Cloud",
		A="Blue Screen|Crypto|Subscribe|FOV|Network|NFT|Torrent|Refactor|Refractor|Bluetooth|Fluid Simulation|Optimize|Overclock|Reboot|Stack Overflow|Autocomplete|DDoS|Monetize",
		B="Defragment|Overfit: White|Sharpen|Expansion|GPU|RAM|F5|Furnace",
		C="Overfit: Blue|Overfit: Red|Equalize|SSD: White|VPN|Proxy",
		D="APM|SSD: Blue|Base-15|Client-Side|Respec: Blue",
	}),
	Blue = tiers({
		S="Multithread|Homepage|Multi-Core",
		A="Botnet|Credit|Overfit: Blue|Overfit: White|Sharpen|Blue Screen|Commit|Equalize|Nullify|FOV|F5|HDD|Inject|Malware|Pop-Up|Refactor|Refractor|RGB|Virtual Pet|Bluetooth|Fluid Simulation|Optimize|Overclock|Reboot|Autocomplete|DDoS|Monetize",
		B="Defragment|Iterate|RAM|GPU|Router|Respec: Red|Respec: White|Bruteforce|Pseudo-RNG|Stack Overflow|The Cloud",
		C="Invert|Trojan|Corrupt|Base-15",
	}),
}
local gradeOrder = {S=1,A=2,B=3,C=4,D=5}
local blueHints = {Botnet="Through R14", Credit="Through R15", RAM="Through R5", F5="After R10", GPU="From R16",
	["Pop-Up"]="After R5", FOV="Through R15", ["Stack Overflow"]="Through R13", ["Overfit: Blue"]="Aim for 4–6 levels",
	["Respec: Red"]="Late rounds only", ["Respec: White"]="Only if white is no longer needed",
	Autocomplete="Combo build", DDoS="Bomb build", Monetize="Combo income", ["Multi-Core"]="Combo build"}
local beeHints = {
	Red={Digital="1",Precise="2",Spicy="3 · R8+",Vicious="4",Tabby="5",Bear="6",Basic="7",Vector="8 · R10+",Tadpole="9 · R15+",Windy="10 · R15+"},
	Blue=tiers({S="Bear|Vicious|Windy|Precise|Shocked|Tabby|Tadpole|Bubble", A="Commander|Looker|Fuzzy|Rage|Music",
		B="Shy|Lion|Ninja", C="Diamond", D="Buoyant|Festive"}),
}
function E.beeOrder(names, cells, ranks)
	local seen, order = {}, {}
	for _, cell in ipairs(cells) do
		if not cell.empty and cell.name then seen[cell.name] = true end
	end
	for _, name in ipairs(names) do
		if seen[name] then table.insert(order, name) end
	end
	table.sort(order, function(a,b)
		local x,y = tonumber(ranks[a]) or 99, tonumber(ranks[b]) or 99
		if x == y then return a < b end
		return x < y
	end)
	return order
end
-- These small, fixed lists have no recycled rows. Let Roblox start fetching
-- their individual textures together as soon as the picker is shown.
local function pickerIcon(w,parent,key,x,y,size)
	local spec=w.assets.manifest[key]
	if not spec or not spec.id or spec.size or spec.mask then
		return w:Thumbnail(parent,key,x,y,size,"")
	end
	local image=w:box(parent,x,y,size,size,nil,nil,nil,"ImageLabel")
	image.ScaleType=Enum.ScaleType.Fit
	image.Image=spec.id
	return image
end

function E.starOrder(api, parent, y, width)
	local w,settings=api.window,api.env.config.rbc
	local first=settings.scorchfirst==true
	local cards, ranks={},{}
	local header=width<345 and 63 or 42
	local function layout(animated)
		for _,scorch in ipairs({true,false}) do
			local i=scorch==first and 1 or 2
			local target=UDim2.fromOffset(0,y+header+(i-1)*50)
			local card=cards[scorch]
			if not animated then card.Position=target
			elseif card.ZIndex~=5 then w:animate(card,{Position=target},"Normal") end
			ranks[scorch].Text=tostring(i)
		end
	end
	w:label(parent,"Drag to rank · only #1 needs stacks. Both must be off cooldown.",6,y,width-12,header,"Description").TextWrapped=true
	for _,scorch in ipairs({true,false}) do
		local card=w:box(parent,0,0,width,45,11,"Surface",0.48)
		cards[scorch]=card
		w:RowHover(card)
		ranks[scorch]=w:label(card,"",2,0,31,45,"Body","Accent","Center")
		w:GripIcon(card,36,14,17,"Muted")
		local icon=w:box(card,60,6,33,33,nil,nil,nil,"ImageLabel")
		icon.ScaleType=Enum.ScaleType.Fit
		icon.Image=scorch and "rbxassetid://5101327864" or "rbxassetid://5101364168"
		w:label(card,scorch and "Scorching Star" or "Star Shower",101,0,width-105,45,"Body")
		local handle=w:box(card,0,0,width,45)
		w:dragOn(handle,function(start)
			local before=first
			local origin=scorch==first and 0 or 50
			local sc=parent:FindFirstAncestorWhichIsA("ScrollingFrame")
			local wasEnabled=sc and sc.ScrollingEnabled
			if sc then sc.ScrollingEnabled=false end
			w:cancel(card)
			card.ZIndex=5
			card.BackgroundTransparency=0.1
			w.afterDrag=function()
				if sc and sc.Parent then sc.ScrollingEnabled=wasEnabled end
				if not card.Parent then return end
				card.ZIndex=1
				card.BackgroundTransparency=0.48
				if first~=before then
					settings.scorchfirst=first
					if not saveEdit(api) then
						first=before
						settings.scorchfirst=before
						w:Notify("Could not save passive priority")
					end
				end
				layout(true)
			end
			return function(pos)
				local offset=math.clamp(origin+(pos.Y-start.Y)/w.scale.Scale,0,50)
				local nextFirst=(offset<25)==scorch
				if nextFirst~=first then first=nextFirst layout(true) end
				card.Position=UDim2.fromOffset(0,y+header+offset)
			end
		end)
	end
	layout()
	return header+102
end

function E.beeList(api, sc, y, a, names, ranks)
	local w, settings = api.window, api.env.config.rbc
	local cells = api.env.hive()
	local order = E.beeOrder(names, cells, ranks)
	local faces = {}
	for _, cell in ipairs(cells) do
		if not cell.empty then faces[cell.name] = cell end
	end
	local hints = beeHints[settings.preset] or {}
	local info = settings.preset == "Blue" and "Before R10 focus on Vicious and four Focus sources. Letters show later picks." or
		settings.preset == "Red" and "Guide numbers suggest a pick order for Glitched runs." or "Top rows have priority."
	local tight = a<500
	local header = tight and (settings.preset=="Blue" and 92 or 72) or 56
	local height = tight and 74 or 47
	local pitch = height+5
	local label = w:label(sc, "Drag to reorder. " .. info, 6, y, a-12, header, "Description")
	label.TextWrapped = true
	if #order == 0 then
		label.Text = "Waiting for hive data. Reopen this tab after claiming a hive."
		return header + 2
	end
	local O = UDim2.fromOffset
	local cards, numbers = {}, {}
	local function layout(animate)
		for i,name in ipairs(order) do
			local card=cards[name]
			local target=O(0,y+header+(i-1)*pitch)
			if not animate then
				card.Position=target
			elseif card.ZIndex~=5 then
				w:animate(card,{Position=target},"Normal")
			end
			numbers[name].Text = tostring(i)
		end
	end
	local function place(from, to)
		if from == to then return end
		table.insert(order, to, table.remove(order, from))
		layout(true)
	end
	local function save()
		local old = table.clone(ranks)
		local nextRank = #order
		for i,name in ipairs(order) do ranks[name] = i end
		for _,name in ipairs(names) do
			if not cards[name] then nextRank += 1 ranks[name] = nextRank end
		end
		if not saveEdit(api) then
			for _,name in ipairs(names) do ranks[name] = old[name] end
			order = E.beeOrder(names, cells, ranks)
			layout(true)
			w:Notify("Could not save priorities")
		end
	end
	for _,name in ipairs(table.clone(order)) do
		local card = w:box(sc, 0, 0, a, height, 11, "Surface", 0.48)
		cards[name] = card
		w:RowHover(card)
		local faceX,faceY=tight and 37 or 63,math.floor((height-37)/2)
		numbers[name] = w:label(card,"",3,tight and 11 or 0,31,tight and 27 or 47,"Body","Accent","Center")
		w:GripIcon(card,tight and 10 or 38,tight and 40 or 15,17,"Muted")
		local face = faces[name]
		local tint = face.tint or api.env.beeColor and api.env.beeColor(name)
		if face.color then
			local tile = w:box(card,faceX,faceY,37,37,9)
			tile.BackgroundTransparency = 0
			tile.BackgroundColor3 = face.color
		end
		w:Thumbnail(card,api.env.image("bee",name),faceX,faceY,37,"",tint)
		local left=a-165
		if tight then
			w:label(card,name,83,4,a-90,30,"SectionTitle")
			w:label(card,hints[name] or "",83,33,a-201,32,"Caption","Accent")
		else
			w:label(card,name,110,0,left-214,47,"Body")
			w:label(card,hints[name] or "",left-100,0,90,47,"Body","Accent","Right")
			w:label(card,"From",left,0,49,47,"Description","Muted","Center")
		end
		local rounds = settings.beepriorityrounds or {}
		settings.beepriorityrounds = rounds
		local function current() return math.clamp(math.floor(tonumber(rounds[name]) or 1),1,25) end
		local rowY = tight and 34 or 8
		local value = w:label(card,"R"..current(),a-79,rowY,42,31,"Body","Accent","Center")
		for _,delta in ipairs({-1,1}) do
			local x = delta < 0 and a-111 or a-36
			w:box(card,x,rowY,31,31,9,"Surface",0.15)
			w:label(card,delta < 0 and "−" or "+",x,rowY,31,31,"SectionTitle","Text","Center")
			local hit = w:button(card,x,rowY,31,31,function()
				local before = rounds[name]
				local n = math.clamp(current()+delta,1,25)
				if n == current() then return end
				rounds[name] = n
				if not saveEdit(api) then
					rounds[name] = before
					w:Notify("Could not save the first round")
				end
				value.Text = "R"..current()
			end,9)
			w:Tooltip(hit,"First priority round for " .. name .. ". Earlier picks are a fallback if every offer is deferred.")
		end
		local handle = w:box(card,0,0,tight and 78 or 62,height)
		w:dragOn(handle, function(start)
			local original = table.find(order, name)
			local initialScroll = sc.CanvasPosition.Y
			sc.ScrollingEnabled = false
			w:cancel(card)
			card.ZIndex = 5
			card.BackgroundTransparency = 0.05
			w.afterDrag = function()
				if not card.Parent then return end
				sc.ScrollingEnabled = true
				card.ZIndex = 1
				card.BackgroundTransparency = 0.48
				layout(true)
				if original ~= table.find(order,name) then save() end
			end
			return function(pos)
				local offset = pos.Y - sc.AbsolutePosition.Y
				if offset < 26 or offset > sc.AbsoluteSize.Y - 26 then
					sc.CanvasPosition = Vector2.new(0, math.clamp(sc.CanvasPosition.Y + (offset < 26 and -16 or 16),
						0, math.max(0, sc.AbsoluteCanvasSize.Y-sc.AbsoluteSize.Y)))
				end
				local dy = (pos.Y - start.Y + sc.CanvasPosition.Y - initialScroll) / w.scale.Scale
				local nextIndex = math.clamp(original+math.round(dy/pitch),1,#order)
				place(table.find(order,name), nextIndex)
				card.Position = O(0,y+header+math.clamp((original-1)*pitch+dy,0,(#order-1)*pitch))
			end
		end)
	end
	layout()
	return header + #order*pitch
end

-- The card model is the saved rotation. Event destinations never own this view.
function E.fieldCards(api,parent,y,width,view,fields,choose,remove,read)
	local w,O=api.window,UDim2.fromOffset
	local count,narrow=#fields,width<560
	local side=math.min(216,narrow and width-4 or math.floor((width-24)/3))
	local gap=narrow and 10 or math.floor((width-3*side)/4)
	local slots=narrow and math.min(3,count+1) or 3
	local left=math.floor((width-(narrow and side or 3*side+2*gap))/2)
	local updates,positions={},{}
	-- Inline redraw replaces the old children. Keep only numbers, keyed by field,
	-- so surviving cards glide to their new slots without retaining dead views.
	local previous=view.fieldPositions
	local function place(b,name,x,top)
		positions[name]={x=x,y=top}
		if not previous then return end
		local prior=previous[name]
		if prior then
			if prior.x==x and prior.y==top then return end
			b.Position=O(prior.x,prior.y)
		else
			b.Position=O(x,top+14)
		end
		w:animate(b,{Position=O(x,top)},"Expressive")
	end
	local function text(b,t,x,top,a,h,role,color,size)
		local l=w:label(b,t,x,top,a,h,role,color,"Center")
		w:setTextSize(l,size,role=="Caption")
		return l
	end
	local mid=math.floor(side/2)
	local function add(x,top,slot)
		local b=w:glass(parent,x,top,side,side,17,"Surface","Panel",0.48)
		local badge=w:box(b,mid-26,mid-44,52,52,26,"Accent",0.84)
		w:box(badge,15,25,22,2,1,"Accent")
		w:box(badge,25,15,2,22,1,"Accent")
		text(b,"Add field",0,mid+16,side,29,"SectionTitle","Text",19)
		local button=w:button(b,0,0,side,side,function() choose(count+1) end,17)
		if button then
			w:feedback(button,function(hot)
				w:animate(badge,{Rotation=hot and 90 or 0,BackgroundTransparency=hot and 0.68 or 0.84},"Expressive")
			end)
		end
		place(b,"add"..slot,x,top)
	end
	local function card(i,x,top)
		local name=fields[i]
		local b=w:box(parent,x,top,side,side,17,"White")
		b.Name="Field / "..name
		b.ZIndex=2
		local size=math.floor(math.min(side*0.46,side-117))
		local cy=math.floor((side-58)/2)
		local area=w:box(b,mid-size/2,cy-size/2,size,size)
		local surface=E.cardFinish(w,b,name,area,mid,cy,size,i*0.23)
		local icon=w:Thumbnail(area,api.env.image("field",name),0,0,size,"")
		if icon and w.FloatArt then w:FloatArt(icon,0,i*0.23,3.8) end
		local titleY=side-79
		text(b,name,6,titleY,side-12,31,"SectionTitle","White",side<210 and 18 or 20)
		local status=text(b,"",8,titleY+30,side-16,24,"Body","White",17)
		status.TextTransparency=0.11
		local track=w:box(b,17,side-15,side-34,4,2,"White",0.79)
		local fill=w:box(track,0,0,0,4,2,"White")
		local selectField=w:button(b,0,0,side,side,function() choose(i) end,17,true)
		if surface then surface.connect(selectField) end
		if count>1 then
			local number=w:box(b,11,11,29,29,15,function() return Color3.fromHex("151122") end,0.64)
			text(number,tostring(i),0,0,29,29,"SectionTitle","White",16)
			local minus=w:box(b,side-40,11,29,29,15,function() return Color3.fromHex("151122") end,0.64)
			w:box(minus,8,14,13,2,1,"White")
			local button=w:button(b,side-46,5,41,41,function() remove(i) end,19,true)
			if button then w:feedback(button,function(hot) w:animate(minus,{BackgroundTransparency=hot and 0.31 or 0.64}) end) end
		end
		local last
		updates[i]=function()
			local caption,progress=read(i,name)
			if status.Text~=caption then status.Text=caption end
			track.Visible=progress~=nil
			if progress~=nil and progress~=last then
				local target=O(math.floor((side-34)*math.clamp(progress,0,1)),4)
				if last and progress<last and w.animate then w:animate(fill,{Size=target},"Normal")
				else fill.Size=target end
			end
			last=progress
		end
		if previous and not previous[name] and surface then
			area.Rotation=-12
			w:animate(area,{Rotation=0},"Spring")
			surface.shine()
		end
		place(b,name,x,top)
	end
	for slot=1,slots do
		local i=slot
		if not narrow and count==1 then i=if slot==2 then 1 else 2 end
		local shift=(slot-1)*(side+gap)
		local x=left+(narrow and 0 or shift)
		local top=y+3+(narrow and shift or 0)
		if fields[i] then card(i,x,top) else add(x,top,slot) end
	end
	view.fieldPositions=positions
	view.refreshName,view.refreshPeriod="FarmFields",1
	view.refreshLocal=function() for _,update in ipairs(updates) do update() end end
	view.resume=view.refreshLocal
	view.refreshLocal()
	return side+6+(narrow and (slots-1)*(side+gap) or 0)
end

-- A common accent for the farm rotation, the picker and its matching planter.
local fieldColors={
	["Pepper Patch"]="ff4942", ["Rose Field"]="eb4386", ["Strawberry Field"]="ff4566",
	["Pine Tree Forest"]="388ede", ["Blue Flower Field"]="456ee6", ["Stump Field"]="737ae9",
	["Clover Field"]="29bb76", ["Bamboo Field"]="16bbaa", ["Cactus Field"]="6fbd38",
	["Mushroom Field"]="ea744b", ["Pumpkin Patch"]="f37c25", ["Sunflower Field"]="ffb835",
	["Pineapple Patch"]="efa334", ["Dandelion Field"]="efae64", ["Coconut Field"]="a96d44",
	["Spider Field"]="9296ce", ["Mountain Top Field"]="5dbace", ["Hub Field"]="f98934",
}

function E.cardFinish(w,base,name,art,cx,cy,side,phase)
	if not w.bind then return end
	local O=UDim2.fromOffset
	local color=Color3.fromHex(fieldColors[name] or "9979e8")
	local gradient=Instance.new("UIGradient")
	gradient.Rotation=65
	gradient.Parent=base
	local rim=w:rim(base,0.68)
	local function paint(theme)
		local shade=Color3.fromHex("151122"):Lerp(theme.Panel,0.1)
		local vivid=color:Lerp(theme.Secondary,0.06)
		gradient.Color=ColorSequence.new({
			ColorSequenceKeypoint.new(0,vivid:Lerp(shade,0.04)),
			ColorSequenceKeypoint.new(0.52,vivid:Lerp(shade,0.45)),
			ColorSequenceKeypoint.new(1,vivid:Lerp(shade,0.84)),
		})
	end
	w:bind(gradient,paint)
	local shine=w:Sheen(base,base.Size.X.Offset,base.Size.Y.Offset,17)
	local function recolor(key)
		if key==name then return end
		name=key
		color=Color3.fromHex(fieldColors[key] or "9979e8")
		paint(w.colors)
	end
	local function connect(target)
		local active=false
		local function hover(on)
			if active==on then return end
			active=on
			if on then shine() end
			w:animate(rim,{Transparency=on and 0.22 or 0.68},"Normal")
			w:animate(gradient,{Offset=Vector2.new(0,on and 0.09 or 0)},"Expressive")
			if art then
				w:animate(art,{Position=O(cx-side/2,cy-side/2-(on and 4 or 0)),Rotation=on and -7 or 0},"Expressive")
			end
		end
		if w.feedback and target:IsA("GuiButton") then
			w:feedback(target,hover)
		else
			target.MouseEnter:Connect(function() hover(true) end)
			target.MouseLeave:Connect(function() hover(false) end)
		end
	end
	if art then
		w:box(base,cx-side/2,cy-side/2,side,side,side,"White",0.9)
		local ring=w:box(base,cx-side*0.59,cy-side*0.59,side*1.18,side*1.18,side)
		w:rim(ring,0.8)
		art.ZIndex=2
		if w.Sparkle then
			w:Sparkle(base,cx-side*0.66,cy+side*0.11,15,phase)
			w:Sparkle(base,cx+side*0.61,cy-side*0.29,11,phase+0.44)
		end
	end
	return {connect=connect,recolor=recolor,shine=shine}
end

-- A field is picked in one action. Search keeps the existing ordering and
-- excludes only the options already removed by the caller.
function E.chooseField(api,items,fn,current)
	local w=api.window
	local title=current and "Change field" or "Add field"
	if not w.Overlay then return w:Choose(items,fn,title,true) end
	local a,h=math.min(w.W-28,796),math.min(w.H-28,534)
	local p=w:Overlay(a,h)
	local slim=a<550
	local cols=slim and 1 or a>=730 and 3 or 2
	local top=slim and 108 or 69
	w:label(p,title,20,10,slim and a-110 or 185,42,"SectionTitle")
	w:DragWindow(w:box(p,0,0,slim and a-99 or 196,50))
	w:Action(p,"Close",a-91,12,76,function() w:Close() end,false,38)
	local railW=slim and a-32 or a-302
	local rail=w:box(p,slim and 16 or 197,slim and 56 or 12,railW,39,12,"Surface",0.15)
	w:icon(rail,"Search",13,11,17)
	local input=w:label(rail,"",40,0,railW-81,39,"Body","Text","Left",true)
	input.PlaceholderText="Find a field"
	w:icon(rail,"Close",railW-26,13,13,"Muted")
	w:button(rail,railW-39,0,39,39,function() input.Text="" end,12)
	local sc=w:Scroll(p,15,top,a-27,h-top-12)
	local empty=w:label(sc,"No matching fields",0,6,a-34,50,"Body","Muted","Center")
	local gap=8
	local pitch=math.floor((a-34+gap)/cols)
	local width=pitch-gap
	local rowHeight=slim and 58 or h<470 and 50 or 64
	local buttons={}
	for i,item in ipairs(items) do
		local selected=item.name==current
		local tile=w:box(sc,0,0,width,rowHeight,14,"Panel",0.1)
		tile.Name=item.name
		local accent=Color3.fromHex(fieldColors[item.name] or "9979e8")
		local tint=w:box(tile,0,0,width,rowHeight,14,function() return accent end,selected and 0.63 or 0.89)
		local border=w:rim(tile,selected and 0.24 or 0.92)
		local side=rowHeight-14
		local image=pickerIcon(w,tile,item.image,8,7,side)
		local name=w:label(tile,item.name,side+16,0,width-side-(selected and 41 or 23),rowHeight,"SectionTitle")
		w:setTextSize(name,17)
		name.TextWrapped=true
		if selected then w:box(tile,width-20,math.floor(rowHeight/2)-4,8,8,4,"Accent") end
		local button=w:button(tile,0,0,width,rowHeight,function()
			w:Close()
			fn(item)
		end,14,true)
		w:feedback(button,function(hot,pressed)
			w:animate(tint,{BackgroundTransparency=pressed and 0.44 or hot and 0.69 or selected and 0.63 or 0.89})
			w:animate(border,{Transparency=hot and 0.4 or selected and 0.24 or 0.92})
			w:animate(image,{Rotation=hot and -7 or 0},"Normal")
		end)
		buttons[i]=tile
	end
	local first
	local function filter()
		local query=string.lower(input.Text):match("^%s*(.-)%s*$")
		local n=0
		first=nil
		for i,item in ipairs(items) do
			local b=buttons[i]
			b.Visible=item.name:lower():find(query,1,true)~=nil
			if b.Visible then
				local target=UDim2.fromOffset((n%cols)*pitch,math.floor(n/cols)*(rowHeight+gap))
				if b.Position~=target then b.Position=target end
				n+=1
				first=first or item
			end
		end
		empty.Visible=n==0
		sc.CanvasSize=UDim2.fromOffset(0,math.ceil(n/cols)*(rowHeight+gap))
		sc.CanvasPosition=Vector2.zero
	end
	input:GetPropertyChangedSignal("Text"):Connect(filter)
	input.FocusLost:Connect(function(enter)
		if enter and first and w.popup==p.Parent then
			w:Close()
			fn(first)
		end
	end)
	filter()
	if not w.mobile then input:CaptureFocus() end
	return input
end

function E.rankList(api,parent,y,a,names,ranks,icons,onSaved,options)
	local w,O=api.window,UDim2.fromOffset
	local sc=parent:IsA("ScrollingFrame") and parent or parent:FindFirstAncestorWhichIsA("ScrollingFrame")
	local opts=options or {}
	local selected,folders=opts.selected,opts.folders
	local rows,index,byRank={},{},{}
	for i,name in ipairs(names) do
		local rank=ranks[name] or 256+i
		if not byRank[rank] then
			byRank[rank]={}
			table.insert(rows,byRank[rank])
			index[byRank[rank]]=rank
		end
		table.insert(byRank[rank],name)
	end
	table.sort(rows,function(l,r)return index[l]<index[r]end)
	local cards,numbers,badges={},{},{}
	local startY=y+(opts.title and 40 or 4)
	local function layout(skip)
		for i,row in ipairs(rows) do
			local goal=O(0,startY+(i-1)*52)
			if not skip then cards[row].Position=goal
			elseif row~=skip and numbers[row].Text~=tostring(i) then
				w:animate(cards[row],{Position=goal},"Fast")
			end
			numbers[row].Text=tostring(i)
		end
	end
	local function commit(change,rebuild)
		local old,flags,titles=table.clone(ranks),selected and table.clone(selected),folders and table.clone(folders)
		change()
		for i,row in ipairs(rows) do
			for _,name in ipairs(row) do
				ranks[name]=i
				if folders and #row==1 then folders[name]=nil end
			end
		end
		local ok=(api.env.sessionOnly and api.env.sessionOnly()) or saveEdit(api)
		if not ok then
			for _,name in ipairs(names) do
				ranks[name]=old[name]
				if selected then selected[name]=flags[name] end
				if folders then folders[name]=titles[name] end
			end
			w:Notify("Could not save priorities")
		end
		onSaved(rebuild or not ok)
		return ok
	end
	local function iconAt(p,name,x,top,size)
		local spec=icons[name]
		if not spec then return end
		if spec.background then
			local tile=w:box(p,x,top,size,size,math.floor(size/6))
			tile.BackgroundTransparency=0
			tile.BackgroundColor3=spec.background
		end
		if spec.image then
			local bear=name=="Bear Morph"
			local inset=bear and 0 or 1
			local image=w:Thumbnail(p,spec.image,x+inset,top+inset,size-2*inset,"",spec.tint)
			if bear then
				image.ScaleType=Enum.ScaleType.Crop
				local corner=Instance.new("UICorner")
				corner.CornerRadius=UDim.new(0,math.floor(size/6))
				corner.Parent=image
			end
		end
	end
	local function title(row)
		return folders and folders[row[1]] or table.concat(row,", ")
	end
	local function edit(row)
		local width=math.min(w.W-42,410)
		local h=math.min(w.H-64,176+#row*46)
		local modal=w:Overlay(width,h)
		w:label(modal,"Equal priority  ·  "..#row,18,8,width-36,34,"SectionTitle","Accent")
		local rail=w:box(modal,16,48,width-114,40,11,"Surface",0.15)
		local input=w:label(rail,folders[row[1]] or "",10,0,width-134,40,"ControlLabel","Text","Left",true)
		input.PlaceholderText="Folder name"
		w:Action(modal,"Save",width-90,49,74,function()
			local name=input.Text:match("^%s*(.-)%s*$")
			if #name>96 or name:find("%c") then w:Notify("Use a shorter, single-line name") return end
			w:Close()
			commit(function() for _,n in ipairs(row) do folders[n]=name~="" and name or nil end end,true)
		end,true)
		local list=w:Scroll(modal,14,97,width-28,h-159,#row*46)
		for i,name in ipairs(row) do
			local top=(i-1)*46
			iconAt(list,name,4,6+top,34)
			w:label(list,name,48,top,width-158,46,"Body")
			w:Action(list,"Move out",width-110,top+6,76,function()
				w:Close()
				commit(function()
					table.remove(row,i)
					table.insert(rows,table.find(rows,row)+1,{name})
				end,true)
			end,false,34)
		end
		w:Action(modal,"Ungroup",16,h-53,110,function()
			w:Close()
			commit(function()
				local at=table.find(rows,row)
				table.remove(rows,at)
				for i,name in ipairs(row) do table.insert(rows,at+i-1,{name}) end
			end,true)
		end,false)
		w:Action(modal,"Done",width-98,h-53,82,function() w:Close() end,true)
	end
	if opts.title then w:label(parent,opts.title,5,y,a-10,38,"SectionTitle","Accent") end
	for _,row in ipairs(rows) do
		local card=w:box(parent,0,0,a,47,11,"Surface",0.48)
		cards[row]=card
		numbers[row]=w:label(card,"",2,0,30,47,"Body","Accent","Center")
		if w.GripIcon then w:GripIcon(card,37,15,17,"Muted") end
		local badge=w:box(card,62,3,41,41,9,"Accent",#row>1 and 0.79 or 1)
		badges[row]=badge
		local right=opts.switches and 76 or selected and 48 or 4
		local span=a-111-right-40
		if #row>1 then
			for i=1,math.min(4,#row) do iconAt(badge,row[i],3+(i-1)%2*18,3+math.floor((i-1)/2)*18,17) end
			w:label(card,title(row),111,1,span,24,"SectionTitle")
			w:label(card,#row.." equal  ·  Tap to edit",111,23,span,21,"Description","Muted")
			w:button(card,62,0,span+49,47,function()edit(row)end)
		else
			iconAt(badge,row[1],2,2,37)
			w:label(card,row[1],111,0,span,47,"Body")
		end
		local top=w:button(card,a-right-40,2,40,43,function()
			local from=table.find(rows,row)
			if from==1 then return end
			if commit(function()table.insert(rows,1,table.remove(rows,from))end) then
				layout(true)
				local delta=parent.AbsolutePosition.Y-sc.AbsolutePosition.Y+startY*w.scale.Scale
				sc.CanvasPosition=Vector2.new(0,math.max(0,sc.CanvasPosition.Y+delta-8))
			end
		end)
		w:label(card,"↑",a-right-40,0,40,47,"SectionTitle","Muted","Center")
		w:Tooltip(top,"Move to first place")
		if opts.switches then
			local sw=opts.switches[row[1]]
			w:Toggle(card,a-63,10,sw.Get,sw.Set)
		elseif selected then
			local empty=w:label(card,"☆",a-46,0,42,47,"SectionTitle","Muted","Center")
			local filled=w:label(card,"★",a-46,0,42,47,"SectionTitle","Accent","Center")
			w:setTextSize(empty,23) w:setTextSize(filled,23)
			local function paint(active,instant)
				w:animate(filled,{TextTransparency=active and 0 or 1},instant and 0 or "Fast")
				w:animate(empty,{TextTransparency=active and 1 or 0},instant and 0 or "Fast")
			end
			paint(selected[row[1]],true)
			w:button(card,a-48,0,48,47,function()
				local enable=not selected[row[1]]
				if commit(function() for _,name in ipairs(row) do selected[name]=enable end end) then paint(enable) end
			end)
		end
		local handle=w:box(card,0,0,62,47)
		w:dragOn(handle,function(start)
			local original=table.find(rows,row)
			local initial,scrolling=sc.CanvasPosition.Y,sc.ScrollingEnabled
			sc.ScrollingEnabled=false
			card.ZIndex,card.BackgroundTransparency=5,0.12
			local dest,merge=original,nil
			local function preview(to)
				local from=table.find(rows,row)
				if from~=to then table.insert(rows,to,table.remove(rows,from)) layout(row) end
			end
			local previewTile
			local function highlight(nextRow)
				if merge==nextRow then return end
				if previewTile then previewTile:Destroy() previewTile=nil end
				card.Visible=not nextRow
				if merge then
					w:animate(badges[merge],{BackgroundTransparency=#merge>1 and 0.79 or 1},"Fast")
					w:animate(cards[merge],{BackgroundTransparency=0.48},"Fast")
				end
				merge=nextRow
				if merge then
					-- Include both sides even when one side already contains four tokens.
					previewTile=w:box(cards[merge],62,3,41,41,9,"Active",0)
					local members={merge[1],row[1],merge[2] or row[2],merge[2] and row[2] or merge[3] or row[3]}
					for i,name in ipairs(members) do iconAt(previewTile,name,3+(i-1)%2*18,3+math.floor((i-1)/2)*18,17) end
					local scale=Instance.new("UIScale")
					scale.Scale=0.8
					scale.Parent=previewTile
					w:animate(scale,{Scale=1},"Spring")
					w:animate(badges[merge],{BackgroundTransparency=0.27},"Fast")
					w:animate(cards[merge],{BackgroundTransparency=0.06},"Fast")
				end
			end
			local cursor,edge,active=start,0,true
			local function update(pos)
				cursor=pos
				local scale=w.scale.Scale
				local offset=pos.Y-sc.AbsolutePosition.Y
				edge=offset<28 and -1 or offset>sc.AbsoluteSize.Y-28 and 1 or 0
				local dy=(pos.Y-start.Y+sc.CanvasPosition.Y-initial)/scale
				local slot=original+dy/52
				dest=math.clamp(math.round(slot),1,#rows)
				local x=(pos.X-parent.AbsolutePosition.X)/scale
				-- Only the icon is a drop zone. Overshooting either end always sorts.
				if opts.groupable and dest~=original and x>=62 and x<=105 and math.abs(slot-dest)<0.39 then
					preview(original)
					highlight(rows[dest])
				else
					highlight(nil)
					preview(dest)
				end
				card.Position=O(merge and 52 or 0,startY+math.clamp((original-1)*52+dy,0,(#rows-1)*52))
				card.BackgroundTransparency=merge and 0.68 or 0.12
			end
			task.spawn(function()
				while active and card.Parent and sc.Parent do
					local dt=task.wait()
					if active and edge~=0 and sc.Parent and card.Parent then
						sc.CanvasPosition=Vector2.new(0,math.clamp(sc.CanvasPosition.Y+edge*math.min(dt,0.05)*550,0,math.max(0,sc.AbsoluteCanvasSize.Y-sc.AbsoluteSize.Y)))
						update(cursor)
					end
				end
			end)
			w.afterDrag=function()
				active=false
				if sc.Parent then sc.ScrollingEnabled=scrolling end
				if not card.Parent then return end
				card.ZIndex,card.BackgroundTransparency=1,0.48
				if merge then
					local other=merge
					highlight(nil)
					commit(function()
						table.remove(rows,original)
						local label=folders[other[1]] or folders[row[1]]
						for _,name in ipairs(other) do folders[name]=label end
						for _,name in ipairs(row) do
							table.insert(other,name)
							folders[name]=label
							if selected then selected[name]=selected[other[1]]==true end
						end
					end,true)
				else
					if original~=dest then commit(function()end) end
					w:animate(card,{Position=O(0,startY+(dest-1)*52)},"Spring")
				end
			end
			return update
		end)
	end
	layout()
	return startY-y+#rows*52
end

local namesByKind = {
	["BQs To Buy"] = { "misc", "bqbuyconf" },
	["BQs To Delete"] = { "misc", "bqdelconf" },
	Mutations = { "hive", "mutas3" },
	Materials = { "toys", "materials2" },
}
local mobs = {
	"Field Cogmowers",
	"Quest Cogmowers",
	"Golden Cogmowers",
	"Field Mechsquitoes",
	"Quest Mechsquitoes",
	"Field Mega Mechsquitoes",
	"Quest Mega Mechsquitoes",
	"Cogturrets",
}
local function materialDefault(name)
	if name=="Stinger" then return {false,15,1,{},false,true} end
	return {false,name=="Super Smoothie" and 20 or 15,1,{},true,false,false,false}
end
function E.firstRound(value)
	if type(value)=="table" then
		for i=1,25 do if not value["Round "..i] then return i end end
		return 26
	end
	return value or 1
end
local function materialPanel(w,detail,width,row,rule,update,cfg,field)
	local drive,dice = field=="driverules",field=="dicerules"
	local name,y = row.id,0
	local function toggle(text,index,filter)
		local function get()
			local v=rule(row)[index]
			if index=="buy" then return (cfg.buydrives or {})[name:match("^(%a+)")] == true end
			if filter then return not (v and v[text]) end
			if not drive and not dice and (index==5 and name~="Stinger" or index==6 and name=="Stinger") then return v~=false end
			return v==true
		end
		local long=#text*9>width-67
		local height=long and (width<300 and 65 or 48) or 38
		local line=w:box(detail,0,y,width,height)
		w:RowHover(line)
		w:label(line,text,6,0,width-72,height,"Body").TextWrapped=true
		local render=w:Toggle(line,width-56,(height-26)/2,get,function(on)
			if filter then
				local blocked=table.clone(rule(row)[index] or {})
				blocked[text]=not on or nil
				update(row,index,blocked)
			else
				update(row,index,on)
			end
		end)
		y+=height
		return render
	end
	local function slider(text,index,max,min)
		min=min or 1
		w:label(detail,text,6,y,width-68,30,"Body")
		local function get()
			local n=rule(row)[index]
			if index==6 and dice then return n or row.goal end
			if name=="Gumdrops" and index==2 then return math.max(min,tonumber(n) or min) end
			return index==3 and E.firstRound(n) or n
		end
		local function display(n) return index==3 and (n==26 and "Off" or "R"..n.."+") or tostring(n) end
		local value=w:label(detail,display(get()),width-61,y,55,30,"SectionTitle","Accent","Right")
		local pending,draw,legacyHint
		draw=w:Slider(detail,15,y+39,width-30,min,max,1,function() return pending or math.min(get(),max) end,function(n)
			pending=n
			value.Text=display(n)
			w.afterDrag=function()
				update(row,index,pending)
				pending=nil
				value.Text=display(get())
				if index==3 and row.rangeInput then row.rangeInput.Text=tostring(get())..(get()==25 and "" or "-25") end
				if legacyHint and type(rule(row)[3])=="number" then legacyHint.Text="Active from this round onward." end
				draw(math.min(get(),max))
			end
		end,30)
		if index==3 then
			row.refreshRounds=function() value.Text=display(get()) draw(math.min(get(),max)) end
		end
		y+=61
		if index==3 and type(rule(row)[3])=="table" then
			local old=rule(row)[3]
			for n=get()+1,25 do
				if old["Round "..n] then
					legacyHint=w:label(detail,"Custom rounds: "..E.roundText(old)..". Move the slider to replace.",0,y,width,64,"Caption","Muted")
					legacyHint.TextWrapped=true
					y+=64
					break
				end
			end
		end
	end
	slider("First round",3,25)
	local function roundsText()
		local current = rule(row)[3]
		if type(current)=="number" then return current==25 and "25" or current.."-25" end
		return E.roundText(current)
	end
	local x=width<300 and 115 or 142
	w:label(detail,"Active rounds",6,y,x-9,38,"Body")
	local box=w:box(detail,x,y,width-x-6,38,10,"Surface",0.15)
	local input=w:label(box,roundsText(),10,0,width-x-26,38,"Body","Text","Left",true)
	input.PlaceholderText="1-4, 8, 12-25"
	input.FocusLost:Connect(function()
		local allowed=E.parseRounds(input.Text)
		if allowed then
			update(row,3,allowed)
			row.refreshRounds()
		else w:Notify("Use rounds 1–25 or None.") end
		input.Text=roundsText()
	end)
	row.rangeInput=input
	y+=49
	local function heading(title)
		w:box(detail,6,y+3,width-12,1,nil,"Muted",0.79)
		w:label(detail,title,6,y+9,width-12,33,"SectionTitle","Accent")
		y+=43
	end
	if drive then
		heading("Purchases")
		toggle("Buy with cogs","buy")
		slider("Keep in inventory",2,4,0)
		heading("Digital Bee")
		toggle("Require Digital Bee",5)
		toggle("Ignore quests at 5 drives",6)
		toggle("Reset to use multiple drives",7)
		heading("Quest types")
		for _,label in ipairs({"Honey","Blue Pollen","Red Pollen","White Pollen","Goo","Convert Pollen","Quest Cogmowers","Quest Mechsquitoes","Quest Mega Mechsquitoes"}) do
			toggle(label,4,true)
		end
	elseif dice then
		local deny=name=="No Dice"
		local function hint(text)
			local h=22*math.ceil(#text*9/math.max(width,1))+8
			w:label(detail,text,0,y,width,h,"Description","Muted").TextWrapped=true
			y+=h
		end
		if deny then
			hint("Matching targets block every dice type, even priority 1. Glitter is separate.")
		else
			if name~="Glitter" then
				slider("Priority (1 first)",2,3)
				hint("Lowest number wins among matching dice. If none match, no dice roll.")
			else
				hint("Once per round. Respects Glitter Interval, independently of dice.")
			end
			slider("Target boost",6,4)
		end
		heading("Quest type")
		hint("Named field tasks take priority. For a shared target, any enabled type matches.")
		for _,label in ipairs({"Pollen","Honey","Goo"}) do toggle(label,4,true) end
		heading("Quest layout")
		hint("Counts distinct fields in the original quest, even after one is done.")
		for _,label in ipairs({"No named field","One field","Multiple fields"}) do toggle(label,4,true) end
		toggle("Require 2+ fields of this color",5)
		heading("Quest color")
		hint("For general Honey or Goo, the farming preset supplies the color.")
		for _,label in ipairs({"Blue","Red","White","Mixed"}) do toggle(label,4,true) end
		heading("Target fields")
		hint("Checks the actual farming field, including Best Field for Honey or Goo. All filters above still apply.")
		local fields={"Bamboo Field","Blue Flower Field","Cactus Field","Clover Field","Coconut Field","Dandelion Field","Mountain Top Field","Mushroom Field","Pepper Patch","Pine Tree Forest","Pineapple Patch","Pumpkin Patch","Rose Field","Spider Field","Strawberry Field","Stump Field","Sunflower Field"}
		local renders={}
		local function batch(on)
			local blocked=table.clone(rule(row)[4])
			for _,label in ipairs(fields) do blocked[label]=not on or nil end
			update(row,4,blocked)
			for label,render in pairs(renders) do render(not rule(row)[4][label]) end
		end
		local half=math.floor((width-8)/2)
		w:Action(detail,"All fields",0,y,half,function() batch(true) end)
		w:Action(detail,"No fields",half+8,y,half,function() batch(false) end)
		y+=46
		for _,label in ipairs(fields) do renders[label]=toggle(label,4,true) end
	else
		heading("Usage")
		if name=="Stinger" then
			toggle("Auto Stinger",6)
			toggle("Auto Star Saw",5)
			toggle("Use on timer, even without mobs",7)
			slider("Interval (seconds)",2,120)
		else
			slider((name=="Snowflake" or name=="Gumdrops") and "Interval (seconds)" or "Interval (minutes)",2,60,name=="Gumdrops" and 2 or 1)
			toggle("Use without a Passive",5)
			w:label(detail,"Otherwise require a selected Passive",0,y,width,44,"Caption","Accent").TextWrapped=true
			y+=44
			for i,label in ipairs({"Pop Star","Scorching Star","Gummy Star"}) do toggle(label,i+5) end
		end
		heading(name=="Stinger" and "Mobs" or "Quest types")
		for _,label in ipairs(name=="Stinger" and mobs or {"Honey","Blue Pollen","Red Pollen","White Pollen","Goo","Convert Pollen"}) do
			toggle(label,4,true)
		end
		if not cfg.materialsenabled then
			w:label(detail,"Enable Auto Use Materials to use these rules.",0,y,width,55,"Description").TextWrapped=true
			y+=55
		end
	end
	detail.CanvasSize=UDim2.fromOffset(0,y+8)
end

-- Keep the displayed game text intact, including line breaks.
function E.captureUpgrade(screen,cache)
	if not screen or not screen.Visible then return end
	local buttons = screen:FindFirstChild("ButtonFrame")
	if not buttons then return end
	for _,card in ipairs(buttons:GetChildren()) do
		local title = card:FindFirstChild("TextTitle")
		if not title or not card.Visible or not title.Visible then continue end
		local name = title.ContentText or title.Text
		name = name:match("%[([^%]]+)%]") or name:match("^%s*(.-)%s+LVL") or name
		if name == "Refractor" then name = "Refactor" end
		if not name or not effects[name] then continue end
		for _,node in ipairs(card:GetDescendants()) do
			local key = node.Name:lower()
			if node:IsA("TextLabel") and node.Visible and (key:find("desc",1,true) or key=="textinfo" or key=="effect" or key=="texteffect") then
				local text = node.ContentText
				if text and text:find("%S") and text ~= "Label" then cache[name] = text break end
			end
		end
	end
end

function E.upgradeRows(api,names)
	local cfg = api.env.config.rbc
	local grades = upgradeGrades[cfg.preset] or {}
	local colors = {S="57D8AE",A="82B9FF",B="E9C974",C="F59470",D="DF829E"}
	local income = cfg.cogupgrades and api.env.incomeUpgrades and api.env.incomeUpgrades() or {}
	local rows = {}
	for i,name in ipairs(names) do
		local grade = grades[name]
		local live = api.env.upgradeText and api.env.upgradeText[name]
		rows[i] = {
			id=name, grade=grade, color=grade and Color3.fromHex(colors[grade]),
			original=live ~= nil, tip=live or effects[name] or "No description available.", hint=cfg.preset == "Blue" and blueHints[name] or nil,
			managed=table.find(income,name) ~= nil,
		}
	end
	table.sort(rows,function(a,b)
		local x,y = gradeOrder[a.grade] or 6,gradeOrder[b.grade] or 6
		if x == y then return a.id < b.id end
		return x < y
	end)
	return rows
end

local function profileSearch(w,parent,x,y,width,hint)
	local rail=w:box(parent,x,y,width,38,12,"Surface",0.15)
	w:icon(rail,"Search",12,11,17)
	local search=w:label(rail,"",38,0,width-76,38,"Body","Text","Left",true)
	search.PlaceholderText=hint
	w:label(rail,"×",width-38,0,38,38,"SectionTitle","Muted","Center")
	w:button(rail,width-38,0,38,38,function() search.Text="" end)
	return search
end

local function headshot(w,parent,id,x,y,size)
	local img=w:box(parent,x,y,size,size,12,"Surface",0.4,"ImageLabel")
	img.Image="rbxthumb://type=AvatarHeadShot&id="..id.."&w=150&h=150"
end

function E.profileHome(api,K,state,player,history,parent,y,width)
	local w=api.window
	local card=w:box(parent,0,y,width,132,16,"Surface",0.48)
	local narrow=width<460
	local split=narrow and width or math.floor(width*0.52)
	headshot(w,card,player.UserId,14,16,62)
	w:label(card,player.DisplayName,88,12,split-98,26,"SectionTitle")
	w:label(card,"@"..player.Name,88,38,split-98,22,"Body","Accent")
	w:label(card,"User ID · "..player.UserId,88,60,split-98,21,"Description","Muted")
	local x=narrow and 14 or split
	local top=narrow and 90 or 12
	local space=width-x-14
	w:label(card,"Active profile",x,top,space,20,"Description","Muted")
	local active=w:label(card,"",x,top+20,space,28,"SectionTitle","Accent")
	local status=w:label(card,"",x,top+48,space,22,"Description")
	local h=narrow and 204 or 125
	card.Size=UDim2.fromOffset(width,h)
	local auto=w:label(card,"",14,h-38,width-28,28,"Body")
	K.updateHome=function()
		if not card.Parent then return end
		active.Text=state.config or "Session"
		status.Text=K.status
		auto.Text="Autoload  ·  "..(K.account.autoload~=false and K.account.profile or "Off")
	end
	K.updateHome()
	w:Action(parent,"Manage profiles",0,y+h+12,width,function()
		E.profiles(api,K,state,history)
	end,true)
	return h+62
end

function E.atlas(api,K)
	local w=api.window
	local a,h=math.min(w.W-28,780),w.H-28
	local p=w:Overlay(a,h)
	w:Action(p,"‹ Back",12,12,82,function() w:Close() end)
	w:label(p,"Atlas Import",108,12,a-124,38,"SectionTitle")
	w:DragWindow(w:box(p,100,0,a-108,58))
	local search=profileSearch(w,p,12,62,a-24,"Find Atlas profile")
	local count=w:label(p,"",16,106,a-32,30,"Description","Muted")
	local list=w:Scroll(p,12,140,a-24,h-210)
	local span=a-32
	local rows,importRow
	local function draw()
		list:ClearAllChildren()
		local q=search.Text:lower()
		local n,available,done=0,0,0
		for _,row in ipairs(rows) do
			if row.status=="Imported" then done+=1 elseif not row.target then available+=1 end
			if not row.name:lower():find(q,1,true) then continue end
			local card=w:box(list,0,n*68,span,62,12,"Surface",0.42)
			local tone=row.target and row.status~="Imported" and "Muted" or "Accent"
			w:box(card,12,15,4,32,2,tone,0.12)
			w:label(card,row.name,28,5,span-146,28,"ControlLabel")
			local sub=row.status=="Name taken" and "Local profile already exists" or row.status=="Imported" and "Local copy" or "Ready to import"
			if row.target and row.target~=row.name then sub=sub.." → "..row.target end
			w:label(card,sub,28,32,span-146,22,"Description",tone)
			if row.target then
				w:label(card,row.status=="Imported" and "● Imported" or "Name taken",span-110,10,102,40,"Body",tone,"Center")
			else
				w:Action(card,"Import",span-104,12,92,function() importRow(row.name) end)
			end
			n+=1
		end
		count.Text=done.." imported  ·  "..available.." available  ·  "..(#rows-done-available).." name conflicts"
		if n==0 then w:label(list,#rows==0 and "No Atlas profiles found" or "No matches",0,8,span,40,"Body","Muted","Center") end
		list.CanvasSize=UDim2.fromOffset(0,n*68)
	end
	local function refresh()
		rows=K.atlasRows()
		draw()
		if K.updateAtlas then K.updateAtlas(rows) end
	end
	local importing=false
	importRow=function(name)
		if importing then return end
		importing=true
		local ok,message=pcall(function()
			if name then return K.importAtlas(name) end
			return K.migrate()
		end)
		importing=false
		refresh()
		if K.updateHome then K.updateHome() end
		w:Notify(ok and message or "Import failed · "..tostring(message))
	end
	search:GetPropertyChangedSignal("Text"):Connect(draw)
	local half=math.floor((a-34)/2)
	w:Action(p,"Refresh",12,h-54,half,refresh)
	w:Action(p,"Import missing",22+half,h-54,half,function() importRow() end,true)
	refresh()
end

-- Device profiles share one ordered list. Only the account file owns autoload.
function E.profiles(api,K,state,history)
	local w=api.window
	local a,h=w.W-28,w.H-28
	local p=w:Overlay(a,h)
	local layer=w.popup
	local compact=a<650
	local left=compact and a-24 or math.floor((a-36)*0.43)
	local right=compact and left or a-left-36
	local height=h-74
	local browser=w:box(p,12,62,left,height,16,"Panel",0.18)
	local editor=w:box(p,compact and 12 or left+24,62,right,height,16,"Panel",0.18)
	local list=w:Scroll(browser,6,48,left-12,height-56)
	local detail=w:Scroll(editor,12,8,right-24,height-16)
	local width=right-33
	local function input(parent,x,y,size,hint)
		local bg=w:box(parent,x,y,size,38,11,"Surface",0.15)
		local box=w:label(bg,"",10,0,size-20,38,"Body","Text","Left",true)
		box.PlaceholderText=hint
		return box
	end
	local search=profileSearch(w,browser,8,6,left-16,"Find profile")
	local selected=state.config
	local names,accounts,confirm,untilTime
	local creating=false
	local function page(open)
		editor.Visible=not compact or open
		browser.Visible=not compact or not open
	end
	page(false)
	w:Action(p,"‹ Back",12,12,78,function()
		if compact and editor.Visible then page(false) else w:Close() end
	end)
	local title=w:label(p,"Profiles",102,12,a-228,38,"SectionTitle")
	w:DragWindow(w:box(p,94,0,a-226,58))

	local function approved(key)
		if confirm==key and os.clock()<untilTime then confirm=nil return true end
		confirm,untilTime=key,os.clock()+6
		w:Notify(key.." · press again within 6s")
		return false
	end
	local draw,render,refresh
	local busy=false
	local function run(label,fn)
		if busy or w.popup~=layer then return end
		busy=true
		local original=selected
		local ok,message=pcall(fn)
		busy=false
		history.record(label,original or "Session",not ok and "Operation failed" or nil)
		if not ok then api.Notify("Settings",tostring(message)) return end
		if w.popup~=layer then return end
		confirm=nil
		if message then w:Notify(message) end
		refresh()
	end
	local users={}
	local function identity(id,parent,y)
		headshot(w,parent,id,0,y+3,44)
		local display=w:label(parent,"User "..id,54,y,width-145,24,"ControlLabel")
		local handle=w:label(parent,"ID "..id,54,y+24,width-145,22,"Description","Muted")
		task.spawn(function()
			local ok,user=pcall(function()
				return users[id] or game:GetService("UserService"):GetUserInfosByUserIdsAsync({tonumber(id)})[1]
			end)
			if not ok or not user or not display.Parent then return end
			users[id]=user
			display.Text=user.DisplayName
			handle.Text="@"..user.Username.." · "..id
		end)
	end
	render=function()
		detail:ClearAllChildren()
		detail.CanvasPosition=Vector2.zero
		local name=selected
		local y=0
		local function heading(text)
			w:label(detail,text,0,y,width,36,"SectionTitle","Accent")
			y+=40
		end
		local function pair(label,fn,other,second,primary)
			local half=math.floor((width-8)/2)
			w:Action(detail,label,0,y,half,fn,primary)
			w:Action(detail,other,half+8,y,width-half-8,second)
			y+=46
		end
		if creating or not name then
			heading("New profile")
			local box=input(detail,0,y,width,"Profile name")
			y+=48
			local function create(src)
				run("Create",function()
					local target=box.Text
					K.lastImport=nil
					K.create(target,src())
					selected,creating=target,false
					search.Text=""
					local message="Created "..target
					if K.lastImport and K.describeImport then
						local summary=K.describeImport(K.lastImport)
						if summary~="" then message=message.."\n"..summary end
					end
					return message
				end)
			end
			pair("From current",function() create(K.current) end,"Defaults",function() create(K.default) end,true)
			heading("Import JSON")
			local raw=input(detail,0,y,width,"Paste JSON · uses the name above")
			y+=48
			pair("Import",function() create(function() return K.parse(raw.Text) end) end,"Cancel",function()
				creating=false page(false) render()
			end,true)
		else
			heading(name==state.config and "Active · "..name or name)
			pair("Load",function() run("Load",function() K.switch(name) return "Loaded "..name end) end,
				"Save active",function() run("Save active",function() K.flush(true) return "Saved "..state.config end) end,true)
			local box=input(detail,0,y,width,"New name for rename or copy")
			y+=46
			pair("Rename",function()
				run("Rename",function() K.rename(name,box.Text) selected=box.Text search.Text="" end)
			end,"Duplicate",function()
				run("Duplicate",function() K.duplicate(name,box.Text) selected=box.Text search.Text="" end)
			end)
			heading("Autoload")
			for _,id in ipairs(accounts[name] or {}) do
				identity(id,detail,y)
				w:Action(detail,"Unlink",width-84,y+5,84,function()
					run("Unlink",function() K.assign(id,nil,name) end)
				end)
				y+=56
			end
			local account=input(detail,0,y,width-88,"@username or UserId")
			w:Action(detail,"Link",width-80,y,80,function()
				local query=account.Text:match("^%s*@?(.-)%s*$")
				if query=="" then w:Notify("Enter a username or UserId") return end
				local ok,id=pcall(function()
					local players=game:GetService("Players")
					if query==tostring(players.LocalPlayer.UserId) or query:lower()==players.LocalPlayer.Name:lower() then
						return tostring(players.LocalPlayer.UserId)
					end
					if query:match("^%d+$") then
						local n=tonumber(query)
						assert(n>0 and n<2^53)
						players:GetNameFromUserIdAsync(n)
						return string.format("%.0f",n)
					end
					return tostring(players:GetUserIdFromNameAsync(query))
				end)
				if w.popup~=layer or not account.Parent or selected~=name then return end
				if not ok then w:Notify("Account lookup failed") return end
				local old
				for key,ids in pairs(accounts) do if table.find(ids,id) then old=key end end
				if old==name then w:Notify("Already linked") return end
				if old and not approved("Move "..id.." from "..old.." to "..name.."?") then return end
				run("Link",function() K.assign(id,name,old) end)
			end,true)
			y+=44
			w:Action(detail,"Fill my username",0,y,width,function()
				account.Text=game:GetService("Players").LocalPlayer.Name
			end,false,32)
			y+=42
			heading("Tools & recovery")
			local function danger(label,fn)
				return function() if approved(label.." "..name.."?") then run(label,fn) end end
			end
			pair("Compare",function()
				run("Compare",function()
					local paths,details=K.compare(name,api.UI.SettingsRegistry)
					api.editors.profileDiff(api,name,paths,details)
				end)
			end,"Copy JSON",function() run("Export",function()
				assert(setclipboard(K.export(name))~=false,"Clipboard unavailable")
				return "JSON copied"
			end) end)
			pair("Restore",danger("Restore",function() K.switch(name,"restore") end),
				"Reset",danger("Reset",function() K.switch(name,"reset") end))
			pair("Overwrite",danger("Overwrite with current settings:",function() K.overwrite(name) return "Saved "..name end),
				"Delete",danger("Delete",function() K.delete(name) selected=state.config page(false) end))
		end
		detail.CanvasSize=UDim2.fromOffset(0,y+6)
	end
	draw=function()
		list:ClearAllChildren()
		local q=search.Text:lower()
		local rows={}
		local span=left-20
		for i,name in ipairs(names) do
			if not name:lower():find(q,1,true) then continue end
			local card=w:box(list,0,#rows*54,span,50,12,name==selected and "Accent" or "Surface",name==selected and 0.72 or 0.55)
			table.insert(rows,card)
			local ids=accounts[name] or {}
			if ids[1] then headshot(w,card,ids[1],34,7,36) end
			local x=ids[1] and 78 or 38
			w:label(card,name,x,2,span-x-6,25,"ControlLabel")
			local sub=#ids>0 and "Autoload · "..#ids or "Local"
			w:label(card,name==state.config and "Active · "..sub or sub,x,26,span-x-6,20,"Description",name==state.config and "Accent" or "Muted")
			w:RowHover(card)
			local inset=q=="" and 32 or 0
			w:button(card,inset,0,span-inset,50,function()
				selected,creating,confirm=name,false,nil
				page(true) draw() render()
			end,12,true)
			if q~="" then continue end
			local grip=w:box(card,0,0,32,50)
			w:GripIcon(grip,7,16,18,"Muted")
			w:dragOn(grip,function(start)
				local at=i
				local origin=list.CanvasPosition.Y
				list.ScrollingEnabled=false
				card.ZIndex=5
				w.afterDrag=function()
					list.ScrollingEnabled=true
					if not card.Parent then return end
					if at==i then draw() return end
					local nextOrder=table.clone(names)
					table.insert(nextOrder,at,table.remove(nextOrder,i))
					if pcall(K.order,nextOrder) then names=nextOrder else w:Notify("Order could not be saved") end
					draw()
				end
				return function(pos)
					local dy=(pos.Y-start.Y)/w.scale.Scale
					local edge=(pos.Y-list.AbsolutePosition.Y)/w.scale.Scale
					local scroll=edge<24 and -12 or edge>height-80 and 12 or 0
					if scroll~=0 then list.CanvasPosition+=Vector2.new(0,scroll) end
					local top=math.clamp((i-1)*54+dy+list.CanvasPosition.Y-origin,0,(#names-1)*54)
					at=math.round(top/54)+1
					for j,tile in ipairs(rows) do
						local offset=j<i and j>=at and 1 or j>i and j<=at and -1 or 0
						tile.Position=UDim2.fromOffset(0,j==i and top or (j-1+offset)*54)
					end
				end
			end)
		end
		title.Text="Profiles · "..#rows.."/"..#names
		list.CanvasSize=UDim2.fromOffset(0,#rows*54)
	end
	refresh=function()
		names,accounts=K.list(),K.accounts()
		if K.updateAtlas then K.updateAtlas() end
		if K.updateHome then K.updateHome() end
		if not selected or not table.find(names,selected) then selected=names[1] end
		draw() render()
	end
	w:Action(p,"+ New / JSON",a-128,12,116,function()
		creating,confirm=true,nil page(true) render()
	end,true)
	search:GetPropertyChangedSignal("Text"):Connect(draw)
	refresh()
end

local function catalog(api,names,kind)
	local w,cfg = api.window,api.env.config.rbc
	local list = {}
	local field = ({["RBC Drives"]="driverules",["RBC Dice"]="dicerules",["RBC Materials"]="materials"})[kind] or "upgrades"
	local materials = field ~= "upgrades"
	local title = field=="dicerules" and "Dice & Glitter" or kind:sub(5)
	local noun = ({driverules="drive",dicerules="item",materials="material",upgrades="upgrade"})[field]
	if materials then
		for i,n in ipairs(names) do list[i]={id=n,image=api.env.image("item",n)} end
		if field=="dicerules" then table.insert(list,{id="No Dice"}) end
	else list = E.upgradeRows(api,names) end
	local a,h = w.W-28,w.H-28
	local p = w:Overlay(a,h)
	local narrow = a < 650
	local left = narrow and a-24 or math.floor((a-36)*0.42)
	local right = narrow and left or a-left-36
	local height = h-76
	local browser = w:box(p,12,62,left,height,16,"Panel",0.18)
	local editor = w:box(p,narrow and 12 or left+24,62,right,height,16,"Panel",0.18)
	editor.Visible = not narrow
	local searchWidth = narrow and a-125 or right
	local rail = w:box(p,a-searchWidth-12,12,searchWidth,39,12,"Surface",0.14)
	w:icon(rail,"Search",12,11,17)
	local search = w:label(rail,"",38,0,searchWidth-77,39,"Body","Text","Left",true)
	search.PlaceholderText = "Find "..noun
	w:icon(rail,"Close",searchWidth-26,13,13,"Muted")
	w:button(rail,searchWidth-39,0,39,39,function() search.Text = "" end,12)
	w:Action(p,"‹  Back",12,12,84,function()
		if narrow and editor.Visible then
			editor.Visible,browser.Visible,rail.Visible = false,true,true
		else
			w:Close()
		end
	end)
	w:DragWindow(w:box(p,98,0,a-searchWidth-112,58))
	if not narrow then
		w:label(p,"Configure "..title,112,11,left-94,40,"SectionTitle")
	end
	w:label(browser,materials and title or (cfg.preset or "RBC").." upgrades",14,3,left-104,42,"SectionTitle","Accent")
	local count = w:label(browser,"",left-95,3,80,42,"Caption","Muted","Right")
	local offset=0
	if field=="dicerules" then
		local function master(label,key)
			w:label(browser,label,14,44+offset,left-84,42,"Body").TextWrapped=true
			w:Toggle(browser,left-66,52+offset,function() return cfg[key]==true end,function(value)
				local previous=cfg[key]
				cfg[key]=value
				if not saveEdit(api) then cfg[key]=previous w:Notify("Could not save dice settings") end
			end)
			offset+=42
		end
		master("Use Dice","usedice")
		master("Use custom dice rules","customdice")
		w:label(browser,"Rules off: "..(cfg.dicetype or "Field Dice")..". Auto Boosters required.",14,44+offset,left-28,54,"Description","Muted").TextWrapped=true
		offset+=56
	end
	local sc = w:Scroll(browser,6,46+offset,left-12,height-54-offset)
	local empty = w:label(sc,"No matching results",0,6,left-16,46,"Body","Muted","Center")
	local header=w:box(editor,9,8,right-18,56)
	local detail = w:Scroll(editor,10,69,right-19,height-78)
	local width = right-31
	local selected
	local function rule(row)
		local entries = cfg[field]
		if entries and entries[row.id] then return entries[row.id] end
		if field=="driverules" then
			local color = row.id:match("^(%a+)")
			return {(cfg.usedrives or {})[color]==true,0,{},{},true,true,false}
		elseif field=="dicerules" then
			return {row.id=="Glitter" and cfg.useglitter==true,table.find(names,row.id) or 1,1,{},false}
		elseif materials then return materialDefault(row.id) end
		local item = entries and (entries[row.id] or row.id == "Refactor" and entries.Refractor)
		return type(item) == "table" and item or {false,false,100,false}
	end
	local function update(row,index,value)
		if row.managed then return end
		if index=="buy" then
			local old = cfg.buydrives
			cfg.buydrives = table.clone(old or {})
			cfg.buydrives[row.id:match("^(%a+)")] = value
			if not saveEdit(api) then cfg.buydrives=old w:Notify("Could not save purchase rule") end
			return
		end
		local oldGlitter = cfg.useglitter
		local old = cfg[field]
		local nextRules = table.clone(old or {})
		local item = table.clone(rule(row))
		if field=="dicerules" then
			item[5]=item[5]==true
			if row.id=="Glitter" and index==1 then cfg.useglitter=value end
		end
		item[index] = value
		nextRules[row.id] = item
		if row.id == "Refactor" and nextRules.Refractor then nextRules.Refractor = item end
		cfg[field] = nextRules
		if not saveEdit(api) then
			cfg.useglitter=oldGlitter
			cfg[field] = old
			w:Notify("Save failed. Previous settings restored.")
		end
	end
	local function show(row,open)
		if row and selected==row and open then
			if narrow then editor.Visible,browser.Visible,rail.Visible = true,false,false end
			return
		end
		if selected then
			w:animate(selected.tile,{BackgroundTransparency=1},"Fast")
			selected.scroll=detail.CanvasPosition
			selected.sync,selected.refreshRounds,selected.rangeInput=nil,nil,nil
		end
		selected = row
		header:ClearAllChildren()
		detail:ClearAllChildren()
		detail.CanvasPosition = Vector2.new(0,0)
		if not row then
			w:label(detail,"Select "..(materials and "an item" or "an upgrade"),0,0,width,50,"Body","Muted","Center")
			detail.CanvasSize = UDim2.fromOffset(0,50)
			return
		end
		if narrow and open then editor.Visible,browser.Visible,rail.Visible = true,false,false end
		w:animate(row.tile,{BackgroundTransparency=0.79},"Normal")
		local card=w:glass(header,0,0,right-18,56,12,"Active","Surface",0.15)
		if materials then
			if row.id=="No Dice" then w:icon(card,"Close",16,18,20)
			else pickerIcon(w,card,row.image,9,9,38) end
		elseif row.grade then
			local grade=w:label(card,row.grade,7,9,40,38,"SectionTitle",function(t) return row.color or t.Accent end,"Center")
			w:setTextSize(grade,22)
		end
		local itemName=w:label(card,row.id,56,4,right-(narrow and 144 or 190),26,"SectionTitle")
		local action=if row.managed then "Income upgrade"
			elseif not materials then "Buy this upgrade"
			elseif field=="driverules" then "Use drive"
			elseif row.id=="No Dice" then "Block all dice"
			elseif field=="dicerules" then row.id=="Glitter" and "Use Glitter" or "Use dice"
			else "Use material"
		w:label(card,action,56,28,right-(narrow and 144 or 190),24,"Description","Text")
		if not row.managed and narrow then
			row.sync=w:Toggle(card,right-80,15,function() return rule(row)[1]==true end,function(value)
				update(row,1,value)
				row.render(rule(row)[1]==true)
			end)
		elseif not row.managed then
			local dot=w:box(card,right-122,24,8,8,4,"Accent")
			local status=w:label(card,"",right-107,10,82,36,"Body","Text")
			row.sync=function(on)
				status.Text=on and "Enabled" or "Disabled"
				dot.BackgroundTransparency=on and 0 or 0.6
				status.TextTransparency=on and 0 or 0.23
			end
			row.sync(rule(row)[1]==true)
		end
		if open then
			itemName.TextTransparency=0.4
			w:animate(itemName,{TextTransparency=0},"Normal")
			detail.Position=UDim2.fromOffset(10,77)
			w:animate(detail,{Position=UDim2.fromOffset(10,69)},"Entrance")
		end
		local function restore()
			if row.scroll then detail.CanvasPosition=row.scroll end
		end
		local y = 0
		local function note(text,accent,effect)
			local size = 8
			for line in (text.."\n"):gmatch("(.-)\n") do
				size += 24*math.max(1,math.ceil(#line*10/width))
			end
			local label = w:label(detail,text,0,y,width,size,"Body",accent and "Accent" or "Muted")
			label.TextWrapped = true
			if effect then label.RichText=true label.Text=E.effectText(text) end
			y += size+4
		end
		if materials then
			materialPanel(w,detail,width,row,rule,update,cfg,field)
			restore()
			return
		end
		w:label(detail,row.original and "In-game description" or "Effect summary",0,y,width,24,"SectionTitle","Accent")
		y += 24
		note(row.tip,false,true)
		if row.hint then note(row.hint,true) end
		w:box(detail,0,y,width,1,nil,"Muted",0.76)
		y += 10
		if row.managed then
			note("Buy income upgrades is on.",true)
			note("Bought whenever affordable. Turn off Buy income upgrades to edit the individual rule.")
			detail.CanvasSize = UDim2.fromOffset(0,y)
			return
		end
		w:label(detail,"Lock if unaffordable",0,y,width-65,44,"Body")
		w:Toggle(detail,width-56,y+9,function() return rule(row)[2] == true end,function(value)
			update(row,2,value)
		end)
		y+=44
		w:label(detail,"Level cap",0,y,width-148,44,"Body")
		local level = w:label(detail,tostring(rule(row)[3]),width-101,y+4,62,36,"ControlLabel","Accent","Center",true)
		local function setLevel(n)
			if n and n%1 == 0 and n>=1 and n<=100 then
				if n ~= rule(row)[3] then update(row,3,n) end
			else
				w:Notify("Enter a level from 1 to 100.")
			end
			level.Text = tostring(rule(row)[3])
		end
		level.FocusLost:Connect(function() setLevel(tonumber(level.Text)) end)
		for _,delta in ipairs({-1,1}) do
			w:Action(detail,delta < 0 and "−" or "+",delta < 0 and width-140 or width-36,y+4,36,function()
				setLevel(math.clamp(rule(row)[3]+delta,1,100))
			end,false,36)
		end
		y += 54
		w:label(detail,"Active rounds",0,y,width,32,"ControlLabel","Accent")
		y += 36
		local box = w:box(detail,0,y,width,40,11,"Surface",0.16)
		local input = w:label(box,E.roundText(rule(row)[4]),10,0,width-20,40,"Body","Text","Left",true)
		local function setRange(text)
			local rounds = E.parseRounds(text)
			if not rounds then
				w:Notify("Use rounds 1–25, e.g. 1-5, 10.")
			elseif E.roundText(rounds) ~= E.roundText(rule(row)[4]) then
				update(row,4,rounds)
			end
			input.Text = E.roundText(rule(row)[4])
		end
		input.FocusLost:Connect(function() setRange(input.Text) end)
		y += 47
		local cell = math.floor((width+4)/4)
		for i,range in ipairs({"1-25","1-10","11-20","21-25"}) do
			w:Action(detail,i == 1 and "All" or range,(i-1)*cell,y,cell-4,function() setRange(range) end,false,34)
		end
		y += 41
		note("Combine rounds with commas, e.g. 1-5, 10, 15-25.")
		if not cfg.upgradesenabled then note("Enable Buy configured upgrades to use these rules.",true) end
		detail.CanvasSize = UDim2.fromOffset(0,y+6)
		restore()
	end
	local span = left-21
	for _,row in ipairs(list) do
		local tile = w:box(sc,0,0,span,44,11,"Accent",1)
		row.goal=(api.env.config.boosters or {}).wanted or 1
		row.tile = tile
		w:RowHover(tile)
		if materials then
			if row.id=="No Dice" then w:label(tile,"×",5,7,30,30,"SectionTitle","Accent","Center")
			else pickerIcon(w,tile,row.image,5,7,30) end
		else
			w:label(tile,row.grade or "·",0,0,38,44,"SectionTitle",function(t) return row.color or t.Muted end,"Center")
		end
		w:label(tile,row.id,42,0,span-112,44,"Body").TextWrapped=true
		w:button(tile,0,0,span-68,44,function() show(row,true) end,10,true)
		if row.managed then
			w:label(tile,"Income",span-68,0,66,44,"Caption","Accent","Center")
		else
			row.render = w:Toggle(tile,span-58,9,function() return rule(row)[1] == true end,function(value)
				update(row,1,value)
				if selected == row and row.sync then row.sync(rule(row)[1]) end
			end)
		end
	end
	local function filter()
		local q = search.Text:lower():match("^%s*(.-)%s*$")
		local n,first = 0,nil
		for _,row in ipairs(list) do
			row.tile.Visible = row.id:lower():find(q,1,true) ~= nil
			if row.tile.Visible then
				row.tile.Position = UDim2.fromOffset(0,n*47)
				first = first or row
				n += 1
			end
		end
		count.Text = n.." / "..#list
		empty.Visible = n == 0
		sc.CanvasSize = UDim2.fromOffset(0,n*47)
		sc.CanvasPosition = Vector2.new(0,0)
		if not selected or not selected.tile.Visible then show(first,false) end
	end
	search:GetPropertyChangedSignal("Text"):Connect(filter)
	filter()
end

function E.items(api, kind, names, info)
	if kind=="RBC Upgrades" or kind=="RBC Materials" or kind=="RBC Drives" or kind=="RBC Dice" then return catalog(api,names,kind) end
	local path = assert(namesByKind[kind], kind)
	local base, key = api.env.config[path[1]], path[2]
	local cfg = base
	local function override(n)
		return type(cfg[key]) == "table" and cfg[key][n]
	end
	local function getItem(n)
		local entry = override(n)
		return entry or false
	end
	local list = {}
	for i, n in names do
		local entry = getItem(n)
		list[i] = {
			id = n,
			name = info and info[n][1] or n,
			selected = entry and entry[1] or false,
			image = api.env.image("item", n), value = n,
		}
	end
	api.window:ImageDropdown(list, function(row)
		local n = row.id
		local stinger = n == "Stinger"
		local spec = info and info[n]
		local function read()
			return { item = getItem(n) }
		end
		local function write(t)
			local before = cfg[key]
			local item = before and before[n]
			cfg[key] = before or {}
			cfg[key][n] = t.item
			return function()
				if before then
					before[n] = item
				end
				cfg[key] = before
			end
		end
		form(api, spec and spec[1] or n, read, write, function(f, t)
			local defaults = {
				["BQs To Buy"] = { false, 0 },
				["BQs To Delete"] = { false, 1, false },
				Mutations = { false, spec and spec[2] },
				Materials = { false, 15, false, false, false, false, if stinger then false else nil },
			}
			t.item = t.item or defaults[kind]
			local v = t.item
			f.toggle("Enabled", v, 1)
			if spec then
				f.slider("Minimum", v, 2, spec[2], spec[3], spec[2] < 1 and 0.01 or 1)
			elseif kind == "BQs To Buy" then
				f.slider("Minimum potential", v, 2, 0, 5)
			elseif kind == "BQs To Delete" then
				f.slider("Potential", v, 2, 1, 5)
				f.toggle("Always delete", v, 3)
			elseif kind == "Materials" then
				f.slider("Interval", v, 2, 1, 60)
				for i, label in { "After interval", "Pop Star", "Scorching Star", "Gummy Star" } do
					f.toggle(label, v, i + 2)
				end
				if stinger then
					f.toggle("Until Star Saw", v, 7)
				end
			end
		end)
	end, kind, true)
end
local function suffix(desc, op)
	if desc:find("+Passive:", 1, true) then
		return "+Passive:"
	end
	if desc:find("-%d*%%") then
		return "-%"
	end
	if desc:find("%%") then
		return "+%"
	end
	return op == "Mul" and "x" or "+"
end
local cogTips = {
	Red = {["red pollen"]=1,pollen=2,["super crit power"]=3,["super critical power"]=3,
		["flame pollen"]=4,["bee gather pollen"]=5,["event bee pollen"]=6,
		["instant red conversion"]=7,["bee attack"]=8,["red bee attack"]=9},
	Blue = {["blue pollen"]=1,pollen=2,["bubble pollen"]=3,["ability token lifespan"]=4,
		["instant blue conversion"]=5,["bee attack"]=6,["blue bee attack"]=7},
}
function E.cogRank(preset,name)
	if name=="+ Bee Attack" then return nil end
	local title=name:lower():gsub("^[+x%%%-]+%s+",""):gsub("%-"," ")
	return (cogTips[preset] or {})[title]
end
-- Guide groups stay fixed when the user drags rows to set a personal order.
local redGuide = {
	"Red · 1st pick", "Red · 2nd pick",
	"Red · 1st pick",
	"Red · 1st pick", "Red · 2nd pick", "Red · 3rd pick",
	"Red · 1st pick",
	"Red · 1st pick", "Red · 2nd pick",
}
function E.cogHeader(api,bar,width,tier,i)
	local w,cfg = api.window,api.env.config.amulet
	local colors = {"D1936E","B7CAD6","F3C750","65D7FD","B79AF5"}
	if i==1 and api.env.prepareAmulets then api.env.prepareAmulets() end
	local asset=api.env.image and api.env.image("amulet",tier.." Cog Amulet")
	if asset then
		w:Thumbnail(bar,asset,8,5,32,"")
	else
		local icon = w:label(bar,"⚙",4,0,40,42,"SectionTitle","Accent","Center")
		icon.TextColor3 = Color3.fromHex(colors[i])
		w:setTextSize(icon,26)
	end
	w:label(bar,tier,48,0,width-160,42,"SectionTitle")
	w:Toggle(bar,width-58,8,function() return (cfg.cogtiers or {})[tier] == true end,function(value)
		local old = cfg.cogtiers
		cfg.cogtiers = table.clone(old or {})
		cfg.cogtiers[tier] = value
		if not saveEdit(api) then cfg.cogtiers = old w:Notify("Could not save tier") end
	end)
	return 68
end

function E.cogStats(api,sc,y,a,tier)
	local w,cfg = api.window,api.env.config.amulet
	local ok,data = pcall(api.env.amulets)
	local pools = ok and type(data)=="table" and data[tier.." Cog Amulet"]
	if sc.Parent == nil and sc.IsA then return 0 end
	if not pools then
		w:label(sc,"Stats unavailable. Reopen this tab to retry.",6,y,a-12,52,"Description").TextWrapped=true
		return 56
	end
	local start = y
	local preset = api.env.config.rbc.preset
	local compact = a < 540
	-- Limit how many rows (labels, toggles, sliders and listeners) mount per frame.
	local built,started = 0,os.clock()
	for i,pool in ipairs(pools) do
		local id = "P"..i
		local choices = {}
		local saved = ((cfg.cogpools or {})[tier] or {})[id] or {}
		local function addChoice(entry,title)
			local key = suffix(entry.Desc,entry.Op).." "..title
			local rank = E.cogRank(preset,key)
			local manual = saved[key] and tonumber(saved[key][4])
			table.insert(choices,{entry=entry,title=title,key=key,rank=rank,index=#choices+1,order=manual or 100+(rank or 99)})
		end
		for _,entry in ipairs(pool.Pool or {pool}) do
			local title = entry.Desc:match("%s(.+)") or entry.Desc
			local colors = entry.RandomizedParams and entry.Params and entry.Params.Color
			if entry.Type=="BeeAttack" and title=="Bee Attack" and type(colors)=="table" and #colors>0 then
				for _,color in ipairs(colors) do addChoice(entry,color.." "..title) end
				-- Keep existing unqualified rules editable without guessing their color.
				if saved["+ Bee Attack"] then addChoice(entry,title) end
			else
				addChoice(entry,title)
			end
		end
		table.sort(choices,function(x,z)
			if x.order == z.order then return x.index < z.index end
			return x.order < z.order
		end)
		local multiple = #choices>1
		if multiple then
			w:label(sc,"Pool "..i.."   ·   "..(pool.Select or 1).." of "..#choices.."   ·   Drag to rank",8,y,a-16,32,"Caption","Muted")
			y += 32
		end
		local top,height = y,compact and 89 or 54
		local function layout()
			for n,c in ipairs(choices) do
				c.card.Position=UDim2.fromOffset(0,top+(n-1)*(height+5))
				c.number.Text=tostring(n)
			end
		end
		local function saveOrder()
			local before=cfg.cogpools
			local nextPools=table.clone(before or {})
			local t=table.clone(nextPools[tier] or {})
			local group=table.clone(t[id] or {})
			for n,c in ipairs(choices) do
				local value=table.clone(group[c.key] or {false,false,c.entry.Value[1]})
				value[2],value[4]=false,n
				group[c.key]=value
			end
			t[id],nextPools[tier],cfg.cogpools=group,t,nextPools
			if saveEdit(api) then return true end
			cfg.cogpools=before
			w:Notify("Could not save priorities")
			return false
		end
		for j,choice in ipairs(choices) do
			if built >= 3 or (built > 0 and os.clock()-started >= 0.002) then
				task.wait()
				if w.dead or (sc.IsA and not sc.Parent) then return 0 end
				built,started = 0,os.clock()
			end
			built += 1
			local entry,key=choice.entry,choice.key
			local lo,hi = entry.Value[1],entry.Value[2] or entry.Value[1]
			local function read()
				local saved = (cfg.cogpools or {})[tier] or {}
				return (saved[id] or {})[key] or {false,false,lo}
			end
			local function store(index,value)
				local before = cfg.cogpools
				local nextPools = table.clone(before or {})
				local t = table.clone(nextPools[tier] or {})
				local group = table.clone(t[id] or {})
				local v = table.clone(read())
				v[index] = value
				v[2] = false
				group[key],t[id],nextPools[tier] = v,group,t
				cfg.cogpools = nextPools
				if not saveEdit(api) then
					cfg.cogpools = before
					w:Notify("Could not save stat")
				end
			end
			local card = w:box(sc,0,y,a,height,11,"Surface",0.5)
			w:RowHover(card)
			choice.card=card
			local left = multiple and 53 or 11
			local titleWidth = compact and a-76 or math.floor(a*0.44)
			local caption = key=="+% Bee Attack" and "Bee Attack (%)" or choice.title
			local title = w:label(card,caption,left,0,titleWidth-left,choice.rank and 30 or 48,"Body")
			title.TextWrapped = not choice.rank
			if choice.rank and titleWidth-left < 180 then w:setTextSize(title, 15) end
			if choice.rank then
				local hint = preset=="Red" and redGuide[choice.rank] or preset.." · Recommended"
				w:label(card,hint,left,26,titleWidth-left,21,"Caption","Accent")
			end
			if multiple then
				choice.number=w:label(card,tostring(j),1,0,25,48,"Body","Accent","Center")
				w:GripIcon(card,28,15,18,"Muted")
				local handle=w:box(card,0,0,50,48)
				w:dragOn(handle,function(startPos)
					local original=table.find(choices,choice)
					local scroll=sc:FindFirstAncestorWhichIsA("ScrollingFrame")
					local enabled=scroll and scroll.ScrollingEnabled
					if scroll then scroll.ScrollingEnabled=false end
					card.ZIndex=5
					card.BackgroundTransparency=0.08
					w.afterDrag=function()
						if scroll and scroll.Parent then scroll.ScrollingEnabled=enabled end
						if not card.Parent then return end
						card.ZIndex=1
						card.BackgroundTransparency=0.5
						local current=table.find(choices,choice)
						if original~=current and not saveOrder() then
							table.insert(choices,original,table.remove(choices,current))
						end
						layout()
					end
					return function(pos)
						local dy=(pos.Y-startPos.Y)/w.scale.Scale
						local stride=height+5
						local index=math.clamp(original+math.round(dy/stride),1,#choices)
						local current=table.find(choices,choice)
						if index~=current then
							table.insert(choices,index,table.remove(choices,current))
							layout()
						end
						card.Position=UDim2.fromOffset(0,top+math.clamp((original-1)*stride+dy,0,(#choices-1)*stride))
					end
				end)
			end
			w:Toggle(card,a-58,compact and 11 or 14,function() return read()[1] end,function(on)
				store(1,on)
			end)
			local right = compact and a-8 or a-72
			local line = compact and 66 or 27
			local label = w:label(card,"",right-86,line-16,78,32,"Caption","Accent","Right")
			local function update(n)
				label.Text = if key:find("%%") then math.round(n*10000)/100 .. "%" else (entry.Op=="Mul" and "×" or "")..tostring(n)
			end
			update(read()[3])
			if hi>lo then
				local x = compact and 16 or titleWidth+16
				local pending,redraw
				redraw = w:Slider(card,x,line-3,right-x-98,lo,hi,entry.Resolution or 0.01,
					function() return pending or read()[3] end,function(n)
						pending = math.round(n*100000)/100000
						update(pending)
						w.afterDrag = function()
							store(3,pending)
							pending = nil
							update(read()[3])
							if redraw then redraw(read()[3]) end
						end
					end)
			end
			y += height+5
		end
	end
	return y-start
end
function E.amulet(api, title, key, fixed)
	local cfg = api.env.config.amulet
	local tk, pk = key .. "3", key .. "4"
	local function read()
		return { tier = cfg[tk] or "Bronze", pools = cfg[pk] or {} }
	end
	local w = api.window
	local function open(tier)
		local ok, pools = pcall(api.env.amulets)
		local data = ok and type(pools) == "table" and pools[fixed and title or tier .. " " .. title]
		if not data then
			w:Notify("No data for " .. title)
			return
		end
		form(api, fixed and title or tier .. " " .. title, read, function(t)
			local tierBefore, poolsBefore = cfg[tk], cfg[pk]
			cfg[tk] = t.tier
			cfg[pk] = t.pools
			return function()
				cfg[tk] = tierBefore
				cfg[pk] = poolsBefore
			end
		end, function(f, t)
			if tier ~= t.tier then
				f.section("Apply replaces previous pools")
				t.tier = tier
				t.pools = {}
			end
			for i, pool in ipairs(data) do
				local k = "P" .. i
				f.section("Pool " .. i .. "   ·   " .. (pool.Select or 1) .. " mod(s)")
				local saved = t.pools[k] or {}
				for _, entry in ipairs(pool.Pool or { pool }) do
					local name = suffix(entry.Desc, entry.Op) .. " " .. (entry.Desc:match("%s(.+)") or entry.Desc)
					local chance = entry.Chance ~= 1 and entry.Chance or pool.Chance
					local hasChance = chance and chance ~= 1
					local passive = name:find("Passive")
					local lo = entry.Value[1]
					local v = saved[name] or { false, false, if passive then nil else lo }
					local proxy = setmetatable({}, {
						__index = v,
						__newindex = function(_, index, value)
							v[index] = value
							saved[name] = v
							t.pools[k] = saved
						end,
					})
					f.toggle(name, proxy, 1)
					if hasChance or (pool.Select or 1) > 1 then
						f.toggle(
							"Required" .. (hasChance and string.format("   ·   %.1f%%", chance * 100) or ""),
							proxy,
							2
						)
					end
					if not passive then
						f.slider("Minimum", proxy, 3, lo, entry.Value[2] or lo, entry.Resolution or 0.01)
					end
				end
			end
		end)
	end
	if fixed then
		open(read().tier)
	else
		local tiers = { "Bronze", "Silver", "Gold", "Diamond" }
		if title ~= "Stick Bug Amulet" then
			table.insert(tiers, "Supreme")
		end
		w:Choose(tiers, open, title)
	end
end
return E
