-- Inset snow vertically and lights horizontally to clear the rounded corners.
local center = Vector2.new(.5, .5)
local interval = 1 / 24

local function build(root, make, palette)
	local layer = make("Frame", root, {
		Name = "Festive", Size = UDim2.fromScale(1, 1), ZIndex = 0,
		ClipsDescendants = true, BackgroundTransparency = 1, Interactable = false,
	})
	local snow = make("Frame", layer, {
		Name = "Snow", Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 1, -80),
		ClipsDescendants = true, BackgroundTransparency = 1,
	})
	local function dot(parent, size, tint, alpha)
		local node = make("Frame", parent, {
			AnchorPoint = center, Position = UDim2.fromScale(.5, .5),
			Size = UDim2.fromOffset(size, size), BorderSizePixel = 0,
			BackgroundColor3 = tint, BackgroundTransparency = alpha,
		})
		make("UICorner", node, { CornerRadius = UDim.new(.5, 0) })
		return node
	end
	local lights, flakes = {}, {}
	for i = 0, 10 do
		local x = i / 10
		local halo = dot(layer, 13, palette.Accent, .91)
		halo.Position = UDim2.new(x, 48 * (1 - 2 * x), 0, 6 + 4 * math.sin(math.pi * x))
		local glow = dot(halo, 8, palette.Secondary, .8)
		lights[i + 1] = dot(glow, 4, i % 3 == 1 and palette.Text or palette.Secondary, .15)
	end
	for i = 1, 16 do
		local flake = dot(snow, 2 + i % 3, palette.Text, .65 + .04 * (i % 4))
		if i % 4 == 0 then
			for angle = 0, 120, 60 do
				make("Frame", flake, {
					AnchorPoint = center, Position = UDim2.fromScale(.5, .5),
					Size = UDim2.fromOffset(8, 1), Rotation = angle,
					BorderSizePixel = 0, BackgroundColor3 = palette.Text, BackgroundTransparency = .74,
				})
			end
		end
		flakes[i] = flake
	end
	local function draw(t)
		for i, flake in flakes do
			-- A few flakes stay in the margins of the glass workspace.
			local edge = i <= 4
			local x = edge and i % 2 or (i - 4.5) / 12
			local drift = math.sin(.65 * t + i * 2.4) * (edge and 4 or 9)
			local y = (i * .618 + t / (18 + i % 7 * 2)) % 1
			flake.Position = UDim2.new(x, drift + (edge and 10 * (1 - 2 * x) or 0), y, 0)
		end
		for i, light in lights do
			light.BackgroundTransparency = .22 + .15 * math.sin(t * 1.35 + i * 1.8)
		end
	end
	return layer, draw
end

return function(w, make, root)
	local container = root.Parent
	local layer, draw, heartbeat
	local elapsed = 0
	local function stop()
		if heartbeat then
			heartbeat:Disconnect()
			heartbeat = nil
		end
	end
	local function tickDecor(dt)
		elapsed += dt
		if elapsed < interval then return end
		elapsed %= interval
		-- Keep both windows in phase during handoff.
		draw(os.clock())
	end
	local function sync()
		if w.dead or not root.Parent or w.theme ~= "Festive" or w.appearance.Performance then
			stop()
			if layer then
				layer:Destroy()
				layer, draw = nil, nil
			end
			return
		end
		if w.minimized or w.editingHud or not w.gui.Enabled or not root.Visible
			or (container ~= w.gui and not container.Visible) then
			stop()
			if layer then layer.Visible = false end
			return
		end
		local fresh = not layer or not layer.Visible
		if not layer then layer, draw = build(root, make, w.themes.Palettes.Festive) end
		if fresh then layer.Visible = true end
		if w:duration("Normal") == 0 then
			if fresh or heartbeat then draw(0) end
			stop()
		elseif not heartbeat then
			draw(os.clock())
			elapsed = 0
			heartbeat = game:GetService("RunService").Heartbeat:Connect(tickDecor)
		end
	end
	w.syncDecor = sync
	w:listen(w.gui:GetPropertyChangedSignal("Enabled"), sync)
	w:listen(root:GetPropertyChangedSignal("Visible"), sync)
	if container ~= w.gui then w:listen(container:GetPropertyChangedSignal("Visible"), sync) end
	root.Destroying:Once(stop)
	w:bind(root, sync)
end
