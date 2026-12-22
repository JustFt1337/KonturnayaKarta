-- Local vector artwork in a 20-unit viewBox.
local shapes = {
	Map = "1 4 7 1 13 4 19 1 19 16 13 19 7 16 1 19 1 4;7 1 7 16;13 4 13 19",
	Home = "2 9 10 2 18 9 18 18 12 18 12 12 8 12 8 18 2 18 2 9",
	Sprout = "10 19 10 10 6 10 3 8 2 5 2 2 6 2 9 4 10 7 10 14 14 14 17 12 18 9 18 7 15 7 12 8 10 11",
	["Waxing Crescent Moon"] = "7 2 4 4 2 7 2 11 4 14 7 16 11 17 8 13 7 9 8 5 12 2 7 2",
	Tornado = "1 3 19 3;4 7 16 7;2 11 16 11;6 15 14 15;8 18 12 18",
	["Glowing Smile"] = "6 2 10 1 14 2 17 5 18 9 17 13 14 16 10 18 6 17 3 14 2 10 3 6 6 2;6 8 6 10;14 8 14 10;6 13 8 15 10 15 12 15 14 13",
	Combat = "3 18 17 3 11 3;17 3 17 9;2 12 8 18",
	Quests = "4 2 16 2 16 18 4 18 4 2;7 6 13 6;7 10 13 10;7 14 11 14",
	Planters = "2 10 18 10 15 18 5 18 2 10;10 10 10 6 5 5 3 2 8 2 10 5 13 2 17 2 15 5 10 7",
	Toys = "2 7 18 7 18 11 2 11 2 7;3 11 3 18 17 18 17 11;10 18 10 7 5 5 5 2 8 2 10 6 12 2 15 2 15 5 10 7",
	Stats = "2 18 2 10 5 10 5 18 2 18;9 18 9 2 12 2 12 18 9 18;16 18 16 6 19 6 19 18 16 18",
	RBC = "2 6 18 6 18 17 2 17 2 6;10 6 10 2;6 9 6 11;14 9 14 11;8 14 12 14",
	Dashboard = "2 2 18 2 18 18 2 18 2 2;9 2 9 18;2 8 18 8",
	Config = "1 5 19 5;1 10 19 10;1 15 19 15;5 3 8 3 8 7 5 7 5 3;12 8 15 8 15 12 12 12 12 8;6 13 9 13 9 17 6 17 6 13",
	["KK Account"] = "6 6 7 3 10 2 13 3 14 6 13 9 10 10 7 9 6 6;2 18 3 15 6 13 14 13 17 15 18 18",
	Debug = "5 7 7 4 13 4 15 7 15 15 12 18 8 18 5 15 5 7 15 7;10 9 10 18;1 6 5 9 1 11;19 6 15 9 19 11;1 16 5 14;19 16 15 14;7 4 6 1;13 4 14 1",
	Search = "13 13 19 19;15 8 14 11 11 14 8 15 5 14 2 11 1 8 2 5 5 2 8 1 11 2 14 5 15 8",
	Close = "2 2 18 18;18 2 2 18",
	Min = "1 10 19 10",
}
return function(w, make)
	local function path(parent, points, token, weight)
		local p = make("Path2D", parent, { Thickness = weight, Visible = true })
		p:SetControlPoints(points)
		w:color(p, "Color3", token)
	end
	-- A six-dot grip with equal pitch in both directions. Children are passive,
	-- leaving the row or its handle responsible for the full drag target.
	function w:GripIcon(parent,x,y,size,color)
		local holder = self:box(parent,x,y,size,size)
		holder.Name = "Grip"
		local pitch = math.round(size*.3)
		local d = math.max(2,math.round(size*.16))
		local left,top = (size-pitch-d)/2,(size-2*pitch-d)/2
		for i=0,5 do
			self:box(holder,left+(i%2)*pitch,top+math.floor(i/2)*pitch,d,d,d,color or "Muted")
		end
		return holder
	end
	function w:isTabSticker(name)
		return name == "RBC" or (self.assets and self.assets.tabStickers and self.assets.tabStickers[name])
	end
	function w:icon(parent, name, x, y, size, token)
		local key = "tab/" .. tostring(name)
		local sticker = self.assets and self.assets.manifest[key]
		if self:isTabSticker(name) then
			local side = math.round(size * 1.5)
			x, y, size = x + (size-side)/2, y + (size-side)/2, side
		end
		local holder = self:box(parent, x, y, size, size)
		if self:isTabSticker(name) then
			if sticker then
				local image = self:box(holder,0,0,size,size,nil,nil,nil,"ImageLabel")
				image.ScaleType = Enum.ScaleType.Fit
				self.assets:Bind(image,key,nil,nil,true)
			end
			return holder
		end
		if name == "All" then name = "Dashboard" end
		for _, line in string.split(shapes[name] or shapes.Dashboard, ";") do
			local points = {}
			for a, b in line:gmatch("(%d+) (%d+)") do
				table.insert(points, Path2DControlPoint.new(UDim2.fromScale(tonumber(a) / 20, tonumber(b) / 20)))
			end
			path(holder, points, token or "Accent", size >= 18 and 1.65 or 1.1)
		end
		return holder
	end
	function w:contours(root)
		for side = 0, 1 do
			for ring = 1, 18 do
				local points = {}
				local radius = 32 + ring * 18
				for step = 0, 50 do
					local a = step * math.pi / 100
					local r = radius * (1 + 0.085 * math.sin(5 * a + ring * 0.18))
					local x = math.cos(a) * r
					local y = math.sin(a) * r * 0.9
					if side == 1 then
						x = 720 - x
						y = 510 - y
					end
					table.insert(points, Path2DControlPoint.new(UDim2.fromScale(x / 720, y / 510)))
				end
				local p = make("Path2D", root, { Thickness = 1, Visible = true, ZIndex = 0 })
				p:SetControlPoints(points)
				self:bind(p, function(t)
					p.Visible = not self.appearance.Performance
					p.Color3 = t.Background
						:Lerp(t.BackgroundEnd, math.clamp((side == 1 and 1 - radius / 950 or radius / 950), 0, 1))
						:Lerp(t.Text, 0.215)
				end)
			end
		end
	end
end
