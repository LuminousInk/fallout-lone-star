-- Hangar 3 sits at the east end of a line of north-facing alert sheds.
-- Leave the full width of the old runway clear of parking and fences.
return function(b)
	b.path(-493, -130, -302, -130, 48)
	b.path(-290, -130, -101, -129, 46)
	b.path(-95, -129, 85, -131, 48)
	b.path(-457, -39, -81, -39, 16)
	for _, x in { -416, -263, -83 } do
		b.path(x, -130, x, -21, 22)
	end
	b.hall("hangar", -416, 32, 144, 96, 38, 180)
	b.hall("hangar", -256, 32, 128, 96, 35, 180)
	b.hall("works", -400, 160, 112, 48, 25, 0)
	b.hall("warehouse", -256, 160, 112, 48, 21, 0)
	b.hall("canopy", -128, 176, 64, 32, 17, 180)
	b.path(-437, 109, -121, 109, 16)
	b.path(-340, -36, -340, 110, 14)
	b.tower("watch", -487, -47, 18, 58)
	b.tower("tank", -174, 70, 23, 33)
	b.tower("stack", -477, 173, 12, 54)
	b.wall(-504, 193, -504, 72, 7)
	b.wall(-479, 209, -288, 209, 6)

	-- Ground school, radio shack and the old flight line weather station.
	b.hall("barracks", -272, -272, 96, 32, 14, 5)
	b.hall("barracks", -272, -336, 96, 32, 14, 5)
	b.hall("barracks", -128, -272, 96, 32, 14, 5)
	b.hall("diner", -128, -352, 80, 48, 15, 5)
	b.hall("works", 16, -320, 112, 64, 20, -8)
	b.hall("canopy", 96, -224, 48, 32, 15, 0)
	b.tower("radar", -375, -303, 32, 76)
	b.tower("watch", -45, -221, 19, 68)
	b.tower("silo", 97, -346, 24, 41)
	b.path(-367, -217, 48, -217, 12)
	b.path(-201, -358, -201, -137, 13)
	b.path(37, -270, 37, -139, 11)
	b.path(-305, -308, -73, -308, 9)
	b.wall(-60, -386, 129, -386, 6)
	b.wall(-333, -372, -333, -323, 7)

	-- A separate motor pool faces the inbound San Saba convoy.
	b.hall("warehouse", 400, -240, 112, 64, 26, -23)
	b.hall("barracks", 256, -128, 96, 32, 15, -19)
	b.hall("canopy", 384, -96, 80, 48, 21, -18)
	b.hall("works", 448, 32, 96, 80, 28, -95)
	b.tower("tank", 472, -129, 25, 29)
	b.path(400, -181, 335, -34, 16)
	b.path(92, -14, 351, -34, 18)
	b.path(337, -34, 376, 43, 12)
	b.wall(492, -265, 492, -174, 8)

	-- Beyond the foam rigs, reserve personnel bunk along the southeast road.
	b.hall("barracks", 192, 288, 96, 48, 16, 168)
	b.hall("barracks", 320, 336, 96, 48, 16, 168)
	b.hall("diner", 448, 384, 80, 48, 18, 165)
	b.tower("watch", 135, 211, 17, 44)
	b.path(90, 164, 457, 337, 15)
	b.path(136, 188, 136, 82, 12)
	-- Wind-trapped brush and wrecks cluster beside broken service routes.
	for _, p in
		{
			{ "Taxi", -327, -26, 101, 0.89, "solid" },
			{ "Sedan", 313, -18, 106, 0.96, "solid" },
			{ "Brush", -225, -18, 43, 1.64, "scatter" },
			{ "Brush", -231, -19, 156, 0.93, "scatter" },
			{ "Brush", -219, -23, 23, 1.35, "scatter" },
			{ "Brush", 410, -145, 75, 1.45, "scatter" },
			{ "Brush", 417, -142, 97, 1.78, "scatter" },
			{ "Brush", 405, -150, 1, 1.03, "scatter" },
			{ "Pole", -447, -58, 3, 1, "scatter" },
			{ "Lamp", -345, -27, 10, 0.94 },
			{ "Van", -307, -27, -74, 0.95, "solid" },
			{ "Crate", -232, -23, 14, 1.24, "solid" },
			{ "Drum", -225, -23, 0, 1 },
			{ "Bench", -176, 121, -74, 0.9, "solid" },
			{ "Sedan", -327, 93, 15, 1, "solid" },
			{ "Warning", -84, -84, 80, 1.2 },
			{ "Fence", -478, -84, -5, 1 },
			{ "Sign", -12, -188, 14, 1.3 },
			{ "Stop", -89, -238, 4, 0.87 },
			{ "Sedan", -267, -229, 70, 0.93, "solid" },
			{ "Bin", -77, -342, -18, 0.56 },
			{ "Bench", -310, -244, 6, 1, "solid" },
			{ "Crate", 69, -248, 8, 0.9 },
			{ "Pole", -64, -294, 12, 1, "scatter" },
			{ "Oak", -411, -277, 92, 1.23, "scatter" },
			{ "Log", -415, -288, 43, 0.96 },
			{ "Lamp", 357, -138, -3, 0.97 },
			{ "Van", 313, -44, 110, 1, "solid" },
			{ "Drum", 413, -149, 0, 1.1 },
			{ "Crate", 418, -149, -6, 1.35, "solid" },
			{ "Snag", 217, -43, 50, 1.2, "scatter" },
			{ "Pole", 280, 0, 23, 1, "scatter" },
			{ "Taxi", 290, 273, 61, 1, "solid" },
			{ "Bench", 201, 241, 175, 1 },
			{ "Bin", 478, 342, 15, 0.56 },
			{ "Lamp", 355, 282, 90, 0.85 },
			{ "Pole", 164, 183, 90, 1, "scatter" },
			{ "Stump", 112, 258, 0, 1 },
		}
	do
		b.prop(table.unpack(p))
	end
end
