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
function E.priority(api, names, config)
	local w, p, a, h = panel(api, "Bee priorities", 560, 520)
	local narrow = a < 450
	local settings = api.env.config.rbc
	local rounds = type(settings.beepriorityrounds) == "table" and settings.beepriorityrounds or {}
	local rows = {}
	local function bounded(value, limit, fallback)
		local n = tonumber(value)
		if not n or n ~= n or math.abs(n) == math.huge then return fallback end
		return math.clamp(math.floor(n), 1, limit)
	end
	for i, name in ipairs(names) do
		if name ~= "Digital" then
			table.insert(rows, {
				id = name, name = name, image = api.env.image("bee", name),
				rank = bounded(config[name], #names, i), first = bounded(rounds[name], 24, 1),
			})
		end
	end
	local m = model(api, rows)
	w.onDismiss = function()
		m.source:Destroy()
	end
	local function edit(key, values, limit)
		return function(row, input)
			local value = bounded(input, limit, row[key] or values[row.id])
			if value ~= nil and value ~= (row[key] or values[row.id]) then
				values[row.id] = value
				if key == "first" then settings.beepriorityrounds = rounds end
				api.env.save()
			end
			m.source:Update(row.id, { [key] = value })
		end
	end
	w:DataTable(p, 14, 57, a - 28, h - 73, m, {
		columns = {
			{ title = "Bee", x = 0, w = 0.50, key = "name", image = not narrow },
			{ title = narrow and "Rank" or "Priority", x = 0.50, w = 0.22, key = "rank", align = "Right", edit = edit("rank", config, #names) },
			{ title = narrow and "Min rd" or "Min round", x = 0.72, w = 0.27, key = "first", align = "Right", edit = edit("first", rounds, 24) },
		},
		filterName = "Top 10",
		filter = function(row)
			return row.rank <= 10
		end,
	})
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
-- A session owns only the relevant fragment. Unrelated profile changes are allowed.
local function form(api, title, read, write, build, validate)
	local w, p, a, h = panel(api, title, 490, 490)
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
		w:label(sc, name, 0, y, width, 42, "ControlLabel", "Accent")
		y += 42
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
local namesByKind = {
	["BQs To Buy"] = { "misc", "bqbuyconf" },
	["BQs To Delete"] = { "misc", "bqdelconf" },
	Mutations = { "hive", "mutas3" },
	Materials = { "toys", "materials2" },
	["RBC Drives"] = { "rbc", "driverules" },
	["RBC Materials"] = { "rbc", "materials" },
	["RBC Upgrades"] = { "rbc", "upgrades" },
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
function E.items(api, kind, names, info, groupId)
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
			local enabled = type(cfg.usedrives) == "table" and cfg.usedrives[color] == true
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
		local function read()
			return { item = getItem(n), inherit = groupId and not override(n) or false }
		end
		local function write(t)
			local before = cfg[key]
			local item = before and before[n]
			cfg[key] = before or {}
			cfg[key][n] = if t.inherit then nil else t.item
			return function()
				if before then
					before[n] = item
				end
				cfg[key] = before
			end
		end
		form(api, groupId and (groupId .. " / " .. n) or spec and spec[1] or n, read, write, function(f, t)
			local defaults = {
				["BQs To Buy"] = { false, 0 },
				["BQs To Delete"] = { false, 1, false },
				Mutations = { false, spec and spec[2] },
				Materials = { false, 15, false, false, false, false, if stinger then false else nil },
				["RBC Materials"] = stinger and { false, 15, {}, {}, false } or { false, 15, {} },
				["RBC Upgrades"] = { false, false, 100, false },
			}
			t.item = t.item or defaults[kind]
			local v = t.item
			if groupId then
				f.toggle("Use default rule (ignore settings below)", t, "inherit")
				v[3] = {}
			end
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
			else
				local upgrade = kind == "RBC Upgrades"
				if upgrade then
					f.toggle("Lock", v, 2)
					f.slider("Maximum", v, 3, 1, 100)
				elseif kind == "RBC Drives" then
					f.slider("Keep in inventory", v, 2, 0, 4)
					f.toggle("Require Digital Bee", v, 5)
					f.toggle("Use at 5 with Digital regardless of quest", v, 6)
					f.toggle("Reset to use multiple with Digital", v, 7)
				else
					v[3], v[4] = v[3] or {}, v[4] or {}
					if not stinger then
						if v[5] == nil then v[5] = true end
						f.toggle("Use after interval without an aura", v, 5)
						f.section("Otherwise require any selected aura")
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
				elseif stinger and not upgrade then
					v[5], v[6] = v[5] == true, v[6] ~= false
					f.toggle("Auto Stinger", v, 6)
					f.toggle("Auto Star Saw", v, 5)
					f.section("Mobs")
					allowed(4, mobs)
				elseif not upgrade then
					f.section("Quest types (any enabled)")
					allowed(4, { "Honey", "Blue Pollen", "Red Pollen", "White Pollen", "Goo" })
				end
				if groupId then return end
				local rounds = {}
				for i = 1, 25 do
					rounds[i] = "Round " .. i
				end
				f.section("Rounds")
				allowed(upgrade and 4 or 3, rounds)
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
function E.amulet(api, title, key, fixed)
	local cfg = api.env.config.amulet
	local tk, pk = key .. "3", key .. "4"
	local function read()
		return { tier = cfg[tk] or "Bronze", pools = cfg[pk] or {} }
	end
	local w = api.window
	local function open(tier)
		local data = api.env.amulets()[fixed and title or tier .. " " .. title]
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
