-- Only registration reads application defaults. Page construction is pure with respect to the profile.
return function(UI, env, editors, views)
	local R = UI.SettingsRegistry.new()
	local api = {
		registry = R,
		pages = {},
		bindings = {},
		commands = {},
		env = env,
		assets = UI.AssetProvider.new(env.manifest or {}),
		pending = {labels = {}},
		UI = UI,
		editors = editors,
	}
	api.assets.tabStickers = env.tabStickers
	function api.Import(target, source)
		if env.store then return env.store.import(target, source) end
		for k, v in pairs(source) do
			if type(v) == "table" then
				target[k] = {}
				api.Import(target[k], v)
			else target[k] = v end
		end
	end
	local shared = {}
	local serial = {}
	local connections = {}
	local function record(key)
		serial[key] = (serial[key] or 0) + 1
		return serial[key] == 1 and key or key .. "#" .. serial[key]
	end
	-- BEGIN BRIDGE DIRTY
	local function dirty(folder)
		local w = api.window
		if not w or w.dead then return end
		local key = folder.tab .. "/" .. folder.section
		local handle, reason, token = api.services.invalidate(key, function()
			if w.dead or w ~= api.window then return "Skipped", "Window changed" end
			if folder.navDirty and w.tab == folder.tab then
				folder.navDirty = nil
				local old = w.current
				if old.section ~= folder.section then
					w:Invalidate(folder.tab, folder.section)
				end
				w:Show(old.tab, old.section, true)
			else
				w:Invalidate(folder.tab, folder.section)
			end
			if api.pinned and w.current.section == api.pinned and w.tab == 1 then
				w:Invalidate(1, api.pinned)
			end
			return "Completed"
		end)
		folder.retryLayout = token
		if not handle and reason ~= "Full" then warn("Bridge.dirty " .. key .. ": " .. reason) end
	end

	-- Only existing section records carry demand; never retain an extra queue of callbacks.
	function api.retryDirty(slots, token)
		local restored = 0
		for _, page in ipairs(api.pages) do
			for _, folder in ipairs(page.sections) do
				if folder.retryLayout == token then
					if restored == slots then return true, restored end
					folder.retryLayout = nil
					dirty(folder)
					restored += 1
				end
			end
		end
		return false, restored
	end
	-- END BRIDGE DIRTY
	-- Producers include farm workers that cannot access the UI instances.
	-- The app displays one toast at a time. Preserve every message in the log.
	local function notify(title, detail)
		if api.closed then return end
		local message = tostring(title) .. " · " .. tostring(detail)
		if env.log then
			env.log(message)
		end
		api.pending.notice = {title, detail}
	end
	api.Notify = notify
	local function renderLabel(row)
		for obj, render in row.targets do
			if obj.Parent then render() end
		end
	end
	function api.flushPending()
		local w, pending = api.window, api.pending
		if not w or w.dead or api.closed then return end
		local notice = pending.notice
		if notice then
			pending.notice = nil
			pcall(w.Notify, w, notice[1], notice[2])
		end
		for row in pairs(pending.labels) do
			pending.labels[row] = nil
			pcall(renderLabel, row)
		end
	end
	function api.AddTab(name)
		local tab = { name = name, icon = name, sections = {}, idx = #api.pages + 1 }
		table.insert(api.pages, tab)
		function tab.AddFolder(label)
			local f =
				{ tab = tab.idx, section = #tab.sections + 1, name = label, rows = {}, path = name .. " / " .. label }
			f.build = function(w, v)
				views.page(api, w, v, f)
			end
			table.insert(tab.sections, f)
			local byHandle = {}
			local function add(row)
				row.folder = f
				table.insert(f.rows, row)
				return row
			end
			function f.SetVisible(on)
				f.hidden = not on
				f.navDirty = true
				for _, row in f.rows do
					if row.command then
						row.command.hidden = f.hidden
					end
					if row.d then
						row.d.hidden = f.hidden or row.hidden
					end
				end
				dirty(f)
			end
			function f.Refresh()
				dirty(f)
			end
			function f.Toggle(open)
				f.expanded = open
			end
			function f.AddHorizontalAlignment(size)
				add({ space = size or 8 })
			end
			function f.AddLabel(text)
				local row = add({ label = true, text = tostring(text), targets = setmetatable({}, { __mode = "k" }) })
				return setmetatable({}, {
					__index = function(_, k)
						if k == "Text" then
							return row.text
						end
						return row[k]
					end,
					__newindex = function(_, k, v)
						if k == "Text" then
							row.text = tostring(v)
						else
							row[k] = v
						end
						if not api.closed then api.pending.labels[row] = true end
					end,
				})
			end
			function f.AddStatGrid(entries)
				local row = add({ stats = {} })
				local values = {}
				for _, p in entries do
					local v = { Text = p[2] }
					table.insert(row.stats, { name = p[1], value = v })
					table.insert(values, v)
				end
				return table.unpack(values)
			end
			function f.AddOverviewCards()
				local cards, nectars = {}, {}
				for i = 1, 3 do
					cards[i] = {
						title = {},
						detail = {},
						icon = {},
						track = {},
						fill = {},
						growth = {},
						nectarIcon = {},
						nectarName = {},
					}
				end
				for _, s in { "Comforting", "Motivating", "Satisfying", "Refreshing", "Invigorating" } do
					nectars[s] = { Text = "—" }
				end
				add({ cards = cards, nectars = nectars })
				return cards, nectars
			end
			function f.Group(title, collapsed)
				add({ group = title, collapsed = collapsed == true })
			end
			function f.Inline(build, localLayout)
				f.dynamic = true
				add({ inline = build, localLayout=localLayout })
			end
			function f.AddButton(title, fn)
				local command = {
					name = title,
					path = f.path,
					tab = f.tab,
					section = f.section,
					hidden = f.hidden,
					action = true,
					id = record(f.path .. "/action/" .. title),
					index = string.lower(f.path .. " " .. title),
				}
				table.insert(api.commands, command)
				add({ title = title, activate = fn, command = command })
			end
			function f.AddModal(title, names, _, kind, info)
				f.AddButton(title, function()
					editors.items(api, kind, names, info)
				end)
			end
			function f.AddBeeModal(title, src, key)
				f.AddButton(title, function()
					editors.hive(api, env.config[src], key)
				end)
			end
			function f.AddAmuletModal(title, key, fixed)
				if key == "rbc" then
					f.dynamic = true
					for i,tier in ipairs({"Bronze","Silver","Gold","Diamond","Supreme"}) do
						add({group=tier,collapsed=true,header=function(bar,width)
							return editors.cogHeader(api,bar,width,tier,i)
						end,content=function(sc,width)
							return editors.cogStats(api,sc,0,width,tier)
						end})
					end
					return
				end
				f.AddButton(title, function()
					editors.amulet(api, title, key, fixed)
				end)
			end
			function f.AddPriorities(names, config)
				f.Inline(function(sc, y, width)
					return editors.beeList(api, sc, y, width, names, config)
				end)
			end
			local function control(kind, title, cb, src, key, o, d, skip)
				o = o or {}
				local source = if type(src) == "string" then assert(env.config[src], src) else src
				local bound = source ~= nil and key ~= nil
				local initial = nil
				if bound then
					initial = source[key]
				end
				local parent
				if o.ParentSwitch then
					parent = byHandle[o.ParentSwitch]
					assert(parent and parent.d.kind == "T", "ParentSwitch must be an earlier switch in this folder")
				end
				local row = add({localLayout=o.LocalLayout})
				local h = {}
				if kind == "D" and type(initial) == "table" then
					initial = d.items[1]
					if initial then
						source[key] = initial
					end
				end
				if bound then
					shared[source] = shared[source] or {}
					shared[source][key] = shared[source][key] or {}
				end
				d = d or {}
				d.id = record(f.path .. "/" .. kind .. "/" .. tostring(key or title))
				d.path = f.path
				d.name = title
				d.hidden = f.hidden
				d.kind = kind
				d.tab = f.tab
				d.section = f.section
				d.description = o.Tooltip
				d.secret = title == "API Key"
				-- Optional artwork is shared by ordinary settings and the command
				-- palette. ItemIcons remains the dropdown-specific API.
				d.image = o.Image
				d.icon = o.Icon
				d.tint = o.Tint
				d.background = o.Background
				d.slot = o.Slot
				local function normalize(v)
					if kind == "S" then
						local n = math.clamp(tonumber(v) or 0, d.min, d.max)
						return o.Decimal and math.round(n * 10) / 10 or math.floor(n)
					end
					if kind == "T" then
						return not not v
					end
					if kind == "M" then
						return type(v) == "table" and v or {}
					end
					if v == nil or type(v) == "table" then
						return ""
					end
					return tostring(v)
				end
				if bound and env.store then
					env.store.bind(source,key,kind,normalize)
					initial = source[key]
				end
				if kind ~= "X" then
					d.default = normalize(initial)
				end
				d = R:Register(d)
				h.id = d.id
				row.d = d
				row.handle = h
				if kind == "T" then byHandle[h] = row end
				api.bindings[d.id] = h
				local display
				local function reflect(value)
					local ok, err = R:Set(d.id, normalize(value))
					assert(ok, err)
				end
				if bound then
					table.insert(shared[source][key], reflect)
				end
				local function set(v, user)
					if R.dead then
						return
					end
					if kind == "X" and not v then
						return
					end
					if (kind == "D" or kind == "M") and not v then
						return
					end
					local value = normalize(v)
					local old = nil
					if bound then
						old = source[key]
					end
					if user and kind == "T" and value and env.guard then
						local reason = env.guard(o, false)
						if reason then
							reflect(old or false)
							notify(title, reason)
							return
						end
					end
					if kind == "X" then
						if user and o.Number then
							value = tonumber(v)
							if not value then
								reflect("")
								return
							end
						end
						if not user then
							value = v
						end
						reflect(value)
						if cb then
							cb(value)
						end
						if user and o.Clear then
							reflect("")
						end
						return
					end
					if not o.Noupdate and display ~= nil then
						display = nil
						dirty(f)
					end
					if bound then
						source[key] = value
						local success, err = (env.profiles and env.profiles.trySave or pcall)(env.save)
						if not success then
							source[key] = old
							reflect(old)
							error(err)
						end
					end
					if bound then
						for _, update in shared[source][key] do
							update(value)
						end
					elseif not (o.Noupdate and user) then
						reflect(value)
					end
					if cb then
						if kind == "T" then
							cb(value)
						elseif kind == "S" then
							if old and old ~= value then
								cb(value)
							end
						else
							cb(value, old)
						end
					end
				end
				function h.Set(v)
					set(v, false)
				end
				function h.Get()
					return R:Get(d.id)
				end
				function h.Sync()
					if bound then
						display = nil
						reflect(source[key])
					elseif kind == "X" and env.store and env.store.text[title] then
						reflect(env.store.text[title]())
					end
				end
				if bound and cb and env.store and env.store.viewOnly(source,key) then
					table.insert(env.store.refresh,function()
						local v = source[key]
						if kind == "M" then v = v or {} end
						cb(v,v)
					end)
				end
				if bound and cb and env.store and env.store.onApply then
					env.store.onApply(source,key,kind,cb,o)
				end
				function h.SetTitle(s)
					if d.name == s then
						return
					end
					d.name = s
					d.index = string.lower(f.path .. " " .. s)
					dirty(f)
				end
				local function updateVisibility()
					local hidden = row.manualHidden or (parent and (parent.hidden or not R:Get(parent.d.id))) or false
					if (not not row.hidden) == hidden then return end
					row.hidden = hidden
					d.hidden = hidden or f.hidden
					if row.children then
						for _, update in row.children do update() end
					end
					if row.depth or row.localLayout then
						local w = api.window
						if not w or w.dead then return end
						local view = w.cache[f.tab .. "/" .. f.section]
						if view and view.reflow then
							if not view.pendingLayout then
								view.pendingLayout=true
								task.defer(function()
									view.pendingLayout=nil
									if not view.disposed and not w.dead then view.reflow(view==w.current) end
								end)
							end
							return
						end
					end
					dirty(f)
				end
				if parent then
					row.depth = (parent.depth or 0) + 1
					parent.children = parent.children or {}
					table.insert(parent.children, updateVisibility)
					table.insert(connections, R:Subscribe(parent.d.id, updateVisibility))
					updateVisibility()
				end
				function h.SetVisible(on)
					row.manualHidden = not on
					updateVisibility()
				end
				function h.IsVisible()
					return not row.hidden
				end
				d.commit = function(v)
					set(v, true)
				end
				d.callback = d.commit
				if kind == "D" or kind == "M" then
					local items = d.items
					local refreshList
					local function changed()
						if refreshList then
							refreshList()
						end
						if kind == "M" then
							dirty(f)
						end
					end
					function h.Add(item)
						if item ~= nil and not table.find(items, item) then
							table.insert(items, item)
							changed()
						end
					end
					function h.Remove(item)
						local i = table.find(items, item)
						if i then
							table.remove(items, i)
							changed()
						end
					end
					function h.SetValue(v)
						if bound then
							h.Sync()
						end
						display = tostring(v)
						dirty(f)
					end
					local function checked(v, item)
						if o.Blacklist then
							return not v[item]
						end
						return v[item] == true
					end
					d.format = function(v)
						if display then
							return display
						end
						if kind == "M" then
							local n = 0
							for _, item in items do
								if checked(v, item) then
									n += 1
								end
							end
							return n .. " / " .. #items
						end
						return v == "" and "Select…" or tostring(v)
					end
					local function choices()
						local list = {}
						local current = h.Get()
						for i, item in items do
							local mark = kind == "M" and checked(current, item) or kind == "D" and current == item
							local icon = o.ItemIcons and o.ItemIcons[item]
							local image = icon and icon.image or env.image
								and env.image(o.Field and "field" or o.Planter and "planter" or o.Item and "item" or "option", item)
							list[i] = {
								name = o.Labels and o.Labels[item] or tostring(item),
								selected = mark,
								value = item,
								image = image,
								background = icon and icon.background,
								tint = icon and icon.tint,
								crop = icon and icon.crop,
								slot = o.Item,
							}
						end
						return list
					end
					function d.open(w)
						local choose = title == "Selected Config" and w.ProfilePicker or w.ImageDropdown
						choose(
							w,
							choices(),
							function(choice)
								if not table.find(items, choice.value) then
									return
								end
								if kind == "M" then
									local map = table.clone(h.Get())
									map[choice.value] = not map[choice.value] or nil
									set(map, true)
									return choices()
								else
									set(choice.value, true)
								end
							end,
							d.name,
							true,
							false,
							function(refresh)
								refreshList = function()
									refresh(choices())
								end
								w.onDismiss = function()
									refreshList = nil
								end
							end,
							kind == "M"
						)
					end
					function h.Toggle(on)
						if api.window then
							if on then
								d.open(api.window)
							else
								api.window:Close()
							end
						end
					end
				end
				if kind == "S" and initial and normalize(initial) ~= initial then
					source[key] = normalize(initial)
					env.save()
				end
				if kind == "T" and initial then
					local reason, call
					if env.guard then
						reason, call = env.guard(o, true)
					end
					if reason then
						notify(title, reason)
						source[key] = false
						reflect(false)
						env.save()
						if cb and call then
							cb(false)
						end
					elseif cb then
						cb(true)
					end
				elseif kind == "D" and initial ~= nil and cb and type(initial) ~= "table" then
					cb(initial, initial)
				elseif kind == "M" and initial and cb and not o.Blacklist then
					cb(initial)
				elseif kind == "X" and not skip and cb then
					cb(d.raw or d.default)
				end
				return h
			end
			function f.AddSwitch(title, cb, src, key, opt)
				return control("T", title, cb, src, key, opt)
			end
			function f.AddSlider(title, cb, min, max, src, key, opt)
				return control(
					"S",
					title,
					cb,
					src,
					key,
					opt,
					{ min = min, max = max, step = opt and opt.Decimal and 0.1 or 1 }
				)
			end
			function f.AddTextBox(title, cb, text, skip, o)
				return control(
					"X",
					title,
					cb,
					nil,
					nil,
					o,
					{ raw = text, default = text and tostring(text) or "" },
					skip or not text
				)
			end
			function f.AddDropdown(title, items, keyed, cb, src, key, o)
				local list = {}
				if type(items) == "table" then
					for k, v in items do
						table.insert(list, keyed and k or v)
					end
					if keyed then
						table.sort(list)
					end
				end
				if o and o.Start and not table.find(list, o.Start) then
					table.insert(list, 1, o.Start)
				end
				local h = control(o and o.Multiple and "M" or "D", title, cb, src, key, o, { items = list })
				if items == "Players" and env.players then
					table.insert(connections, env.players(h))
				end
				return h
			end
			return f
		end
		return tab
	end
	function api.Mount()
		assert(not api.window)
		views.extend(api)
		local w = UI:CreateApp({
			Theme = UI.LaunchTheme or "Amethyst",
			Appearance = UI.LaunchAppearance,
			ScreenGui = env.screen,
			Registry = R,
			Assets = api.assets,
			Pages = api.pages,
			Cleanup = function()
				api.closed = true
				api.pending.notice = nil
				table.clear(api.pending.labels)
				if api.services then api.services.destroy() end
				if env.store then pcall(env.store.flush) end
				for _, off in connections do
					off()
				end
				api.assets:Destroy()
				R:Destroy()
			end,
		})
		api.window = w
		w.commands = api.commands
		local started, reason = api.services.start()
		if not started then w:Notify("Local services: " .. reason) end
		views.attach(api)
		return w
	end
	return api
end
