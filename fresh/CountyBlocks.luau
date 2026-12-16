-- Former road-front businesses. The positive Z facade faces the shoulder.
local blocks = {}
blocks.types = { Walkup = true, Warehouse = true, LeanTo = true, Lookout = true, Shelving = true }
local row = {
	{ "Walkup", -31, 120, 0 },
	{ "Walkup", 23, 125, -3 },
	{ "LeanTo", 68, 109, 17 },
	{ "Shelving", -41, 83, 4 },
	{ "Bench", 17, 89, -4 },
	{ "Lamp", -7, 77, 84 },
	{ "Mail", 5, 74, 8 },
	{ "NewsRack", 11, 74, 12 },
	{ "Hydrant", -19, 72, -8 },
	{ "Sedan", -33, 59, 77 },
	{ "Van", 35, 68, 97 },
	{ "Litter", 24, 79, 32 },
	{ "Toolbox", -34, 78, 11 },
	{ "Fence", 59, 82, 16 },
	{ "Tire", 72, 86, 46 },
	{ "Bin", -64, 120, 87 },
	{ "Couch", -72, 99, 63 },
	{ "Masonry", 96, 123, 23 },
}
local works = {
	{ "Warehouse", 0, 130, 0 },
	{ "Lookout", -53, 97, -6 },
	{ "LeanTo", 52, 115, 76 },
	{ "ViceBench", 38, 98, 9 },
	{ "Cargo", 12, 83, -11 },
	{ "Cargo", 24, 81, 6 },
	{ "Flatbed", -25, 78, 81 },
	{ "Generator", 51, 81, 7 },
	{ "Toolbox", 41, 83, 9 },
	{ "Barrels", -41, 121, 12 },
	{ "Tire", -38, 99, -13 },
	{ "Drum", -50, 123, 12 },
	{ "Fence", 65, 75, 80 },
	{ "Fence", 67, 85, 79 },
	{ "Litter", 0, 69, 34 },
	{ "Wreck", -65, 69, -6 },
	{ "AirUnit", 47, 142, 14 },
	{ "Crates", -43, 137, 0 },
}
local salvage = {
	{ "Lookout", 17, 95, 14 },
	{ "LeanTo", -18, 114, 2 },
	{ "PatchHut", 50, 109, 91 },
	{ "Shelving", -35, 103, 20 },
	{ "Wreck", 2, 75, 7 },
	{ "Hulk", -45, 77, 12 },
	{ "Tires", -25, 79, -11 },
	{ "Tire", 10, 63, 4 },
	{ "Crate", 27, 77, 22 },
	{ "Crates", -5, 97, 6 },
	{ "Tire", 41, 84, -7 },
	{ "Boiler", -65, 117, 28 },
	{ "Fence", 30, 121, -6 },
	{ "Fence", 18, 120, 7 },
	{ "Tin", 7, 116, 73 },
	{ "Stripped", 54, 65, -17 },
	{ "Workbench", -29, 94, 7 },
	{ "Lamp", -8, 60, 60 },
}
function blocks.survey(roads, place)
	local long = 0
	for _, r in roads do
		local x, z = r.bx - r.ax, r.bz - r.az
		local len = math.sqrt(x * x + z * z)
		if len < 1210 then
			continue
		end
		x, z = x / len, z / len
		long += 1
		local side = if long % 2 == 0 then -1 else 1
		local count = math.max(1, math.floor(len / 1250))
		for n = 1, count do
			local d = len * (n - 0.5) / count
			local cx, cz = r.ax + x * d, r.az + z * d
			local scene = if cz > 3600 or cx > 4600 then row elseif (long + n) % 3 == 0 then salvage else works
			local yaw = math.deg(math.atan2(z * side, -x * side))
			local alternatives = {}
			for _, p in scene do
				local u, v = p[2] * side, p[3] * side
				local px, pz = cx + x * u - z * v, cz + z * u + x * v
				if p[1] == "Walkup" or p[1] == "Warehouse" then
					-- Keep the facade on the same side of the highway. Reserve
					-- one deeper lot in case the first foundation fails.
					local id = string.format("block/%d/%d/%d", long, n, p[2])
					local placed = place(p[1], px, pz, yaw + p[4], id)
					table.insert(
						alternatives,
						{ name = p[1], x = px, z = pz, heading = yaw + p[4], id = id, needed = if placed then 1 else 2 }
					)
				else
					place(p[1], px, pz, yaw + p[4])
				end
			end
			-- Shelves, outbuildings and the street get first choice before
			-- reserving fallback lots. The second row leaves the curb intact.
			for _, lot in alternatives do
				for _, offset in { { -78, 0 }, { 78, 0 }, { 0, 86 }, { -78, 86 }, { 78, 86 }, { -145, 0 }, { 145, 0 } } do
					local du, dv = offset[1] * side, offset[2] * side
					if place(lot.name, lot.x + x * du - z * dv, lot.z + z * du + x * dv, lot.heading, lot.id) then
						lot.needed -= 1
						if lot.needed == 0 then
							break
						end
					end
				end
			end
			side = -side
		end
	end
end
return blocks
