-- Hangar 3 sits at the east end of a line of north-facing alert sheds.
-- Leave the full width of the old runway clear of parking and fences.
return function(b)
	b.path(-493, -130, -302, -130, 48)
	b.path(-290, -130, -101, -129, 46)
	b.path(-95, -129, 85, -131, 48)
	b.path(-457, -39, -81, -39, 16)
	-- Foot traffic from the county fork rounds the flight log crates
	-- on the south side before joining the H3 apron.
	b.path(0, 0, -43, -35, 10)
	b.path(-43, -35, -82, -35, 10)
	for _, x in { -416, -256, -82 } do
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
	b.hall("barracks", -128, -336, 96, 32, 14, 5)
	b.hall("works", 16, -320, 112, 64, 20, -8)
	b.hall("canopy", 96, -224, 48, 32, 15, 0)
	b.tower("radar", -455, -247, 26, 58)
	b.hall("custom", -45, -220, 38, 34, 114, 0)
	b.hall("custom", -419, -373, 187, 86, 26, 0)
	b.hall("custom", -235, -130, 555, 51, 1, 0)
	b.tower("silo", 97, -346, 24, 41)
	b.path(-405, -216, -75, -217, 12)
	for _, x in { -483, -419, -355 } do
		b.path(x, -330, -402, -216, 18)
	end
	b.path(-402, -216, -402, -154, 25)
	b.path(-201, -358, -201, -137, 13)
	b.path(37, -270, 37, -139, 11)
	b.path(-305, -308, -73, -308, 9)
	b.wall(-60, -386, 129, -386, 6)
	b.wall(-510, -415, -510, -310, 7)

	-- A separate motor pool faces the inbound San Saba convoy.
	b.hall("hangar", 400, -240, 112, 80, 26, -23)
	b.hall("barracks", 256, -128, 96, 32, 15, -19)
	b.hall("canopy", 384, -96, 80, 48, 21, -18)
	b.hall("hangar", 448, 32, 112, 80, 27, -95)
	b.tower("tank", 472, -129, 25, 29)
	b.path(400, -181, 335, -34, 16)
	b.path(92, -14, 351, -34, 18)
	b.path(337, -34, 376, 43, 12)
	b.wall(492, -265, 492, -174, 8)

	-- Beyond the foam rigs, reserve personnel bunk along the southeast road.
	b.hall("barracks", 232, 274, 96, 48, 16, 168)
	b.hall("barracks", 320, 336, 96, 48, 16, 168)
	b.hall("canopy", 448, 384, 80, 48, 18, 165)
	b.tower("watch", 164, 211, 17, 44)
	b.path(90, 164, 457, 337, 15)
	b.hall("custom", 177, 80, 44, 34, 18, 0)
	b.path(136, 188, 136, -18, 20)
	b.path(143, 80, 177, 80, 9)

	-- Last water stop for the foam rigs. The relief case matches the
	-- Highway 180 shelter, on the pullout side of the Bell Ranch bend.
	b.prop("HeaderTank", 170, 381, 31, 1, "building")
	b.prop("Cargo", 166, 372, 14, 0.85, "solid")

	-- Wind-trapped brush and wrecks cluster beside broken service routes.
	for _, p in
		{
			{ "Husk", 313, -18, 106, 0.96, "solid" },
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
			{ "Husk", -327, 93, 15, 1, "solid" },
			{ "Warning", -64, -84, 80, 1.2 },
			{ "Fence", -478, -84, -5, 1 },
			{ "Sign", -12, -188, 14, 1.3 },
			{ "Husk", -267, -229, 70, 0.93, "solid" },
			{ "Bin", -69, -342, -18, 0.56 },
			{ "Bench", -310, -244, 6, 1, "solid" },
			{ "Crate", 69, -248, 8, 0.9 },
			{ "Lamp", 357, -138, -3, 0.97 },
			{ "Van", 313, -44, 110, 1, "solid" },
			{ "Drum", 413, -149, 0, 1.1 },
			{ "Crate", 418, -149, -6, 1.35, "solid" },
			{ "Snag", 217, -43, 50, 1.2, "scatter" },
			{ "Pole", 280, 0, 23, 1, "scatter" },
			{ "Bench", 225, 236, 175, 1 },
			{ "Bin", 478, 342, 15, 0.56 },
			{ "Lamp", 355, 282, 90, 0.85 },
			{ "Pole", 187, 183, 90, 1, "scatter" },
			{ "Stump", 90, 258, 0, 1 },
		}
	do
		b.prop(table.unpack(p))
	end
end
