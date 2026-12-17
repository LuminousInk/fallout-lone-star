-- The old processional route climbs from the Webb ford to the hospice,
-- crosses the mission threshold and turns into the east cloister.
return function(b)
	local hall, tower, put = b.hall, b.tower, b.prop
	hall("custom", -312, 284, 330, 94, 29, 0)
	hall("custom", 284, 38, 114, 101, 11, 0)
	hall("custom", 317, -285, 152, 95, 21, 0)
	local function lane(width, points)
		for i = 2, #points do
			local a, c = points[i - 1], points[i]
			b.path(a[1], a[2], c[1], c[2], width)
		end
	end
	-- West shrine, abandoned beside the Rust-Maw road.
	hall("chapel", -421, -361, 52, 68, 21, 53)
	tower("bell", -357, -380, 16, 36)
	b.wall(-484, -400, -320, -425, 5)
	b.wall(-484, -400, -461, -321, 6)
	lane(9, { { -392, -335 }, { -341, -312 }, { -291, -324 }, { -231, -319 } })
	put("Snag", -358, -361, 64, 1.4)
	put("Brush", -365, -359, 35, 2.1)
	put("Brush", -369, -351, 80, 1.9)
	put("Brush", -354, -356, 43, 2.5)
	-- Chapel lane. The lower hospital loggia opens onto the wounded pilgrims' walk.
	hall("arcade", -12, -363, 120, 42, 16, 4)
	hall("chapel", 108, -341, 55, 77, 24, -17)
	hall("arcade", 7, -228, 86, 34, 13, 174)
	tower("bell", 55, -306, 14, 50)
	hall("arcade", -192, -103, 81, 30, 14, 90)
	tower("watch", -378, 114, 13, 41)
	lane(11, {
		{ -110, -268 },
		{ -53, -304 },
		{ 31, -293 },
		{ 73, -258 },
		{ 67, -197 },
		{ 40, -130 },
		{ 34, -81 },
		{ 14, -44 },
	})
	lane(7, { { -157, -136 }, { -149, -64 }, { -158, 34 }, { -148, 111 }, { -116, 152 } })
	put("Bench", -41, -325, 170, 1, "solid")
	put("Snag", -48, -281, 73, 1.56)
	put("Shale", -259, 140, -15, 0.31)
	put("Shale", -247, -20, 28, 0.24)
	put("Brush", -251, 132, 37, 1.9)
	put("Brush", -254, 147, -34, 1.6)
	put("Brush", -249, 145, 69, 2.45)
	-- The sisters carry dressings around the well toward the west bridge.
	lane(4, {
		{ -116, 59 },
		{ -114, 56 },
		{ -98, 60 },
		{ -88, 69 },
		{ -64, 68 },
		{ -48, 80 },
		{ -24, 80 },
		{ -13, 47 },
		{
			15,
			-32,
		},
		{
			42,
			-65,
		},
	})
	-- The Webb road used to pass beside both piers without joining the clinic.
	lane(5, { { 0, 80 }, { -24, 80 } })
	-- The east cloister rises in three stages. Each door faces the enclosed garden.
	hall("custom", 305, -373, 154, 39, 43, 0)
	hall("custom", 168, -306, 49, 17, 5, 0)
	hall("custom", 256, -147, 17, 49, 5, 0)
	hall("custom", 197, -306, 16, 48, 39, 0)
	hall("custom", 452, -388, 26, 26, 48, 0)
	hall("arcade", 433, -285, 156, 38, 19, -90)
	hall("chapel", 314, -195, 70, 62, 23, 180)
	hall("arcade", 211, -236, 53, 21, 14, 90)
	tower("bell", 387, -201, 21, 61)
	b.wall(191, -406, 454, -406, 11)
	b.wall(191, -406, 191, -334, 6)
	lane(11, {
		{ 73, -258 },
		{ 139, -306 },
		{ 201, -306 },
		{ 237, -297 },
		{ 264, -282 },
		{ 305, -282 },
		{ 330, -298 },
		{ 367, -298 },
		{ 388, -282 },
		{ 400, -307 },
	})
	-- The paved north walk links the delivery chest, infirmary, chapter
	-- and dining hall without disturbing the beds or the central pier.
	lane(5, { { 214, -302 }, { 223, -316 }, { 222, -329 }, { 210, -335 } })
	lane(5, { { 222, -329 }, { 236, -335 }, { 264, -345 }, { 305, -340 }, { 346, -346 } })
	lane(5, { { 264, -345 }, { 264, -354 } })
	lane(5, { { 346, -346 }, { 346, -354 } })
	lane(8, { { 314, -354 }, { 314, -346 }, { 305, -340 }, { 305, -282 } })
	lane(8, { { 248, -36 }, { 256, -101 }, { 256, -195 }, { 237, -224 }, { 237, -278 }, { 264, -282 } })
	lane(8, { { 139, -306 }, { 132, -289 }, { 140, -212 }, { 148, -135 }, { 136, -98 }, { 76, -61 }, { 42, -65 } })
	put("Bench", 405, -251, 90, 1.1, "solid")
	put("Bench", 407, -321, 90, 1.1, "solid")
	put("Oak", 213, -334, 48, 1.9, "upright")
	-- Cemetery gate and adobe canyon road, directly above Strawn traffic.
	hall("arcade", 324, -92, 107, 40, 16, 8)
	hall("chapel", 425, -63, 52, 67, 20, -65)
	-- Leave the dirt path to the south causeway clear of the bell footing.
	tower("bell", 215, -45, 16, 34)
	lane(9, {
		{ 33, 8 },
		{ 117, 21 },
		{ 177, -5 },
		{ 248, -36 },
		{ 322, -42 },
		{ 356, -16 },
		{ 394, -16 },
		{ 430, 42 },
		{
			407,
			121,
		},
	})
	lane(6, { { 269, -35 }, { 271, 19 }, { 271, 88 } })
	put("Bench", 310, -54, -8, 0.88, "solid")
	put("Van", 372, 3, 34, 0.94, "solid")
	put("Pole", 219, 46, 55, 0.9)
	-- The orchard and stone aqueduct are constructed in SanSaba.
	hall("arcade", -405, 403, 112, 37, 16, 182)
	hall("chapel", -241, 412, 42, 50, 20, 159)
	hall("arcade", -76, 344, 116, 31, 15, -90)
	tower("bell", -475, 393, 19, 40)
	b.wall(-473, 446, -329, 446, 6)
	b.wall(-450, 235, -330, 231, 4)
	b.wall(-300, 227, -196, 202, 4)
	lane(13, {
		{ -471, 370 },
		{ -357, 356 },
		{ -291, 366 },
		{ -184, 350 },
		{ -119, 318 },
		{ -86, 222 },
		{ -107, 181 },
		{
			-83,
			137,
		},
	})
	lane(8, { { -457, 284 }, { -338, 291 }, { -250, 282 }, { -124, 270 }, { -92, 246 } })
	lane(9, { { -307, 220 }, { -298, 284 }, { -309, 350 } })
	put("Bench", -431, 365, 15, 0.96, "solid")
	put("Pole", -143, 345, -17, 0.91)
	-- Staggered houses face each other across the route from the Webb ford.
	hall("arcade", 118, 222, 77, 35, 14, 16)
	hall("chapel", 204, 260, 41, 51, 16, -19)
	hall("arcade", 316, 339, 81, 35, 15, -70)
	hall("arcade", 240, 413, 88, 36, 16, 173)
	hall("arcade", 96, 382, 78, 36, 13, 201)
	tower("bell", 361, 375, 17, 35)
	lane(12, { { 23, 350 }, { 105, 309 }, { 151, 317 }, { 175, 341 }, { 230, 352 }, { 303, 346 } })
	lane(8, { { 85, 192 }, { 60, 233 }, { 67, 273 }, { 105, 309 } })
	put("Husk", 151, 303, 71, 1, "solid")
	put("Stripped", 123, 294, 89, 0.86, "solid")
	put("Bench", 226, 369, 8, 1, "solid")
	-- Fallen laundry. Its broken 16-stud returns open toward the graves.
	b.wall(352, 128, 384, 128, 13)
	b.wall(416, 128, 448, 128, 9)
	b.wall(448, 128, 448, 160, 12)
	b.wall(448, 176, 448, 192, 6)
	b.wall(448, 192, 416, 192, 4)
	b.wall(400, 160, 384, 160, 2)
	put("Snag", 367, 175, 3, 1.3)
	put("Brush", 434, 138, -12, 1.9)
	put("Brush", 438, 143, 49, 2.2)
	put("Brush", 433, 148, 18, 1.35)
end
