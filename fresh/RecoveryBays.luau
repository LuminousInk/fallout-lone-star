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
							local unique = name == "PatchHut" or name == "Cookfire"
							dress(name, u, v, yaw + angle * side, if unique then site.key .. "/" .. name else nil)
						end
						-- The open side of the shack faces the road. Leave space around
						-- the entrance for the player, and keep the parking strip clear.
						local face = if side == 1 then 0 else 180
						if a[1] == 4 or a[1] == 6 or a[1] == 9 then
							prop("PatchHut", -23, 88, face)
							prop("ViceBench", -40, 76, face + 12)
							prop("HeaderTank", -44, 98, -8)
							prop("Crates", -12, 67, 27)
							prop("Tin", -10, 102, 37)
							prop("Fence", -27, 106, 10)
							prop("Fence", -37, 104, 16)
							prop("Stripped", -57, 60, 75)
						elseif a[1] == 3 or a[1] == 8 then
							prop("ViceBench", 26, 86, face + 8)
							prop("Trailer", -37, 86, 92)
							prop("Wreck", -49, 54, -36)
							prop("Tire", -31, 50, 15)
							prop("Cargo", -18, 85, -16)
							prop("AirUnit", 8, 101, 36)
							prop("Tin", 19, 104, 53)
						else
							prop("PatchHut", 32, 95, face + 13)
							prop("Stop", -29, 88, 90)
							prop("Bench", -26, 75, 92)
							prop("Meter", -45, 73, 91)
							prop("Van", -56, 49, 46)
							prop("Locker", 9, 87, 14)
						end
						prop("Cookfire", 0, 84, face - 14)
						prop("Chair", -8, 81, 83)
						prop("Chair", 8, 79, -69)
						prop("Drum", 4, 95, 71)
						prop("Litter", -9, 94, -18)
						prop("Lamp", -17, 46, 90)
						prop("Workbench", 0, 56, 90)
						prop("Toolbox", -9, 55, 75)
						prop("Tire", 10, 51, 19)
						prop("Fence", -20, 58, 90)
						-- Use one kitchen per site. These rear positions avoid existing
						-- district footprints, and still leave the drive lane clear.
						prop("Cookfire", 40, 72, face + 17)
						prop("Cookfire", -31, 120, face)
						prop("Cookfire", 23, 124, face - 25)
						if a[1] ~= 3 and a[1] ~= 8 then
							prop("PatchHut", -64, 99, face + 7)
							prop("PatchHut", 58, 104, face - 7)
							prop("PatchHut", 0, 137, face)
						end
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
