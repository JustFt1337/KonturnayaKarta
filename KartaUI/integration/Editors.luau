local E = {}
local function model(api, rows)
	return api.UI.CollectionModel.new(api.UI.EntitySource.new(rows), false)
end
local function panel(api, title, width, height)
	local w = api.window
	local a, h = math.min(w.W - 28, width), math.min(w.H - 28, height)
	local p = w:Overlay(a, h)
	w:label(p, title, 19, 10, a - 100, 39, "SectionTitle")
	w:Action(p, "Close", a - 84, 10, 70, function()
		w:Close()
	end)
	return w, p, a, h
end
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
		config[key] = row.id
		api.env.save()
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
	function fields.stat(name, t, lo, hi, step, optional)
		local card = w:box(sc,0,y,width,86,12,"Surface",0.46)
		local requiredWidth = optional and 80 or 0
		local title = w:label(card,name,10,0,width-78-requiredWidth,43,"Body")
		title.TextWrapped = true
		w:Tooltip(title,name)
		local value = w:label(card,"",width-79,44,68,32,"Caption","Accent","Right")
		local function update()
			value.Text = if name:find("%%") then tostring(math.round(t[3]*10000)/100) .. "%" else tostring(t[3])
		end
		update()
		if hi > lo then
			w:Slider(card,12,58,width-100,lo,hi,step,function() return t[3] end,function(n)
				t[3] = math.round(n * 100000) / 100000
				update()
			end)
		else
			w:label(card,"Fixed value",10,44,width-95,32,"Caption","Muted")
		end
		local required
		local render = w:Toggle(card,width-59,8,function() return t[1] end,function(on)
			t[1] = on
			if not on then
				t[2] = false
				if required then required.Text = "Optional" end
			end
		end)
		if optional then
			required = w:Action(card,t[2] and "Must" or "Optional",width-145,6,78,function()
				t[2] = not t[2]
				if t[2] then t[1] = true render(true) end
				required.Text = t[2] and "Must" or "Optional"
			end,false,31)
		end
		y += 93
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
		local saved = pcall(api.env.save)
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
	["Botnet"] = "Bee Gather Pollen +25% · cogs/round +1",
	["Credit"] = "cogs/round +2",
	["Defragment"] = "Capacity ×1.5 · Crit Power ×0.9",
	["Homepage"] = "Sunflower pollen ×1.25 · Dandelion pollen ×1.25 · Mushroom pollen ×1.25 · Blue Flower pollen ×1.25",
	["Iterate"] = "Pollen ×1.05",
	["Overfit: Blue"] = "Blue Pollen ×1.25 · Move speed ×0.95 · Bee speed -5%",
	["Overfit: Red"] = "Red Pollen ×1.25 · Capacity ×0.9",
	["Overfit: White"] = "White Pollen ×1.25 · Convert Rate ×0.9",
	["Sharpen"] = "Bee Attack ×1.2 · Capacity ×0.9",
	["APM"] = "Focus → tool speed and pollen ×1.03 (20s, ten stacks)",
	["Blue Screen"] = "Blue Boost → attack and blue bee attack ×1.03 (15s, ten stacks)",
	["Crypto"] = "cogs/round +3 · Pollen ×0.8 · Capacity ×0.8",
	["Commit"] = "Crit Chance +5% · Instant Conversion -10% · Instant Red Conversion -10% · Instant White Conversion -10%",
	["Multithread"] = "Combat permits all ability tokens · −1 cog/round",
	["Nullify"] = "Crit Power ×1.5 · Pollen ×0.8",
	["Outsource"] = "Bee Gather Pollen ×1.5 · Tool Pollen ×0.85",
	["RAM"] = "Capacity +75,000 · cogs/round +1",
	["Router"] = "Strawberry pollen ×1.3 · Spider pollen ×1.3 · Bamboo pollen ×1.3 · Pineapple pollen ×1.3",
	["Saturate"] = "Blue Bee Attack ×1.25 · Colorless Bee Attack ×1.25 · Red Bee Attack ×0.8",
	["SSD: Blue"] = "Blue Field Capacity ×2 · Blue Bee Convert Rate ×1.5 · Crit Chance -3%",
	["SSD: Red"] = "Red Field Capacity ×2 · Red Bee Convert Rate ×1.5 · Bomb Pollen ×0.75",
	["SSD: White"] = "White Field Capacity ×2 · Colorless Bee Convert Rate ×1.5 · Bee Attack ×0.8",
	["Subscribe"] = "cogs/round +1 · Event Bee Pollen ×1.1",
	["Virus"] = "Bee Attack +1 · Crit Chance +1% · Pollen ×0.9",
	["VPN"] = "Dodge Chance +10%",
	["beeBay"] = "Bee choices +1 · cogs/round +1",
	["Bandwidth"] = "Convert Rate At Hive ×1.25 · Mark Ability Pollen ×1.1 · Crimson and Cobalt Ability Pollen ×3",
	["Base-15"] = "Cactus pollen ×1.25 · Pumpkin pollen ×1.25 · Pine Tree Forest Pollen ×1.25 · Rose pollen ×1.25",
	["Client-Side"] = "Move speed ×1.25 · Tool Pollen ×1.25 · Convert Rate ×0.75",
	["Demarcate"] = "Marks → crit power ×1.03 (15s, ten stacks)",
	["F5"] = "Quest Reroll +1 · cogs/round -3",
	["Fission"] = "Bomb Pollen ×4 · cogs/round +1 · Bee Attack +1 · Pollen ×0.75",
	["FOV"] = "Upgrade choices +1 · crit chance −2%",
	["Furnace"] = "Flame Pollen ×1.5 · Flame Duration ×1.5 · Flame Damage ×1.5 · cogs/round -4",
	["HDD"] = "Capacity ×3 · Convert Rate at Hive ×4 · Convert Rate ×0.5 · Instant Conversion ×0 · Goo Conversion ×0.5",
	["Virtual Pet"] = "Bee speed +10% · Scratch Pollen ×1.5 · Fetch Pollen ×3",
	["RGB"] = "Crit Chance +1% · Flame Pollen ×1.25 · Bubble Pollen ×1.25 · Bee Gather Pollen ×0.8",
	["Synchronize"] = "Bomb power ×1.2 · permanent matching bomb sync with Crimson / Cobalt",
	["Torrent"] = "Instant Conversion +10% · Tornado Pollen ×1.5 · Beamstorm Pollen ×1.5",
	["Trojan"] = "Bee Attack ×1.25 · Bee speed -10%",
	["Network"] = "Mark Duration ×1.25 · Convert Rate ×1.5 · Bee Attack ×0.75",
	["White Noise"] = "White Pollen ×1.1 · Buzz Bomb Pollen ×1.5 · cogs/round -1",
	["Bluetooth"] = "Blue Bee Attack ×2 · Blue Pollen ×1.25",
	["Bruteforce"] = "Super-Crit Chance +6% · Red Pollen ×1.25",
	["Codec"] = "Instant Conversion +20% · Attack ×0.8",
	["Corrupt"] = "Ability Duplication Chance +1% · Duped Ability Pollen ×2",
	["Fluid Simulation"] = "Goo ×1.25 · White Pollen ×1.25",
	["Optimize"] = "Pollen ×1.1 · Convert Rate ×1.1 · Capacity ×1.1",
	["Overclock"] = "Bee speed +10% · Bee Ability Rate +10% · Capacity ×0.75",
	["Pseudo-RNG"] = "Crit Chance +3% · Super-Crit Power ×1.25 · Clover pollen ×2",
	["Reboot"] = "Quest Reroll +1",
	["Stack Overflow"] = "cogs/round +10 · Movespeed ×0.75 · Bee speed -25%",
	["The Cloud"] = "Capacity ×2.5",
	["Wifi"] = "Stump pollen ×1.5 · Mountain Top pollen ×1.5 · Coconut pollen ×1.5 · Pepper Patch Pollen ×1.5",
	["Equalize"] = "Bee Attack +1 · Ungifted Bee Attack ×1.25",
	["Dynamo"] = "Bomb Pollen ×1.25 · Bee Gather Pollen ×0.9",
	["Expansion"] = "Capacity ×1.25",
	["GPU"] = "Pollen ×1.25 · cogs/round -4",
	["Invert"] = "Red flower bubbles and blue flower flames collect ×4",
	["NFT"] = "cogs/round +4 · Bee Attack -3",
	["Inject"] = "Blue Bee Attack +2 · Colorless Bee Attack +1 · Impale Damage ×1.25",
	["Malware"] = "Bee Attack +3 · Capacity ×0.75 · Convert Rate ×0.75",
	["Normalize"] = "Pollen ×2 · Bee Attack ×2 · Crit Chance ×0",
	["Pop-Up"] = "Bubble Pollen ×2 · Bubble Lifespan ×1.5 · Blue Bee Attack +3 · cogs/round -4",
	["Proxy"] = "Haste → dodge +2% (20s, ten stacks)",
	["Refractor"] = "Bee Ability Pollen ×1.1 · Convert Rate ×0.9",
	["Respec: Blue"] = "Blue Pollen ×0.6 · White Pollen ×1.25 · Red Pollen ×1.25",
	["Respec: Red"] = "Red Pollen ×0.6 · Blue Pollen ×1.25 · White Pollen ×1.25",
	["Respec: White"] = "White Pollen ×0.6 · Blue Pollen ×1.25 · Red Pollen ×1.25",
}
effects.Refactor = effects.Refractor
local function tiers(rows)
	local result = {}
	for grade, names in pairs(rows) do
		for _, name in ipairs(string.split(names, "|")) do result[name] = grade end
	end
	return result
end
local upgradeGrades = {
	Red = tiers({
		S="Botnet|Credit|Homepage|Multithread|Nullify|Outsource|Router|SSD: Red|Demarcate|Virtual Pet|Bruteforce|Corrupt|Pseudo-RNG|The Cloud",
		A="Blue Screen|Crypto|Subscribe|FOV|Network|NFT|Torrent|Refactor|Refractor|Bluetooth|Fluid Simulation|Optimize|Overclock|Reboot|Stack Overflow",
		B="Defragment|Overfit: White|Sharpen|Expansion|GPU|RAM|F5|Furnace",
		C="Overfit: Blue|Overfit: Red|Equalize|SSD: White|VPN|Proxy",
		D="APM|SSD: Blue|Base-15|Client-Side|Respec: Blue",
	}),
	Blue = tiers({
		S="Multithread|Homepage",
		A="Botnet|Credit|Overfit: Blue|Overfit: White|Sharpen|Blue Screen|Commit|Equalize|Nullify|FOV|F5|HDD|Inject|Malware|Pop-Up|Refactor|Refractor|RGB|Virtual Pet|Bluetooth|Fluid Simulation|Optimize|Overclock|Reboot",
		B="Defragment|Iterate|RAM|GPU|Router|Respec: Red|Respec: White|Bruteforce|Pseudo-RNG|Stack Overflow|The Cloud",
		C="Invert|Trojan|Corrupt|Base-15",
	}),
}
local gradeOrder = {S=1,A=2,B=3,C=4,D=5}
local blueHints = {Botnet="Through R14", Credit="Through R15", RAM="Through R5", F5="After R10", GPU="From R16",
	["Pop-Up"]="After R5", FOV="Through R15", ["Stack Overflow"]="Through R13", ["Overfit: Blue"]="Aim for 4–6 levels",
	["Respec: Red"]="Late rounds only", ["Respec: White"]="Only if white is no longer needed"}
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
	local label = w:label(sc, "Drag ≡ to reorder. " .. info, 6, y, a-12, 56, "Description")
	label.TextWrapped = true
	if #order == 0 then
		label.Text = "Waiting for hive data. Reopen this tab after claiming a hive."
		return 58
	end
	local O = UDim2.fromOffset
	local cards, numbers = {}, {}
	local function layout()
		for i,name in ipairs(order) do
			cards[name].Position = O(0, y+56+(i-1)*52)
			numbers[name].Text = tostring(i)
		end
	end
	local function place(from, to)
		if from == to then return end
		table.insert(order, to, table.remove(order, from))
		layout()
	end
	local function save()
		local old = table.clone(ranks)
		local nextRank = #order
		for i,name in ipairs(order) do ranks[name] = i end
		for _,name in ipairs(names) do
			if not cards[name] then nextRank += 1 ranks[name] = nextRank end
		end
		if not pcall(api.env.save) then
			for _,name in ipairs(names) do ranks[name] = old[name] end
			order = E.beeOrder(names, cells, ranks)
			layout()
			w:Notify("Could not save priorities")
		end
	end
	for _,name in ipairs(table.clone(order)) do
		local card = w:box(sc, 0, 0, a, 47, 11, "Surface", 0.48)
		cards[name] = card
		w:RowHover(card)
		numbers[name] = w:label(card,"", 3,0,31,47,"Body","Accent","Center")
		w:label(card,"≡",34,0,26,47,"SectionTitle","Muted","Center")
		local face = faces[name]
		local tint = face.tint or api.env.beeColor and api.env.beeColor(name)
		if face.color then
			local tile = w:box(card,63,5,37,37,9)
			tile.BackgroundTransparency = 0
			tile.BackgroundColor3 = face.color
		end
		w:Thumbnail(card,api.env.image("bee",name),66,8,31,name:sub(1,1),tint)
		local tight = a < 400
		local left = a - (tight and 105 or 158)
		local title = w:label(card,name,110,0,math.max(1,left-114),47,"Body")
		if not tight then
			w:label(card,hints[name] or "",left-43,0,34,47,"Caption","Accent","Right")
			title.Size = O(left-157,47)
			w:label(card,"From",left,0,49,47,"Description","Muted","Center")
		end
		local rounds = settings.beepriorityrounds or {}
		settings.beepriorityrounds = rounds
		local function current() return math.clamp(math.floor(tonumber(rounds[name]) or 1),1,25) end
		local value = w:label(card,"R"..current(),a-72,0,38,47,"ControlLabel","Accent","Center")
		for _,delta in ipairs({-1,1}) do
			local x = delta < 0 and a-104 or a-34
			w:box(card,x,8,31,31,9,"Surface",0.15)
			w:label(card,delta < 0 and "−" or "+",x,8,31,31,"SectionTitle","Text","Center")
			local hit = w:button(card,x,8,31,31,function()
				local before = rounds[name]
				local n = math.clamp(current()+delta,1,25)
				if n == current() then return end
				rounds[name] = n
				if not pcall(api.env.save) then
					rounds[name] = before
					w:Notify("Could not save the first round")
				end
				value.Text = "R"..current()
			end,9)
			w:Tooltip(hit,"First priority round for " .. name .. ". Earlier picks are a fallback if every offer is deferred.")
		end
		local handle = w:box(card,0,0,62,47)
		w:dragOn(handle, function(start)
			local original = table.find(order, name)
			local initialScroll = sc.CanvasPosition.Y
			sc.ScrollingEnabled = false
			card.ZIndex = 5
			card.BackgroundTransparency = 0.05
			w.afterDrag = function()
				if not card.Parent then return end
				sc.ScrollingEnabled = true
				card.ZIndex = 1
				card.BackgroundTransparency = 0.48
				layout()
				if original ~= table.find(order,name) then save() end
			end
			return function(pos)
				local offset = pos.Y - sc.AbsolutePosition.Y
				if offset < 26 or offset > sc.AbsoluteSize.Y - 26 then
					sc.CanvasPosition = Vector2.new(0, math.clamp(sc.CanvasPosition.Y + (offset < 26 and -16 or 16),
						0, math.max(0, sc.AbsoluteCanvasSize.Y-sc.AbsoluteSize.Y)))
				end
				local dy = (pos.Y - start.Y + sc.CanvasPosition.Y - initialScroll) / w.scale.Scale
				local nextIndex = math.clamp(original+math.round(dy/52),1,#order)
				place(table.find(order,name), nextIndex)
				card.Position = O(0,y+56+math.clamp((original-1)*52+dy,0,(#order-1)*52))
			end
		end)
	end
	layout()
	return 56 + #order*52
end

local namesByKind = {
	["BQs To Buy"] = { "misc", "bqbuyconf" },
	["BQs To Delete"] = { "misc", "bqdelconf" },
	Mutations = { "hive", "mutas3" },
	Materials = { "toys", "materials2" },
	["RBC Drives"] = { "rbc", "driverules" },
	["RBC Materials"] = { "rbc", "materials" },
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
function E.groups(api, names)
	local cfg = api.env.config.rbc
	local groups = type(cfg.materialgroups) == "table" and cfg.materialgroups or {}
	local function owner(round, except)
		for id, group in pairs(groups) do
			if id ~= except and type(group) == "table" and type(group.rounds) == "table" and group.rounds[round] then
				return id
			end
		end
	end
	local rows, free = {}, nil
	for i = 1, 25 do
		local id = "Group " .. i
		local group = groups[id]
		if type(group) == "table" then
			local numbers = {}
			local first
			for n = 1, 26 do
				if n <= 25 and group.rounds and group.rounds["Round " .. n] then
					first = first or n
				elseif first then
					table.insert(numbers, first == n - 1 and tostring(first) or first .. "–" .. (n - 1))
					first = nil
				end
			end
			table.insert(rows, { id = id, name = id .. "  ·  " .. table.concat(numbers, ", ") })
		elseif not free then
			free = id
		end
	end
	if free then
		for n = 1, 25 do
			if not owner("Round " .. n) then
				table.insert(rows, { id = free, name = "+ New group" })
				break
			end
		end
	end
	api.window:ImageDropdown(rows, function(row)
		local id = row.id
		local group = groups[id]
		local function edit()
			local function read()
				return { rounds = group and group.rounds or {}, remove = false }
			end
			local function validate(t)
				if (cfg.materialgroups or groups) ~= groups or groups[id] ~= group then
					return "Reopen the group list."
				end
				if t.remove then return end
				local selected = false
				for i = 1, 25 do
					local k = "Round " .. i
					if t.rounds[k] then
						if owner(k, id) then return k .. " is already taken." end
						selected = true
					end
				end
				if not selected then return "Select at least one round." end
			end
			local function write(t)
				local before = cfg.materialgroups
				cfg.materialgroups = groups
				if t.remove then
					groups[id] = nil
				else
					groups[id] = table.clone(group or {})
					groups[id].rounds = t.rounds
				end
				return function()
					groups[id] = group
					cfg.materialgroups = before
				end
			end
			form(api, id, read, write, function(f, t)
				if group then f.toggle("Delete group and its rules", t, "remove") end
				f.section("Available rounds")
				if f.rounds then
					return f.rounds(t.rounds, false, function(k) return owner(k,id) end)
				end
				for i = 1, 25 do
					local k = "Round " .. i
					if not owner(k, id) then f.toggle(k, t.rounds, k) end
				end
			end, validate)
		end
		if not group then return edit() end
		api.window:ImageDropdown({
			{ id = "rounds", name = "Edit rounds or delete group" },
			{ id = "materials", name = "Materials" },
			{ id = "drives", name = "Drives" },
		}, function(choice)
			if choice.id == "rounds" then return edit() end
			if choice.id == "drives" then
				return E.items(api, "RBC Drives", { "Blue Drive", "Red Drive", "White Drive", "Glitched Drive" }, nil, id)
			end
			E.items(api, "RBC Materials", names, nil, id)
		end, id, true)
	end, "Material Round Groups", true)
end
function E.upgradeRows(api,names)
	local cfg = api.env.config.rbc
	local grades = upgradeGrades[cfg.preset] or {}
	local colors = {S="57D8AE",A="82B9FF",B="E9C974",C="F59470",D="DF829E"}
	local income = cfg.cogupgrades and api.env.incomeUpgrades and api.env.incomeUpgrades() or {}
	local rows = {}
	for i,name in ipairs(names) do
		local grade = grades[name]
		rows[i] = {
			id=name, grade=grade, color=grade and Color3.fromHex(colors[grade]),
			tip=effects[name] or "No description available.", hint=cfg.preset == "Blue" and blueHints[name] or nil,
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

function E.upgrades(api,names)
	local w,cfg = api.window,api.env.config.rbc
	local list = E.upgradeRows(api,names)
	local a,h = w.W-28,w.H-28
	local p = w:Overlay(a,h)
	local narrow = a < 650
	local left = narrow and a-24 or math.floor((a-36)*0.49)
	local right = narrow and left or a-left-36
	local height = h-76
	local browser = w:box(p,12,62,left,height,16,"Panel",0.18)
	local editor = w:box(p,narrow and 12 or left+24,62,right,height,16,"Panel",0.18)
	editor.Visible = not narrow
	local searchWidth = narrow and a-118 or right
	local rail = w:box(p,a-searchWidth-12,12,searchWidth,39,12,"Surface",0.14)
	w:icon(rail,"Search",12,11,17)
	local search = w:label(rail,"",38,0,searchWidth-77,39,"Body","Text","Left",true)
	search.PlaceholderText = "Find upgrade"
	w:label(rail,"×",searchWidth-38,0,36,39,"SectionTitle","Muted","Center")
	w:button(rail,searchWidth-38,0,36,39,function() search.Text = "" end)
	w:Action(p,"‹  Back",12,12,84,function()
		if narrow and editor.Visible then
			editor.Visible,browser.Visible,rail.Visible = false,true,true
		else
			w:Close()
		end
	end)
	if not narrow then
		w:label(p,"Configure Upgrades",112,11,left-104,40,"SectionTitle")
	end
	w:label(browser,(cfg.preset or "RBC").." upgrades",14,3,left-104,42,"SectionTitle")
	local count = w:label(browser,"",left-95,3,80,42,"Caption","Muted","Right")
	local sc = w:Scroll(browser,6,46,left-12,height-54)
	local empty = w:label(sc,"No matching upgrades",0,6,left-16,46,"Body","Muted","Center")
	local detail = w:Scroll(editor,13,9,right-26,height-18)
	local width = right-34
	local selected
	local function rule(row)
		local entries = cfg.upgrades
		local item = entries and (entries[row.id] or row.id == "Refactor" and entries.Refractor)
		return type(item) == "table" and item or {false,false,100,false}
	end
	local function update(row,index,value)
		if row.managed then return end
		local old = cfg.upgrades
		local nextRules = table.clone(old or {})
		local item = table.clone(rule(row))
		item[index] = value
		nextRules[row.id] = item
		if row.id == "Refactor" and nextRules.Refractor then nextRules.Refractor = item end
		cfg.upgrades = nextRules
		if not pcall(api.env.save) then
			cfg.upgrades = old
			w:Notify("Save failed. Previous settings restored.")
		end
	end
	local function show(row,open)
		if selected then
			selected.tile.BackgroundTransparency = 1
			selected.sync = nil
		end
		selected = row
		detail:ClearAllChildren()
		detail.CanvasPosition = Vector2.new(0,0)
		if not row then
			w:label(detail,"Select an upgrade",0,0,width,50,"Body","Muted","Center")
			detail.CanvasSize = UDim2.fromOffset(0,50)
			return
		end
		if narrow and open then editor.Visible,browser.Visible,rail.Visible = true,false,false end
		row.tile.BackgroundTransparency = 0.79
		local y = 0
		local function note(text,accent)
			local size = 23*math.ceil(#text*9/width)+8
			w:label(detail,text,0,y,width,size,"Body",accent and "Accent" or "Muted").TextWrapped = true
			y += size+4
		end
		w:label(detail,row.id,0,y,width-48,36,"SectionTitle")
		if row.grade then
			local badge = w:label(detail,row.grade,width-44,y,44,36,"SectionTitle","Accent","Center")
			badge.TextColor3 = row.color
		end
		y += 40
		note(row.tip)
		if row.hint then note(row.hint,true) end
		w:box(detail,0,y,width,1,nil,"Muted",0.76)
		y += 10
		if row.managed then
			note("Buy income upgrades is on.",true)
			note("Bought whenever affordable. Turn off Buy income upgrades to edit the individual rule.")
			detail.CanvasSize = UDim2.fromOffset(0,y)
			return
		end
		local function toggle(title,index)
			w:label(detail,title,0,y,width-65,44,"Body")
			local render = w:Toggle(detail,width-56,y+9,function() return rule(row)[index] == true end,function(value)
				update(row,index,value)
				if index == 1 then row.render(rule(row)[1]) end
			end)
			y += 44
			return render
		end
		row.sync = toggle("Buy this upgrade",1)
		toggle("Lock if unaffordable",2)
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
	end
	local span = left-19
	for _,row in ipairs(list) do
		local tile = w:box(sc,0,0,span,44,11,"Accent",1)
		row.tile = tile
		local grade = w:label(tile,row.grade or "·",0,0,38,44,"SectionTitle","Muted","Center")
		if row.color then grade.TextColor3 = row.color end
		w:label(tile,row.id,40,0,span-112,44,"Body")
		w:button(tile,0,0,span-68,44,function() show(row,true) end,10)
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

function E.items(api, kind, names, info, groupId)
	if kind == "RBC Upgrades" then return E.upgrades(api,names) end
	if kind == "RBC Groups" then return E.groups(api, names) end
	local path = assert(namesByKind[kind], kind)
	local base, key = api.env.config[path[1]], path[2]
	local cfg = base
	if groupId then
		cfg = base.materialgroups[groupId]
		if not cfg then return end
	end
	local function override(n)
		return type(cfg[key]) == "table" and cfg[key][n]
	end
	local function getItem(n)
		local entry = override(n)
		if groupId and not entry and type(base[key]) == "table" then entry = base[key][n] end
		if kind == "RBC Drives" and not entry then
			local color = string.match(n, "^(%a+) Drive$")
			local enabled = type(base.usedrives) == "table" and base.usedrives[color] == true
			return { enabled, 0, {}, {}, true, true, false }
		end
		return entry or false
	end
	local list = {}
	for i, n in names do
		local entry = getItem(n)
		list[i] = {
			id = n,
			name = (entry and entry[1] and "✓  " or "") .. (info and info[n][1] or n) .. (groupId and not override(n) and " (default)" or ""),
			image = api.env.image("item", n),
		}
	end
	api.window:ImageDropdown(list, function(row)
		local n = row.id
		local stinger = n == "Stinger"
		local spec = info and info[n]
		local color = not groupId and kind == "RBC Drives" and n:match("^(%a+) Drive$")
		local function read()
			return { item = getItem(n), buy = color and (base.buydrives or {})[color] == true or false, inherit = groupId and not override(n) or false }
		end
		local function write(t)
			local purchases = base.buydrives
			if color then
				base.buydrives = table.clone(purchases or {})
				base.buydrives[color] = t.buy or nil
			end
			local before = cfg[key]
			local item = before and before[n]
			cfg[key] = before or {}
			cfg[key][n] = if t.inherit then nil else t.item
			return function()
				if before then
					before[n] = item
				end
				cfg[key] = before
				if color then base.buydrives = purchases end
			end
		end
		form(api, groupId and (groupId .. " / " .. n) or spec and spec[1] or n, read, write, function(f, t)
			local defaults = {
				["BQs To Buy"] = { false, 0 },
				["BQs To Delete"] = { false, 1, false },
				Mutations = { false, spec and spec[2] },
				Materials = { false, 15, false, false, false, false, if stinger then false else nil },
				["RBC Materials"] = stinger and { false, 15, {}, {}, false } or { false, n == "Super Smoothie" and 20 or 15, {} },
			}
			t.item = t.item or defaults[kind]
			local v = t.item
			if groupId then
				f.toggle("Use default rule (ignore settings below)", t, "inherit")
				v[3] = {}
			end
			if color then f.toggle("Buy with cogs", t, "buy") end
			f.toggle(kind == "RBC Drives" and "Use during a round" or "Enabled", v, 1)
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
			else
				if kind == "RBC Drives" then
					f.slider("Keep in inventory", v, 2, 0, 4)
					f.toggle("Require Digital Bee", v, 5)
					f.toggle("Use at 5 with Digital regardless of quest", v, 6)
					f.toggle("Reset to use multiple with Digital", v, 7)
				else
					v[3], v[4] = v[3] or {}, v[4] or {}
					if not stinger then
						if v[5] == nil then v[5] = true end
						f.toggle("Use without a Passive", v, 5)
						f.section("Otherwise require any selected Passive")
						for i, label in { "Pop Star", "Scorching Star", "Gummy Star" } do
							v[i + 5] = v[i + 5] == true
							f.toggle(label, v, i + 5)
						end
						f.slider((n == "Gumdrops" or n == "Snowflake") and "Interval (seconds)" or "Interval (minutes)", v, 2, 1, 60)
					end
				end
				local function allowed(index, choices)
					local original = v[index]
					local blacklist = original or {}
					for _, item in choices do
						local proxy = setmetatable({}, {
							__index = blacklist,
							__newindex = function(_, k, val)
								blacklist[k] = val
								v[index] = blacklist
							end,
						})
						f.toggle(item, proxy, item, true)
					end
				end
				if kind == "RBC Drives" then
					f.section("Quest types (any enabled)")
					allowed(4, { "Honey", "Blue Pollen", "Red Pollen", "White Pollen", "Goo",
						"Convert Pollen", "Quest Cogmowers", "Quest Mechsquitoes", "Quest Mega Mechsquitoes" })
				elseif stinger then
					v[5], v[6] = v[5] == true, v[6] ~= false
					f.toggle("Auto Stinger", v, 6)
					f.toggle("Auto Star Saw", v, 5)
					f.section("Mobs")
					allowed(4, mobs)
				else
					f.section("Quest types (any enabled)")
					allowed(4, { "Honey", "Blue Pollen", "Red Pollen", "White Pollen", "Goo" })
				end
				if groupId then return end
				if f.rounds then
					f.section("Active rounds")
					local idx = 3
					v[idx] = v[idx] or {}
					return f.rounds(v[idx], true)
				end
				local rounds = {}
				for i = 1, 25 do
					rounds[i] = "Round " .. i
				end
				f.section("Rounds")
				allowed(3, rounds)
			end
		end, function()
			if groupId and (not base.materialgroups or base.materialgroups[groupId] ~= cfg) then
				return "Reopen the group list."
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
function E.cogList(api, sc, y, a)
	local w, cfg = api.window, api.env.config.amulet
	local colors = {"D1936E","B7CAD6","F3C750","65D7FD","B79AF5"}
	for i,tier in ipairs({"Bronze","Silver","Gold","Diamond","Supreme"}) do
		local row = w:box(sc,0,y+(i-1)*59,a,53,12,"Surface",0.38)
		w:RowHover(row)
		local icon = w:label(row,"⚙",5,0,41,53,"SectionTitle","Accent","Center")
		icon.TextColor3 = Color3.fromHex(colors[i])
		icon.TextSize = 28
		w:label(row,tier,52,0,a-162,53,"Body")
		w:label(row,"Stats ›",a-133,0,64,53,"Caption","Accent")
		w:button(row,0,0,a-68,53,function() E.amulet(api,"Cog Amulet","rbc",nil,tier) end,10,true)
		w:Toggle(row,a-57,13,function()
			return (cfg.cogtiers or {})[tier] == true
		end,function(value)
			local before = cfg.cogtiers
			cfg.cogtiers = table.clone(before or {})
			cfg.cogtiers[tier] = value
			if not pcall(api.env.save) then cfg.cogtiers = before w:Notify("Could not save tier") end
		end)
	end
	return 295
end
function E.amulet(api, title, key, fixed, selected)
	local cfg = api.env.config.amulet
	local tk, pk = key .. "3", key .. "4"
	local function read()
		if selected then return {tier=selected, pools=(cfg.cogpools or {})[selected] or {}} end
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
			if selected then
				local previous = cfg.cogpools
				cfg.cogpools = table.clone(previous or {})
				cfg.cogpools[selected] = t.pools
				return function() cfg.cogpools = previous end
			end
			local tierBefore, poolsBefore = cfg[tk], cfg[pk]
			cfg[tk] = t.tier
			cfg[pk] = t.pools
			return function()
				cfg[tk] = tierBefore
				cfg[pk] = poolsBefore
			end
		end, function(f, t)
			if selected and api.env.config.rbc.preset == "Red" then
				f.section("Red · Mark pollen, pollen, super-crit power, bee attack")
			elseif selected and api.env.config.rbc.preset == "Blue" then
				f.section("Blue · Blue pollen and bubble pollen")
			end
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
					if selected and not passive then
						f.stat(name, proxy, lo, entry.Value[2] or lo, entry.Resolution or 0.01, hasChance or (pool.Select or 1)>1)
						continue
					end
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
	if selected then open(selected)
	elseif fixed then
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
