local Policy = require(script.Parent.Policy)
local Model = require(script.Parent.Model)
-- Pass only an approved AssetProvider manifest. No profile, client or service reads.
return function(UI, manifest)
	local disposers, closed = {}, false
	local function own(resource)
		table.insert(disposers, function() resource:Destroy() end)
		return resource
	end
	local function cleanup()
		if closed then return end
		closed = true
		for i = #disposers, 1, -1 do
			local ok, issue = pcall(disposers[i])
			if not ok and type(warn) == "function" then
				pcall(warn, "RBC demo cleanup:", issue)
			end
		end
		table.clear(disposers)
	end
	local function build()
		local registry = own(UI.SettingsRegistry.new())
		local assets = own(UI.AssetProvider.new(manifest or {}))
		local model = own(Model.new())
		local function menu(round, revision)
			return model:Update({ phase = "Menu", round = round, revision = revision })
		end
		menu(6, 1)
		local _, token = model:Begin(2, 3)
		model:Advance(2)
		model:Resolve(token, true)
		menu(7, 2)
		local snapshot = { balance = 12, round = 7 }
		local roster = {
			{ id = "amber", name = "Amber", rank = 1 },
			{ id = "indigo", name = "Indigo", rank = 2 },
			{ id = "sage", name = "Sage", rank = 2 },
			{ id = "opal", name = "Opal", rank = 4 },
		}
		for _, bee in roster do
			bee.image = bee.id
			bee.alt = bee.name:sub(1, 1)
		end
		local offers = {
			{ id = "prism", name = "Prism", cost = 4, level = 1 },
			{ id = "echo", name = "Echo", cost = 18, level = 0 },
			{ id = "orbit", name = "Orbit", cost = 0, level = 3 },
			{ id = "halo", name = "Halo", level = 0 },
		}
		local function source(rows)
			return own(UI.EntitySource.new(rows))
		end
		local bees, upgrades, events = source(roster), source({}), source({})
		local function configure(id, name, default, min, max, tab, section)
			registry:Register({
				id = id,
				name = name,
				kind = "S",
				default = default,
				min = min,
				max = max,
				tab = tab,
				section = section,
				path = tab == 1 and "Round / Limits" or "Upgrades / Rules",
			})
		end
		configure("budget", "Attempts per round", 3, 0, 5, 1, 2)
		configure("duration", "Deadline in ticks", 3, 1, 10, 1, 2)
		configure("cap", "Level limit", 3, 1, 6, 3, 2)
		local function review()
			if closed then return end
			local rows = {}
			for _, item in offers do
				local code, reason =
					Policy.inspect(snapshot, { id = item.id, enabled = true, cap = registry:Get("cap") }, offers)
				table.insert(rows, {
					id = item.id,
					name = item.name,
					level = item.level,
					cost = item.cost,
					result = code == "Rejected" and (reason == "cap" and "At limit" or "Over budget") or code,
				})
			end
			upgrades:Replace(rows)
		end
		review()
		table.insert(disposers, registry:Subscribe("cap", review))
		local function section(name, build)
			return { name = name, build = build }
		end
		local function settings(ids)
			return function(w, v)
				w:RuleGroup(v, ids)
			end
		end
		local function overview(w, v)
			local p = w:Scroll(v.host, 0, 0, v.width, v.height, w.mobile and 520 or 270)
			local a = v.width - 8
			local wide = w.mobile and a or math.floor(a * 0.52)
			local box = w:glass(p, 2, 2, wide - 5, 248, 18, "Panel", "Glass", 0.16)
			local title = w:label(box, "", 18, 12, wide - 48, 48, "PageTitle")
			local status = w:StatusIndicator(box, "", 18, 63, wide - 40)
			local revisionLabel = w:label(box, "", 18, 167, wide - 40, 19, "Caption")
			local attempts = w:StatCard(box, "Attempts", "", 18, 105, wide * 0.48)
			local clock = w:StatCard(box, "Tick", "", wide * 0.58, 105, wide * 0.38)
			local x = w.mobile and 2 or wide + 20
			local y = w.mobile and 268 or 4
			local b = a - x - 4
			local function draw()
				if closed then return end
				local s = model:Read()
				title.Text = "Round " .. s.round
				status.Text = s.pending and "Waiting for confirmation" or s.last or s.phase
				attempts.Text = s.used .. " / " .. registry:Get("budget")
				clock.Text = tostring(s.now)
				revisionLabel.Text = "Simulation · revision " .. s.revision
			end
			local function begin()
				if closed then return end
				local code, t = model:Begin(registry:Get("duration"), registry:Get("budget"))
				if t then
					token = t
				else
					w:Notify(code)
				end
				draw()
			end
			w:Action(box, "Begin", 16, 188, wide - 38, begin, true, 42)
			local function action(i, label, fn)
				w:Action(p, label, x, y + (i - 1) * 49, b, function()
					if closed then return end
					local code = fn()
					if code == "Stale" or code == "Invalid" or code == "Rejected" or code == "Conflict" or code == "Missing" then
						w:Notify(code)
					end
					draw()
				end, false, 41)
			end
			action(1, "Confirm", function()
				return model:Resolve(token, true)
			end)
			action(2, "Reject", function()
				return model:Resolve(token, false)
			end)
			action(3, "Advance clock", function()
				return model:Advance(model:Read().now + 1)
			end)
			action(4, "Cancel", function()
				return model:Cancel(token)
			end)
			action(5, "Next round", function()
				local s = model:Read()
				if s.round >= 25 then
					return "Invalid"
				end
				local code = menu(s.round + 1, s.revision + 1)
				if code == "Updated" or code == "Changed" then
					snapshot.round = model:Read().round
					review()
				end
				return code
			end)
			v.resume = draw
		end
		local function tablePage(src, cols, filterName, filter, refresh)
			return function(w, v)
				local width = math.max(v.width, 490)
				local host = v.host
				if width > v.width then
					host = w:Scroll(v.host, 0, 0, v.width, v.height, 0)
					host.ScrollingDirection = Enum.ScrollingDirection.X
					host.CanvasSize = UDim2.fromOffset(width, 0)
				end
				w:DataTable(
					host,
					0,
					0,
					width,
					v.height - 5,
					UI.CollectionModel.new(src, false),
					{ columns = cols, filterName = filterName, filter = filter }
				)
				v.resume = refresh
			end
		end
		local function rules(w, v)
			v.rows.cap = w:Setting(v.host, "cap", 0, 0, v.width)
			w:Action(v.host, "Edit draft", 0, 65, math.min(240, v.width), function()
				if closed then return end
				-- EditorHost opens an EditorSession against the same registry.
				w:EditorHost("Level limit", function(p, draft, a)
					if closed then return end
					-- Consume taps on the interior before they reach the backdrop dismiss button.
					w:button(p, 0, 0, a, 332, function() end, 22).ZIndex = 0
					local n = w:label(p, tostring(draft:Get("cap")), 22, 75, a - 44, 54, "NumericValue")
					w:Slider(p, 28, 158, a - 56, 1, 6, 1, function()
						return draft:Get("cap")
					end, function(value)
						if closed then return end
						draft:Set("cap", value)
						n.Text = tostring(value)
					end)
				end)
			end, true)
		end
		local function themes(w, v)
			local cols = w.mobile and 2 or 3
			local span = v.width / cols
			for i, name in w.themes.Names do
				w:Action(v.host, name, 4 + (i - 1) % cols * span, 8 + math.floor((i - 1) / cols) * 65, span - 9, function()
					if closed then return end
					w:SetTheme(name)
				end, false, 55)
			end
		end
		local function taskPanel(w, v)
			local list = Policy.tasks({
				{ id = "a", name = "Calibration", goal = 10, completed = 7, reward = 9 },
				{ id = "b", name = "Collection", goal = 3, completed = 3, reward = 5 },
				{ id = "c", name = "Assembly", goal = 20, completed = 0, reward = 1 },
			})
			local sc = w:Scroll(v.host, 0, 0, v.width, v.height, 265)
			for i, r in list do
				w:ProgressCard(
					sc,
					{ name = r.name, detail = tostring(r.reward) .. " points", value = r.progress, image = r.id },
					3,
					(i - 1) * 87,
					v.width - 12
				)
			end
		end
		local pages = {
			{
				name = "Round",
				icon = "RBC",
				sections = {
					section("Simulation", overview),
					section("Limits", settings({ "budget", "duration" })),
					section("Tasks", taskPanel),
				},
			},
			{
				name = "Bees",
				icon = "Sprout",
				sections = {
					section(
						"Priorities",
						tablePage(
							bees,
							{
								{ title = "Bee", key = "name", x = 0, w = 0.65, image = true },
								{
									title = "Rank",
									key = "rank",
									x = 0.65,
									w = 0.34,
									align = "Right",
									edit = function(row, value)
										if closed then return end
										local rank = tonumber(value)
										if Policy.integer(rank, 1, 46) then
											bees:Update(row.id, { rank = rank })
										end
									end,
								},
							},
							"Top 2",
							function(row)
								return row.rank <= 2
							end
						)
					),
				},
			},
			{
				name = "Upgrades",
				icon = "Stats",
				sections = {
					section(
						"Catalog",
						tablePage(
							upgrades,
							{
								{ title = "Upgrade", key = "name", x = 0, w = 0.32 },
								{ title = "Level", key = "level", x = 0.32, w = 0.15, align = "Right" },
								{
									title = "Cost",
									key = "cost",
									format = function(row)
										return row.cost or "—"
									end,
									x = 0.47,
									w = 0.17,
									align = "Right",
								},
								{ title = "Review", key = "result", x = 0.68, w = 0.31 },
							},
							"Eligible",
							function(r)
								return r.result == "Eligible"
							end
						)
					),
					section("Rules", rules),
				},
			},
			{
				name = "History",
				icon = "Debug",
				sections = {
					section(
						"Events",
						tablePage(
							events,
							{
								{ title = "Outcome", key = "name", x = 0, w = 0.3 },
								{ title = "Reason", key = "reason", x = 0.3, w = 0.32 },
								{ title = "Round", key = "round", x = 0.62, w = 0.19, align = "Right" },
								{ title = "Tick", key = "tick", x = 0.81, w = 0.18, align = "Right" },
							},
							"Exceptions",
							function(row)
								return row.name ~= "Updated" and row.name ~= "Success" and row.name ~= "Pending"
							end,
							function()
								if closed then return end
								local rows = model:Events()
								local ordered = {}
								for i = #rows, 1, -1 do
									table.insert(ordered, rows[i])
								end
								events:Replace(ordered)
							end
						)
					),
				},
			},
			{ name = "Appearance", icon = "Config", sections = { section("Themes", themes) } },
		}
		local w = UI:CreateApp({
			Theme = "Amethyst",
			Registry = registry,
			Pages = pages,
			Assets = assets,
			Cleanup = cleanup,
		})
		return w
	end
	local ok, result = pcall(build)
	if not ok then
		cleanup()
		error(result, 0)
	end
	return result
end
