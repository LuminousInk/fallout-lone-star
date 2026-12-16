-- The surviving strips of I-20 form a loose paddock around the old junction.
-- Keep the launch lane across the west flats and the flyover toe unobstructed.
return function(b)
	b.path(-460, -13, -362, -13, 17)
	b.path(-354, -13, -198, -13, 18)
	-- The old county road splits off toward the race entrance. It crosses
	-- the west approach at grade before cutting between the grandstand and tire.
	b.path(-243, -316, -243, -13, 13)
	b.path(-243, 34, -238, 53, 13)
	b.path(-238, 53, -224, 67, 13)
	b.path(-224, 67, -205, 72, 13)
	b.path(-245, -13, -239, 178, 14)
	b.path(-420, -13, -417, 194, 13)
	-- Salvage row on the north side of the strip, with separate inspection bays.
	b.hall("warehouse", -432, -128, 96, 64, 23, 5)
	b.hall("canopy", -320, -80, 80, 48, 17, -4)
	b.hall("custom", -198, -62, 34, 33, 67, 0)
	b.tower("watch", -382, -51, 14, 48)
	b.tower("tank", -498, -59, 18, 29)
	b.wall(-505, -163, -503, -85, 7)
	b.path(-473, -57, -455, -15, 13)
	-- Awning covered starting boxes opposite the tire stalls.
	b.hall("custom", -331, 47, 118, 43, 40, 180)
	b.hall("canopy", -464, 96, 80, 64, 22, 91)
	b.hall("motel", -336, 160, 112, 48, 25, 177)
	b.tower("watch", -211, 142, 17, 59)
	b.path(-460, 8, -455, 40, 11)
	b.path(-410, 100, -235, 106, 16)
	b.wall(-386, 191, -284, 198, 6)

	-- Trailer shops and a second line of rooms on the route toward the Sink.
	b.hall("diner", -464, 272, 80, 48, 15, 9)
	b.hall("warehouse", -448, 384, 112, 64, 24, 175)
	b.hall("custom", -330, 263, 157, 67, 24, 0)
	b.hall("canopy", -224, 384, 96, 64, 19, -176)
	b.hall("diner", -144, 240, 64, 48, 15, -7)
	b.tower("watch", -346, 396, 18, 40)
	-- Worn return lane from the exit ramp around the east side of the diner.
	b.path(24, 192, -54, 192, 13)
	b.path(-54, 192, -70, 207, 13)
	b.path(-70, 207, -84, 312, 13)
	b.path(-312, 316, -312, 289, 10)
	b.path(-227, 194, -239, 169, 13)
	b.path(-241, 72, -194, 72, 15)
	b.path(-475, 323, -81, 311, 18)
	b.path(-412, 191, -414, 322, 16)
	b.path(-223, 326, -227, 194, 14)
	b.wall(-497, 430, -377, 423, 7)

	-- Inbound dormitory and night pits between the two northbound roads.
	b.hall("canopy", -112, -336, 96, 32, 15, 1)
	b.hall("canopy", -80, -256, 64, 32, 18, 175)
	b.tower("watch", -13, -323, 18, 36)
	b.path(-158, -297, 37, -294, 12)
	-- The motel court bends around the highway, clear of the garage canopy.
	b.hall("custom", 308, -383, 132, 39, 78, 0)
	b.hall("motel", 182, -368, 96, 48, 24, 5)
	b.hall("canopy", 464, -240, 96, 48, 19, -86)
	b.hall("diner", 288, -192, 96, 48, 16, 176)
	b.hall("canopy", 192, -240, 64, 48, 17, 92)
	b.tower("tank", 490, -368, 27, 39)
	b.path(95, -292, 404, -278, 17)
	b.path(400, -283, 405, -87, 15)
	b.path(242, -286, 201, -49, 16)
	b.wall(173, -416, 421, -417, 7)

	-- Continue the van's fence around a salvage stall on the flat shelf
	-- east of the garage. Leave the loading side open to the motel road.
	b.prop("Fence", 151.5, -128.2, -5, 1.36, "solid")
	b.prop("Cargo", 149, -123, 86, 1, "solid")
	b.prop("Husk", 156, -112, 14, 1.1, "solid")
	b.prop("Tire", 149, -115, 32, 0.74, "scatter")

	-- An observation shack marks the rocky edge beyond the market.
	b.hall("diner", 144, 272, 80, 48, 17, -12)
	b.hall("warehouse", 80, 384, 96, 64, 23, 172)
	b.tower("watch", 217, 346, 19, 52)
	b.path(-61, 323, 195, 325, 14)
	b.path(102, 315, 53, 205, 10)
	-- Wind-trapped brush and wrecks cluster beside broken service routes.
	for _, p in
		{
			{ "Husk", 193, -301, 102, 0.86, "solid" },
			{ "Brush", -373, -48, -12, 1.9, "scatter" },
			{ "Brush", -368, -53, 51, 1.21, "scatter" },
			{ "Brush", -367, -43, 48, 1.43, "scatter" },
			{ "Brush", 420, -168, 0, 1.68, "scatter" },
			{ "Brush", 436, -170, 0, 1.2, "scatter" },
			{ "Brush", 439, -177, 25, 0.93, "scatter" },
			{ "Lamp", -436, -57, 95, 1 },
			{ "Crate", -364, -47, 17, 1.2 },
			{ "Sign", -205, -32, -23, 1.12 },
			{ "Bin", -263, 123, 40, 0.49 },
			{ "Lamp", -292, 92, 1, 0.93 },
			{ "Bench", -362, 118, 179, 1 },
			{ "Van", -445, 309, 74, 0.89, "solid" },
			{ "Crate", -332, 315, 5, 1.24 },
			{ "Log", -274, 223, 102, 1 },
			{ "Pole", -481, 334, 0, 1, "scatter" },
			{ "Stump", -168, 341, 0, 1 },
			{ "Sign", -124, 286, 0, 1.24 },
			{ "Stripped", -35, -308, 94, 1, "solid" },
			{ "Bench", -140, -314, 0, 1 },
			{ "Snag", -142, -268, 30, 1.24, "scatter" },
			{ "Stop", 168, -320, 15, 0.92 },
			{ "Stripped", 215, -300, 71, 0.95, "solid" },
			{ "Lamp", 324, -300, 0, 1 },
			{ "Bench", 310, -232, 178, 0.81 },
			{ "Drum", 224, -232, 0, 1 },
			{ "Bin", 431, -175, 19, 0.46 },
			{ "Pole", 386, -200, 30, 1, "scatter" },
			{ "Sign", 216, -104, 29, 1.28 },
			{ "Van", 76, 337, 84, 0.98, "solid" },
			{ "Lamp", 157, 316, 15, 0.84 },
		}
	do
		b.prop(table.unpack(p))
	end

	-- Gate Street follows the diagonal into Strawn. The two short fronts
	-- frame the club sign. A missing corner opens onto the old bus exchange.
	local function homes(row)
		for _, h in row do
			b.prop("Tenement", h[1], h[2], h[3], h[4], "building")
		end
	end
	b.city()
	homes({
		{ -454, -522, 130, 1.12 },
		{ -436, -495, 126, 0.87 },
		{ -417, -470, 132, 1.09 },
		{ -378, -427, 130, 1.39 },
		{ -351, -400, 124, 1.02 },
		{ -329, -364, 126, 1.32 },
		{ -304, -337, 127, 0.96 },
		{ -367, -552, -54, 0.91 },
		{ -344, -524, -52, 1.27 },
		{ -322, -493, -51, 1.43 },
		{ -280, -448, -56, 0.99 },
		{ -264, -420, -55, 1.11 },
		{ -242, -392, -50, 1.19 },
		{ -173, -439, -128, 1.32 },
		{ -202, -473, -144, 1.28 },
		{ -230, -494, -139, 0.87 },
	})
	b.path(-338, -441, -266, -496, 12)
	b.path(-266, -496, -155, -370, 14)
	-- A footpath from the bus exchange meets the trial road at the Strawn fork.
	b.path(-155, -370, -243, -316, 8)
	b.prop("Bus", -197, -386, 41, 0.96, "solid")
	b.prop("Stop", -149, -401, -140, 0.87, "solid")
	b.prop("Litter", -129, -388, -27, 1.09, "scatter")
	b.prop("NewsRack", -137, -394, -136, 1, "solid")
	b.prop("Hydrant", -264, -522, -48, 1.13, "solid")
	b.prop("DryElm", -266, -510, 13, 0.8, "scatter")
	b.prop("Oxide", -356, -503, -42, 1.11, "solid")
	b.prop("Lamp", -382, -456, 129, 0.85, "upright")
	b.prop("Lamp", -299, -454, -54, 0.78, "upright")

	-- The strip ends at a crooked lane between tire shops and crew housing.
	-- Tenants watch the launches from the roofs above the west service bays.
	homes({
		{ -539, -142, 90, 1.03 },
		{ -537, -107, 84, 1.21 },
		{ -538, -69, 91, 1.39 },
		{ -538, -37, 78, 0.78 },
		{ -538, 27, 91, 1.55 },
		{ -539, 68, 97, 1.33 },
		{ -540, 102, 95, 0.86 },
		{ -543, 138, 88, 1.29 },
		{ -604, -96, 90, 1.42 },
		{ -605, -55, 79, 1.09 },
		{ -606, 30, 82, 1.25 },
		{ -610, 75, 92, 1.61 },
		{ -611, 118, 86, 1.22 },
		{ -608, 154, 88, 1.01 },
	})
	b.path(-459, -13, -574, -9, 15)
	b.path(-568, -145, -577, 193, 13)
	b.path(-577, 193, -416, 191, 13)
	b.prop("Shop", -610, -9, 90, 1.24, "building")
	b.prop("HeaderTank", -615, -137, -15, 1.37, "building")
	b.prop("Stripped", -592, 1, -3, 0.96, "solid")
	b.prop("Tire", -591, -17, 8, 0.78, "scatter")
	b.prop("Tire", -589, -23, 26, 0.62, "scatter")
	b.prop("OilBarrel", -592, -30, 10, 0.92, "solid")
	b.prop("FireDrum", -558, -46, 8, 0.81, "solid")
	b.prop("Bench", -591, -123, 93, 0.92, "solid")
	b.prop("Cistern", -632, 143, 51, 1.09, "solid")
	b.prop("Husk", -560, 111, -12, 1.2, "solid")
	b.prop("Pole", -510, 9, 80, 0.9, "upright")
	b.prop("Pole", -563, 164, 92, 1.02, "upright")
	b.prop("Masonry", -534, 169, -28, 0.68, "solid")

	-- The eastbound boulevard narrows beside a collapsed frontage. Side
	-- streets run behind the shops to the base of the banked turn.
	homes({
		{ 269, -86, 7, 1.39 },
		{ 319, -84, 18, 1.44 },
		{ 355, -96, 12, 1.16 },
		{ 440, -104, 9, 1.24 },
		{ 480, -113, 6, 1.48 },
		{ 513, -115, 8, 0.82 },
		{ 542, -119, 3, 1.05 },
		{ 484, -150, -172, 0.87 },
		{ 519, -155, -167, 1.35 },
		{ 256, 13, -169, 1.02 },
		{ 289, 8, -173, 1.19 },
		{ 322, 4, -168, 0.9 },
		{ 418, -4, -174, 1.13 },
		{ 453, -14, -172, 1.21 },
		{ 492, -15, -167, 1.44 },
		{ 537, -22, -175, 1.57 },
	})
	b.path(405, -87, 393, -52, 14)
	b.path(393, -52, 382, 36, 14)
	b.path(382, 36, 263, 53, 11)
	b.prop("Shop", 360, 6, -167, 1.14, "building")
	b.prop("Shop", 416, 33, -91, 0.87, "building")
	b.prop("Masonry", 561, -150, 18, 0.88, "solid")
	b.prop("Husk", 369, -142, 71, 1.18, "solid")
	b.prop("OilBarrel", 408, 17, 67, 0.97, "solid")
	b.prop("Litter", 407, 50, -15, 1.08, "scatter")
	b.prop("Pole", 430, -79, -9, 0.93, "upright")
	b.prop("Bin", 364, 23, 18, 0.54, "solid")
	b.prop("Bench", 345, 26, 4, 1, "solid")
	b.prop("Couch", 288, 32, 12, 0.99, "solid")
	b.prop("Lamp", 279, -61, 7, 0.87, "upright")

	-- The uphill blocks pick out natural ledges over the cloverleaf. Leave
	-- the steeper spillways between them bare and keep the diner alley open.
	homes({
		{ 241, 280, -91, 0.83 },
		{ 266, 322, -74, 1.08 },
		{ 286, 356, -63, 0.96 },
		{ 299, 393, -87, 1.15 },
		{ 328, 430, -71, 1 },
		{ 282, 202, -90, 0.78 },
		{ 288, 225, -90, 0.82 },
		{ 308, 167, -22, 0.91 },
		{ 336, 141, -91, 0.76 },
		{ 354, 280, -90, 0.82 },
		{ 379, 247, -45, 0.76 },
		{ 438, 312, -112, 0.79 },
		{ 420, 350, -115, 0.76 },
		{ 407, 263, -115, 0.76 },
	})
	b.path(195, 325, 219, 316, 9)
	b.path(219, 316, 240, 335, 10)
	b.path(240, 335, 238, 353, 8)
	b.path(238, 353, 264, 397, 8)
	b.path(264, 397, 281, 448, 8)
	b.prop("Cistern", 238, 304, 16, 0.91, "solid")
	b.prop("Tin", 244, 306, -38, 0.89, "solid")
	b.prop("DryElm", 219, 373, 116, 1.05, "scatter")
	b.prop("Husk", 261, 355, 7, 0.76, "solid")
	b.prop("Brush", 267, 362, -8, 1.95, "scatter")
	b.prop("Pole", 211, 301, -45, 0.89, "upright")
end
