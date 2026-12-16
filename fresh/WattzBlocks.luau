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
end
