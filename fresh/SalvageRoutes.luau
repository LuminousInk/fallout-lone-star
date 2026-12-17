-- Register once. The stream owns each model and its ground probes, including
-- across tile edges. A missing model never changes the rest of the survey.
-- Offsets are studs forward and right of the road centre, then local yaw.
local spill = {
	{ "Trailer", -28, 38, 6 },
	{ "Flatbed", 8, 44, -24 },
	{ "Crates", -8, 62, 16 },
	{ "Crates", -23, 62, -39 },
	{ "Barrels", -44, 59, 14 },
	{ "Tires", 32, 38, 28 },
}
local queue = {
	{ "Jeep", -65, 36, -6 },
	{ "Jeep", -31, 38, 9 },
	{ "Trailer", 4, 36, -2 },
	{ "Flatbed", 38, 37, 4 },
	{ "Jeep", 71, 51, -43 },
	{ "Fence", 91, 37, 10 },
	{ "Fence", 96, 52, -17 },
	{ "Barrels", 90, 71, 31 },
}
local tireShop = {
	{ "Billboard", -51, 39, 154 },
	{ "Trailer", 0, 87, 87 },
	{ "Fence", -29, 79, -8 },
	{ "Fence", -33, 62, -27 },
	{ "Jeep", 6, 48, 57 },
	{ "Tires", -19, 39, 19 },
	{ "Tires", -16, 58, -23 },
	{ "Crates", 27, 72, 14 },
	{ "Barrels", 34, 55, 5 },
}
local jackknife = {
	{ "Flatbed", 18, 42, -42 },
	{ "Trailer", -10, 60, 10 },
	{ "Tires", -30, 47, 47 },
	{ "Barrels", -43, 40, 22 },
	{ "Barrels", -30, 32, -9 },
}
local tow = {
	{ "Jeep", -16, 36, 11 },
	{ "Flatbed", 19, 39, 175 },
	{ "Tires", -5, 59, 13 },
}
local fuel = {
	{ "Billboard", -34, 37, 165 },
	{ "Flatbed", -19, 66, 69 },
	{ "Barrels", 4, 75, 0 },
	{ "Barrels", 4, 59, -5 },
	{ "Barrels", 18, 67, 22 },
	{ "Jeep", 22, 39, 161 },
	{ "Fence", 37, 69, 2 },
	{ "Fence", 42, 53, 21 },
}

-- Second-pass scenes fill long gaps without moving any surveyed anchors.
local laybys = {
	{
		{ "Jeep", -16, 39, 18 },
		{ "Stop", 46, 41, 90 },
		{ "Lamp", 62, 40, 90 },
		{ "Bin", 31, 42, 15 },
		{ "BenchSeat", 1, 46, 87 },
		{ "Lamp", 8, 53, -57 },
		{ "Fence", -3, 59, 8 },
		{ "Table", 18, 46, 4 },
		{ "Chair", 21, 52, -32 },
	},
	{
		{ "Flatbed", 0, 46, -13 },
		{ "Generator", 15, 61, 24 },
		{ "Lamp", 28, 44, 90 },
		{ "Barrels", 5, 68, -7 },
		{ "Barrels", -2, 66, 35 },
		{ "Workbench", -14, 62, 83 },
		{ "Toolbox", -21, 58, 11 },
	},
	{
		{ "Trailer", 12, 57, 69 },
		{ "Crates", -12, 48, 26 },
		{ "Crates", -20, 51, -6 },
		{ "Tires", 14, 38, 32 },
		{
			"Fence",
			33,
			57,
			81,
		},
	},
	{
		{ "Jeep", 20, 56, 127 },
		{ "Jeep", -15, 44, -24 },
		{ "Tires", 7, 46, 22 },
		{ "Barrels", -6, 65, 11 },
		{ "Fence", -21, 71, -12 },
		{ "Fence", -34, 68, -12 },
	},
}
return function(place, slots, infill)
	-- Surveyed straight runs in Plan, avoiding the bends, rail crossings,
	-- marked stops and the playable approach to each compound.
	local function stretch(a, b, scenes)
		local dx, dz = b.x - a.x, b.z - a.z
		local length = math.sqrt(dx * dx + dz * dz)
		dx, dz = dx / length, dz / length
		for i, scene in scenes do
			local previous = scenes[i - 1]
			if infill and previous and scene[1] - previous[1] >= 370 then
				local d = (scene[1] + previous[1]) / 2
				local side = -previous[2]
				local yaw = math.deg(math.atan2(-dx * side, -dz * side))
				-- Weathered ledge across from the pullout. Each piece gets
				-- its own ground probe and road clearance check.
				local function stone(key, along, across, angle)
					local u, v = d + side * along, -side * across
					infill(key, a.x + dx * u - dz * v, a.z + dz * u + dx * v, yaw + angle)
				end
				stone("Shale", 0, 55, d % 67)
				stone("Rock", 12, 50, d % 109)
				stone("Rock", -11, 62, -d % 123)
				for _, item in laybys[1 + math.floor(math.abs(a.x + d * dx + 3 * (a.z + d * dz))) % #laybys] do
					local u, v = d + side * item[2], side * item[3]
					infill(item[1], a.x + dx * u - dz * v, a.z + dz * u + dx * v, yaw + item[4])
				end
			end
			local x, z = a.x + dx * scene[1], a.z + dz * scene[1]
			local side = scene[2]
			local yaw = math.deg(math.atan2(-dx * side, -dz * side))
			-- Opposite the stalled traffic, broken stretches of the old shift bus line.
			if infill then
				local function curb(name, along, across, angle)
					local u, v = side * along, -side * across
					infill(name, x + dx * u - dz * v, z + dz * u + dx * v, yaw + angle)
				end
				if scene[3] == queue or scene[3] == fuel or scene[3] == tireShop then
					curb("Stop", 0, 36, -90)
					curb("BannerLamp", -19, 32, -90)
					curb("Drift", 16, 39, 14)
					curb("TornLamp", 54, 32, -90)
					curb("ShortLamp", 109, 33, -90)
				elseif scene[3] == spill then
					curb("Drift", -9, 35, 48)
					curb("ShortLamp", 11, 33, -90)
				elseif scene[3] == tow then
					curb("TornLamp", -38, 34, -90)
					curb("Lamp", 25, 34, -90)
				end
			end
			for _, item in scene[3] do
				local along, across = item[2] * side, item[3] * side
				place(item[1], x + dx * along - dz * across, z + dz * along + dx * across, yaw + item[4])
			end
		end
	end

	-- San Saba mail road, the stranded flight line and the mine haul.
	stretch({ x = -517, z = 0 }, slots[2], {
		{ 373, -1, tow },
		{ 1230, 1, spill },
		{ 2140, -1, tireShop },
		{ 2705, 1, queue },
	})
	stretch(slots[2], { x = -3429, z = -171 }, { { 680, 1, fuel }, { 1200, -1, tow } })
	stretch({ x = -3429, z = -171 }, { x = -4050, z = 1480 }, {
		{ 946, -1, jackknife },
		{ 1442, 1, queue },
	})
	stretch(slots[2], slots[9], { { 757, 1, queue }, { 1260, -1, tow }, { 2070, 1, fuel }, { 2530, -1, spill } })
	stretch(slots[9], { x = -3223, z = -4336 }, { { 1040, -1, jackknife }, { 1490, 1, tow } })
	stretch({ x = -3223, z = -4336 }, slots[6], { { 433, 1, spill }, { 1050, -1, queue } })

	-- Route Five and the drive-in spur. Leave the wash and saddle exposed.
	stretch({ x = -820, z = -4480 }, { x = 125, z = -4400 }, { { 337, -1, tireShop } })
	local saddle = { x = 1200, z = -3700 }
	stretch(saddle, { x = 2798, z = -3248 }, { { 979, 1, queue }, { 1342, -1, tow } })
	stretch(saddle, { x = 1890, z = -1024 }, { { 583, -1, fuel }, { 1451, 1, spill }, { 2090, -1, tow } })
	stretch({ x = 1890, z = -1024 }, { x = 2112, z = -304 }, { { 386, 1, jackknife } })

	-- Distribution backlog, refinery service traffic and the two Strawn exits.
	stretch({ x = 5309, z = 338 }, { x = 3820, z = 320 }, { { 458, -1, queue }, { 854, 1, tow } })
	stretch({ x = 3620, z = 535 }, { x = 1850, z = 626 }, { { 517, -1, spill }, { 1220, -1, tireShop } })
	stretch({ x = 514, z = 0 }, slots[8], { { 860, -1, tow } })
	stretch({ x = 0, z = 386 }, slots[8], { { 832, 1, jackknife }, { 1223, -1, queue } })
	stretch(slots[8], { x = 3000, z = 1257 }, { { 710, 1, fuel } })

	-- The two southern evacuation routes converge outside the crater.
	stretch(slots[8], slots[7], {
		{ 745, 1, tow },
		{ 1630, -1, spill },
		{ 2498, 1, jackknife },
		{ 3150, -1, queue },
	})
	stretch({ x = -4190, z = 3560 }, slots[7], {
		{ 535, -1, fuel },
		{ 1170, 1, tow },
		{ 1930, 1, queue },
		{ 2540, -1, jackknife },
		{ 3525, 1, tireShop },
		{ 3890, -1, spill },
		{ 4420, 1, queue },
	})

	-- Each long hull fits the tile under its centre. Leave both lines free.
	-- At the San Saba crossing the engine ran down the bank, splitting the
	-- consist. A recovery crew got as far as unloading the first carriage.
	place("Passenger", -3536, 432, -58)
	place("Steam", -3376, 456, -87)
	place("BenchSeat", -3492, 462, -61)
	place("BenchSeat", -3477, 471, 8)
	place("Crates", -3461, 450, 21)
	place("Crates", -3447, 444, -17)
	place("Flatbed", -3428, 482, 103)
	place("Barrels", -3454, 481, -6)

	-- Two westbound coaches stripped for a makeshift waiting room.
	place("Passenger", -2744, 336, 85)
	place("Passenger", -2608, 328, 69)
	place("BenchSeat", -2693, 328, 176)
	place("BenchSeat", -2678, 327, 171)
	place("BenchSeat", -2664, 344, -12)
	place("Barrels", -2689, 349, 31)
	place("Fence", -2689, 308, 174)
	place("Fence", -2673, 306, 167)
	place("Jeep", -2658, 283, -37)

	-- East of Strawn the lead engine slewed away from the coach. Salvagers
	-- abandoned a low trailer in the gap and took the truck.
	place("Steam", 2224, 312, 96)
	place("Passenger", 2368, 304, 74)
	place("Trailer", 2281, 288, 136)
	place("Tires", 2304, 295, -14)
	place("BenchSeat", 2315, 321, 82)
	place("Crates", 2299, 331, 27)
	place("Crates", 2285, 338, -21)

	-- Last water stop beyond Wattz. The locomotive is visible from the
	-- eastbound cab before the faded service sign comes into view.
	place("Steam", 6224, 464, -101)
	place("Billboard", 6281, 481, 78)
	place("Barrels", 6267, 496, 37)
	place("Barrels", 6285, 501, 16)
	place("Flatbed", 6318, 483, -65)
	place("Tires", 6344, 475, -8)
end
