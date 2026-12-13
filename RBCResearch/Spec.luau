local Policy = require(script.Parent.Policy)
local Model = require(script.Parent.Model)
local Demo = require(script.Parent.Demo)
return function()
	local count = 0
	local function eq(actual, expected)
		count += 1
		assert(actual == expected, ("case %d: %s vs %s"):format(count, tostring(actual), tostring(expected)))
	end
	local rule = { id = "a", enabled = true, cap = 2 }
	local snapshot = { round = "Round 05", balance = 3 }
	local offer = { id = "a", cost = 3, level = 1 }
	for _, v in { 5, "5", "Round 5", "05" } do
		eq(Policy.round(v), 5)
	end
	for _, v in { 0, -1, 26, 1.5, math.huge, 0 / 0, false, {}, "round 3", "3x", " 5" } do
		eq(Policy.round(v), nil)
	end
	eq(Policy.round(25), 25)
	eq(Policy.round(nil), nil)
	eq(Policy.review(nil, rule, offer), "Missing")
	eq(Policy.review(snapshot, false, offer), "Invalid")
	eq(Policy.inspect(snapshot, rule, {}), "Missing")
	eq(Policy.inspect(snapshot, rule, { offer, offer }), "Invalid")
	eq(Policy.inspect(snapshot, rule, { [4] = offer }), "Eligible")
	eq(Policy.review(snapshot, rule, offer), "Eligible")
	for _, field in { { snapshot, "balance" }, { rule, "cap" }, { offer, "cost" }, { offer, "level" } } do
		local t, k = field[1], field[2]
		local old = t[k]
		t[k] = nil
		eq(Policy.review(snapshot, rule, offer), "Missing")
		for _, bad in { false, {}, "1", -1, 1.5, math.huge, 0 / 0, 2 ^ 53 } do
			t[k] = bad
			eq(Policy.review(snapshot, rule, offer), "Invalid")
		end
		t[k] = old
	end
	offer.cost = 4
	eq(Policy.review(snapshot, rule, offer), "Rejected")
	offer.cost = 0
	snapshot.balance = 0
	eq(Policy.review(snapshot, rule, offer), "Eligible")
	offer.level = 2
	eq(Policy.review(snapshot, rule, offer), "Rejected")
	offer.level = 0
	rule.excluded = { ["Round 5"] = true }
	eq(Policy.review(snapshot, rule, offer), "Rejected")
	rule.excluded = "bad"
	eq(Policy.review(snapshot, rule, offer), "Invalid")
	rule.excluded = false
	local noise = { id = "z", cost = 999 }
	for _, catalogue in { { noise, offer }, { offer, noise }, { false, "None", offer } } do
		eq(Policy.inspect(snapshot, rule, catalogue), "Eligible")
	end
	eq(Policy.review(snapshot, rule, noise), "Unrelated")
	rule.enabled = false
	eq(Policy.review(snapshot, rule, offer), "Rejected")
	local a, b = { id = "a", rank = 46 }, { id = "b", rank = 46 }
	eq(Policy.roster({ a, b })[1].id, "a")
	eq(Policy.roster({ b, a })[1].id, "a")
	eq(#Policy.roster({}), 0)
	eq(Policy.roster({ b, b }), nil)
	eq(Policy.roster({ { id = "c", rank = 0 } }), nil)
	local function event(r, rev, p)
		return { round = r, revision = rev, phase = p or "Menu" }
	end
	local m = Model.new()
	eq(m:Update(nil), "Missing")
	eq(m:Update({}), "Missing")
	eq(m:Update(false), "Invalid")
	eq(m:Update(event(1, "1")), "Invalid")
	eq(m:Begin(1, 1), "Rejected")
	eq(m:Update(event("Round 1", 1)), "Updated")
	eq(m:Begin(1, 0), "Rejected")
	eq(m:Begin(0, 1), "Invalid")
	local status, first = m:Begin(4, 2)
	eq(status, "Pending")
	eq(m:Begin(1, 2), "Busy")
	eq(m:Update(event(1, 1)), "Duplicate")
	eq(m:Update(event(2, 1)), "Conflict")
	eq(m:Resolve(first, nil), "Missing")
	eq(m:Resolve(first, 1), "Invalid")
	eq(m:Advance(3), "Pending")
	eq(m:Advance(2), "Invalid")
	eq(m:Advance(4), "Timeout")
	eq(m:Resolve(first, true), "Stale")
	local _, second = m:Begin(1, 2)
	eq(m:Cancel(first), "Stale")
	eq(m:Resolve(second, false), "Rejected")
	eq(m:Update(event(1, 2)), "Updated")
	eq(m:Begin(2, 2), "Rejected")
	eq(m:Update(event(2, 3)), "Updated")
	eq(m:Read().used, 0)
	local _, third = m:Begin(4, 5)
	eq(m:Update(event(2, 2)), "Stale")
	eq(m:Update(event(1, 4)), "Stale")
	eq(m:Resolve(third, true), "Success")
	eq(m:Resolve(third, true), "Stale")
	local _, fourth = m:Begin(2, 5)
	eq(m:Cancel(fourth), "Cancelled")
	eq(m:Resolve(fourth, true), "Stale")
	local _, fifth = m:Begin(4, 5)
	eq(m:Update(event(2, 4, "Running")), "Changed")
	eq(m:Resolve(fifth, true), "Stale")
	eq(m:Update(event(2, 5, "Lost")), "Updated")
	eq(m:Update(event(3, 6)), "Rejected")
	local copy = m:Read()
	copy.round = 23
	eq(m:Read().round, 2)
	for i = 1, 40 do
		m:Update(nil)
	end
	eq(#m:Events(), 32)
	local records = m:Events()
	table.clear(records)
	eq(#m:Events(), 32)
	m:Destroy()
	m:Destroy()
	eq(#m:Events(), 0)
	eq(m:Update(event(1, 1)), "Closed")
	for i = 1, 30 do
		local unit = Model.new()
		unit:Update(event(1, 1))
		local _, token = unit:Begin(4, 2)
		eq(unit:Resolve(first, true), "Stale")
		unit:Destroy()
		eq(unit:Resolve(token, true), "Closed")
		eq(unit:Read().pending, false)
		first = token
	end
	-- Generic state-machine regression cases on synthetic inputs.
	local function contextual(r, rev, phase, context)
		return { round = r, revision = rev, phase = phase, contextRevision = context }
	end
	local lifecycle = Model.new()
	eq(lifecycle:Update(event(1, 1, "Running")), "Updated")
	eq(lifecycle:Update(event(1, 2, "Menu")), "Rejected")
	eq(lifecycle:Read().revision, 1)
	eq(lifecycle:Read().phase, "Running")
	eq(lifecycle:Update(event(2, 2, "Menu")), "Updated")
	eq(lifecycle:Update(event(2, 3, "Complete")), "Updated")
	eq(lifecycle:Update(event(3, 4, "Running")), "Rejected")
	lifecycle:Destroy()
	local publication = Model.new()
	eq(publication:Update(contextual(1, 1, "Menu", 5)), "Updated")
	local result, handle = publication:Begin(4, 3)
	eq(result, "Pending")
	eq(publication:Update(contextual(1, 2, "Menu", 5)), "Updated")
	eq(publication:Read().pending, true)
	eq(publication:Read().used, 1)
	eq(publication:Read().revision, 2)
	eq(publication:Update(contextual(1, 2, "Menu", 6)), "Conflict")
	eq(publication:Update(contextual(1, 3, "Menu", 4)), "Stale")
	eq(publication:Update(contextual(1, 3, "Menu", false)), "Invalid")
	eq(publication:Read().revision, 2)
	eq(publication:Advance(4), "Timeout")
	eq(publication:Resolve(handle, true), "Stale")
	eq(publication:Update(contextual(1, 3, "Menu", 5)), "Updated")
	eq(publication:Read().last, "Timeout")
	local _, handle2 = publication:Begin(3, 3)
	eq(publication:Update(contextual(1, 4, "Menu", 6)), "Changed")
	eq(publication:Resolve(handle2, true), "Stale")
	local _, handle3 = publication:Begin(3, 3)
	eq(publication:Update(event(1, 5)), "Changed")
	eq(publication:Resolve(handle3, true), "Stale")
	eq(publication:Update(contextual(2, 6, "Menu", 1)), "Updated")
	eq(publication:Read().used, 0)
	local _, handle4 = publication:Begin(2, 3)
	eq(publication:Update(contextual(2, 7, "Running", 1)), "Changed")
	eq(publication:Resolve(handle4, true), "Stale")
	publication:Destroy()
	-- Counterexamples over abstract values, not the reconstructed program.
	local function inconsistent(x, y)
		if not x.special and not y.special then
			return x.reward > y.reward
		end
		return x.score > y.score
	end
	local x = { id = "a", reward = 9, score = -2, completed = 0, goal = 1 }
	local y = { id = "b", reward = 5, score = 0, completed = 2, goal = 1 }
	local z = { id = "c", reward = 1, score = -1, special = true, completed = 1, goal = 2 }
	eq(inconsistent(x, y) and inconsistent(y, z) and inconsistent(z, x), true)
	for _, rows in { { x, y, z }, { x, z, y }, { y, x, z }, { y, z, x }, { z, x, y }, { z, y, x } } do
		local sorted = Policy.tasks(rows)
		eq(sorted[1].id, "a")
		eq(sorted[2].id, "b")
		eq(sorted[3].id, "c")
		eq(sorted[2].progress, 1)
		eq(sorted[3].progress, 0.5)
	end
	eq(#Policy.tasks({}), 0)
	local _, issue = Policy.tasks({ { id = "incomplete" } })
	eq(issue, "Missing")
	eq(Policy.tasks({ x, x }), nil)
	eq(Policy.tasks({ { id = "bad", reward = 1, goal = 0, completed = 0 } }), nil)
	eq(Policy.remaining(0, 0), 0)
	eq(Policy.remaining(5, 5), 0)
	eq(Policy.remaining(0, nil), nil)
	eq(Policy.remaining(6, 0), nil)
	-- Inspector-only data contract: no client or game actions.
	local function diagnostic(fn, rows, expectedCode, expectedField)
		local projected, code, field = fn(rows)
		eq(projected, nil)
		eq(code, expectedCode)
		eq(field, expectedField)
	end
	diagnostic(Policy.roster, nil, "Missing", nil)
	diagnostic(Policy.roster, false, "Invalid", nil)
	diagnostic(Policy.roster, { false }, "Invalid", "record")
	diagnostic(Policy.roster, { { rank = 1 } }, "Missing", "id")
	diagnostic(Policy.roster, { { id = "  ", rank = 1 } }, "Invalid", "id")
	diagnostic(Policy.roster, { { id = "a" } }, "Missing", "rank")
	diagnostic(Policy.roster, { { id = "a", rank = 47 } }, "Invalid", "rank")
	diagnostic(Policy.roster, { a, a }, "Invalid", "id")
	diagnostic(Policy.tasks, nil, "Missing", nil)
	diagnostic(Policy.tasks, { { reward = 0 } }, "Missing", "id")
	for _, value in { false, 1, {}, "", "  " } do
		diagnostic(Policy.tasks, { { id = "a", name = value, reward = 0, completed = 0, goal = 1 } }, "Invalid", "name")
	end
	diagnostic(Policy.tasks, { { id = "a", reward = 0, completed = 0 } }, "Missing", "goal")
	diagnostic(Policy.tasks, { { id = "a", reward = 0, completed = 0, goal = 0 } }, "Invalid", "goal")
	local source = { id = "label", reward = 0, completed = 0, goal = 1 }
	local projection = Policy.tasks({ source })
	eq(projection[1].name, "label")
	eq(projection[1].progress, 0)
	projection[1].id = "changed"
	eq(source.id, "label")
	local rosterSource = { id = "label", rank = 1 }
	local rosterProjection = Policy.roster({ rosterSource })
	rosterProjection[1].rank = 46
	eq(rosterSource.rank, 1)
	local mixed = Model.new()
	mixed:Update(event(5, 1))
	local _, req = mixed:Begin(1, 1)
	mixed:Resolve(req, true)
	mixed:Update(event("Round 5", 2))
	eq(mixed:Begin(1, 1), "Rejected")
	mixed:Update(event(6, 3, "Complete"))
	eq(mixed:Begin(1, 1), "Rejected")
	mixed:Destroy()
	-- Fake UI: resource ownership only; no Roblox instances or game access.
	local function fakeUI(failAt, failDestroy)
		local calls, released, created = {}, {}, 0
		local function resource(name)
			created += 1
			if created == failAt then error("synthetic constructor failure") end
			table.insert(calls, name)
			local obj = {}
			function obj:Destroy()
				table.insert(released, name)
				if name == failDestroy then error("synthetic cleanup failure") end
			end
			return obj
		end
		local ui = {}
		ui.SettingsRegistry = { new = function()
			local r = resource("registry")
			local values = {}
			function r:Register(d) values[d.id] = d.default end
			function r:Get(id) return values[id] end
			function r:Subscribe(_, callback)
				ui.callback = callback
				return function() table.insert(released, "subscription") end
			end
			return r
		end }
		ui.AssetProvider = { new = function() return resource("assets") end }
		ui.EntitySource = { new = function()
			local r = resource("source" .. tostring(created + 1))
			function r:Replace() end
			return r
		end }
		function ui:CreateApp(options)
			self.cleanup = options.Cleanup
			self.pages = options.Pages
			if failAt == 6 then error("synthetic app failure") end
			return { Destroy = options.Cleanup }
		end
		return ui, calls, released
	end
	local ui, _, released = fakeUI()
	local app = Demo(ui)
	app:Destroy()
	app:Destroy()
	eq(table.concat(released, ","), "subscription,source5,source4,source3,assets,registry")
	eq(pcall(ui.callback), true)
	eq(#released, 6)
	for i = 1, 6 do
		local broken, created, disposed = fakeUI(i)
		eq(pcall(Demo, broken), false)
		local expected = {}
		if i == 6 then table.insert(expected, "subscription") end
		for j = #created, 1, -1 do table.insert(expected, created[j]) end
		eq(table.concat(disposed, ","), table.concat(expected, ","))
	end
	local broken, _, disposed = fakeUI(nil, "source4")
	local surviving = Demo(broken)
	eq(pcall(surviving.Destroy, surviving), true)
	eq(table.concat(disposed, ","), "subscription,source5,source4,source3,assets,registry")
	-- Inspect the standalone view with fake widgets, without game objects.
	local viewUI = fakeUI()
	local viewApp = Demo(viewUI)
	local widgets, actions = {}, {}
	local window = { mobile = false }
	function window:Scroll() return {} end
	function window:glass() return {} end
	local function widget(key)
		local item = {}
		widgets[key] = item
		return item
	end
	function window:label(_, _, _, _, _, _, role) return widget(role) end
	function window:StatusIndicator() return widget("status") end
	function window:StatCard(_, title) return widget(title) end
	function window:Action(_, name, _, _, _, callback) actions[name] = callback end
	local view = { host = {}, width = 900, height = 400 }
	viewUI.pages[1].sections[1].build(window, view)
	view.resume()
	eq(widgets.PageTitle.Text, "Round 7")
	eq(widgets.Caption.Text, "Simulation · revision 2")
	eq(widgets.status.Text, "Menu")
	-- The draft and theme actions must not touch the disposed app either.
	local editorCalls, themeCalls = 0, 0
	function window:Setting() return {} end
	function window:EditorHost() editorCalls += 1 end
	function window:SetTheme() themeCalls += 1 end
	window.themes = { Names = { "Amethyst" } }
	view.rows = {}
	viewUI.pages[3].sections[2].build(window, view)
	viewUI.pages[5].sections[1].build(window, view)
	actions["Edit draft"]()
	actions.Amethyst()
	eq(editorCalls, 1)
	eq(themeCalls, 1)
	viewApp:Destroy()
	eq(pcall(actions["Edit draft"]), true)
	eq(pcall(actions.Amethyst), true)
	eq(editorCalls, 1)
	eq(themeCalls, 1)
	widgets.Caption.Text = "closed"
	eq(pcall(view.resume), true)
	eq(pcall(actions.Begin), true)
	eq(widgets.Caption.Text, "closed")
	return count
end
