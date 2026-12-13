return function(S)
	local Source = {}
	Source.__index = Source
	function Source.new(rows)
		local self = setmetatable({ listeners = {}, revision = 0 }, Source)
		self:Replace(rows or {})
		return self
	end
	function Source:emit(id)
		self.revision += 1
		for _, fn in table.clone(self.listeners) do
			fn(id, self.revision)
		end
	end
	function Source:Replace(rows)
		local map, order = {}, {}
		for _, row in rows do
			assert(row.id and not map[row.id], "Duplicate entity")
			map[row.id] = S.copy(row)
			table.insert(order, row.id)
		end
		self.map = map
		self.order = order
		self:emit()
	end
	function Source:Update(id, patch)
		assert(self.map[id] and not patch.id)
		for k, v in patch do
			self.map[id][k] = S.copy(v)
		end
		self:emit(id)
	end
	function Source:Subscribe(fn)
		local token = {}
		self.listeners[token] = fn
		return function()
			self.listeners[token] = nil
		end
	end
	function Source:Destroy()
		table.clear(self.listeners)
	end
	local Model = {}
	Model.__index = Model
	function Model.new(source, multi)
		return setmetatable({ source = source, multi = multi, selection = {}, query = "" }, Model)
	end
	function Model:Focus(id)
		self.focus = id
	end
	function Model:Select(id)
		assert(self.source.map[id])
		local on = not self.selection[id]
		if not self.multi then
			self.selection = {}
		end
		self.selection[id] = on or nil
	end
	function Model:Rows()
		local list = {}
		local q = S.fold(self.query)
		for _, id in self.source.order do
			local row = self.source.map[id]
			if
				(q == "" or string.find(S.fold(row.name or id), q, 1, true))
				and (not self.filter or self.filter(row, self.selection[id]))
			then
				table.insert(list, row)
			end
		end
		if self.sort then
			table.sort(list, function(a, b)
				local x, y = a[self.sort], b[self.sort]
				if x == y then
					return tostring(a.id) < tostring(b.id)
				end
				if x == nil then
					return false
				elseif y == nil then
					return true
				end
				if self.desc then
					return x > y
				else
					return x < y
				end
			end)
		end
		return list
	end
	return Source, Model
end
