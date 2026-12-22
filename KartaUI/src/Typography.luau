local roles = {
	Brand = { 32, "ExtraBold", 1, "Text" },
	PageTitle = { 32, "Bold", 1.08, "Text" },
	SectionTitle = { 19, "Bold", 1.1, "Text" },
	ControlLabel = { 19, "Medium", 1.1, "Text" },
	Body = { 18, "Medium", 1.12, "Text" },
	Description = { 16, "Medium", 1.14, "Muted" },
	NavigationLabel = { 17, "Medium", 1, "Text" },
	NumericValue = { 26, "Bold", 1, "Text" },
	Caption = { 15, "Medium", 1.08, "Muted" },
}
return function(w)
	w.typography = roles
	function w:label(p, s, x, y, a, h, role, c, align, edit)
		local v = roles[role or "Body"]
		local l = self:text(p, s, x, y, a, h, 14, c or v[4], false, align and Enum.TextXAlignment[align], edit)
		l.Font = Enum.Font["BuilderSans" .. v[2]] or Enum.Font.BuilderSans
		self:setTextSize(l, v[1] - (self.compact and v[1] > 16 and 1 or 0), role == "Caption" or role == "Description")
		l.LineHeight = v[3]
		return l
	end
end
