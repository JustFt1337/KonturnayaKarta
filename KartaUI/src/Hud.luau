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
		locked = d.locked == true, free = d.free == true, slot = d.slot == true,
		keepFit = d.keepFit == true or nil,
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
	local snap, mode, refresh = true, nil, nil
	local global,columns=1,4
	local gridId="boost.grid"
	local defaults={x=0.016,y=0.8,scale=1,opacity=0.88}
	saved[gridId]=table.clone(defaults)
	local marked={}
	local function grouped(h)
		return h.card and not (draft or saved)[h.id].free
	end
	local function layout(h)
		return (draft or saved)[grouped(h) and gridId or h.id]
	end
	local loaded
	local hidden = {}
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
	function w:ResizeIcon(parent, small)
		local icon=w:box(parent,0,0,24,24)
		if small then make("UIScale",icon,{Scale=.76}) end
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
	local function multiplier(h)
		if h.fixed then return 1 end
		local a,b=viewport()
		local factor=global
		if factor==0 then
			-- Use the limiting dimension so an ultrawide display does not inflate the HUD.
			local x=math.min(a,b*16/9)
			if x<=1280 then factor=math.max(0.65,x/1280*0.85)
			elseif x<=1600 then factor=0.85+(x-1280)/3200
			elseif x<=1920 then factor=0.95+(x-1600)/6400
			elseif x<=2560 then factor=1+(x-1920)/2560
			else factor=math.min(1.5,1.25+(x-2560)/5120) end
		end
		return factor*(h.base or 1)
	end
	-- Reflow only the visible cards. A detached card keeps its normalised coordinates.
	local function arrange()
		local cards={}
		for _,h in list do
			-- Keep a manually moved card's old slot empty so its neighbours stay put.
			if h.card and not h.skip and (draft or h.visible) and (grouped(h) or (draft or saved)[h.id].slot) then
				table.insert(cards,h)
			end
		end
		if #cards==0 then return end
		table.sort(cards,function(l,r) return l.card<r.card end)
		local a,b=viewport()
		local d=(draft or saved)[gridId]
		local cols=math.min(columns,#cards)
		local rows=math.ceil(#cards/cols)
		local grid={}
		grid.width,grid.height=cols*90-8,rows*106-8
		local s=math.min(d.scale*multiplier(cards[1]),a/grid.width,b/grid.height)
		grid.dx,grid.dy=math.max(0,a-grid.width*s),math.max(0,b-grid.height*s)
		grid.x,grid.y=math.round(grid.dx*d.x),math.round(grid.dy*d.y)
		for i,h in cards do
			if not grouped(h) then continue end
			h.zoom.Scale=s
			h.dx,h.dy=a-h.width*s,b-h.height*s
			h.x=grid.x+math.round((i-1)%cols*90*s)
			h.y=grid.y+math.round(math.floor((i-1)/cols)*106*s)
			h.frame.Position=O(h.x,h.y)
		end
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
		local s=math.min(d.scale*multiplier(root),a/root.width,b/((root.height+6)*#active-6))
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
		local d = layout(h)
		local a,b = viewport()
		local unit=multiplier(h)
		local s = math.min(d.scale*unit, a/h.width, b/h.height)
		local x,y
		if h.dock then
			local docked=d.x==h.default.x and d.y==h.default.y
			local auto=global==0 and d.scale==h.default.scale
			if docked or (auto and d.keepFit) then
				local left,top,limit=h.dock(a,b,unit,auto)
				if docked then x,y=left,top end
				if auto and limit and (docked or limit<unit*0.55) then s=math.min(s,limit) end
			end
		end
		h.zoom.Scale = s
		h.dx,h.dy = math.max(0,a-h.width*s),math.max(0,b-h.height*s)
		h.x,h.y = math.round(math.clamp(x or h.dx*d.x,0,h.dx)),math.round(math.clamp(y or h.dy*d.y,0,h.dy))
		h.frame.Position = h.fixed and not draft and h.slotPosition or O(h.x,h.y)
		h.frame.Visible = (draft ~= nil and eligible(h)) or (not draft and h.visible) or false
		h.live.Visible = not draft
		h.preview.Visible = draft ~= nil
		h.surface.BackgroundTransparency = 1-d.opacity
		h.edge.Transparency = d.opacity == 0 and 1 or 0.65
		h.handle.Visible = draft ~= nil and eligible(h) and not h.fixed
		stack(h)
		local active = draft and selected == h
		h.frame.ZIndex = active and 3 or 1
		h.outline.Enabled = draft~=nil and marked[h]==true
		h.grip.Visible = active == true and not d.locked
		if active and refresh then refresh() end
	end
	-- Keep the toolbar along the top. Prefer the centre, then the least obstructed
	-- position beside the current overlays. Do not follow the pointer during a drag.
	local function placeToolbar()
		local a,b=viewport()
		local width=608*barScale.Scale
		local height=(mode and 144 or 96)*barScale.Scale
		local y=math.min(20,b*.035)
		local left=math.max(0,(a-width)/2)
		local best,cost=left,math.huge
		local function test(x)
			x=math.clamp(x,0,math.max(0,a-width))
			local score=math.abs(x-left)
			for _,h in list do
				if not eligible(h) or h.fixed then continue end
				local dx=math.min(x+width+8,h.x+h.width*h.zoom.Scale)-math.max(x-8,h.x)
				local dy=math.min(y+height+8,h.y+h.height*h.zoom.Scale)-math.max(y-8,h.y)
				if dx>0 and dy>0 then score+=dx*dy*(h==selected and 20 or 1) end
			end
			if score<cost then best,cost=x,score end
		end
		test(left)
		if cost>0 then
			for _,h in list do
				if eligible(h) and not h.fixed and h.y<y+height+8 then
					test(h.x-width-8)
					test(h.x+h.width*h.zoom.Scale+8)
				end
			end
		end
		bar.Position=O(math.round(best+width*.5),math.round(y))
	end
	local function redraw()
		if bar then
			local a,b=viewport()
			local width=608
			local height=mode and 144 or 96
			barScale.Scale=math.min(1,math.max(1,a-12)/width,b/(height+72))
			vertical.Visible,horizontal.Visible=false,false
		end
		for _,h in list do draw(h) end
		arrange()
		if bar and draft then placeToolbar() end
	end
	function w:SetHudScale(percent,cols)
		local scale=percent==0 and 0 or number(percent,100,60,160)/100
		global=scale
		columns=number(cols,4,1,8)
		redraw()
	end
	local function enter(content)
		w:animate(content,{Position=O(0,8)},0)
		w:animate(content,{Position=O(0,0)},"Entrance")
	end
	local function selectPanel(h,keep)
		if not keep then table.clear(marked) end
		marked[h]=true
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
			if not marked[other] and eligible(other) then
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
	local function anchor(d,x,y,dx,dy)
		if dx>0 then d.x=math.clamp(x/dx,0,1) end
		if dy>0 then d.y=math.clamp(y/dy,0,1) end
	end
	-- The grid only supplies defaults. Selecting a card is not a layout change.
	local function individual(h)
		if not grouped(h) then
			local d=draft[h.id]
			if h.dock and global==0 and d.scale==h.default.scale and d.x==h.default.x and d.y==h.default.y then
				local fit=h.zoom.Scale/multiplier(h)
				-- A tiny viewport may fit a history below the manual size floor.
				-- Keep only this exception on drag, never its dock coordinates.
				if fit<0.55 then d.keepFit=true
				elseif fit<d.scale then d.scale=fit end
			end
			return d
		end
		local d=table.clone(layout(h))
		d.free,d.slot=true,true
		d.scale=math.clamp(h.zoom.Scale/multiplier(h),0.55,1.8)
		anchor(d,h.x,h.y,h.dx,h.dy)
		draft[h.id]=d
		return d
	end
	local function movement(h)
		local origins={}
		local left,top,right,bottom=-math.huge,-math.huge,math.huge,math.huge
		for item in marked do
			if layout(item).locked or item.fixed or not eligible(item) then continue end
			origins[item]={x=item.x,y=item.y}
			left,top=math.max(left,-item.x),math.max(top,-item.y)
			right,bottom=math.min(right,math.round(item.dx)-item.x),math.min(bottom,math.round(item.dy)-item.y)
		end
		local origin=origins[h]
		return function(dx,dy,magnet)
			if not origin then return end
			if magnet then
				dx=align(h,"x",h.dx,origin.x+dx,vertical)-origin.x
				dy=align(h,"y",h.dy,origin.y+dy,horizontal)-origin.y
			end
			-- Clamp once for the selection, preserving spacing at screen edges.
			dx=math.clamp(math.round(dx),left,right)
			dy=math.clamp(math.round(dy),top,bottom)
			for item,start in origins do
				local x,y=start.x+dx,start.y+dy
				if item.x==x and item.y==y then continue end
				anchor(individual(item),x,y,item.dx,item.dy)
				draw(item)
			end
		end
	end
	local function begin(h,pos,resize)
		if not draft or not eligible(h) or h.fixed then return end
		local ctrl=not resize and (input:IsKeyDown(Enum.KeyCode.LeftControl) or input:IsKeyDown(Enum.KeyCode.RightControl))
		if ctrl and marked[h] then
			for _,other in list do
				if other~=h and marked[other] then
					marked[h]=nil
					selectPanel(selected==h and other or selected,true)
					return
				end
			end
		end
		local keep=ctrl or marked[h]==true
		selectPanel(h,keep)
		if layout(h).locked then return end
		local move=not resize and movement(h)
		local x,y,scale=h.x,h.y,h.zoom.Scale
		local lengthSquared=h.width*h.width+h.height*h.height
		local moved=false
		if not ctrl and not resize and keep then
			w.afterDrag=function()
				if draft and not moved and selected==h then selectPanel(h) end
			end
		end
		return function(now)
			if not draft or selected~=h or layout(h).locked then return end
			local dx,dy=now.X-pos.X,now.Y-pos.Y
			if not moved and dx*dx+dy*dy<(resize and 1 or 9) then return end
			moved=true
			if not resize then move(dx,dy,snap) return end
			-- A grip always edits one panel, even in a multiple selection.
			local a,b=viewport()
			local delta=(dx*h.width+dy*h.height)/lengthSquared
			local factor=multiplier(h)
			local limit=math.min((a-x)/h.width,(b-y)/h.height)
			local d=individual(h)
			d.keepFit=nil
			d.scale=math.clamp(math.min(scale+delta,limit)/factor,0.55,1.8)
			local nextScale=math.min(d.scale*factor,a/h.width,b/h.height)
			anchor(d,x,y,a-h.width*nextScale,b-h.height*nextScale)
			draw(h)
		end
	end
	local function finish(save)
		if not draft then return end
		if save then saved = draft end
		table.clear(marked)
		draft,selected,w.editingHud,w.drag,w.afterDrag = nil,nil,nil,nil,nil
		mode=nil
		bar.Visible = false
		for obj,visible in hidden do
			if obj.Parent == w.gui then obj.Visible = visible end
		end
		table.clear(hidden)
		w:syncDecor()
		redraw()
		if save and w.onHudSave then
			local data=clone(saved)
			for id,v in loaded or {} do
				if type(id)=="string" and id:sub(1,11)=="boost.card." and not data[id] and type(v)=="table" then
					data[id]=table.clone(v)
					if not loaded[gridId] then data[id].free=true end
				end
			end
			w.onHudSave(data)
		end
	end
	local function toolbar()
		vertical = w:box(layer,0,0,1,1,nil,"Accent",0.25)
		horizontal = w:box(layer,0,0,1,1,nil,"Accent",0.25)
		vertical.Size,horizontal.Size = UDim2.new(0,1,1,0),UDim2.new(1,0,0,1)
		vertical.ZIndex,horizontal.ZIndex = 5,5
		bar=w:glass(layer,0,0,608,96,16,"Glass","Panel",0.015)
		barScale=make("UIScale",bar)
		bar.ZIndex,bar.Active=8,true
		bar.AnchorPoint=Vector2.new(0.5,0)
		local function action(p,text,x,y,width,fn,primary)
			return w:Action(p,text,x,y,width,fn,primary,34)
		end
		title=w:label(bar,"",16,8,246,34,"SectionTitle","Text")
		action(bar,"Next",264,8,70,function()
			local i=table.find(list,selected)
			repeat i=i%#list+1 until not list[i].fixed and eligible(list[i])
			selectPanel(list[i])
		end)
		local solo=action(bar,"Solo",340,8,90,function() selectPanel(selected) end)
		local hint=w:label(bar,"Ctrl + click",334,8,102,34,"Caption","Muted","Center")
		action(bar,"Cancel",436,8,80,function() finish(false) end)
		action(bar,"Save",522,8,76,function() finish(true) end,true)
		local function open(key)
			if mode==key then mode=nil else mode=key end
			redraw()
		end
		local size=action(bar,"Size",10,52,108,function() open("scale") end)
		local fill=action(bar,"Fill",124,52,104,function() open("opacity") end)
		lockLabel=action(bar,"Lock",234,52,78,function()
			local d=individual(selected)
			d.locked=not d.locked
			redraw()
		end)
		snapLabel=action(bar,"Snap on",318,52,94,function() snap=not snap redraw() end)
		action(bar,"Reset",418,52,74,function()
			draft[selected.id]=table.clone(selected.default)
			redraw()
		end)
		action(bar,"Reset all",498,52,100,function()
			draft[gridId]=table.clone(defaults)
			for _,h in list do draft[h.id]=table.clone(h.default) end
			redraw()
		end)
		local editors={}
		for _,spec in {{"scale",55,180,"Size"},{"opacity",0,100,"Fill"}} do
			local key,lo,hi,name=table.unpack(spec)
			local p=w:box(bar,0,96,608,44)
			local function get() return math.round(layout(selected)[key]*100) end
			local function set(value)
				if not draft or not selected then return end
				local d=layout(selected)
				if not d.locked and value and math.round(value)~=get() then
					local item=individual(selected)
					if key=="scale" then item.keepFit=nil end
					item[key]=math.clamp(math.round(value),lo,hi)/100
				end
				redraw()
			end
			w:label(p,name,16,0,64,34,"Body","Accent")
			action(p,"−",80,0,42,function() set(get()-1) end)
			local update=w:Slider(p,146,16,282,lo,hi,1,get,set)
			action(p,"+",452,0,42,function() set(get()+1) end)
			local bg=w:box(p,502,0,96,34,9,"Surface",0.08)
			local entry=w:label(bg,"",4,0,60,34,"Body","Text","Center",true)
			w:label(bg,"%",65,0,26,34,"Body","Muted")
			entry.ClearTextOnFocus=true
			entry.FocusLost:Connect(function()
				if draft and mode==key then set(tonumber(entry.Text:match("^%s*(%d+)%s*%%?%s*$"))) end
			end)
			editors[key]=function()
				p.Visible=mode==key
				if p.Visible then
					update(get())
					entry.TextEditable=not layout(selected).locked
					if not entry:IsFocused() then entry.Text=tostring(get()) end
				end
			end
		end
		refresh=function()
			local d=layout(selected)
			local count=0
			for _ in marked do count+=1 end
			title.Text=selected.name..(count>1 and "  (+"..(count-1)..")" or "")
			solo.Parent.Visible=count>1
			hint.Visible=count<=1
			size.Text="Size  "..math.round(d.scale*100).."%"
			fill.Text="Fill  "..math.round(d.opacity*100).."%"
			lockLabel.Text=d.locked and "Unlock" or "Lock"
			snapLabel.Text=snap and "Snap on" or "Snap off"
			bar.Size=O(608,mode and 144 or 96)
			for _,update in editors do update() end
		end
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
			if input:GetFocusedTextBox() then return end
			if k == "Escape" then finish(false) return end
			if handled then return end
			local step = input:IsKeyDown(Enum.KeyCode.LeftShift) and 8 or 1
			local x = k == "Left" and -step or k == "Right" and step or 0
			local y = k == "Up" and -step or k == "Down" and step or 0
			if x~=0 or y~=0 then movement(selected)(x,y,false) end
		end)
	end
	function w:CreateOverlay(o)
		assert(not draft and type(o.Id)=="string" and not saved[o.Id],"Invalid or duplicate overlay")
		assert(o.Width>0 and o.Height>0,"Invalid overlay size")
		if not layer then init() end
		local h = {dock=o.DefaultPosition,card=o.Card,base=o.BaseScale,id=o.Id,name=o.Title or o.Id,width=o.Width,height=o.Height,fixed=o.Fixed==true,alert=o.Alert==true,visible=o.Visible==true}
		h.default = read(o.Layout,{x=0.5,y=0.5,scale=1,opacity=0.86})
		saved[h.id] = read(loaded and loaded[h.id],h.default)
		if h.card and loaded and loaded[h.id] and not loaded[gridId] then saved[h.id].free=true end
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
		local side=h.card and 23 or 30
		-- Small buff cards keep the label and timer readable beneath the corner grip.
		h.grip = w:box(f,h.width-side,h.height-side,side,side,math.floor(side*.33),"Active",0.05)
		h.grip.ZIndex = 4
		w:ResizeIcon(h.grip,h.card)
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
			self.grip.Position=O(self.width-side,height-side)
			draw(self)
		end
		function h:SetVisible(value)
			if self.timeout then
				task.cancel(self.timeout)
				self.timeout = nil
			end
			self.visible = value == true
			draw(self)
			if self.card then arrange() end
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
		saved[gridId]=read(loaded and loaded[gridId],defaults)
		self.onHudSave = onSave
		for _,h in list do
			if not h.fixed then
				saved[h.id]=read(loaded and loaded[h.id],h.default)
				if h.card and loaded and loaded[h.id] and not loaded[gridId] then saved[h.id].free=true end
			end
		end
		redraw()
	end
	function w:ConfigurePositions()
		if draft or self.dead then return false end
		for _,h in list do if eligible(h) and not h.fixed then selected = h break end end
		if not selected then return false end
		if self.FinishFold then self:FinishFold() end
		self:Close()
		self.drag,self.afterDrag = nil,nil
		draft,self.editingHud = clone(saved),true
		self:syncDecor()
		marked[selected]=true
		if not bar then toolbar() end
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
