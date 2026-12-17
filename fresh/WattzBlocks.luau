-- The hub feeds one continuous logistics ring. The large transfers and
-- sorter stations are built from the surveyed positions in Wattz.
return function(b)
	local hall, tower, path, put = b.hall, b.tower, b.path, b.prop
	-- North dock and boiler house. Belts enter above the picking floors.
	hall("warehouse", -333, -363, 151, 90, 40, 0)
	hall("warehouse", -108, -370, 143, 93, 41, 0)
	hall("works", 83, -378, 134, 83, 31, 0)
	hall("warehouse", 230, -321, 122, 68, 33, -90)
	hall("works", 92, -212, 114, 54, 34, 180)
	tower("stack", 166, -394, 21, 87)
	tower("stack", 167, -344, 18, 72)
	tower("silo", -437, -378, 28, 55)
	tower("silo", -437, -337, 28, 44)
	b.wall(-455, -432, -195, -432, 9)
	b.wall(-160, -432, -8, -432, 9)
	path(-434, -288, -375, -288, 20)
	path(-354, -288, -332, -288, 8)
	path(-301, -288, 193, -288, 22)
	path(-384, -287, -372, -209, 12)
	path(-60, -310, -47, -158, 15)
	path(177, -308, 177, -122, 13)
	put("Van", -278, -301, 78, 1, "solid")
	put("Lamp", -304, -258, 144, 1, "upright")
	put("Pole", -211, -308, 18, 0.96)
	-- Reclamation line. Machines span the Phantom road high overhead.
	hall("works", -322, 25, 127, 97, 46, 0)
	hall("warehouse", -449, 3, 111, 57, 30, 90)
	hall("canopy", -205, 23, 97, 43, 18, -90)
	tower("tank", -449, 136, 28, 47)
	tower("watch", -206, 117, 17, 35)
	b.wall(-486, -105, -486, 138, 8)
	path(-432, 90, -181, 90, 13)
	path(-405, -141, -405, 97, 15)
	path(-250, 94, -240, 199, 13)
	put("Van", -386, 106, 78, 0.97, "solid")
	-- Strip donors below the belt. Packed parts wait across the work
	-- aisle on the uphill side, within reach of the sorter trucks.
	put("Stripped", -294, 131, -14, 1, "solid")
	put("Tire", -286, 126, 42, 0.76)
	put("OilBarrel", -289, 142, -6, 0.81, "solid")
	put("Litter", -286, 135, 23, 0.72)
	put("Cargo", -266, 132, -5, 1.16, "solid")
	put("Cargo", -267, 142, 79, 0.92, "solid")
	put("Snag", -474, -93, 8, 1.46)
	put("Shale", 239, -20, 21, 0.32)
	-- Twin truck circles in front of the main shutter. Dirt follows the grade.
	path(4, 38, 137, 38, 43)
	path(53, 23, 53, 5, 17)
	path(111, 28, 111, 4, 17)
	-- Two automated sorter banks with separate service roads and portals.
	hall("custom", -315, 286, 246, 136, 37, 0)
	hall("custom", 229, 272, 236, 129, 37, 0)
	hall("warehouse", -318, 403, 158, 65, 35, 180)
	hall("custom", 185, 403, 145, 62, 37, 0)
	hall("custom", 356, 52, 192, 128, 42, 0)
	hall("custom", 360, -262, 128, 96, 48, 0)
	path(282, -362, 282, -66, 15)
	path(282, -66, 456, -45, 16)
	path(465, -47, 478, 152, 16)
	path(478, 152, 376, 166, 13)
	put("Van", 388, -64, 103, 1.05, "solid")
	put("Husk", 304, 147, -34, 1, "solid")
	put("Fence", 326, 136, 9, 1.3, "solid")
	put("Fence", 341, 134, 21, 1.3, "solid")
	put("Lamp", 469, 22, 78, 1.1, "upright")
	put("Pole", 268, -153, 6, 1)
	put("Shed", 329, -118, 14, 1.1, "building")
	hall("warehouse", 444, 266, 156, 73, 44, -90)
	hall("canopy", 430, 404, 132, 57, 17, 180)
	tower("watch", -472, 240, 17, 40)
	tower("tank", 315, 415, 25, 51)
	b.wall(-495, 195, -488, 389, 6)
	b.wall(507, 201, 507, 430, 8)
	path(-468, 177, -134, 177, 19)
	path(-463, 360, -140, 360, 17)
	path(-463, 187, -461, 362, 18)
	path(-158, 182, -166, 353, 19)
	path(58, 180, 298, 177, 18)
	path(53, 352, 494, 359, 19)
	path(372, 202, 372, 407, 19)
	-- Pass on the west side of the sorter pier at (62, 266).
	path(53, 352, 53, 38, 14)
	put("Stop", -190, 203, 0, 1.12, "solid")
	put("Stripped", -270, 190, 76, 1, "solid")
	put("Husk", -248, 188, 115, 0.86, "solid")
	put("Pole", -217, 193, -18, 0.86)
	put("Brush", -226, 192, 22, 2.3)
	put("Brush", -228, 197, 73, 1.8)
	put("Brush", -221, 199, -12, 1.6)
	put("Sign", -148, 208, -67, 1.41, "upright")
	put("Van", 388, 318, 5, 1, "solid")
	put("Lamp", 389, 244, -97, 0.87, "upright")
	-- Belt towers are grounded by the central module. Reserve their footprints.
	for _, p in
		{
			{ -108, -231 },
			{ -329, -251 },
			{ -326, -62 },
			{ -322, 148 },
			{ -145, 266 },
			{ 62, 266 },
			{ 378, 266 },
			{
				170,
				132,
			},
			{
				170,
				-33,
			},
			{
				170,
				-204,
			},
		}
	do
		hall("custom", p[1], p[2], 11, 11, 28, 0)
	end
	-- Dispatch wing was stripped down to 16-stud wall bays.
	b.wall(-448, -272, -448, -240, 16)
	b.wall(-448, -272, -416, -272, 12)
	b.wall(-448, -240, -432, -240, 7)
	b.wall(-400, -240, -384, -240, 4)
	b.wall(-400, -272, -384, -272, 6)
	b.wall(-384, -272, -384, -240, 2)
	put("Pole", -372, -265, -7, 0.87)
	put("Brush", -435, -260, -32, 1.7)
	put("Brush", -436, -252, 14, 2.4)
	put("Brush", -430, -248, 62, 1.4)
	put("Shale", 239, 140, -30, 0.29)
	put("Brush", 229, 136, 11, 1.9)
	put("Brush", 232, 148, 39, 1.6)
	put("Brush", 228, 145, 68, 2.2)

	b.city()
	-- Region 6 company town. Each stack is a complete multi-storey facade
	-- with its own footing. The mill, interchange road and rail beds stay put.
	local function homes(row)
		for _, plot in row do
			put("Tenement", plot[1], plot[2], plot[3], plot[4], "building")
		end
	end

	-- The last shift bus stopped outside the old company store. Drivers
	-- from Perdido pass the backs of the houses before seeing the factory.
	-- Two uneven rows face a service alley, split by the crossing at -558.
	path(-715, 607, -394, 608, 13)
	path(-394, 608, -176, 622, 13)
	-- Continue across the county road from the bus stop to the market.
	path(-176, 622, 24, 540, 13)
	path(-558, 685, -558, 421, 17)
	homes({
		{ -694, 573, 4, 1.37 },
		{ -660, 571, -2, 1.08 },
		{ -624, 569, -3, 1.53 },
		{ -589, 575, 3, 0.89 },
		{ -521, 575, -5, 1.39 },
		{ -487, 577, 3, 0.93 },
		{ -436, 576, 87, 1.28 },
		{ -402, 579, -2, 1.14 },
		{ -355, 584, -4, 1.06 },
		{ -319, 585, -2, 1.08 },
		{ -283, 590, 4, 0.92 },
		{ -665, 636, 181, 1.13 },
		{ -630, 638, 175, 1.32 },
		{ -596, 634, 181, 0.86 },
		-- Set the corner back so the bus stays in view from the county crossing.
		{ -376, 645, 178, 1.23 },
		{ -343, 640, 175, 0.98 },
	})
	put("Shop", -699, 636, 180, 1.29, "building")
	put("Pole", -683, 624, 88, 0.9, "upright")
	put("HeaderTank", -464, 573, 10, 1.22, "building")
	put("Cistern", -463, 584, -2, 1.18, "solid")
	put("Shop", -528, 636, 2, 1.41, "building")
	put("Shop", -498, 635, 3, 1.09, "building")
	put("StreetSignal", -574, 649, 88, 1, "upright")
	put("Lamp", -541, 620, -93, 0.85, "upright")
	put("Bus", -458, 624, 92, 1, "solid")
	put("Stop", -423, 632, -5, 0.91, "solid")
	put("Litter", -407, 638, 10, 0.8)
	put("Meter", -406, 631, 6, 0.9, "solid")
	put("Masonry", -301, 644, -9, 0.85, "solid")
	put("Husk", -277, 645, 52, 1.09, "solid")
	put("Tire", -286, 631, 46, 0.71)
	put("Snag", -257, 637, 0, 1.65)

	-- Behind the reclamation fence the tenements stop at the foot of the
	-- shale bluff. Leave a crooked walk through to the sorter service road.
	path(-558, 421, -598, 328, 14)
	path(-598, 328, -573, 178, 13)
	path(-573, 178, -468, 177, 13)
	homes({
		{ -525, 413, -88, 1.21 },
		{ -536, 377, -73, 1.3 },
		{ -550, 345, -69, 0.94 },
		{ -558, 303, -95, 1.62 },
		{ -552, 259, -101, 1.44 },
		{ -538, 221, -88, 1.15 },
		{ -612, 246, 78, 0.84 },
		{ -624, 275, 83, 1.14 },
		{ -636, 311, 84, 1.43 },
		{ -652, 348, -13, 1.21 },
		{ -691, 356, 12, 1.16 },
		{ -626, 386, 117, 1.56 },
		{ -608, 423, 111, 1.05 },
	})
	put("HeaderTank", -519, 282, -13, 1.4, "building")
	put("DryElm", -676, 389, 19, 1.12)
	put("Bench", -605, 358, 115, 1.04, "solid")
	put("FireDrum", -605, 366, 8, 0.71, "solid")
	put("Masonry", -657, 424, -24, 0.96, "solid")
	put("Fence", -664, 400, 21, 1.2, "solid")
	put("Pole", -562, 230, 18, 1.13, "upright")
	put("Oxide", -558, 198, 92, 0.91, "solid")
	put("Litter", -544, 192, -18, 0.61)

	-- Gatehouse row hugs the county approach below the elevated belt.
	-- Break the row at the belt itself to leave the support piers exposed.
	path(-79, 281, 53, 281, 11)
	homes({
		{ 9, 167, -72, 0.99 },
		{ 1, 204, -76, 1.29 },
		{ -14, 310, -78, 1.16 },
		{ -22, 355, -68, 1.51 },
		{ -31, 397, -80, 1.25 },
		{ -46, 432, -74, 1.07 },
	})
	put("Shop", 7, 236, 105, 1.1, "building")
	put("Lamp", -30, 288, 91, 0.92, "upright")
	put("StreetBarrel", -46, 379, -18, 1, "solid")
	put("Stripped", -67, 416, -14, 0.94, "solid")

	-- After the spur ends, the outlet gives way to a night market. A clear
	-- walk from the platform faces the gap between two banks of flats.
	-- The shop glass is on local -Z, so the two fronts face across the lane.
	-- Bend around the buffer. The ballast stands proud of the market pavement.
	path(185, 458, 185, 462, 8)
	path(185, 462, 218, 462, 8)
	path(218, 462, 218, 485, 10)
	path(218, 485, 185, 499, 10)
	path(185, 499, 186, 540, 12)
	path(24, 540, 186, 540, 13)
	path(186, 540, 361, 552, 16)
	path(361, 552, 606, 519, 15)
	homes({
		{ 32, 506, 3, 0.91 },
		{ 63, 508, -2, 1.11 },
		{ 103, 509, 2, 1.13 },
		-- Keep the west freight counter and the walk up from the truck bay open.
		{ 240, 511, -4, 1.29 },
		{ 281, 505, -13, 1.48 },
		{ 433, 501, 3, 1.03 },
		{ 468, 497, 9, 1.31 },
		{ 501, 491, 6, 0.95 },
		{ 217, 572, -170, 1.01 },
		{ 250, 575, 175, 1.19 },
		{ 286, 579, 176, 1.34 },
		{ 322, 589, 177, 1.11 },
		{ 420, 582, 191, 1.55 },
		{ 460, 576, 182, 1.14 },
		{ 491, 568, 186, 0.85 },
		{ 525, 564, 186, 1.39 },
	})
	put("Shop", 330, 497, 184, 1.29, "building")
	put("Shop", 358, 497, 178, 1.41, "building")
	put("Shop", 388, 496, 174, 1.31, "building")
	put("Shop", 353, 589, 6, 1.33, "building")
	put("Shop", 381, 588, 6, 1.04, "building")
	put("Cistern", 310, 517, -12, 1.14, "solid")
	put("StreetBarrel", 321, 518, 44, 0.83, "solid")
	put("Crate", 397, 517, -17, 1.35, "solid")
	put("Crate", 402, 522, 9, 1.02, "solid")
	put("Bench", 347, 567, 180, 1.2, "solid")
	put("Pole", 364, 570, 0, 1, "upright")
	put("Lamp", 190, 568, 92, 1, "upright")
	put("FireDrum", 339, 568, 13, 0.87, "solid")
	put("Litter", 328, 568, 98, 0.92)
	put("Tumble", 357, 527, 39, 0.72)
	put("StreetSignal", 206, 525, 0, 1, "upright")
	put("Husk", 207, 510, 81, 0.94, "solid")

	-- Smaller block above the drowned eastern bank. The lane runs back
	-- into the factory through the breach north of the last warehouse.
	path(606, 519, 604, 307, 14)
	path(604, 307, 533, 171, 13)
	path(533, 171, 478, 152, 13)
	homes({
		{ 559, 309, 92, 1.22 },
		{ 560, 347, 99, 1.39 },
		{ 563, 389, 88, 1.51 },
		{ 569, 433, 84, 1.13 },
		{ 642, 431, -87, 1.56 },
		{ 647, 391, -79, 1.1 },
		{ 651, 356, -96, 1.24 },
		{ 642, 285, -43, 0.95 },
	})
	put("DryElm", 633, 319, 25, 1.2)
	put("HeaderTank", 671, 302, 20, 1.4, "building")
	put("Cistern", 680, 293, -28, 1.25, "solid")
	put("Boiler", 645, 483, -18, 0.97, "solid")
	put("OilBarrel", 624, 475, 0, 1, "solid")
	put("StreetBarrel", 629, 468, 15, 1, "solid")
	put("Stripped", 622, 366, 7, 0.93, "solid")
end
