-- Fallen decks alternate with surviving ramps along the two approaches to Last Exit.
local groups = {
	{ { "Cap", -79, 0, 0 }, { "Slab", -14, 3, 8 }, { "Spall", 32, -3, -16 }, { "Ruin", 86, 0, 180 } },
	{ { "Bend", -65, 0, 0 }, { "Spall", 10, -4, 23 }, { "Ramp", 86, 0, 180 } },
	{ { "Fork", -51, 0, 180 }, { "Slab", 45, 5, -9 }, { "Cap", 111, 0, 180 } },
}
return function(add, roads)
	local placed = 0
	for _, r in roads do
		local x, z = r.bx - r.ax, r.bz - r.az
		local length = math.sqrt(x * x + z * z)
		if length < 720 or r.az < 0 or r.az > 1440 or r.bz > 1440 or r.bz < 0 or r.ax < 0 then
			continue
		end
		x, z = x / length, z / length
		local yaw = math.deg(math.atan2(-z, x))
		local seed = math.floor(r.ax + 3 * r.az)
		for d = 345, length - 250, 485 do
			seed += 1
			local side = if seed % 2 == 0 then 1 else -1
			for _, p in groups[1 + seed % #groups] do
				local along, offset = d + p[2], side * (93 + p[3])
				if
					add(
						"Interstate" .. p[1],
						r.ax + x * along - z * offset,
						r.az + z * along + x * offset,
						yaw + p[4],
						true
					)
				then
					placed += 1
				end
			end
		end
	end
	return placed
end
