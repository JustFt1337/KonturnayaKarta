local roles = {
	Brand = { 32, "ExtraBold", 1, "Text" },
	PageTitle = { 32, "Bold", 1.08, "Text" },
	SectionTitle = { 19, "Bold", 1.1, "Text" },
	ControlLabel = { 18, "", 1.12, "Text" },
	Body = { 17, "", 1.14, "Text" },
	Description = { 16, "", 1.18, "Muted" },
	NavigationLabel = { 15, "", 1, "Text" },
	NumericValue = { 26, "Bold", 1, "Text" },
	Caption = { 15, "", 1.08, "Muted" },
}
return function(w)
	w.typography = roles
	function w:label(p, s, x, y, a, h, role, c, align, edit)
		local v = roles[role or "Body"]
		local l = self:text(p, s, x, y, a, h, 14, c or v[4], false, align and Enum.TextXAlignment[align], edit)
		l.Font = Enum.Font["BuilderSans" .. v[2]] or Enum.Font.BuilderSans
		l.TextSize = v[1] - (self.compact and v[1] >= 16 and 1 or 0)
		l.LineHeight = v[3]
		return l
	end
end
