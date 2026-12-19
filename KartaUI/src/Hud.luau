-- Independent screen-space panels. Only committed values leave the editor.
local O = UDim2.fromOffset
local input = game:GetService("UserInputService")
local function number(v, fallback, lo, hi)
	if type(v) ~= "number" or v ~= v or math.abs(v) == math.huge then return fallback end
	return math.clamp(v, lo, hi)
end
local function read(data, default)
	local d = type(data) == "table" and data or {}
	return {
		x = number(d.x, default.x, 0, 1), y = number(d.y, default.y, 0, 1),
		scale = number(d.scale, default.scale, 0.55, 1.8),
		opacity = number(d.opacity, default.opacity, 0, 1),
		locked = d.locked == true,
	}
end
local function clone(layout)
	local result = {}
	for id, item in layout do result[id] = table.clone(item) end
	return result
end
return function(w, make)
	local list, saved, draft, selected = {}, {}, nil, nil
	local layer, bar, barScale, title, snapLabel, lockLabel, vertical, horizontal
	local snap, top = true, false
	local hidden, controls = {}, {}
	local function suppress(obj)
		if draft and obj.Parent == w.gui and obj ~= layer and obj:IsA("GuiObject") and hidden[obj] == nil then
			hidden[obj] = obj.Visible
			obj.Visible = false
		end
	end
	local function viewport()
		local v = w.gui.AbsoluteSize
		return math.max(1,v.X), math.max(1,v.Y)
	end
	local function draw(h)
		local d = (draft or saved)[h.id]
		local a,b = viewport()
		local s = math.min(d.scale, a/h.width, b/h.height)
		h.zoom.Scale = s
		h.dx,h.dy = math.max(0,a-h.width*s),math.max(0,b-h.height*s)
		h.x,h.y = math.round(h.dx*d.x),math.round(h.dy*d.y)
		h.frame.Position = O(h.x,h.y)
		h.frame.Visible = draft ~= nil or h.visible
		h.live.Visible = not draft
		h.preview.Visible = draft ~= nil
		h.surface.BackgroundTransparency = 1-d.opacity
		h.edge.Transparency = d.opacity == 0 and 1 or 0.65
		h.handle.Visible = draft ~= nil and not h.fixed
		local active = draft and selected == h
		h.frame.ZIndex = active and 3 or 1
		h.outline.Enabled = active == true
		h.grip.Visible = active == true and not d.locked
		if active and title then
			title.Text = string.format("%s   ·   %d%%   ·   Background %d%%", h.name, math.round(d.scale*100), math.round(d.opacity*100))
			lockLabel.Text = d.locked and "Unlock" or "Lock"
		end
	end
	local function redraw()
		if bar then
			local a,b = viewport()
			-- Stack controls on portrait screens instead of shrinking hit targets.
			local narrow = a < 540 and b > 390
			local width,height = narrow and 340 or 560,narrow and 225 or 124
			bar.Size = O(width,height)
			barScale.Scale = math.min(1,math.max(1,a-12)/width,b/(height+68))
			title.Position = narrow and O(12,34) or O(97,3)
			title.Size = O(narrow and 316 or 372,34)
			for _,control in controls do
				local rect = narrow and control.small or control.large
				control.frame.Position = O(rect[1],rect[2])
				control.frame.Size = O(rect[3],34)
				control.label.Size = O(rect[3]-8,34)
				control.button.Size = control.frame.Size
			end
			bar.Position = UDim2.new(0.5,0,top and 0 or 1,top and math.min(56,b*0.2) or -8)
			bar.AnchorPoint = Vector2.new(0.5,top and 0 or 1)
			snapLabel.Text = snap and "Snap on" or "Snap off"
			vertical.Visible,horizontal.Visible = false,false
		end
		for _,h in list do draw(h) end
	end
	local function enter(content)
		w:animate(content,{Position=O(0,8)},0)
		w:animate(content,{Position=O(0,0)},"Entrance")
	end
	local function selectPanel(h)
		selected = h
		redraw()
		if h.alert then enter(h.preview) end
	end
	local function align(h, axis, span, value, guide)
		local a,b = viewport()
		local total = axis == "x" and a or b
		local size = total-span
		local best, point, distance = value,nil,7
		local function compare(target, offset)
			local v = target-offset
			local delta = math.abs(value-v)
			if v >= 0 and v <= span and delta < distance then
				best,point,distance = v,target,delta
			end
		end
		compare(total/2,size/2)
		compare(0,0)
		compare(total,size)
		for _,other in list do
			if other ~= h then
				local start = other[axis]
				local edge = start + total - other["d"..axis]
				compare(start,0)
				compare(edge,size)
				compare(start-8,size)
				compare(edge+8,0)
			end
		end
		guide.Visible = point ~= nil
		if point then guide.Position = axis == "x" and O(point,0) or O(0,point) end
		return point and best or math.round(value/8)*8
	end
	local function place(h,x,y,magnet)
		local d = draft[h.id]
		if d.locked or h.fixed then return end
		if magnet then
			x = align(h,"x",h.dx,x,vertical)
			y = align(h,"y",h.dy,y,horizontal)
		end
		if h.dx > 0 then d.x = math.clamp(x/h.dx,0,1) end
		if h.dy > 0 then d.y = math.clamp(y/h.dy,0,1) end
		draw(h)
	end
	local function begin(h,pos,resize)
		if not draft then return end
		selectPanel(h)
		local d,x,y = draft[h.id],h.x,h.y
		if d.locked then return end
		local scale = h.zoom.Scale
		return function(now)
			if not draft or selected ~= h or draft[h.id] ~= d or d.locked then return end
			local dx,dy = now.X-pos.X,now.Y-pos.Y
			if resize then
				local a,b = viewport()
				local delta = math.abs(dx)>math.abs(dy) and dx/h.width or dy/h.height
				d.scale = math.clamp(math.min(scale+delta,(a-x)/h.width,(b-y)/h.height),0.55,1.8)
				draw(h)
				place(h,x,y,false)
			else
				place(h,x+dx,y+dy,snap)
			end
		end
	end
	local function finish(save)
		if not draft then return end
		if save then saved = draft end
		draft,selected,w.editingHud,w.drag,w.afterDrag = nil,nil,nil,nil,nil
		bar.Visible = false
		for obj,visible in hidden do
			if obj.Parent == w.gui then obj.Visible = visible end
		end
		table.clear(hidden)
		redraw()
		if save and w.onHudSave then w.onHudSave(clone(saved)) end
	end
	local function toolbar()
		vertical = w:box(layer,0,0,1,1,nil,"Accent",0.25)
		horizontal = w:box(layer,0,0,1,1,nil,"Accent",0.25)
		vertical.Size,horizontal.Size = UDim2.new(0,1,1,0),UDim2.new(1,0,0,1)
		vertical.ZIndex,horizontal.ZIndex = 5,5
		bar = w:glass(layer,0,0,560,124,18,"Glass","Panel",0.015)
		barScale = make("UIScale",bar)
		bar.ZIndex,bar.Active = 8,true
		w:label(bar,"PREVIEW",14,3,83,34,"Caption","Accent")
		title = w:label(bar,"",97,3,372,34,"Caption","Text")
		local function action(text,x,y,width,small,fn,primary)
			local label = w:Action(bar,text,x,y,width,fn,primary,34)
			table.insert(controls,{label=label,frame=label.Parent,button=label.Parent:FindFirstChildOfClass("TextButton"),
				large={x,y,width},small=small})
			return label
		end
		action("Move",475,5,75,{250,4,80},function() top = not top redraw() end)
		local function adjust(key,delta,lo,hi)
			local d = draft[selected.id]
			if not d.locked then d[key] = math.clamp(math.round((d[key]+delta)*100)/100,lo,hi) draw(selected) end
		end
		action("Next",10,42,75,{10,70,74},function()
			local i = table.find(list,selected)
			repeat i = i % #list + 1 until not list[i].fixed
			selectPanel(list[i])
		end)
		lockLabel = action("Lock",90,42,82,{90,70,74},function()
			local d = draft[selected.id]
			d.locked = not d.locked
			draw(selected)
		end)
		action("Size −",177,42,78,{170,70,77},function() adjust("scale",-0.05,0.55,1.8) end)
		action("Size +",260,42,78,{253,70,77},function() adjust("scale",0.05,0.55,1.8) end)
		action("Fill −",343,42,76,{10,109,74},function() adjust("opacity",-0.1,0,1) end)
		action("Fill +",424,42,76,{90,109,74},function() adjust("opacity",0.1,0,1) end)
		action("↺",505,42,45,{170,109,160},function()
			draft[selected.id] = table.clone(selected.default)
			draw(selected)
		end)
		snapLabel = action("Snap on",10,82,120,{170,148,160},function() snap = not snap redraw() end)
		action("Reset all",135,82,123,{10,148,154},function()
			for _,h in list do draft[h.id] = table.clone(h.default) end
			redraw()
		end)
		action("Cancel",303,82,120,{10,186,154},function() finish(false) end)
		action("Save",428,82,122,{170,186,160},function() finish(true) end,true)
	end
	local function init()
		layer = w:box(w.gui,0,0,1,1)
		w.hudLayer = layer
		local shutdown = w.shutdown
		function w:shutdown()
			for _,h in list do
				if h.timeout then task.cancel(h.timeout) h.timeout = nil end
			end
			table.clear(hidden)
			self.onHudSave = nil
			if shutdown then shutdown(self) end
		end
		layer.Name,layer.Size,layer.ZIndex = "KartaHUD",UDim2.fromScale(1,1),6
		w:listen(w.gui.ChildAdded,suppress)
		w:listen(w.gui:GetPropertyChangedSignal("AbsoluteSize"),redraw)
		w:listen(input.InputEnded,function()
			if draft and not w.drag then vertical.Visible,horizontal.Visible = false,false end
		end)
		w:listen(input.InputBegan,function(key,handled)
			if not draft or key.UserInputType ~= Enum.UserInputType.Keyboard then return end
			local k = key.KeyCode.Name
			if k == "Escape" then finish(false) return end
			if handled or input:GetFocusedTextBox() then return end
			local step = input:IsKeyDown(Enum.KeyCode.LeftShift) and 8 or 1
			local x = k == "Left" and -step or k == "Right" and step or 0
			local y = k == "Up" and -step or k == "Down" and step or 0
			if x ~= 0 or y ~= 0 then place(selected,selected.x+x,selected.y+y,false) end
		end)
	end
	function w:CreateOverlay(o)
		assert(not draft and type(o.Id)=="string" and not saved[o.Id],"Invalid or duplicate overlay")
		assert(o.Width>0 and o.Height>0,"Invalid overlay size")
		if not layer then init() end
		local h = {id=o.Id,name=o.Title or o.Id,width=o.Width,height=o.Height,fixed=o.Fixed==true,alert=o.Alert==true,visible=o.Visible==true}
		h.default = read(o.Layout,{x=0.5,y=0.5,scale=1,opacity=0.86})
		saved[h.id] = table.clone(h.default)
		local f = w:box(layer,0,0,h.width,h.height)
		f.Name,h.frame,h.zoom = h.id,f,make("UIScale",f)
		local surface = w:glass(f,0,0,h.width,h.height,14,"Glass","Panel",0.1)
		h.surface,h.edge = surface,surface:FindFirstChildOfClass("UIStroke")
		h.live = w:box(f,0,0,h.width,h.height)
		h.preview = w:box(f,0,0,h.width,h.height)
		h.live.ZIndex,h.preview.ZIndex = 2,2
		h.handle = w:box(f,0,0,h.width,h.height,14)
		h.handle.ZIndex = 3
		h.outline = make("UIStroke",h.handle,{Thickness=2})
		w:color(h.outline,"Color","Accent")
		h.grip = w:box(f,h.width-30,h.height-30,30,30,10,"Active",0.05)
		h.grip.ZIndex = 4
		for i=1,3 do
			local line = w:box(h.grip,16-i*4,22-i*4,4*i,2,1,"Accent")
			line.Rotation = -45
		end
		w:dragOn(h.handle,function(pos) return begin(h,pos,false) end)
		w:dragOn(h.grip,function(pos) return begin(h,pos,true) end)
		-- Content height is independent of the user's stored scale and anchor.
		function h:SetHeight(height)
			if draft or self.fixed or self.height==height then return end
			assert(height>=30 and height<math.huge,"Invalid panel height")
			self.height=height
			for _,frame in {self.frame,self.surface,self.preview,self.live,self.handle} do
				frame.Size=O(self.width,height)
			end
			self.grip.Position=O(self.width-30,height-30)
			draw(self)
		end
		function h:SetVisible(value)
			if self.timeout then
				task.cancel(self.timeout)
				self.timeout = nil
			end
			self.visible = value == true
			draw(self)
		end
		function h:ShowFor(seconds)
			if w.dead then return end
			self:SetVisible(true)
			enter(self.live)
			self.timeout = task.delay(number(seconds,3,0.1,120),function()
				self.timeout = nil
				if not w.dead then self:SetVisible(false) end
			end)
		end
		table.insert(list,h)
		draw(h)
		if o.Preview then o.Preview(h.preview) end
		return h
	end
	function w:LoadOverlayLayout(data,onSave)
		assert(not draft,"Close the position editor before loading")
		self.onHudSave = onSave
		for _,h in list do
			if not h.fixed then saved[h.id] = read(type(data)=="table" and data[h.id],h.default) end
		end
		redraw()
	end
	function w:ConfigurePositions()
		if draft or self.dead then return false end
		for _,h in list do if not h.fixed then selected = h break end end
		if not selected then return false end
		self:Close()
		if not bar then toolbar() end
		self.drag,self.afterDrag = nil,nil
		draft,self.editingHud = clone(saved),true
		for _,obj in self.gui:GetChildren() do suppress(obj) end
		bar.Visible = true
		redraw()
		for _,h in list do if h.alert then enter(h.preview) end end
		return true
	end
	function w:FinishPositions(save)
		finish(save == true)
	end
end
