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
end
