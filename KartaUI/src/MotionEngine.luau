local service = game:GetService("TweenService")
local tokens = {
	Micro = { 0.08, "Quad" },
	Fast = { 0.135, "Quad" },
	Normal = { 0.21, "Cubic" },
	Expressive = { 0.32, "Quint" },
	Entrance = { 0.28, "Quart" },
	Exit = { 0.155, "Quad", "In" },
	Spring = { 0.34, "Back" },
	Glide = { 0.255, "Quart" },
	Switch = { 0.185, "Cubic" },
	PanelIn = { 0.37, "Quart" },
	PanelFade = { 0.26, "Sine", "InOut" },
	PanelOut = { 0.145, "Quad" },
	ReducedMotion = { 0, "Linear" },
}
return function(w)
	w.motion = tokens
	local watch = setmetatable({}, { __mode = "k" })
	local goals = setmetatable({}, { __mode = "k" })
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
	function w:animate(obj, props, t, easing)
		local dt = self:duration(t)
		local spec = tokens[t] or tokens.Fast
		for k, v in props do
			local slots = self.running[obj]
			if slots and slots[k] then
				local prev = slots[k]
				-- Registry callbacks and direct input may request the same transition in one frame.
				if dt > 0 and not self.blending and goals[prev] == v then
					continue
				end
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
				TweenInfo.new(dt, Enum.EasingStyle[easing or spec[2]], Enum.EasingDirection[spec[3] or "Out"]),
				{ [k] = v }
			)
			slots[k] = tw
			goals[tw] = v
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
	-- Use an existing CanvasGroup as a single compositing surface. Each channel
	-- owns at most one exiting group. Re-entering it reverses its current fade.
	function w:panelMotion()
		local outgoing
		local masks = {}
		local function clearMask(group)
			local mask = masks[group]
			if mask then
				masks[group] = nil
				self:cancel(mask)
				mask:Destroy()
			end
		end
		local function retire(exit)
			if outgoing ~= exit then return end
			outgoing = nil
			local group = exit.group
			self:cancel(group)
			clearMask(group)
			if group.Parent then
				if exit.dispose then
					group:Destroy()
				else
					group.Visible = false
					group.GroupTransparency = 1
				end
			end
		end
		local function leave(group, target, dispose, nextGroup)
			if outgoing then
				if outgoing.group == nextGroup then
					outgoing = nil
					self:cancel(nextGroup)
				else
					retire(outgoing)
				end
			end
			group.Interactable = false
			local exit = { group = group, dispose = dispose }
			outgoing = exit
			if masks[group] then self:cancel(masks[group]) end
			if self:duration("PanelOut") == 0 or group.GroupTransparency >= 0.99 then
				retire(exit)
				return
			end
			self:animate(group, { Position = target, GroupTransparency = 1 }, "PanelOut")
			local fade = self.running[group] and self.running[group].GroupTransparency
			if fade then
				fade.Completed:Once(function() retire(exit) end)
			else
				retire(exit)
			end
		end
		local function enter(group, target, shift, quick, instant)
			local fresh = not group.Visible or group.GroupTransparency >= 0.99
			group.Visible = true
			group.Interactable = true
			if instant or self:duration("PanelIn") == 0 or self.blending then
				self:cancel(group)
				clearMask(group)
				group.Position, group.GroupTransparency = target, 0
				return
			end
			if fresh then group.Position = target + shift end
			local mask = masks[group]
			if fresh and not quick and not mask then
				-- The same soft, descending edge as the sign-in form. The mask
				-- lives only for the reveal, never for a cached page's lifetime.
				local point = NumberSequenceKeypoint.new
				mask = Instance.new("UIGradient")
				mask.Rotation = 90
				mask.Transparency = NumberSequence.new({
					point(0, 0), point(0.24, 0), point(0.79, 1), point(1, 1),
				})
				mask.Offset = Vector2.new(0, -0.75)
				mask.Parent = group
				masks[group] = mask
			end
			if mask then
				self:animate(mask, { Offset = Vector2.new(0, 0.8) }, 0.34, "Quad")
				local tween = self.running[mask] and self.running[mask].Offset
				if tween then
					tween.Completed:Once(function(status)
						if status == Enum.PlaybackState.Completed and masks[group] == mask then clearMask(group) end
					end)
				else
					clearMask(group)
				end
			end
			self:animate(group, { Position = target }, quick and "Glide" or "PanelIn")
			self:animate(group, { GroupTransparency = 0 }, quick and "Switch" or "PanelFade")
		end
		local function forget(group)
			if outgoing and outgoing.group == group then outgoing = nil end
			self:cancel(group)
			clearMask(group)
		end
		return { enter = enter, leave = leave, forget = forget }
	end
	-- Nested sections rebuild their contents on selection. Let the outer tab
	-- animate the first visit, then reveal only the changed area in place.
	local inner
	function w:revealPanel(group,quick)
		if self:duration("PanelIn")==0 then return end
		if not inner then inner=self:panelMotion() end
		local goal=group.Position
		group.GroupTransparency=1
		inner.enter(group,goal,UDim2.fromOffset(quick and 6 or 11,0),quick,false)
		group.Destroying:Once(function() inner.forget(group) end)
	end
	function w:Blend(name)
		local target = assert(self.themes.Palettes[name])
		self.theme = name
		if self.syncDecor then self:syncDecor() end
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
