-- Studio-only client harness. The catalogue contains labels and call shapes, never callbacks.
return function(UI, Bridge, Editors, Views, Host, catalogue)
	local start = os.clock()
	local cfg = { misc = {}, toys = {}, rbc = {}, hive = {}, amulet = {} }
	local writes, calls, verified = 0, 0, 0
	local gui = Instance.new("ScreenGui")
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = game.Players.LocalPlayer.PlayerGui
	local rows = {}
	for x = 1, 5 do
		for y = 1, 10 do
			local id = x .. "," .. y
			table.insert(rows, { id = id, name = id, alt = id, level = y + 3, gifted = x == 2, empty = y == 8 })
		end
	end
	local env = {
		config = cfg,
		screen = gui,
		save = function()
			writes += 1
		end,
		image = function()
			return nil
		end,
		hive = function()
			return rows
		end,
		amulets = function()
			return {
				["Moon Amulet"] = {
					{ Desc = "+10% Pollen", Value = { 1, 10 }, Chance = 0.5 },
					{ Pool = { { Desc = "+1 Speed", Value = { 1, 3 } } }, Select = 2 },
				},
			}
		end,
		stats = function()
			local list = {}
			for i, key in { "Rose Field", "Sunflower Field", "Pine Tree Forest", "Clover Field", "Bamboo Field" } do
				list[i] = { name = key, id = key, pollen = i * 1320, tokens = 50 * i, conversion = i * 300 }
			end
			return "Conversion 4500    ·    Tokens 750    ·    Other 0    ·    Total 5250", list
		end,
	}
	local api = Bridge(UI, env, Editors, Views)
	local logger = {}
	Host(api, logger)
	api.Import(cfg, { future = { version = 17, nested = { false, 3, "x" } }, misc = { unknown = false } })
	local tabs, folders = {}, {}
	local function callback()
		calls += 1
	end
	local function options(s)
		local opt = {}
		for k in s:gmatch("%w+") do
			opt[k] = true
		end
		opt.Start = nil
		opt.Tooltip = nil
		return opt
	end
	local cases = {}
	for _, r in catalogue[2] do
		local line, t, f, m, n, bound, hasCb, opts = table.unpack(r)
		local key = t .. f
		if m == "AddTab" then
			tabs[t] = api.AddTab(n)
		elseif m == "AddFolder" then
			folders[t .. n] = tabs[t].AddFolder(n)
		else
			local folder = assert(folders[key] or folders[t .. "EarlyGame"], line)
			local cb = hasCb and callback or nil
			local source, k, literal = r[9], r[10], r[11]
			local target = nil
			if bound then
				cfg[source] = cfg[source] or {}
				target = cfg[source]
			end
			local src = literal and source or target
			local o = options(opts)
			local h, value
			if m == "AddSwitch" then
				h = folder.AddSwitch(n, cb, src, k, o)
				value = true
			elseif m == "AddSlider" then
				h = folder.AddSlider(n, cb, 0, 100, src, k, o)
				value = 37
			elseif m == "AddDropdown" then
				h = folder.AddDropdown(n, { "Rose Field", "Clover Field" }, false, cb, src, k, o)
				value = o.Multiple and { ["Rose Field"] = true } or "Rose Field"
			elseif m == "AddTextBox" then
				h = folder.AddTextBox(n, callback, "", true, o)
			elseif m == "AddStatGrid" then
				folder.AddStatGrid({
					{ "SESSION HONEY", "12.5 M" },
					{ "HONEY / HOUR", "7.1 M" },
					{ "UPTIME", "01:45:20" },
					{ "SERVER UPTIME", "03:10:30" },
				})
			elseif m == "AddOverviewCards" then
				local cards, nectars = folder.AddOverviewCards()
				for i, c in cards do
					c.track.Visible = i < 3
					c.title.Text = ({ "Paper Planter", "Blue Clay Planter", "No active planter" })[i]
					c.fill.Size = UDim2.fromScale(i * 0.3, 1)
					c.growth.Text = ({ "30%", "60%", "—" })[i]
					c.detail.Text = i == 1 and "Rose Field" or "Blue Flower Field"
				end
				nectars.Comforting.Text = "03:10:20"
			elseif m == "AddLabel" then
				folder.AddLabel(n)
			elseif m == "AddButton" then
				folder.AddButton(n, callback)
			elseif m == "AddHorizontalAlignment" then
				folder.AddHorizontalAlignment(8)
			elseif m == "AddBeeModal" then
				folder.AddBeeModal(n, "hive", "bee")
			elseif m == "AddAmuletModal" then
				folder.AddAmuletModal(n, "moon", true)
			elseif m == "AddModal" then
				folder.AddModal(n, { "Stinger", "Oil" }, 160, "Materials")
			else
				error(m)
			end
			if h and bound and not cb then
				table.insert(cases, { h, k, value, target })
			end
		end
	end
	local R = api.registry
	assert(#R:Find("Field") > 0 and not api.window)
	for _, c in cases do
		local h, k, value, target = table.unpack(c)
		local prev = writes
		R.defs[h.id].commit(value)
		assert(writes == prev + 1 and target[k] == value and not next(R:Diff({ [h.id] = value })), k)
		verified += 1
		if type(value) == "boolean" then
			h.Set(false)
		end
	end
	local copy = game.HttpService:JSONDecode(game.HttpService:JSONEncode(cfg))
	assert(copy.future.nested[1] == false and copy.future.nested[3] == "x" and copy.misc.unknown == false)
	assert(verified == 292 and cfg.future.nested[1] == false and cfg.misc.unknown == false and calls == 0)
	local probe = api.AddTab("Probe").AddFolder("Transient")
	local config = { x = true, y = "A", z = 12, m = { A = true } }
	local switch = probe.AddSwitch("Switch", callback, config, "x")
	local drop = probe.AddDropdown("Drop", { "A" }, false, callback, config, "y")
	local slide = probe.AddSlider("Slide", callback, 0, 100, config, "z")
	local multiple = probe.AddDropdown(
		"Multi",
		{ "A", "B" },
		false,
		callback,
		config,
		"m",
		{ Blacklist = true, Multiple = true }
	)
	assert(calls == 2)
	drop.Add("B")
	drop.SetValue("Preview")
	drop.Remove("A")
	assert(calls == 2 and config.y == "A" and R.defs[drop.id].items[1] == "B")
	switch.Set(false)
	drop.Set("B")
	slide.Set(45)
	slide.Set(45)
	multiple.Set({ B = true })
	assert(calls == 6 and config.x == false and config.y == "B" and config.z == 45 and config.m.B)
	probe.SetVisible(false)
	table.remove(api.pages)
	local before = os.clock()
	local w = api.Mount()
	assert(calls == 6)
	api.result = function()
		return {
			verified = verified,
			writes = writes,
			calls = calls,
			defs = #R.order,
			gui = #gui:GetDescendants(),
			listeners = R.count,
		}
	end
	api.edit = Editors
	api.logger = logger
	return api, { mount = (os.clock() - before) * 1000, totalIncludingTests = (os.clock() - start) * 1000 }
end
