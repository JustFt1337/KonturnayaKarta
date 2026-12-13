return function(S)
	local function array(map)
		local a = {}
		for k, v in map do
			if v then
				table.insert(a, k)
			end
		end
		table.sort(a)
		return a
	end
	return function(w, config)
		local api = {}
		function api.Export()
			return S.copy(config)
		end
		function api.AddTab(name, _, two)
			local tab = w:AddTab({ Name = name, Layout = two and "Double" or "Single" })
			local columns = {}
			local t = {
				Node = tab,
				Select = function()
					tab:Select()
				end,
			}
			function t.AddFolder(title, right)
				local i = right and two and 2 or 1
				columns[i] = columns[i] or tab:AddSection({ Name = "", Column = i })
				local g = columns[i]:AddGroup({ Name = title })
				local f = {
					Node = g,
					Toggle = function(v)
						if v == nil then
							v = not g.collapsed
						end
						g:SetCollapsed(v)
					end,
					SetVisible = function(v)
						g:SetVisible(v)
					end,
				}
				local function control(kind, label, cb, src, key, opts, extra)
					local cfg = if type(src) == "string" then config[src] else src
					local o = extra or {}
					o.Name = label
					o.Tooltip = opts and opts.Tooltip
					if cfg and key and cfg[key] ~= nil then
						o.Default = S.copy(cfg[key])
					end
					local multi = kind == "MultiDropdown"
					if multi and type(o.Default) == "table" then
						o.Default = array(o.Default)
					end
					local function changed(v)
						if multi then
							local map = {}
							for _, k in v do
								map[k] = true
							end
							v = map
						end
						if cfg and key then
							cfg[key] = S.copy(v)
						end
						if cb then
							cb(v)
						end
					end
					o.Callback = changed
					local n = g["Add" .. kind](g, o)
					local h = {
						Node = n,
						Get = function()
							return n:Get()
						end,
						SetTitle = function(s)
							n:SetText(s)
						end,
						SetVisible = function(v)
							n:SetVisible(v)
						end,
						Destroy = function()
							n:Destroy()
						end,
					}
					function h.Set(v, silent)
						if multi and type(v) == "table" and #v == 0 then
							v = array(v)
						end
						n:Set(v, silent)
					end
					function h.Sync()
						if cfg then
							h.Set(cfg[key], true)
						end
					end
					if n.items then
						function h.Add(v)
							local a = table.clone(n.items)
							if not table.find(a, v) then
								table.insert(a, v)
								n:SetItems(a)
							end
						end
						function h.Remove(v)
							local a = table.clone(n.items)
							local pos = table.find(a, v)
							if pos then
								table.remove(a, pos)
								n:SetItems(a)
							end
						end
						function h.Toggle()
							if w.popupOwner == n then
								w:closePopup()
							else
								n:Open()
							end
						end
					end
					return h
				end
				function f.AddSwitch(label, cb, src, key, o)
					return control("Toggle", label, cb, src, key, o)
				end
				function f.AddSlider(label, cb, low, high, src, key, o)
					return control(
						"Slider",
						label,
						cb,
						src,
						key,
						o,
						{ Min = low, Max = high, Increment = o and o.Decimal and 0.1 or 1 }
					)
				end
				function f.AddDropdown(label, items, keyed, cb, src, key, o)
					local list = {}
					for k, v in items or {} do
						table.insert(list, keyed and k or v)
					end
					if keyed then
						table.sort(list)
					end
					return control(
						o and o.Multiple and "MultiDropdown" or "Dropdown",
						label,
						cb,
						src,
						key,
						o,
						{ Items = list }
					)
				end
				function f.AddLabel(label)
					return g:AddLabel({ Name = label }).label
				end
				function f.AddButton(label, cb)
					g:AddButton({ Name = label, Callback = cb })
				end
				function f.AddTextBox(label, cb, value, _, o)
					return control(
						o and o.Number and "NumberInput" or "TextBox",
						label,
						cb,
						nil,
						nil,
						o,
						{ Default = value }
					)
				end
				return f
			end
			return t
		end
		return api
	end
end
