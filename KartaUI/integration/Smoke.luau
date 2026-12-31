-- Client regression run using only local objects. Exercise the actual editor closures.
return function(api)
	local w, R, E, cfg = api.window, api.registry, api.edit, api.env.config
	local baseline = api.result()
	local result = {}
	local function scroll()
		return w.current.host:FindFirstChildWhichIsA("ScrollingFrame", true)
	end
	w:Show(2, 2)
	task.wait(0.36)
	local old = w.current
	scroll().CanvasPosition = Vector2.new(0, 320)
	task.wait(0.08)
	result.before = scroll().CanvasPosition.Y
	for i = 3, 9 do
		w:Show(i, 1)
	end
	w:Show(2, 2)
	task.wait(0.36)
	result.after = scroll().CanvasPosition.Y
	assert(old.disposed and result.before > 200 and math.abs(result.after - result.before) < 1, "scroll")
	local dynamic = w.pages[2].sections[1].rows[1]
	dynamic.d.open(w)
	dynamic.handle.Add("Live choice")
	local function present()
		for _, obj in w.popup:GetDescendants() do
			if obj:IsA("TextLabel") and obj.Text == "Live choice" then
				return true
			end
		end
		return false
	end
	assert(present())
	dynamic.handle.Remove("Live choice")
	assert(not present())
	w:Close()
	local count = 0
	local frames = {}
	for t, p in w.pages do
		for i, s in p.sections do
			local start = os.clock()
			w:Show(t, i)
			table.insert(frames, 1000 * (os.clock() - start))
			count += 1
			task.wait()
		end
	end
	table.sort(frames)
	result.sections = count
	result.medianBuildMs = frames[math.ceil(#frames / 2)]
	result.p95BuildMs = frames[math.ceil(0.95 * #frames)]
	local snap = R:Snapshot()
	for _, theme in w.themes.Names do
		w:SetTheme(theme)
		task.wait(0.35)
	end
	assert(
		not next(R:Diff(snap)) and api.result().calls == baseline.calls and api.result().writes == baseline.writes,
		"side effects"
	)
	local action, dropdown, toggle, tableView, grid = w.Action, w.ImageDropdown, w.Toggle, w.DataTable, w.GridSelector
	local apply, selectItem, rank, cell
	local switch = {}
	w.Action = function(self, p, title, x, y, a, fn, ...)
		if title == "Apply" then
			apply = fn
		end
		return action(self, p, title, x, y, a, fn, ...)
	end
	w.ImageDropdown = function(self, list, fn, ...)
		selectItem = function()
			self:Close()
			fn(list[1])
		end
		return dropdown(self, list, fn, ...)
	end
	w.Toggle = function(self, p, x, y, get, set)
		switch[#switch + 1] = set
		return toggle(self, p, x, y, get, set)
	end
	w.DataTable = function(self, p, x, y, a, h, m, o)
		rank = o.columns[2].edit
		return tableView(self, p, x, y, a, h, m, o)
	end
	w.GridSelector = function(self, p, x, y, a, h, m, cols, n, fn)
		cell = fn
		return grid(self, p, x, y, a, h, m, cols, n, fn)
	end
	local function open(kind)
		switch = {}
		apply = nil
		E.items(api, kind, { "Stinger" }, kind == "Mutations" and { Stinger = { "Sample", 0.01, 0.05 } } or nil)
		selectItem()
		switch[1](true)
	end
	for i = 1, 30 do
		open("Materials")
		w:Close()
		task.wait()
	end
	assert(not cfg.toys.materials2 and api.result().writes == baseline.writes)
	result.cancelled = 30
	for _, k in { "BQs To Buy", "BQs To Delete", "Mutations", "Materials" } do
		open(k)
		apply()
		assert(not w.popup, k)
	end
	switch = {}
	E.items(api, "RBC Materials", { "Stinger" })
	switch[1](true)
	assert(w.popup and cfg.rbc.materials.Stinger[1])
	w:Close()
	switch = {}
	E.items(api, "RBC Upgrades", { "Homepage" })
	assert(w.popup and #switch >= 1)
	switch[1](true)
	assert(w.popup and cfg.rbc.upgrades.Homepage[1])
	w:Close()
	assert(
		cfg.misc.bqbuyconf.Stinger[2] == 0
			and cfg.misc.bqdelconf.Stinger[2] == 1
			and cfg.hive.mutas3.Stinger[2] == 0.01
			and cfg.toys.materials2.Stinger[1]
			and cfg.rbc.materials.Stinger[5] == false
			and cfg.rbc.upgrades.Homepage[3] == 100
	)
	open("Materials")
	cfg.toys.materials2.Stinger[2] = 32
	apply()
	assert(w.popup and cfg.toys.materials2.Stinger[2] == 32, "conflict")
	w:Close()
	switch = {}
	E.amulet(api, "Moon Amulet", "moon", true)
	switch[1](true)
	apply()
	assert(cfg.amulet.moon4.P1["+% Pollen"][1])
	local names, values = {}, {}
	for i = 1, 46 do
		names[i] = "Entry " .. i
		values[names[i]] = i
	end
	local hiveRows = {{name=names[2]}, {name=names[1]}, {name=names[2]}, {name=names[3],empty=true}}
	local order = E.beeOrder(names, hiveRows, values)
	assert(#order == 2 and order[1] == names[1] and order[2] == names[2])
	for _, size in { Vector2.new(390, 844), Vector2.new(844, 390), Vector2.new(1440, 900) } do
		w:SetViewport(size)
		local view = w:Show(1, R.defs.scale.section)
		local picker = assert(view.host:FindFirstChild("ThemePicker"))
		local festive = assert(picker:FindFirstChild("Festive"))
		local bottom = festive.Position.Y.Offset + festive.Size.Y.Offset
		assert(picker.ClipsDescendants and bottom < picker.CanvasSize.Y.Offset)
		if w.mobile then
			assert(view.rows.scale.Position.Y.Offset > bottom)
		else
			assert(view.rows.scale.Parent.Position.X.Offset > picker.Size.X.Offset)
		end
		w:Show(6, 1)
		E.hive(api, cfg.hive, "bee")
		task.wait(0.08)
		local n = 0
		for _, node in w.popup:GetDescendants() do
			if node.Name:match("^%d+,%d+$") then
				n += 1
				assert(node.Size.X.Offset == node.Size.Y.Offset and node.Size.X.Offset > 0)
			end
		end
		assert(n == 50, "cell count")
		cell({ id = "5,10" })
		assert(cfg.hive.bee == "5,10")
	end
	result.squareCells = 150
	w.Action, w.ImageDropdown, w.Toggle, w.DataTable, w.GridSelector = action, dropdown, toggle, tableView, grid
	w:SetViewport(nil)
	w:Show(1, 1)
	task.wait(0.5)
	result.endState = api.result()
	w:Destroy()
	task.wait(0.2)
	assert(R.count == 0 and w.dead and not next(w.running) and api.assets.leases == 0, "cleanup")
	result.destroyed = true
	return result
end
