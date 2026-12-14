local function copy(t)
	if type(t) ~= "table" then
		return t
	end
	local out = {}
	for k, v in t do
		out[k] = copy(v)
	end
	return out
end
local function equal(a, b)
	if a == b then
		return true
	end
	if type(a) ~= "table" or type(b) ~= "table" then
		return false
	end
	for k, v in a do
		if not equal(v, b[k]) then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end
local function fold(s)
	local parts = {}
	for _, c in utf8.codes(string.lower(s)) do
		table.insert(parts, utf8.char(if c >= 1040 and c <= 1071 then c + 32 elseif c == 1025 then 1105 else c))
	end
	return table.concat(parts)
end
local function emit(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then
		warn(err)
	end
end
local R = {}
R.__index = R
function R.new()
	return setmetatable(
		{ defs = {}, order = {}, values = {}, listeners = {}, revision = 0, pins = {}, recent = {}, count = 0 },
		R
	)
end
function R:Register(d)
	local id = d.id
	assert(
		type(id) == "string" and id ~= "" and not self.defs[id] and d.default ~= nil,
		"Invalid or duplicate setting " .. tostring(id)
	)
	d = copy(d)
	d.name = d.name or id
	d.path = d.path or ""
	d.type = d.type or typeof(d.default)
	d.index = fold(
		table.concat(
			{ id, d.name, d.path, d.description or "", d.category or "", table.concat(d.tags or {}, " ") },
			" "
		)
	)
	self.defs[id] = d
	self.values[id] = copy(d.default)
	table.insert(self.order, id)
	return d
end
function R:Get(id)
	assert(self.defs[id], id)
	return copy(self.values[id])
end
function R:Snapshot()
	return copy(self.values), self.revision
end
function R:Diff(snapshot)
	local delta = {}
	for id, v in snapshot do
		if self.defs[id] and not equal(self.values[id], v) then
			delta[id] = copy(v)
		end
	end
	return delta
end
function R:Enabled(id, values)
	for key, v in self.defs[id].depends or {} do
		if not equal((values or self.values)[key], v) then
			return false, key
		end
	end
	return true
end
local function validate(self, patch, origin)
	local view = table.clone(self.values)
	for id, v in patch do
		local d = self.defs[id]
		if type(id) ~= "string" then
			return false, "Invalid setting ID"
		end
		if not d or typeof(v) ~= d.type then
			return false, "Invalid type: " .. id
		end
		if d.allowed and not table.find(d.allowed, v) then
			return false, "Unknown option: " .. id
		end
		if
			type(v) == "number" and (v ~= v or math.abs(v) == math.huge or d.min and v < d.min or d.max and v > d.max)
		then
			return false, "Outside limits: " .. id
		end
		view[id] = v
	end
	for id, v in patch do
		if origin == "user" and not self:Enabled(id, view) then
			return false, "Disabled: " .. id
		end
	end
	for _, key in self.order do
		local check = self.defs[key].validate
		if check then
			local ok, valid, err = pcall(check, copy(view[key]), copy(view))
			if not ok or not valid then
				return false, if ok and type(err) == "string" then err else "Invalid: " .. key
			end
		end
	end
	return true
end
local function prepare(self, patch, origin)
	if type(patch) ~= "table" then
		return false, "Invalid patch"
	end
	local snapshot = copy(patch)
	local ok, err = validate(self, snapshot, origin)
	if not ok then
		return false, err
	end
	return true, nil, self:Diff(snapshot)
end
local function check(self, patch, origin, expected)
	if self.dead or self.busy or expected and expected ~= self.revision then
		return false, "Revision conflict"
	end
	self.busy = true
	local ran, ok, err, delta = pcall(prepare, self, patch, origin)
	self.busy = false
	if not ran then
		return false, "Invalid patch"
	end
	if self.dead then
		return false, "Revision conflict"
	end
	return ok, err, delta
end
function R:Validate(patch, origin)
	local ok, err = check(self, patch, origin)
	return ok, err
end
function R:Batch(patch, origin, expected)
	local ok, err, delta = check(self, patch, origin, expected)
	if not ok then
		return false, err
	end
	if not next(delta) then
		return true
	end
	self.busy = true
	self.revision += 1
	local old = {}
	for id, v in delta do
		old[id] = self.values[id]
		self.values[id] = v
	end
	for id, v in delta do
		for _, channel in { id, "*" } do
			for token, fn in table.clone(self.listeners[channel] or {}) do
				if self.listeners[channel] and self.listeners[channel][token] then
					emit(fn, copy(v), copy(old[id]), origin or "sync", id)
				end
			end
		end
	end
	self.busy = false
	if origin == "user" then
		for id, v in delta do
			local cb = self.defs[id].callback
			if cb then
				emit(cb, copy(v), copy(old[id]), id)
			end
		end
	end
	return true
end
function R:Set(id, v, origin)
	assert(v ~= nil)
	return self:Batch({ [id] = v }, origin)
end
function R:Reset(id)
	return self:Set(id, self.defs[id].default, "user")
end
function R:Subscribe(id, fn)
	assert(not self.dead and (id == "*" or self.defs[id]))
	local list = self.listeners[id] or {}
	self.listeners[id] = list
	local token = {}
	list[token] = fn
	self.count += 1
	return function()
		if list[token] then
			list[token] = nil
			if not self.dead then
				self.count -= 1
			end
		end
	end
end
function R:Find(query)
	local out = {}
	local q = fold(query)
	for _, id in self.order do
		local d = self.defs[id]
		if not d.hidden and string.find(d.index, q, 1, true) then
			table.insert(out, d)
		end
	end
	return out
end
function R:Pin(id, on)
	assert(self.defs[id])
	self.pins[id] = on or nil
end
function R:Visit(id)
	local a = self.recent
	local i = table.find(a, id)
	if i then
		table.remove(a, i)
	end
	table.insert(a, 1, id)
	a[9] = nil
end
function R:Destroy()
	self.dead = true
	self.count = 0
	table.clear(self.listeners)
end
local Session = {}
Session.__index = Session
function Session.Open(r)
	local values, rev = r:Snapshot()
	return setmetatable({ registry = r, base = values, revision = rev, patch = {} }, Session)
end
function Session:Get(id)
	if self.patch[id] ~= nil then
		return copy(self.patch[id])
	end
	return copy(self.base[id])
end
function Session:Set(id, v)
	assert(not self.closed and v ~= nil)
	self.patch[id] = copy(v)
end
function Session:Validate()
	if self.closed or self.registry.revision ~= self.revision then
		return false, "Revision conflict"
	end
	return self.registry:Validate(self.patch, "user")
end
function Session:Apply()
	if self.closed then
		return false, "Session closed"
	end
	local ok, msg = self.registry:Batch(self.patch, "user", self.revision)
	if ok then
		self:Cancel()
	end
	return ok, msg
end
function Session:Cancel()
	self.closed = true
	self.base = {}
	self.patch = {}
end
Session.Destroy = Session.Cancel
return { Registry = R, EditorSession = Session, copy = copy, fold = fold }
