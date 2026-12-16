return function(slots)
	local oil = slots[5]
	local function cuesta(i, x, z, ex, ez, radius, height)
		local site = slots[i]
		return {
			kind = "Cuesta",
			x = site.x + x,
			z = site.z + z,
			bx = site.x + ex,
			bz = site.z + ez,
			radius = radius,
			depth = height,
		}
	end
	local pads = {}
	local roads = {}
	local function link(a, b)
		table.insert(
			roads,
			{ ax = a.x, az = a.z, bx = b.x, bz = b.z, halfWidth = 10, shoulder = 5, elevationA = 0, elevationB = 0 }
		)
	end
	-- Surveyed crossings keep the carriageway clear of the steepest faces.
	local bends = { [2] = { x = -3429, z = -171 }, [4] = { x = -3223, z = -4336 }, [8] = { x = 3190, z = 938 } }
	for index, pair in
		{ { 1, 2 }, { 2, 4 }, { 2, 9 }, { 9, 6 }, { 6, 3 }, { 3, 8 }, { 1, 8 }, { 8, 5 }, { 8, 7 }, { 4, 7 } }
	do
		local a, b = slots[pair[1]], slots[pair[2]]
		-- The freight bowl is approached through the three gaps. No road grading.
		if index == 1 then
			link({ x = -66, z = 0 }, { x = -517, z = 0 })
			a = { x = -517, z = 0 }
		elseif index == 7 then
			link({ x = 0, z = 66 }, { x = 0, z = 386 })
			a = { x = 0, z = 386 }
			link({ x = 66, z = 0 }, { x = 514, z = 0 })
			link({ x = 514, z = 0 }, b)
		end
		if index == 5 then
			local junction = { x = 2790, z = -3240 }
			link(a, junction)
			a = { x = b.x - 10, z = b.z - 710 }
			link(junction, a)
		end
		if index == 8 then
			local turn = { x = 3000, z = 1257 }
			link(a, turn)
			a = turn
		end
		local corner = bends[index]
		if not corner then
			link(a, b)
			continue
		end
		local function approach(p)
			local dx, dz = p.x - corner.x, p.z - corner.z
			local scale = math.min(0.25, 138 / math.sqrt(dx * dx + dz * dz))
			return { x = corner.x + dx * scale, z = corner.z + dz * scale }
		end
		local start, finish = approach(a), approach(b)
		link(a, start)
		local prev = start
		for k = 1, 8 do
			local t = k / 8
			local u = 1 - t
			local nextPoint = {
				x = u * u * start.x + 2 * t * u * corner.x + t * t * finish.x,
				z = u * u * start.z + 2 * t * u * corner.z + t * t * finish.z,
			}
			link(prev, nextPoint)
			prev = nextPoint
		end
		link(prev, b)
	end
	local plan = {
		seed = 2294,
		pads = pads,
		roads = roads,
		craters = {},
		biomes = {
			-- Independent rock formations beyond the seven settlements.
			cuesta(2, -380, -201, -342, 144, 159, 76),
			cuesta(3, 790, -750, 680, -410, 145, 58),
			cuesta(4, -288, 365, 32, 395, 161, 55),
			cuesta(5, -124, 574, 222, 598, 174, 62),
			cuesta(6, -256, -466, 188, -358, 182, 112),
			-- Shaft 92 follows a drowned limestone fault between two escarpments.
			cuesta(7, 244, -290, 1003, -308, 144, 158),
			cuesta(7, 184, 302, 1110, 259, 146, 139),
			-- The gorge opens into a fan of fractured foothills toward the south-east.
			cuesta(7, 1070, -331, 1370, -538, 151, 86),
			cuesta(7, 1100, 265, 1547, 433, 138, 88),
			cuesta(8, 338, 194, 484, 424, 138, 51),
			{ kind = "TarBasin", x = oil.x + 170, z = oil.z - 46, radius = 94, depth = 9 },
			{ kind = "Ravine", x = slots[7].x + 72, z = slots[7].z, bx = slots[7].x + 1152, radius = 182, depth = 55 },
		},
	}
	-- Drainage-cut earthworks. End gaps and bridges are intentional.
	local mission = slots[2]
	local cut = {
		{ 170, -205 },
		{ 167, -329 },
		{ 147, -354 },
		{ 157, -439 },
		{ 310, -445 },
		{ 336, -461 },
		{ 459, -448 },
		{ 500, -408 },
		{ 498, -282 },
		{ 514, -250 },
		{ 492, -151 },
		{ 331, -134 },
		{ 296, -151 },
		{ 206, -143 },
	}
	for i = 2, #cut do
		local a, b = cut[i - 1], cut[i]
		table.insert(
			plan.biomes,
			{
				kind = "Trench",
				x = mission.x + a[1],
				z = mission.z + a[2],
				bx = mission.x + b[1],
				bz = mission.z + b[2],
				radius = 13,
				depth = 7,
			}
		)
	end
	-- Survey coordinates are 32-stud squares, numbered west to east and north to south.
	-- Successive reaches overlap. The solver takes a union so joints do not form peaks.
	-- Split caprock north of Mile 47. Leave a winding pass up the middle.
	-- Coordinates describe fault lines in world space, independent of the tracks.
	for _, fault in
		{
			{ 3038, 55, 3266, 124, 121, 86 },
			{ 3205, 80, 3288, 108, 61, 45 },
			{ 3309, 149, 3351, 167, 74, 42 },
			{ 3429, 67, 3563, 119, 126, 103 },
			{ 3466, 27, 3510, 86, 65, 53 },
			{ 3596, 142, 3684, 88, 84, 50 },
			{ 3139, -153, 3354, -94, 143, 112 },
		}
	do
		table.insert(plan.biomes, {
			kind = "Cuesta",
			relay = true,
			x = fault[1],
			z = fault[2],
			bx = fault[3],
			bz = fault[4],
			radius = fault[5],
			depth = fault[6],
		})
	end
	local function range(kind, width, relief, points)
		for i = 3, #points, 2 do
			table.insert(plan.biomes, {
				kind = kind,
				x = (points[i - 2] - 256) * 32,
				z = (points[i - 1] - 256) * 32,
				bx = (points[i] - 256) * 32,
				bz = (points[i + 1] - 256) * 32,
				radius = width * 32,
				depth = relief,
			})
		end
	end
	local function ridge(width, height, points)
		range("Divide", width, height, points)
	end
	local function wash(width, depth, points)
		range("Arroyo", width, depth, points)
	end
	-- Palo Pinto breaks and the northern divide. Spurs open into separate traversable saddles.
	ridge(38, 158, { -8, 76, 42, 42, 98, 18, 151, 40, 192, 21, 261, 29, 306, 8 })
	ridge(19, 109, { 35, 51, 58, 86, 36, 131, 16, 148, 22, 191, 12, 224 })
	ridge(15, 101, { 60, 116, 77, 145, 94, 160, 103, 192, 82, 205 })
	ridge(17, 87, { 1, 213, 48, 221, 63, 209 })
	ridge(17, 117, { 107, 26, 120, 58, 148, 71 })
	ridge(12, 95, { 156, 138, 173, 144, 183, 151, 203, 179 })
	ridge(14, 103, { 165, 151, 183, 177, 207, 196 })
	ridge(10, 92, { 164, 230, 172, 240, 191, 245 })
	ridge(17, 125, { 220, 127, 220, 137, 250, 155, 278, 154 })
	ridge(17, 106, { 259, 156, 285, 183, 267, 209, 221, 214 })
	ridge(10, 65, { 289, 224, 292, 234, 304, 240 })
	ridge(14, 86, { 278, 56, 299, 89, 353, 104, 376, 81 })
	ridge(23, 133, { 321, -4, 347, 21, 389, 25, 418, 49, 410, 92 })
	ridge(19, 152, { 407, 93, 393, 127, 411, 171, 393, 208, 410, 224 })
	ridge(14, 82, { 365, 188, 354, 216, 368, 237 })
	ridge(28, 112, { 518, 105, 487, 145, 488, 198, 506, 223 })
	-- Southern badlands, the runway's western bluff and a fractured volcanic rim.
	ridge(32, 174, { -6, 302, 31, 339, 40, 385, 21, 417, -4, 471 })
	ridge(15, 96, { 51, 407, 96, 395, 127, 426, 170, 434, 192, 469 })
	ridge(14, 94, { 151, 400, 187, 405, 207, 439 })
	ridge(27, 138, { 116, 497, 198, 501, 242, 487, 305, 488, 341, 508 })
	ridge(12, 81, { 148, 288, 181, 303, 179, 334 })
	ridge(18, 99, { 208, 293, 224, 314, 249, 323, 240, 359 })
	ridge(17, 117, { 340, 335, 320, 354, 338, 382, 369, 393 })
	ridge(12, 94, { 394, 350, 373, 359, 383, 382 })
	ridge(29, 163, { 394, 417, 415, 440, 456, 449, 476, 485, 510, 477 })
	ridge(17, 127, { 505, 345, 493, 387, 465, 418 })
	ridge(14, 87, { 403, 293, 440, 304, 444, 342 })
	-- Secondary spurs break up the valley floors without closing the passes.
	ridge(9, 62, { 259, 303, 267, 324, 251, 353 })
	ridge(11, 85, { 196, 322, 200, 348, 219, 366 })
	ridge(14, 67, { 372, 65, 389, 86, 382, 107 })
	ridge(10, 64, { 385, 212, 372, 223, 388, 244 })
	ridge(10, 88, { 64, 54, 77, 67, 103, 63 })
	ridge(11, 78, { 25, 285, 40, 303, 60, 304 })
	ridge(11, 49, { 125, 20, 160, 13, 191, 32 })
	ridge(20, 102, { 232, 8, 267, 0, 300, 35 })
	ridge(10, 68, { 324, 465, 337, 484, 371, 492 })
	ridge(13, 77, { 415, 473, 464, 490, 473, 513 })
	ridge(10, 88, { 125, 430, 118, 454, 135, 465 })
	ridge(9, 94, { 298, 412, 312, 397, 330, 386 })
	ridge(8, 66, { 321, 447, 304, 451, 294, 462 })
	ridge(8, 72, { 269, 413, 260, 406, 249, 403 })
	ridge(6, 42, { 55, 252, 82, 246, 89, 233 })
	ridge(7, 54, { 405, 247, 392, 243, 375, 249 })
	ridge(8, 57, { 478, 279, 490, 290, 516, 297 })
	-- Dry Brazos branches and Trinity salt country. The wet fork follows the lowest channel.
	wash(13, 29, { 6, 92, 24, 108, 39, 150, 67, 172, 57, 191, 35, 209, 37, 239 })
	wash(8, 17, { 93, 182, 80, 173, 67, 172 })
	wash(8, 22, { 165, 124, 188, 121, 207, 121, 225, 152, 202, 170, 226, 192, 230, 214 })
	wash(12, 27, { 45, 349, 68, 365, 57, 391, 93, 408, 93, 437, 142, 474, 133, 515 })
	wash(9, 20, { 181, 498, 156, 460, 112, 442, 93, 437 })
	wash(12, 24, { 313, 465, 357, 448, 382, 464, 418, 483, 423, 516 })
	range("Trinity", 18, 36, { 470, -20, 455, 25, 478, 70, 448, 117, 455, 150, 436, 192, 453, 218, 434, 233 })
	-- An intermittent gravel reach links the two wet branches.
	range("Trinity", 10, 24, { 434, 233, 442, 242, 460, 245, 465, 251 })
	range("Trinity", 9, 24, { 480, 303, 477, 285, 468, 280 })
	wash(14, 12, { 465, 251, 481, 263, 468, 280 })
	wash(8, 12, { 421, 287, 448, 278, 468, 280 })
	range("Trinity", 12, 27, { 512, 84, 488, 84, 448, 117 })
	range("Trinity", 15, 32, { 480, 303, 470, 330, 446, 356, 453, 393, 412, 408, 390, 443, 363, 461, 357, 519 })
	range("Trinity", 11, 25, { 464, 534, 430, 490, 384, 482, 363, 461 })
	range("Dune", 35, 24, { 298, 28, 348, 57, 395, 60 })
	range("Dune", 25, 21, { 88, 215, 99, 229 })
	range("Dune", 24, 25, { 341, 355, 335, 371, 353, 416 })
	range("Dune", 26, 19, { 132, 502, 78, 475, 54, 448 })
	range("Dune", 23, 19, { 233, 197, 266, 180 })
	range("Playa", 28, 15, { 421, 137, 440, 184 })
	range("Playa", 23, 18, { 400, 362, 414, 390 })
	range("Playa", 24, 13, { 67, 436, 92, 463 })
	-- Impact field with offset breaches in the rims.
	for _, c in
		{
			{ 68, 184, 14, 36 },
			{ 51, 160, 5, 16 },
			{ 84, 194, 4, 15 },
			{ 259, 89, 11, 30 },
			{ 253, 103, 3, 9 },
			{ 359, 202, 12, 38 },
			{ 369, 186, 5, 12 },
			{ 156, 308, 17, 45 },
			{ 181, 317, 6, 17 },
			{ 309, 404, 8, 27 },
			{ 348, 449, 16, 41 },
			{ 473, 236, 7, 24 },
			{ 475, 379, 8, 22 },
			{ 463, 382, 3, 13 },
			{ 62, 496, 17, 42 },
			{ 304, 51, 9, 25 },
		}
	do
		table.insert(plan.craters, {
			x = (c[1] - 256) * 32,
			z = (c[2] - 256) * 32,
			radius = c[3] * 32,
			depth = c[4],
			escapeAngle1 = c[1] * 0.47 % 6 - 3,
			escapeAngle2 = c[2] * 0.2 % 6 - 3,
		})
	end
	return plan
end
