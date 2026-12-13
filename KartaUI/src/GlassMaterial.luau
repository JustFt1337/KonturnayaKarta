return function(w, make, options)
	function w:gradient(obj, a, b, rotation)
		local g = make("UIGradient", obj, { Rotation = rotation or 0 })
		self:bind(g, function(t)
			g.Color = ColorSequence.new(t[a], t[b])
		end)
		return g
	end
	function w:rim(obj, alpha)
		local stroke = make("UIStroke", obj, {
			Color = self.colors.White,
			Transparency = alpha or 0.64,
			Thickness = 1,
			BorderStrokePosition = Enum.BorderStrokePosition.Inner,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		})
		local light = self:gradient(stroke, "Text", "Muted", 55)
		light.Transparency = NumberSequence.new(0.04, 0.46)
		return stroke
	end
	function w:glass(parent, x, y, width, height, radius, a, b, alpha, native)
		local panel = self:box(parent, x, y, width, height, radius, "White", alpha)
		local g = self:gradient(panel, a, b, native and 31 or 68)
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.38, 0.035),
			NumberSequenceKeypoint.new(1, 0.09),
		})
		self:rim(panel, native and 0.52 or 0.65)
		if native then
			local blur
			self:bind(panel, function(t)
				local ap = self.appearance
				local use = ap.Blur > 0 and not ap.Performance and options.UseBlur ~= false and not self.blurFailed
				if use or blur then
					local ok = pcall(function()
						blur = blur or Instance.new("UIBlur")
						blur.Enabled = use
						if use then
							blur.Strength = Enum.UIBlurStrength[({ "Light", "Medium", "Heavy" })[ap.Blur]]
						end
						blur.Color = t.Glass
						blur.Transparency = 0.84
						blur.Parent = panel
					end)
					if not ok then
						if blur then
							blur:Destroy()
							blur = nil
						end
						self.blurFailed = true
					end
				end
				self.nativeBlur = use and blur ~= nil
				panel.BackgroundTransparency =
					math.clamp(alpha + ap.Transparency * (blur and use and 1 or 0.6), 0, 0.76)
			end)
		end
		return panel
	end
end
