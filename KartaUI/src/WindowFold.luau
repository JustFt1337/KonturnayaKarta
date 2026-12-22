-- Both the account card and workspace stay at their real size and position.
-- A themed cover takes over before travel. Only it turns into the restore tile.
local O = UDim2.fromOffset
local S = UDim2.fromScale
local center = Vector2.new(.5,.5)
local function ease(t, a, b)
	local u = math.clamp((t-a)/(b-a),0,1)
	return u*u*(3-2*u)
end

local function axis(value, size)
	local margin = math.min(30, size/2)
	local travel = size - 2*margin
	local fraction = travel > 0 and math.clamp((value-margin)/travel,0,1) or .5
	return fraction, margin*(1-2*fraction)
end

return function(w, make, surface, toggle)
	local gui = w.gui
	local launcher = w:box(gui,0,0,52,52)
	launcher.Name = "RestoreKarta"
	launcher.AnchorPoint = center
	local automatic = UDim2.new(0,38,.5,0)
	launcher.Position = automatic
	launcher.ZIndex = 6
	launcher.Visible = false
	local fold = {launcher=launcher}
	local plate = w:box(launcher,0,0,52,52,nil,"White")
	plate.Name = "Tile"
	plate.AnchorPoint = center
	plate.Position = S(.5,.5)
	local corner = make("UICorner",plate,{CornerRadius=UDim.new(0,17)})
	local background = w:gradient(plate,"Background","Panel",18)
	local rim = w:rim(plate,.55)
	local glass = w:box(plate,0,0,0,0,nil,"White",.1)
	glass.Size = S(1,1)
	local bevel = make("UICorner",glass,{CornerRadius=corner.CornerRadius})
	w:gradient(glass,"Background","Panel",58)
	local shine = w:box(plate,0,0,52,52,nil,"Accent",1)
	shine.Size = S(1,1)
	local inner = make("UICorner",shine,{CornerRadius=corner.CornerRadius})
	local key = NumberSequenceKeypoint.new
	background.Transparency = NumberSequence.new({key(0,1),key(.31,1),key(.69,0),key(1,0)})
	local edge = make("UIGradient",shine,{Transparency=NumberSequence.new({
		key(0,1),key(.35,1),key(.55,0),key(.76,1),key(1,1),
	})})
	background.Offset = Vector2.new(-1,0)
	local emblem = w:box(plate,0,0,52,52,nil,nil,nil,"CanvasGroup")
	emblem.AnchorPoint = center
	emblem.Position = S(.5,.5)
	emblem.ZIndex = 3
	local fallback = w:icon(emblem,"Map",10,10,32,"Accent")
	if w.assets and w.assets.manifest["button/Restore"] then
		local image = w:box(emblem,0,0,52,52,nil,nil,nil,"ImageLabel")
		image.ScaleType = Enum.ScaleType.Fit
		w.assets:Bind(image,"button/Restore",fallback,nil,true)
	end

	-- Build the contour lines on the first animated fold, then keep the
	-- geometry. The compact button never needs a per-frame update.
	local chart,halo,stroke,light,trail,pen
	local function route(u)
		return .5+.435*u, .5-.16*u+.09*math.sin(2*math.pi*u)*math.sin(math.pi*u)
	end
	local function artwork()
		chart = w:box(plate,0,0,0,0,nil,nil,nil,"CanvasGroup")
		chart.Size = S(1,1)
		for n=1,12 do
			local points = {}
			local r = .19+.81*n/12
			for i=0,92 do
				local a = i*math.pi/46
				local d = .39*r*(1+.1*math.sin(3*a+r)+.07*math.cos(5*a-r))
				points[i+1] = Path2DControlPoint.new(S(.5+d*(math.cos(a)+.11*math.sin(a)),.5+d*math.sin(a)))
			end
			local line = make("Path2D",chart,{Thickness=1})
			line:SetControlPoints(points)
			w:color(line,"Color3",function(t) return t.Panel:Lerp(t.Accent,.37-.019*n) end)
		end
		-- The light starts on the leading edge and hands off to the badge.
		-- Its trail needs only a small strip of the surface.
		trail = w:box(plate,0,0,0,0,nil,nil,nil,"CanvasGroup")
		trail.Position,trail.Size = S(.49,.29),S(.46,.29)
		local points = {}
		for i=0,48 do
			local x,y = route(i/48)
			points[i+1] = Path2DControlPoint.new(S((x-.49)/.46,(y-.29)/.29))
		end
		local path = make("Path2D",trail,{Thickness=1.5})
		path:SetControlPoints(points)
		w:color(path,"Color3","Accent")
		pen = make("UIGradient",trail,{Transparency=NumberSequence.new({
			key(0,1),key(.49,1),key(.51,0),key(.78,.48),key(1,1),
		})})
		halo = w:box(plate,0,0,0,0,100,"Accent",1)
		halo.AnchorPoint = center
		light = w:box(halo,0,0,9,9,5,"White")
		light.AnchorPoint,light.Position = center,S(.5,.5)
		stroke = make("UIStroke",halo,{Thickness=1})
		w:color(stroke,"Color","Accent")
	end

	local phase,folded,moved,right = 0,false,false,false
	local hit = w:button(plate,0,0,52,52,function()
		if not moved and not w.dead then toggle() end
	end,17,true)
	hit.Name = "Restore"
	hit.Size = S(1,1)
	hit.ZIndex = 4
	local function hover(alpha)
		if not fold.running then w:animate(rim,{Transparency=alpha},"Fast") end
	end
	hit.MouseEnter:Connect(function() hover(.14) end)
	hit.MouseLeave:Connect(function() hover(.55) end)
	hit.MouseButton1Down:Connect(function() hover(0) end)
	hit.MouseButton1Up:Connect(function() hover(.14) end)
	w:dragOn(hit,function(start)
		moved = false
		local size,anchor = gui.AbsoluteSize,launcher.Position
		local x = anchor.X.Scale*size.X + anchor.X.Offset
		local y = anchor.Y.Scale*size.Y + anchor.Y.Offset
		return function(pos)
			if not folded or fold.running then return end
			local dx,dy = pos.X-start.X,pos.Y-start.Y
			if not moved and dx*dx+dy*dy < 36 then return end
			moved = true
			fold.placed = true
			local sx,ox = axis(x+dx,size.X)
			local sy,oy = axis(y+dy,size.Y)
			launcher.Position = UDim2.new(sx,ox,sy,oy)
		end
	end)

	local function disconnect()
		if fold.running then fold.running:Disconnect() fold.running=nil end
	end
	gui.Destroying:Once(disconnect)
	function fold:Finish()
		disconnect()
		phase = folded and 1 or 0
		surface.Visible = not folded
		surface.Interactable = not folded
		launcher.Visible = folded and not w.editingHud
		plate.Size,plate.Position = O(52,52),S(.5,.5)
		corner.CornerRadius = UDim.new(0,17)
		inner.CornerRadius = corner.CornerRadius
		bevel.CornerRadius = corner.CornerRadius
		glass.BackgroundTransparency = .1
		background.Rotation = 18
		background.Offset = Vector2.new(-1,0)
		rim.Transparency = .55
		shine.BackgroundTransparency = 1
		emblem.GroupTransparency = 0
		if chart then chart.Visible=false halo.Visible=false trail.Visible=false end
	end

	local function draw()
		local size,pos = surface.AbsoluteSize,surface.AbsolutePosition
		local target = launcher.AbsolutePosition
		local dx = pos.X+size.X*.5-target.X-26
		local dy = pos.Y+size.Y*.5-target.Y-26
		local wipe = ease(phase,0,.32)
		local flight = ease(phase,.32,1)
		local shrink = ease(phase,.32,.94)
		local bend = math.min(54,math.abs(dx)*.105)
		local width = size.X+(52-size.X)*shrink
		local height = size.Y+(52-size.Y)*ease(phase,.32,.88)
		local x,y = dx*(1-flight),dy*(1-flight)-4*bend*flight*(1-flight)
		y = math.max(y,gui.AbsolutePosition.Y+height*.5-target.Y-26)
		-- Fractional positions avoid pixel stepping. The parent is always 52px.
		plate.Position = S(.5+x/52,.5+y/52)
		plate.Size = S(width/52,height/52)
		local radius = 34*fold.scale
		corner.CornerRadius = UDim.new(0,radius+(17-radius)*shrink)
		inner.CornerRadius = corner.CornerRadius
		bevel.CornerRadius = corner.CornerRadius
		glass.BackgroundTransparency = 1-.9*ease(phase,.25,.5)
		surface.Visible = phase<.32
		background.Offset = Vector2.new((right and -1 or 1)*(1-2*wipe),0)
		edge.Offset = background.Offset
		shine.BackgroundTransparency = 1-.28*math.sin(math.pi*wipe)
		rim.Transparency = 1-wipe*(.45+.32*math.sin(math.pi*flight))
		local relief = ease(phase,.20,.38)*(1-ease(phase,.60,.78))
		chart.Visible = relief>0
		chart.GroupTransparency = 1-relief
		emblem.GroupTransparency = 1-ease(phase,.48,.68)
		local pulse = ease(phase,.135,.22)*(1-ease(phase,.65,.86))
		local px,py = route(1-ease(phase,.14,.53))
		trail.Visible = phase<.68
		trail.GroupTransparency = 1-pulse*(1-ease(phase,.5,.68))
		pen.Offset = Vector2.new((px-.49)/.46-.5,0)
		local diameter = math.min(32+58*ease(phase,.45,.69),height-9,width-9)
		halo.Visible = pulse>0
		halo.Position = right and S(1-px,1-py) or S(px,py)
		light.BackgroundTransparency = 1-pulse*(1-ease(phase,.46,.58))
		halo.Size = O(diameter,diameter)
		halo.BackgroundTransparency = 1-.14*pulse
		stroke.Transparency = 1-.64*pulse
	end

	-- Pick a free section of the left edge once, before the flight. Live buffs
	-- and short alerts must not move the button while the player is using it.
	local function dock()
		if fold.placed or launcher.Position ~= automatic or not w.hudLayer then return end
		local height = gui.AbsoluteSize.Y
		if height < 60 then return end
		local origin = gui.AbsolutePosition
		local blocked = {}
		for _,panel in w.hudLayer:GetChildren() do
			if not panel:IsA("GuiObject") or not panel.Visible then continue end
			local pos,size = panel.AbsolutePosition-origin,panel.AbsoluteSize
			if pos.X < 72 and pos.X+size.X > 4 and size.Y > 0 then
				table.insert(blocked,{pos.Y-34,pos.Y+size.Y+34})
			end
		end
		table.sort(blocked,function(a,b) return a[1]<b[1] end)
		local goal = height*.43
		local low, best, distance = 30,goal,math.huge
		local function gap(high)
			if high < low then return end
			local y = math.clamp(goal,low,high)
			if math.abs(y-goal)<distance then best,distance=y,math.abs(y-goal) end
		end
		for _,span in blocked do
			gap(math.min(height-30,span[1]))
			low = math.max(low,span[2])
		end
		gap(height-30)
		local sy,oy = axis(best,height)
		launcher.Position = UDim2.new(0,38,sy,oy)
		automatic = launcher.Position
	end

	function fold:Set(value,instant,scale)
		if value and not self.running then dock() end
		folded = value
		w.drag,w.afterDrag = nil,nil
		moved = false
		if instant or w.editingHud or w:duration("Entrance")==0 or not gui.Enabled
			or surface.AbsoluteSize.X<=0 or surface.AbsoluteSize.Y<=0 then
			self:Finish()
			return
		end
		-- A second toggle reverses the same trajectory, including mid-wipe.
		if self.running then return end
		self.scale = scale or 1
		if not chart then artwork() end
		right = launcher.AbsolutePosition.X+26 > surface.AbsolutePosition.X+surface.AbsoluteSize.X*.5
		background.Rotation = right and 198 or 18
		edge.Rotation = right and 180 or 0
		trail.Rotation = right and 180 or 0
		trail.Position = right and S(.05,.42) or S(.49,.29)
		w:cancel(rim)
		surface.Interactable = false
		launcher.Visible = true
		draw()
		local connection
		connection = game:GetService("RunService").RenderStepped:Connect(function(dt)
			if self.running ~= connection then return end
			if w.dead or not surface.Parent or not launcher.Parent then disconnect() return end
			phase = math.clamp(phase + (folded and dt or -dt)/.66,0,1)
			if (folded and phase==1) or (not folded and phase==0) or w:duration("Entrance")==0 then
				self:Finish()
			else
				draw()
			end
		end)
		self.running = connection
	end
	return fold
end
