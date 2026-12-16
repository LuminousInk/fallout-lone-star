-- Survey for the suspended steamer. Custom entries reserve only the built spans.
return function(b)
	b.hall("custom", 164, 0, 258, 24, 6, 0)
	b.hall("custom", 430, 0, 268, 134, 96, 0)
	b.hall("custom", 693, 0, 278, 18, 6, 0)
	b.hall("custom", 890, 0, 126, 126, 42, 0)
	for _, x in { 178, 337, 525, 715, 887 } do
		for _, s in { -1, 1 } do
			b.hall("custom", x, s * 183, 29, 27, 130, 0)
			b.hall("custom", x, s * 302, 40, 34, 26, 0)
		end
	end
	-- Ground traffic ends on the west bank. Receive the cars under the old toll canopy.
	b.hall("custom", -92, 77, 90, 40, 21, 0)
	b.hall("custom", 68, -64, 44, 28, 28, 0)
	b.path(-168, 109, -64, 104, 15)
	b.path(-64, 104, 9, 24, 16)
	b.path(-238, 45, -146, 109, 13)
	b.path(9, 24, 27, -15, 10)
	b.path(27, -15, 52, -43, 9)
	b.path(52, -43, 94, -47, 9)
	b.prop("Van", -122, 118, 79, 0.86, "solid")
	b.prop("Taxi", -98, 120, 97, 0.9, "solid")
	b.prop("Sedan", -177, 99, 42, 0.91, "solid")
	b.prop("Lamp", -38, 93, 54, 0.87, "upright")
	b.prop("Pole", -133, 44, -10, 1, "scatter")
	b.prop("Snag", -151, 56, 10, 1.28, "scatter")
	b.prop("Crate", 98, -53, 17, 1, "solid")
	b.prop("Drum", 100, -61, 17, 1)
	for i, v in { { -139, 53 }, { -165, 89 }, { 99, -59 }, { -116, 129 } } do
		for j = 1, 3 do
			local a = 2 * j + 0.4 * i
			b.prop("Brush", v[1] + 6 * math.cos(a), v[2] + 4 * math.sin(a), i * 19 + j * 17, 0.75 + j * 0.37, "scatter")
		end
	end
end
