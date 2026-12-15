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
	local bends = { [2] = { x = -3429, z = -171 }, [4] = { x = -3223, z = -4336 }, [8] = { x = 3654, z = 1170 } }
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
	return {
		seed = 2294,
		pads = pads,
		roads = roads,
		craters = {},
		biomes = {
			-- Independent rock formations beyond the seven settlements.
			cuesta(2, -380, -201, -342, 144, 159, 76),
			cuesta(3, 410, -290, 326, 91, 145, 58),
			cuesta(4, -288, 365, 32, 395, 161, 55),
			cuesta(5, -124, 374, 222, 398, 174, 62),
			cuesta(6, -256, -466, 188, -358, 182, 112),
			cuesta(7, 44, 348, 401, 436, 172, 110),
			-- Broken far rim behind the northern waterworks. Both spurs stand beyond the last foundations.
			cuesta(7, 294, -554, 554, -532, 107, 122),
			cuesta(7, 648, -462, 678, 173, 126, 156),
			cuesta(8, 338, 194, 484, 424, 138, 51),
			{ kind = "TarBasin", x = oil.x + 170, z = oil.z - 46, radius = 94, depth = 9 },
			{ kind = "KarstSinkhole", x = slots[7].x + 180, z = slots[7].z, radius = 106, depth = 32 },
		},
	}
end
