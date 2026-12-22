local offset = UDim2.fromOffset
return function(w, make)
	local Node = {}
	Node.__index = Node
	function w:node(parent, kind, name, obj, width)
		local n = setmetatable(
			{ parent = parent, kind = kind, name = name or "", obj = obj, width = width, children = {}, visible = true },
			Node
		)
		self.nodes[n] = true
		if parent then
			table.insert(parent.children, n)
		end
		obj.Name = n.name ~= "" and n.name or kind
		return n
	end
	function Node:SetText(value)
		self.name = value
		self.obj.Name = value
		if self.label then
			self.label.Text = value
		end
		if w.tab == self then
			w.title.Text = value
		end
		return self
	end
	function Node:SetVisible(show)
		self.visible = show
		self.obj.Visible = show and (self.kind ~= "Inspector" or self.selected == true)
		if not show and self.selected and (self.selector or self.kind == "Inspector") then
			for _, other in (self.parent and self.parent.children or w.tabs) do
				if other.kind == self.kind and not other:IsDisabled() then
					other:Select()
					break
				end
			end
		end
		if self.selector then
			self.selector.Visible = show
			self.obj.Visible = show and self.selected
		end
		if self.parent and self.parent.arrange then
			self.parent:arrange()
		end
		return self
	end
	function Node:IsDisabled()
		local node = self
		while node do
			if node.disabled or not node.visible or node.dead then
				return true
			end
			node = node.parent
		end
		return false
	end
	function Node:SetDisabled(state)
		self.disabled = state
		self.obj.Interactable = not state
		if self.selector then
			self.selector.Interactable = not state
		end
		if self.label then
			self.label.TextTransparency = state and 0.52 or 0
		end
		return self
	end
	function Node:Destroy()
		if self.dead then
			return
		end
		self.dead = true
		if w.popupOwner == self then
			w:closePopup()
		end
		if w.capture == self then
			w.capture = nil
		end
		if self.inspector then
			self.inspector:Destroy()
		end
		if self.owner then
			self.owner.inspector = nil
			self.owner.selected = false
			if not self.owner.dead then
				self.owner.render()
			end
		end
		for _, c in table.clone(self.children) do
			c:Destroy()
		end
		if self.selector then
			self.selector:Destroy()
		end
		self.obj:Destroy()
		w.nodes[self] = nil
		w.keys[self] = nil
		local siblings = self.parent and self.parent.children or w.tabs
		local index = table.find(siblings, self)
		if index then
			table.remove(siblings, index)
		end
		if self.parent and self.parent.arrange then
			self.parent:arrange()
		end
		if self.kind == "Tab" and self == w.tab then
			w.tab = nil
			if w.tabs[1] then
				w.tabs[1]:Select()
			end
		end
		if self.kind == "SubTab" and self.selected and not self.parent.dead then
			for _, c in siblings do
				if c.kind == "SubTab" then
					c:Select()
					break
				end
			end
		end
	end
	function w:scroll(parent, x, y, width, height)
		local s = self:box(parent, x, y, width, height, nil, nil, nil, "ScrollingFrame")
		s.ScrollBarThickness = 3
		s.ScrollBarImageTransparency = 0.5
		self:color(s, "ScrollBarImageColor3", "Accent")
		s.CanvasSize = offset(0, 0)
		s.ScrollingDirection = Enum.ScrollingDirection.Y
		s.AutomaticCanvasSize = Enum.AutomaticSize.Y
		make("UIListLayout", s, { SortOrder = Enum.SortOrder.LayoutOrder })
		return s
	end
	local function page(parent, kind, o)
		local host = parent and parent.obj or w.body
		local frame = w:box(host, 0, parent and 48 or 67, 644, parent and 222 or 270)
		frame.Visible = false
		local n = w:node(parent, kind, o.Name, frame, 644)
		n.lazy = o.Build
		n.height = parent and 204 or 252
		n.layout = o.Layout or "Single"
		return n
	end
	local function selectStyle(n, active)
		n.selected = active
		w:animate(n.plate, { BackgroundColor3 = active and w.colors.Active or w.colors.Surface })
		n.obj.Visible = active
		w:animate(n.plate, { BackgroundTransparency = active and 0.23 or (n.parent and 0.7 or 1) })
		w:animate(n.border, { Transparency = active and 0.57 or 1 })
		if n.mark then
			w:animate(n.mark, { BackgroundTransparency = active and 0 or 1, Size = offset(active and 16 or 4, 2) }, "Switch")
		end
		w:animate(n.label, { TextColor3 = active and w.colors.Text or w.colors.Muted })
		for _, p in n.selector:GetDescendants() do
			if p:IsA("Path2D") then
				w:animate(p, { Color3 = active and w.colors.Accent or w.colors.Muted })
			end
		end
	end
	function Node:Select()
		if self.dead or self.disabled or not self.visible then
			return
		end
		if self.kind == "Inspector" then
			for _, c in self.parent.children do
				if c.kind == "Inspector" then
					c.obj.Visible = c == self
					c.selected = c == self
					if c.owner then
						c.owner.selected = c.selected
						c.owner.render()
					end
				end
			end
			return
		end
		if self.kind ~= "Tab" and self.kind ~= "SubTab" then
			if self.inspector then
				self.inspector:Select()
			end
			return
		end
		if self.parent and w.tab ~= self.parent and not self.parent.initializing then
			self.parent:Select()
		end
		if not (self.parent and self.parent.initializing) then
			w:closePopup()
			w.search.Text = ""
			if w.capture then
				local old = w.capture
				w.capture = nil
				old.render()
			end
		end
		local prev = self.parent and self.parent.current or nil
		if not self.parent then
			prev = w.tab
		end
		if prev and not prev.dead then
			selectStyle(prev, false)
		end
		if self.parent then
			self.parent.current = self
		else
			w.tab = self
			w.title.Text = self.name
			if w.headingIcon then
				w.headingIcon:Destroy()
			end
			w.headingIcon = w:icon(w.body, self.icon, 23, 24, 21)
		end
		selectStyle(self, true)
		if self.lazy then
			local build = self.lazy
			self.lazy = nil
			build(self)
		end
	end
	local function selector(n, host, width, height)
		local tab = not n.parent
		local b = w:button(host, 0, 0, width, height, function()
			n:Select()
		end, 10)
		n.selector = b
		n.plate = w:box(b, tab and 6 or 0, 0, tab and 46 or width, height, tab and 11 or 9, function(t)
			return n.selected and t.Active or t.Surface
		end, tab and 1 or 0.7)
		n.border = w:rim(n.plate, 1)
		local function ink(t)
			return n.selected and t.Text or t.Muted
		end
		if tab then
			w:icon(b, n.icon, 22, 6, 15, function(t)
				return n.selected and t.Accent or t.Muted
			end)
			n.mark = w:box(b, 29, 37, 4, 2, 1, "Accent", 1)
			n.mark.AnchorPoint = Vector2.new(0.5, 0)
		end
		n.label = w:text(
			b,
			n.name,
			0,
			tab and 20 or 0,
			width,
			tab and 16 or height,
			tab and 9 or 11,
			ink,
			false,
			Enum.TextXAlignment.Center
		)
	end
	function w:AddTab(o)
		local n = page(nil, "Tab", o)
		n.icon = o.Icon or o.Name
		table.insert(self.tabs, n)
		selector(n, self.dock, 58, 39)
		if not self.tab then
			n:Select()
		end
		return n
	end
	function Node:AddSubTab(o)
		if not self.strip then
			self.strip = w:box(self.obj, 21, 6, 602, 28)
			make("UIListLayout", self.strip, {
				FillDirection = Enum.FillDirection.Horizontal,
				Padding = UDim.new(0, 7),
				SortOrder = Enum.SortOrder.LayoutOrder,
			})
		end
		local n = page(self, "SubTab", o)
		selector(n, self.strip, 93, 27)
		if not self.current then
			self.initializing = true
			n:Select()
			self.initializing = nil
		end
		return n
	end
	function Node:arrange()
		if self.kind ~= "Group" and not self.auto then
			return
		end
		local y = 0
		local gap = self.content.UIListLayout.Padding.Offset
		for _, c in self.children do
			if c.visible and not c.dead then
				y += c.obj.Size.Y.Offset + (y > 0 and gap or 0)
			end
		end
		if self.kind == "Group" then
			self.content.Visible = not self.collapsed
			self.obj.Size = offset(self.width, 32 + (self.collapsed and 0 or y))
			if self.parent.arrange then
				self.parent:arrange()
			end
		elseif self.auto then
			self.obj.Size = offset(self.width + 32, self.header + y + 10)
			if self.parent.arrange then
				self.parent:arrange()
			end
		end
	end
	function Node:SetCollapsed(value)
		self.collapsed = value
		self.arrow.Text = value and "+" or "−"
		self:arrange()
	end
	function Node:AddGroup(o)
		local frame = w:box(self.content, 0, 0, self.width, 32)
		local n = w:node(self, "Group", o.Name, frame, self.width)
		n.label = w:text(frame, n.name, 0, 0, n.width - 22, 32, 12, "Accent", true)
		n.arrow = w:text(frame, "−", n.width - 16, 0, 16, 32, 15, "Muted")
		n.content = w:box(frame, 0, 32, n.width, 0)
		make("UIListLayout", n.content, { SortOrder = Enum.SortOrder.LayoutOrder })
		w:button(frame, 0, 0, n.width, 32, function()
			n:SetCollapsed(not n.collapsed)
		end)
		n:SetCollapsed(o.Collapsed or false)
		return n
	end
	local function section(self, o, kind)
		local inspector = kind == "Inspector"
		local right = inspector or o.Column == 2
		if not self.content then
			assert(
				not right or self.layout == "Split" or self.layout == "Double",
				"Set Layout to Split or Double before adding a second column"
			)
			assert(not inspector or self.layout == "Split", "Inspectors require Layout = Split")
		end
		local split = self.layout == "Split" or inspector
		local left = split and 373 or 295
		local width = right and 590 - left or ((split or self.layout == "Double") and left or 602)
		local x = right and 21 + left + 12 or 21
		local height = o.Height or self.height or 0
		if self.content then
			width = self.width
			x = 0
		end
		local frame = w:glass(
			self.content or self.obj,
			x,
			o.Y or 0,
			width,
			height,
			17,
			inspector and "Surface" or "Panel",
			inspector and "Glass" or "Panel",
			inspector and 0.27 or 0.18
		)
		local n = w:node(self, kind, o.Title or o.Name, frame, width - 32)
		if self.content and kind == "Card" then
			local layout = self.content:FindFirstChildOfClass("UIListLayout")
			if layout then
				layout.Padding = UDim.new(0, 7)
			end
		end
		n.header = inspector and 36 or (n.name == "" and 7 or 38)
		n.auto = self.content and not o.Height
		if inspector then
			w:text(frame, o.Caption or "Options", 16, 11, n.width, 20, 11, "Muted")
			n.label = w:text(frame, n.name, 16, 38, n.width, 27, 17, "Text", true)
			n.header = 67
			n.owner = o.For
			if n.owner then
				n.owner.inspector = n
			end
			frame.Visible = false
			if o.Selected or not self.hasInspector then
				n:Select()
			end
			self.hasInspector = true
		elseif n.name ~= "" then
			n.label = w:text(frame, n.name, 16, 9, n.width, 23, 12, "Text", true)
			w:box(frame, 16, 37, n.width, 1, nil, "Muted", 0.85)
		end
		if n.auto then
			n.content = w:box(frame, 16, n.header, n.width, 0)
			make("UIListLayout", n.content, { SortOrder = Enum.SortOrder.LayoutOrder })
		else
			n.content = w:scroll(frame, 16, n.header, n.width + 5, height - n.header - 6)
		end
		n:arrange()
		return n
	end
	function Node:AddSection(o)
		return section(self, o, "Section")
	end
	function Node:AddCard(o)
		return section(self, o, "Card")
	end
	function Node:AddScrollContainer(o)
		return section(self, o, "ScrollContainer")
	end
	function Node:AddInspector(o)
		return section(self, o, "Inspector")
	end
	return Node
end
