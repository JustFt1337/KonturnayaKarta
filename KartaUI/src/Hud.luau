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
	local snap, top, expanded = true, true, false
	local loaded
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
	-- Lucide move-diagonal-2, 24px path. See KartaUI/LUCIDE-LICENSE.
	function w:ResizeIcon(parent)
		local icon=w:box(parent,0,0,24,24)
		icon.AnchorPoint=Vector2.new(0.5,0.5)
		icon.Position=UDim2.fromScale(0.5,0.5)
		for _,v in {{4,4,8,2},{4,4,2,8},{12,18,8,2},{18,12,2,8},{1,11,22,2,45}} do
			local stroke=w:box(icon,v[1],v[2],v[3],v[4],1,"Accent")
			stroke.Rotation=v[5] or 0
		end
	end
	local function eligible(h)
		return not h.skip and not h.anchor
	end
	local function stack(h)
		local root=h.anchor or h
		if not root.members or draft then return end
		local active={}
		for _,item in root.members do
			if item.visible then table.insert(active,item) end
		end
		if #active==0 then return end
		table.sort(active,function(a,b) return a.order<b.order end)
		local a,b=viewport()
		local d=saved[root.id]
		local s=math.min(d.scale,a/root.width,b/((root.height+6)*#active-6))
		local step=(root.height+6)*s
		local span=(#active-1)*step
		local y=d.y*(b-root.height*s)
		local up=y+span+root.height*s>b and y>=span
		if not up then y=math.min(y,b-root.height*s-span) end
		for i,item in active do
			item.zoom.Scale=s
			item.frame.Position=O(math.round(d.x*(a-root.width*s)),math.round(y+(up and -1 or 1)*(i-1)*step))
			item.surface.BackgroundTransparency=1-d.opacity
			item.edge.Transparency=d.opacity==0 and 1 or 0.65
		end
	end
	local function draw(h)
		local d = (draft or saved)[h.id]
		local a,b = viewport()
		local s = math.min(d.scale, a/h.width, b/h.height)
		h.zoom.Scale = s
		h.dx,h.dy = math.max(0,a-h.width*s),math.max(0,b-h.height*s)
		h.x,h.y = math.round(h.dx*d.x),math.round(h.dy*d.y)
		h.frame.Position = O(h.x,h.y)
		h.frame.Visible = (draft ~= nil and eligible(h)) or (not draft and h.visible) or false
		h.live.Visible = not draft
		h.preview.Visible = draft ~= nil
		h.surface.BackgroundTransparency = 1-d.opacity
		h.edge.Transparency = d.opacity == 0 and 1 or 0.65
		h.handle.Visible = draft ~= nil and eligible(h) and not h.fixed
		stack(h)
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
			local width,height = narrow and 340 or 560,expanded and (narrow and 225 or 124) or (narrow and 110 or 82)
			bar.Size = O(width,height)
			barScale.Scale = math.min(narrow and 0.9 or 0.84,math.max(1,a-12)/width,b/(height+68))
			title.Position = narrow and O(12,34) or O(expanded and 97 or 14,3)
			title.Size = O(narrow and 316 or (expanded and 372 or 448),34)
			for _,control in controls do
				local rect = narrow and control.small or control.large
				control.frame.Visible=expanded or control.fold~=nil
				if not expanded and control.fold then rect=narrow and control.fold[2] or control.fold[1] end
				control.frame.Position = O(rect[1],rect[2])
				control.frame.Size = O(rect[3],34)
				control.label.Size = O(rect[3]-8,34)
				control.button.Size = control.frame.Size
			end
			bar.Position = UDim2.new(0.5,0,top and 0 or 1,top and math.min(62,b*0.16) or -8)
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
			if other ~= h and eligible(other) then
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
		if not draft or not eligible(h) then return end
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
		if save and w.onHudSave then
			local data=clone(saved)
			for id,v in loaded or {} do
				if type(id)=="string" and id:sub(1,11)=="boost.card." and not data[id] then data[id]=v end
			end
			w.onHudSave(data)
		end
	end
	local function toolbar()
		vertical = w:box(layer,0,0,1,1,nil,"Accent",0.25)
		horizontal = w:box(layer,0,0,1,1,nil,"Accent",0.25)
		vertical.Size,horizontal.Size = UDim2.new(0,1,1,0),UDim2.new(1,0,0,1)
		vertical.ZIndex,horizontal.ZIndex = 5,5
		bar = w:glass(layer,0,0,560,124,18,"Glass","Panel",0.015)
		barScale = make("UIScale",bar)
		bar.ZIndex,bar.Active = 8,true
		local folds={
			Next={{10,42,82},{10,70,74}},Move={{97,42,82},{89,70,74}},
			Cancel={{330,42,100},{168,70,76}},Save={{435,42,115},{249,70,81}},
			More={{468,4,82},{240,3,90}},
		}
		title = w:label(bar,"",97,3,372,34,"Caption","Text")
		local function action(text,x,y,width,small,fn,primary)
			local label = w:Action(bar,text,x,y,width,fn,primary,34)
			table.insert(controls,{label=label,frame=label.Parent,button=label.Parent:FindFirstChildOfClass("TextButton"),
				large={x,y,width},small=small,fold=folds[text]})
			return label
		end
		local more
		more=action("More",10,4,82,{10,4,82},function()
			expanded=not expanded
			more.Text=expanded and "Less" or "More"
			redraw()
		end)
		action("Move",475,5,75,{250,4,80},function() top = not top redraw() end)
		local function adjust(key,delta,lo,hi)
			local d = draft[selected.id]
			if not d.locked then d[key] = math.clamp(math.round((d[key]+delta)*100)/100,lo,hi) draw(selected) end
		end
		action("Next",10,42,75,{10,70,74},function()
			local i = table.find(list,selected)
			repeat i = i % #list + 1 until not list[i].fixed and eligible(list[i])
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
		action("Fill +",422,42,69,{90,109,74},function() adjust("opacity",0.1,0,1) end)
		action("Reset",495,42,55,{170,109,160},function()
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
		saved[h.id] = read(loaded and loaded[h.id],h.default)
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
		w:ResizeIcon(h.grip)
		function h:SetEditable(value)
			self.skip=not value
			if draft then draw(self) end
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
			local root=self.anchor or self
			if root.members then
				root.serial=(root.serial or 0)+1
				self.order=root.serial
			end
			if w.dead then return end
			self:SetVisible(true)
			enter(self.live)
			self.timeout = task.delay(number(seconds,3,0.1,120),function()
				self.timeout = nil
				if not w.dead then self:SetVisible(false) end
			end)
		end
		h.order=#list+1
		table.insert(list,h)
		draw(h)
		if o.Preview then o.Preview(h.preview) end
		return h
	end
	function w:LoadOverlayLayout(data,onSave)
		assert(not draft,"Close the position editor before loading")
		loaded=type(data)=="table" and data or nil
		self.onHudSave = onSave
		for _,h in list do
			if not h.fixed then saved[h.id] = read(type(data)=="table" and data[h.id],h.default) end
		end
		redraw()
	end
	function w:ConfigurePositions()
		if draft or self.dead then return false end
		for _,h in list do if eligible(h) and not h.fixed then selected = h break end end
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
