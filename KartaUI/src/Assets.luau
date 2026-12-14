local Provider = {}
Provider.__index = Provider
local function preload(id)
	-- Request an image explicitly. Bare content IDs can fail in Studio.
	local image = Instance.new("ImageLabel")
	image.Image = id
	local loaded = false
	local ok = pcall(function()
		game:GetService("ContentProvider"):PreloadAsync({ image }, function(_, status)
			loaded = status == Enum.AssetFetchStatus.Success
		end)
	end)
	image:Destroy()
	return ok and loaded
end
function Provider.new(manifest, loader)
	local approved = {}
	for key, s in manifest or {} do
		assert(
			(s.id and string.match(s.id, "^rbxassetid://%d+$"))
				or (not s.id and typeof(s.image) == "Object" and s.image:IsA("EditableImage")),
			"Unapproved resource"
		)
		if s.size then
			local max = s.bounds or s.image.Size
			assert(
				s.offset
					and s.offset.X >= 0
					and s.offset.Y >= 0
					and s.size.X > 0
					and s.size.Y > 0
					and s.offset.X + s.size.X <= max.X
					and s.offset.Y + s.size.Y <= max.Y,
				"Invalid crop"
			)
		end
		approved[key] = table.clone(s)
	end
	return setmetatable(
		{ manifest = approved, load = loader or preload, cache = {}, queue = {}, active = 0, owners = {}, leases = 0 },
		Provider
	)
end
function Provider:pump()
	if self.dead then
		return
	end
	while self.active < 3 and #self.queue > 0 do
		local e = table.remove(self.queue, 1)
		if not next(e.waiters) then
			self.cache[e.key] = nil
			continue
		end
		self.active += 1
		task.defer(function()
			if not self.dead and next(e.waiters) then
				local ok, result = pcall(self.load, e.id)
				e.ready = ok and result == true
				e.time = os.clock()
				for token, fn in table.clone(e.waiters) do
					if e.waiters[token] then
						fn(e.ready)
					end
				end
			else
				self.cache[e.key] = nil
			end
			self.active -= 1
			self:pump()
		end)
	end
end
function Provider:Bind(label, key, fallback, tint, priority)
	assert(not self.dead)
	if self.owners[label] then
		self.owners[label]()
	end
	label.Image = ""
	label.ImageRectOffset = Vector2.zero
	label.ImageRectSize = Vector2.zero
	label.ImageColor3 = Color3.new(1, 1, 1)
	label.ImageTransparency = 0
	label.Visible = false
	if fallback then
		fallback.Visible = true
	end
	local spec = self.manifest[key]
	if not spec then
		return function() end
	end
	local token = {}
	local conn, entry
	local function release()
		if self.owners[label] ~= release then
			return
		end
		self.owners[label] = nil
		self.leases -= 1
		if conn then
			conn:Disconnect()
		end
		if entry then
			entry.waiters[token] = nil
		end
		if label.Parent then
			label.Image = ""
			label.Visible = false
		end
		local n, oldest = 0, nil
		for _, e in self.cache do
			if e.time and not next(e.waiters) then
				n += 1
				if not oldest or e.time < oldest.time then
					oldest = e
				end
			end
		end
		if n > 64 then
			self.cache[oldest.key] = nil
		end
	end
	self.owners[label] = release
	self.leases += 1
	conn = label.Destroying:Once(release)
	local function apply(ok)
		if self.dead or self.owners[label] ~= release or not label.Parent or not ok then
			return
		end
		if spec.image then
			label.ImageContent = Content.fromObject(spec.image)
		else
			label.Image = spec.id
		end
		label.ImageRectOffset = spec.offset or Vector2.zero
		label.ImageRectSize = spec.size or Vector2.zero
		if spec.mask and tint then
			label.ImageColor3 = tint
		end
		label.Visible = true
		if fallback then
			fallback.Visible = false
		end
	end
	if spec.image then
		apply(true)
		return release
	end
	local k = spec.id .. "@" .. tostring(spec.version or 1)
	entry = self.cache[k]
	if not entry or entry.ready == false and os.clock() - entry.time > 15 then
		entry = { id = spec.id, key = k, waiters = {} }
		self.cache[k] = entry
		table.insert(self.queue, priority and 1 or #self.queue + 1, entry)
	end
	entry.waiters[token] = apply
	if entry.ready ~= nil then
		entry.time = os.clock()
		apply(entry.ready)
	else
		self:pump()
	end
	return release
end
function Provider:Destroy()
	self.dead = true
	for _, release in table.clone(self.owners) do
		release()
	end
	table.clear(self.cache)
	table.clear(self.queue)
	table.clear(self.manifest)
end
return Provider
