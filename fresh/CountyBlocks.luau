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
	{ "Meter", 5, 74, 8 },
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
-- Short bends near the airfield, distribution center and refinery.
-- Use a single storefront or loading door with a shallow forecourt.
local corner = {
	{ "Walkup", 0, 94, 0 },
	{ "Walkup", -67, 101, 4 },
	{ "LeanTo", 58, 103, -12 },
	{ "Fence", 47, 65, -7 },
	{ "Fence", 59, 64, -2 },
	{ "Van", -69, 47, 64 },
	{ "Crates", -53, 59, -5 },
	{ "AirUnit", -41, 106, 90 },
	{ "Stop", -34, 62, 0 },
	{ "Bench", -34, 56, 0 },
	{ "Meter", -25, 55, 11 },
	{ "NewsRack", -20, 54, -7 },
	{ "Lamp", 27, 57, 90 },
	{ "Husk", 19, 40, 79 },
	{ "Hydrant", -10, 46, 6 },
	{ "Masonry", 44, 81, 26 },
	{ "Bin", 34, 98, -5 },
	{ "Litter", 8, 51, 10 },
}
local freightDoor = {
	{ "Warehouse", 0, 104, 0 },
	{ "LeanTo", -53, 93, 22 },
	{ "Lookout", 56, 112, -18 },
	{ "HeaderTank", 62, 72, -6 },
	{ "Drum", 52, 63, 12 },
	{ "Workbench", -53, 69, 14 },
	{ "Flatbed", -20, 53, 85 },
	{ "Cargo", 18, 62, -3 },
	{ "Toolbox", 27, 64, 19 },
	{ "Fence", 40, 77, 84 },
	{ "Fence", 41, 88, 91 },
	{ "Lamp", -40, 55, 79 },
	{ "Barrels", -37, 85, 18 },
	{ "Generator", 32, 100, 16 },
	{ "Tires", -31, 70, 18 },
	{ "Tire", -25, 67, -4 },
}
local function frontage(place, scene, route, n, cx, cz, x, z, side)
	local yaw = math.deg(math.atan2(z * side, -x * side))
	local alternatives = {}
	local deferred = {}
	for _, p in scene do
		local u, v = p[2] * side, p[3] * side
		local px, pz = cx + x * u - z * v, cz + z * u + x * v
		if p[1] == "Walkup" or p[1] == "Warehouse" then
			-- Keep the facade on the same side of the highway. Reserve
			-- one deeper lot in case the first foundation fails.
			local id = string.format("block/%d/%d/%d", route, n, p[2])
			local placed = place(p[1], px, pz, yaw + p[4], id)
			table.insert(alternatives, {
				name = p[1],
				x = px,
				z = pz,
				heading = yaw + p[4],
				id = id,
				needed = (if route < 0 then 3 else 2) - (if placed then 1 else 0),
			})
		elseif route < 0 and p[3] >= 68 then
			-- Deep outbuildings can consume the only viable warehouse lot.
			table.insert(deferred, { p[1], px, pz, yaw + p[4] })
		else
			place(p[1], px, pz, yaw + p[4])
		end
	end
	-- The second row leaves the curb intact.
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
	for _, item in deferred do
		place(item[1], item[2], item[3], item[4])
	end
end

-- Side businesses and wrecks on the return lane. Keep the inner 32
-- studs clear even on narrow roads. The caller checks the full footprint.
local opposite = {
	{
		{ "PatchHut", -32, 85, -7 },
		{ "LeanTo", -8, 83, 9 },
		{ "Workbench", -14, 63, 4 },
		{ "Tires", -26, 59, -13 },
		{ "Hulk", 11, 57, 28 },
		{ "Tire", 23, 53, 37 },
		{ "Generator", -44, 66, 94 },
		{ "Toolbox", -6, 59, 7 },
		{ "Fence", 26, 72, 66 },
		{ "Fence", 31, 84, 68 },
		{ "Van", -58, 49, 68 },
		{ "Lamp", -36, 41, 86 },
		{ "Litter", -12, 39, 40 },
	},
	{
		{ "Bus", 10, 54, 12 },
		{ "Stop", -37, 44, 82 },
		{ "Bench", -35, 37, 88 },
		{ "Meter", -44, 40, 85 },
		{ "NewsRack", -50, 41, 64 },
		{ "Husk", 53, 45, 81 },
		{ "Litter", -19, 40, 13 },
		{ "Masonry", -43, 75, 9 },
		{ "Couch", -23, 79, 27 },
		{ "Bin", 2, 85, -9 },
		{ "Shed", 25, 91, -10 },
		{ "Crate", 39, 77, 16 },
		{ "Lamp", 44, 62, 71 },
	},
	{
		{ "Lookout", 29, 96, 6 },
		{ "Shed", -17, 86, 4 },
		{ "Flatbed", 14, 56, 71 },
		{ "Cargo", -14, 56, -13 },
		{ "Cargo", -22, 59, 8 },
		{ "Drum", 23, 77, 28 },
		{ "Drum", 18, 76, 11 },
		{ "HeaderTank", -46, 84, 91 },
		{ "Valve", -49, 71, 21 },
		{ "Fence", 39, 52, 80 },
		{ "Fence", 41, 66, 82 },
		{ "StreetBarrel", 38, 39, 2 },
		{ "Stripped", -54, 49, -19 },
	},
}
function blocks.survey(roads, place, infill)
	local function across(cx, cz, x, z, side)
		if not infill then
			return
		end
		local seed = math.floor(math.abs(cx * 3 + cz * 7))
		local scene = opposite[1 + seed % #opposite]
		local shift = seed % 111 - 55
		local yaw = math.deg(math.atan2(-z * side, x * side))
		for _, p in scene do
			local u, v = shift - side * p[2], -side * p[3]
			infill(p[1], cx + x * u - z * v, cz + z * u + x * v, yaw + p[4])
		end
	end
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
			frontage(place, scene, long, n, cx, cz, x, z, side)
			across(cx, cz, x, z, side)
			side = -side
		end
	end
	-- Reserve the established long-road lots first. Negative route keys
	-- keep the short-road fallback groups independent.
	for index, r in roads do
		local x, z = r.bx - r.ax, r.bz - r.az
		local len = math.sqrt(x * x + z * z)
		if len >= 690 and len < 1210 then
			local cx, cz = (r.ax + r.bx) / 2, (r.az + r.bz) / 2
			local scene = if cx < -3000 or cz < -3000 or cx > 3000 and cx < 5000 then freightDoor else corner
			local side = if index % 2 == 0 then 1 else -1
			-- Face the clear shoulder at Wattz and the oil road.
			if cx > 3500 and cx < 3800 and cz > 800 and cz < 950 then
				-- Keep the depot west of the overhead pipe rack. The door
				-- faces back toward the oil road from the surveyed shelf.
				side = -side
				cx, cz = 3540 + z / len * 104 * side, 750 - x / len * 104 * side
			elseif cx > 5300 and math.abs(cz) < 100 then
				side = -side
			end
			across((r.ax + r.bx) / 2, (r.az + r.bz) / 2, x / len, z / len, side)
			frontage(place, scene, -index, 1, cx, cz, x / len, z / len, side)
		end
	end
end
return blocks
