local service = game:GetService("TweenService")
local tokens = {
	Micro = { 0.08, "Quad" },
	Fast = { 0.135, "Quad" },
	Normal = { 0.21, "Cubic" },
	Expressive = { 0.32, "Quint" },
	Entrance = { 0.28, "Quart" },
	Exit = { 0.155, "Quad", "In" },
	Spring = { 0.34, "Back" },
	ReducedMotion = { 0, "Linear" },
}
return function(w)
	w.motion = tokens
	local watch = setmetatable({}, { __mode = "k" })
	function w:cancel(obj)
		local slots = self.running[obj]
		self.running[obj] = nil
		if slots then
			for _, tw in slots do
				tw:Cancel()
			end
		end
	end
	function w:duration(t)
		if
			self.dead
			or not self.appearance.Animations
			or self.appearance.Performance
			or self.appearance.ReducedMotion
		then
			return 0
		end
		return type(t) == "number" and t or tokens[t or "Fast"][1]
	end
	function w:animate(obj, props, t)
		local dt = self:duration(t)
		local spec = tokens[t] or tokens.Fast
		for k, v in props do
			local slots = self.running[obj]
			if slots and slots[k] then
				local prev = slots[k]
				slots[k] = nil
				prev:Cancel()
				if not next(slots) then
					self.running[obj] = nil
				end
			end
			if dt == 0 or obj[k] == v or self.blending then
				obj[k] = v
				continue
			end
			if not watch[obj] then
				watch[obj] = true
				obj.Destroying:Once(function()
					self:cancel(obj)
				end)
			end
			slots = self.running[obj] or {}
			self.running[obj] = slots
			local tw = service:Create(
				obj,
				TweenInfo.new(dt, Enum.EasingStyle[spec[2]], Enum.EasingDirection[spec[3] or "Out"]),
				{ [k] = v }
			)
			slots[k] = tw
			tw.Completed:Once(function()
				if slots[k] == tw then
					slots[k] = nil
				end
				if not next(slots) and self.running[obj] == slots then
					self.running[obj] = nil
				end
			end)
			tw:Play()
		end
	end
	function w:Blend(name)
		local target = assert(self.themes.Palettes[name])
		self.theme = name
		if self.blend then
			self.blend:Destroy()
		end
		local start = self.colors
		local clock = Instance.new("NumberValue")
		self.blend = clock
		clock.Parent = self.gui
		clock.Changed:Connect(function(q)
			if clock ~= self.blend or self.dead then
				return
			end
			local t = {}
			for k, c in target do
				t[k] = start[k]:Lerp(c, q)
			end
			self.blending = true
			self.colors = t
			self:refresh()
			self.blending = false
			if q == 1 then
				self.colors = target
				self.blend = nil
				clock:Destroy()
			end
		end)
		self:animate(clock, { Value = 1 }, "Normal")
	end
end
