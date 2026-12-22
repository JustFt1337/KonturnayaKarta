-- Ambient motion is scoped to the current view. No tween loops on cached cards.
return function(w, make)
	local groups = {}
	local elapsed, clock = 0, 0
	local speed = math.pi * 2
	local function observe(node, draw)
		local group = w.popup or (w.current and w.current.frame)
		if not group or not node:IsDescendantOf(group) then group = node end
		local entries = groups[group]
		if not entries then
			entries = {}
			groups[group] = entries
		end
		entries[node] = draw
		node.Destroying:Once(function()
			entries[node] = nil
			if not next(entries) then groups[group] = nil end
		end)
		draw(clock, w:duration("Normal") == 0)
	end
	local frozen = false
	w:listen(game:GetService("RunService").Heartbeat, function(dt)
		if w.dead or w.minimized or w.editingHud or not next(groups) then return end
		elapsed += dt
		if elapsed < 1 / 48 then return end
		clock += elapsed
		elapsed = 0
		local still = w:duration("Normal") == 0
		if still and frozen then return end
		frozen = still
		for group, entries in groups do
			if still or group.Parent and group.Visible and (not w.popup or group == w.popup) then
				for node, draw in entries do
					if node.Parent then draw(clock, still) end
				end
			end
		end
	end)
	function w:Sparkle(parent, x, y, size, phase)
		-- Draw the silhouette locally. Some devices replace the Unicode four-point star with a square.
		local star = self:box(parent,x,y,size,size)
		star.Name = "Glint"
		star.AnchorPoint = Vector2.new(.5,.5)
		local core = self:box(star,0,0,0,0,nil,"White")
		core.AnchorPoint,core.Rotation = Vector2.new(.5,.5),45
		core.Position,core.Size=UDim2.fromScale(.5,.5),UDim2.fromScale(.38,.38)
		local shape = make("Path2D",star,{Thickness=1.5,Color3=Color3.new(1,1,1)})
		local points={}
		for _,pos in {{.5,0},{.59,.34},{.67,.42},{1,.5},{.67,.58},{.59,.66},{.5,1},{.41,.66},{.33,.58},{0,.5},{.33,.42},{.41,.34},{.5,0}} do
			table.insert(points,Path2DControlPoint.new(UDim2.fromScale(pos[1],pos[2])))
		end
		shape:SetControlPoints(points)
		local zoom = make("UIScale",star)
		observe(star, function(t, still)
			local wave = (t / 3.8 + (phase or 0)) % 1
			local a = still and .84 or math.sin(math.pi * math.min(wave * 1.26, 1)) ^ 2
			star.Visible = a>.065
			if not star.Visible then return end
			zoom.Scale = .18 + .88 * a
			star.Rotation = still and 0 or (wave - .4) * 55
		end)
		return star
	end
	-- Only the image rotates. Its wrapper is free to animate on pointer enter/exit.
	function w:FloatArt(image, angle, phase, amplitude)
		observe(image, function(t, still)
			image.Rotation = angle + (still and 0 or math.sin(speed * (t / 6.4 + phase)) * amplitude)
		end)
	end
	function w:Sheen(parent, width, height, radius)
		local sweep = self:box(parent,0,0,width,height,radius,"White",.8)
		local gradient = make("UIGradient", sweep, {
			Rotation = 23,
			Offset = Vector2.new(-1,0),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0,1), NumberSequenceKeypoint.new(.33,1),
				NumberSequenceKeypoint.new(.51,.18), NumberSequenceKeypoint.new(.68,1),
				NumberSequenceKeypoint.new(1,1),
			}),
		})
		return function()
			if self:duration("Normal") == 0 then return end
			self:animate(gradient, { Offset=Vector2.new(-1,0) }, 0)
			self:animate(gradient, { Offset=Vector2.new(1,0) }, .65)
		end
	end
end
