-- App host. All data services come from release, no profile IO in the renderer.
return function(api, logger)
	local logs = {}
	local widget, sc, button
	function api.PushLog(text, color)
		table.insert(logs, { text, color })
		if #logs > 30 then
			table.remove(logs, 1)
		end
		if sc then
			if #sc:GetChildren() >= 30 then
				sc:GetChildren()[1]:Destroy()
				for i, node in sc:GetChildren() do
					node.Position = UDim2.fromOffset(4, (i - 1) * 23)
				end
			end
			local w = api.window
			local l = w:label(sc, text, 4, (#logs - 1) * 23, 380, 23, "Caption")
			w:Tooltip(l, text)
			sc.CanvasSize = UDim2.fromOffset(0, #logs * 23)
			sc.CanvasPosition = Vector2.new(0, math.max(0, #logs * 23 - 126))
		end
	end
	function logger.toggle(value)
		logger.visible = value
		local w = api.window
		if not w or w.dead then
			return
		end
		if value and not widget then
			widget = w:glass(w.gui, 10, 70, 402, 161, 13, "Glass", "Panel", 0.06)
			widget.ZIndex = 4
			local bar = w:label(widget, "Console", 10, 0, 300, 30, "Body")
			w:dragOn(bar, function(pos)
				local origin = widget.Position
				return function(now)
					widget.Position = origin + UDim2.fromOffset(now.X - pos.X, now.Y - pos.Y)
				end
			end)
			sc = w:Scroll(widget, 6, 30, 390, 126)
			local old = logs
			logs = {}
			for _, entry in old do
				api.PushLog(table.unpack(entry))
			end
		end
		if widget then
			widget.Visible = value
		end
	end
	function logger.size()
		if widget then
			return widget.AbsoluteSize, widget.AbsolutePosition
		end
		return Vector2.zero, Vector2.zero
	end
	function api.Mobile(on)
		api.mobile = on
		local w = api.window
		if not w or w.dead then
			return
		end
		if on and not button then
			button = w:glass(w.gui, 10, 10, 80, 44, 15, "Glass", "Panel", 0.06)
			button.Name = "Button"
			button.ZIndex = 6
			w:label(button, "KARTA", 0, 0, 80, 44, "ControlLabel", nil, "Center")
			w:button(button, 0, 0, 80, 44, function()
				w.root.Visible = not w.root.Visible
			end)
		end
		if button then
			button.Visible = on
		end
	end
	local mount = api.Mount
	function api.Mount()
		local w = mount()
		api.Mobile(api.mobile or false)
		logger.toggle(logger.visible or false)
		return w
	end
end
