-- Outbound road controls are the same bends used in Plan. Each bay has
-- alternative parking positions, but only one vehicle may enter service.
local approaches = {
	{ 2, -3429, -171, 385, "Pickup" },
	{ 3, 5309, 338, 392, "Pickup" },
	{ 4, -4104, 2360, 425, "Buggy" },
	{ 6, -3110, -4415, 405, "Pickup" },
	{ 7, -4190, 3560, 535, "Buggy" },
	{ 8, 720, 5580, 375, "Buggy" },
	{ 9, -3359, -4362, 435, "Buggy" },
}
return function(slots, park, dress)
	for _, a in approaches do
		local site = slots[a[1]]
		local dx, dz = a[2] - site.x, a[3] - site.z
		local length = math.sqrt(dx * dx + dz * dz)
		dx, dz = dx / length, dz / length
		local yaw = math.deg(math.atan2(-dx, -dz))
		local count = 0
		local function point(along, across)
			return site.x + along * dx - across * dz, site.z + along * dz + across * dx
		end
		for _, advance in { 0, 34, -36, 72, 108, -80, 140, 176 } do
			for _, side in { 1, -1 } do
				local d = a[4] + advance
				local x, z = point(d, side * 32)
				-- Nose out towards the lane. Keep all furnishings behind
				-- the shoulder, leaving room for a full turn and both doors.
				if park(a[5], x, z, yaw + side * 19, site.key) then
					count += 1
					if count == 1 then
						local function prop(name, forward, across, angle)
							local u, v = point(d + forward, side * across)
							dress(name, u, v, yaw + angle * side)
						end
						prop("Lamp", -17, 46, 90)
						prop("Workbench", 0, 56, 90)
						prop("Toolbox", -9, 55, 75)
						prop("Tire", 10, 51, 19)
						prop("Fence", -20, 58, 90)
						if a[5] == "Pickup" then
							prop("Cargo", 15, 63, 81)
							prop("Crate", 21, 58, 11)
							prop("Generator", -16, 68, 7)
						else
							prop("Couch", 6, 69, -41)
							prop("Drum", -6, 68, 13)
							prop("Tires", 23, 49, 32)
						end
					end
				end
				if count == 4 then
					break
				end
			end
			if count == 4 then
				break
			end
		end
	end
end
