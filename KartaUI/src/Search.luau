local function lower(s)
	return string.lower((s:gsub("[\208][\144-\175\129]", function(char)
		local code = utf8.codepoint(char)
		return utf8.char(code == 1025 and 1105 or code + 32)
	end)))
end
return function(w, box)
	function w:Find(query: string)
		local matches = {}
		query = lower(query)
		for n in self.nodes do
			if n.name ~= "" and lower(n.name):find(query, 1, true) then
				local path = {}
				local c = n
				local visible = true
				while c do
					if not c.visible then
						visible = false
					end
					if c.name ~= "" then
						table.insert(path, 1, (c.name:gsub("\n", " ")))
					end
					c = c.parent
				end
				if visible then
					table.insert(matches, { Node = n, Path = table.concat(path, "  /  ") })
				end
			end
		end
		table.sort(matches, function(a, b)
			return a.Path < b.Path
		end)
		return matches
	end
	function w:Reveal(n)
		if self.minimized then
			self:Minimize(false)
		end
		box.Text = ""
		box:ReleaseFocus()
		self:closePopup()
		local chain = {}
		local c = n
		while c do
			table.insert(chain, 1, c)
			c = c.parent
		end
		for _, item in chain do
			if item.kind == "Group" then
				item:SetCollapsed(false)
			else
				item:Select()
			end
		end
		task.defer(function()
			if self.dead or n.dead then
				return
			end
			local target = n.selector or n.obj
			local scroll = target:FindFirstAncestorOfClass("ScrollingFrame")
			if scroll then
				scroll.CanvasPosition = Vector2.new(
					0,
					math.max(0, scroll.CanvasPosition.Y + target.AbsolutePosition.Y - scroll.AbsolutePosition.Y - 6)
				)
			end
			local rim = self:rim(target, 0.1)
			self:animate(rim, { Transparency = 1 }, 0.85)
			task.delay(0.9, function()
				rim:Destroy()
			end)
		end)
	end
	local results
	local function update()
		if results then
			results:Destroy()
			results = nil
		end
		if box.Text == "" or w.dead then
			return
		end
		local hits = w:Find(box.Text)

		local height = math.clamp(#hits * 34, 34, 272)
		results = w:glass(w.root, 253, 77, 336, height + 14, 12, "Glass", "Panel", 0, true)
		results.ZIndex = 15
		local list = w:scroll(results, 7, 7, 322, height)
		if #hits == 0 then
			w:text(list, "No matches", 0, 0, 310, 34, 12, "Muted")
		end
		local index = 0
		local function more()
			for i = index + 1, math.min(index + 40, #hits) do
				local hit = hits[i]
				index = i
				local b = w:button(list, 0, 0, 317, 34, function()
					if not hit.Node.dead then
						w:Reveal(hit.Node)
					end
				end)
				w:text(b, hit.Path, 7, 0, 303, 34, 11, "Text")
			end
			if index < #hits then
				local nextButton
				nextButton = w:button(list, 0, 0, 317, 34, function()
					nextButton:Destroy()
					more()
				end)
				w:text(nextButton, "More results…", 7, 0, 303, 34, 11, "Accent")
			end
		end
		more()
	end
	box:GetPropertyChangedSignal("Text"):Connect(update)
	box.Focused:Connect(update)
	box.FocusLost:Connect(function(enter)
		if enter then
			local top = w:Find(box.Text)[1]
			if top and box.Text ~= "" then
				w:Reveal(top.Node)
			end
		end
	end)
end
