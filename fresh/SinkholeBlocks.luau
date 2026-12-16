-- Survey for the suspended steamer. Custom entries reserve only the built spans.
return function(b)
	b.hall("custom", 164, 0, 258, 24, 6, 0)
	b.hall("custom", 430, 0, 268, 134, 96, 0)
	b.hall("custom", 693, 0, 278, 18, 6, 0)
	b.hall("custom", 890, 0, 126, 126, 42, 0)
	b.hall("custom", 1046.5, 0, 187, 13, 6, 0)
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
	b.prop("Husk", -98, 120, 97, 0.9, "solid")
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

	-- The steamer was once surrounded by the mineral-water district. The
	-- old shoreline streets end abruptly where the ground gave way.
	b.city()
	local put, path = b.prop, b.path
	local function row(x, z, yaw, spacing, heights)
		local a = math.rad(yaw)
		for i, scale in heights do
			if scale == 0 then
				continue
			end
			local along = (i - 1) * spacing
			local back = math.sin(3.6 * i + x) * 2.4
			local px = x + math.cos(a) * along + math.sin(a) * back
			local pz = z - math.sin(a) * along + math.cos(a) * back
			put("Tenement", px, pz, yaw + 2.5 * math.sin(i * 1.3 + z), scale, "building")
		end
	end

	-- The two approaches split a triangular neighborhood. Leave open views
	-- up both incoming roads to the valet canopy and the boarding lights.
	row(-391, -205, -22, 39, { 1.29, 1.13, 0.87, 0, 1.14, 1.45, 0.96, 1.2 })
	row(-392, -116, 158, -38, { 0.88, 1.32, 1.07, 0, 1.2, 1.27 })
	row(-310, 24, 7, 38, { 1.17, 1.28, 0.92, 1.37, 1.03, 0.88 })
	path(-422, -174, -96, -40, 13)
	path(-428, -169, -413, 67, 12)
	path(-327, 62, -130, 39, 11)
	-- A stripped truck under the dead elm marks the first cross street
	-- from Webb. Keep the loose wheel and oil drum off the highway shoulder.
	put("Stripped", -451, -218, 53, 1.08, "solid")
	put("DryElm", -436, -225, 36, 1.19, "scatter")
	put("Tire", -459, -213, -18, 0.94, "scatter")
	put("OilBarrel", -435, -214, 15, 0.91, "solid")
	put("Brush", -438, -212, 45, 1.8, "scatter")
	put("Stop", -281, -37, -22, 0.96, "solid")
	put("Husk", -286, -169, -37, 1.03, "solid")
	put("Hydrant", -158, -47, 17, 0.85, "upright")
	put("DryElm", -275, 77, -80, 1.35, "scatter")
	put("Litter", -306, 63, 11, 0.94, "scatter")
	put("Shop", -81, 9, 171, 1.16, "building")
	put("NewsRack", -70, -8, 160, 0.86, "solid")
	put("StreetSignal", -43, 14, 31, 1.23, "upright")

	-- Toll road and high-water mark. A row of gutted stores faces the
	-- abandoned coaches. The water tower is visible over their roofs.
	row(-310, 172, 178, -41, { 1.43, 1.02, 0, 1.03, 1.31, 1.43, 0.85, 0.92, 1.25 })
	row(-295, 237, -4, 36, { 1.07, 0.93, 1.22, 1.04, 0, 1.24, 0.91, 1.1 })
	row(-50, 320, -56, 39, { 1.21, 0.91, 1.4, 1.17, 0.79 })
	path(-355, 131, 32, 140, 17)
	path(-246, 137, -246, 207, 9)
	path(-252, 298, -9, 286, 13)
	path(-9, 286, 137, 490, 13)
	put("Bus", -224, 113, 84, 1.02, "solid")
	put("Oxide", -40, 118, -13, 1.04, "solid")
	put("HeaderTank", -157, 243, 0, 2.2, "building")
	put("Shop", -221, 171, 175, 1.08, "building")
	put("Cistern", -213, 151, 164, 1.25, "solid")
	put("Masonry", -119, 330, 83, 1.16, "solid")
	put("Tire", -128, 297, 25, 1.1, "scatter")
	put("Bench", -229, 152, 166, 0.94, "solid")
	put("Bin", -177, 205, 8, 0.74, "solid")
	put("Pole", -156, 151, 18, 1, "upright")

	-- Old north cliff road. The last lane bends toward the snapped winch
	-- cables. The crossing between the two terraces is a pedestrian alley.
	row(-98, -286, 87, 36, { 0.89, 1.12, 1.16, 0, 1.07, 1.28 })
	row(-174, -276, -94, -37, { 1.31, 0.95, 1.27, 1.07 })
	row(144, -435, 4, 39, { 1.06, 1.39, 1.17, 0, 0, 0.95, 1.2 })
	row(156, -540, 177, -36, { 1.12, 1.05, 0.94, 1.31, 1.12, 0, 1.15, 0.88 })
	row(97, -235, -87, 36, { 1.05, 1.13, 0.88 })
	path(-126, -513, -138, -200, 13)
	path(72, -483, 362, -488, 16)
	path(101, -483, 64, -247, 10)
	put("Lamp", -110, -430, -27, 0.86, "upright")
	put("Boiler", 260, -461, -34, 0.82, "solid")
	put("DryElm", 81, -312, 68, 1.09, "scatter")
	put("Masonry", 91, -124, -19, 0.85, "solid")
	put("Warning", 58, -134, -21, 1.5, "upright")
	put("HeaderTank", 115, -355, -21, 1.76, "building")

	-- The fault splits two surviving tenement rows on the southern lip.
	row(164, 451, -3, 39, { 1.01, 1.17, 1.34, 0.89, 1.15, 0, 1.24, 1.39 })
	row(176, 533, 176, -41, { 1.42, 1.08, 1.22, 0, 0.97, 1.07, 0.86 })
	row(539, 466, 10, 37, { 0.97, 1.26, 1.09, 0.94, 1.41, 1.04, 1.22 })
	path(137, 490, 352, 497, 15)
	path(352, 497, 557, 503, 13)
	path(557, 503, 790, 459, 13)
	put("Shop", 357, 473, -19, 1.16, "building")
	put("Masonry", 301, 560, -20, 0.77, "solid")
	put("Stripped", 412, 523, 73, 1.12, "solid")
	put("Cistern", 362, 454, 14, 1.23, "solid")
	put("Hydrant", 371, 485, -22, 0.91, "solid")
	put("DryElm", 500, 469, 29, 1.91, "scatter")
	put("Litter", 487, 499, -32, 1.30, "scatter")

	-- The east end faces the old intake across a washed-out boulevard.
	row(1153, -128, 90, -37, { 1.08, 0.89, 1.13, 0, 0, 0, 1.15, 0 })
	-- A recessed corner keeps the bridge handrail clear of the footing.
	put("Tenement", 1160, -19, 91, 0.91, "building")
	row(1238, -96, -86, 40, { 1.27, 1.47, 1.08, 1.01, 1.33, 1.09, 0.91 })
	path(1196, -182, 1200, 19, 15)
	path(1200, 19, 1204, 125, 15)
	path(1200, 19, 1167, 4, 11)
	path(1167, 4, 1140, 0, 11)
	-- On foot, slip between the back walls from the eastern ridge.
	path(1200, 19, 1223, 4, 7)
	path(1223, 4, 1275, 4, 7)
	path(1275, 4, 1374, -12, 9)
	path(1374, -12, 1462, 8, 9)
	path(1462, 8, 1520, 0, 8)
	-- Keep the tank beside the landing, clear of the view from the street turn.
	put("HeaderTank", 1153, 25, 4, 1.39, "building")
	put("Cistern", 1142, 18, 11, 1.04, "building")
	put("Hydrant", 1162, 17, 33, 1.12, "solid")
	put("Drum", 1166, 21, -12, 0.97, "solid")
	put("StreetSignal", 1187, 35, 93, 1.28, "upright")
	put("Oxide", 1216, 33, 79, 1.09, "solid")
	put("Shop", 1155, 43, 85, 0.92, "building")
	put("Masonry", 1134, 52, 100, 0.51, "solid")
	put("Bin", 1179, 43, 47, 0.69, "solid")
	put("Pole", 1184, -67, 112, 0.97, "upright")
	-- The last coach stopped short of the intake. Leave a walkable strip
	-- between its flank and the waiting bench against the tenement row.
	put("Bus", 1182, -137, 1, 0.87, "solid")
	put("Bench", 1169, -154, -88, 0.98, "solid")
	put("Bin", 1168, -165, 77, 0.57, "solid")
	put("Litter", 1174, -171, -26, 0.85, "scatter")
end
