local Themes = { Names = {}, Palettes = {} }
local keys = string.split("Background BackgroundEnd Glass Surface Panel Accent Secondary Text Muted Inactive", " ")
function Themes.register(name: string, colors)
	local t = {}
	for i, k in keys do
		local v = colors[k] or colors[i]
		if not v and k == "Inactive" then
			v = t.Surface:Lerp(t.Muted, 0.35)
		end
		t[k] = if typeof(v) == "Color3" then v else Color3.fromHex(v)
	end
	t.White = Color3.new(1, 1, 1)
	t.Active = t.Surface:Lerp(t.Accent, 0.21)
	if not Themes.Palettes[name] then
		table.insert(Themes.Names, name)
	end
	Themes.Palettes[name] = table.freeze(t)
end
local function palette(name, data)
	Themes.register(name, string.split(data, " "))
end
palette("Aurora", "354F48 202C40 1C3038 34454E 17232E ACE6CF A5BCED EDF7F4 A8BEC2")
palette("Obsidian", "202126 07080B 111217 212329 0D0E12 E2E5EE ADB4C9 F6F6F9 BCBFCA 494D58")
palette("Glacier", "456681 1A304A 203850 344E69 192C44 A6DCFF AEBCF6 EAF5FF A9C1D8")
palette("Amethyst", "67527C 281D40 352742 493B59 241C35 D9B8FF EAB0D8 F5EDFF C0B1CF 645772")
palette("Honey", "806322 332409 413111 57421B 2B210E FFDF67 FFB934 FFF9E6 E2D2A4 806A37")
palette("Pearl", "C6D6D4 B3C2D6 EDF5F3 E1ECEC F4F8F8 20675E 496CA0 253D46 45606D")
palette("Festive", "164033 07130F 142B23 203D32 0D1E18 F6C85F FFDB87 FFF9EC B4C9C4 57796C")
return Themes
