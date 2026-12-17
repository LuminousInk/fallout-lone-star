-- Break up the long drives with distinct silhouettes. Keep quiet intervals
-- between groups, and leave the last approach to each town to its survey.
local scenes = {
	{
		{ "Bus", 0, 45, 9 },
		{ "Stop", -37, 39, 90 },
		{ "Bench", -37, 33, 90 },
		{ "NewsRack", -52, 36, 64 },
		{ "Meter", -57, 37, 92 },
		{ "Litter", -18, 32, 23 },
		{ "Husk", 38, 42, -16 },
		{ "Tire", 29, 58, 5 },
		{ "Lamp", -46, 46, 92 },
		{ "Bin", -30, 43, 15 },
		{ "Crates", 50, 57, -26 },
	},
	{
		{ "Stripped", -19, 32, -8 },
		{ "Hulk", 7, 37, 14 },
		{ "Wreck", 30, 41, 61 },
		{ "Tire", -5, 52, 29 },
		{ "Tin", 17, 57, -38 },
		{ "StreetBarrel", 21, 54, 16 },
		{ "Litter", 4, 25, 71 },
		{ "Tires", -14, 54, 11 },
		{ "Toolbox", -4, 43, 19 },
		{ "Fence", 31, 58, 4 },
	},
	{
		{ "Boiler", 0, 65, 12 },
		{ "HeaderTank", -21, 57, 4 },
		{ "Cistern", 19, 56, 13 },
		{ "Van", 28, 35, 17 },
		{ "Valve", 12, 41, -8 },
		{ "Drum", 3, 42, 3 },
		{ "Drum", -2, 43, 6 },
		{ "Crate", -24, 40, 17 },
		{ "Generator", -31, 53, 18 },
		{ "Fence", -10, 74, 6 },
		{ "Toolbox", 19, 33, 29 },
	},
	{
		{ "Husk", -6, 37, 12 },
		{ "Sedan", 23, 30, -6 },
		{ "StreetSignal", -21, 27, 90 },
		{ "Hydrant", -11, 23, 86 },
		{ "NewsRack", -29, 30, 59 },
		{ "Masonry", -42, 56, 18 },
		{ "Litter", -23, 43, 13 },
		{ "Lamp", 40, 36, 85 },
		{ "Bench", -29, 48, 88 },
		{ "Meter", -36, 36, 71 },
	},
	{
		{ "Shed", 0, 58, 7 },
		{ "Oxide", -22, 40, -22 },
		{ "Husk", 19, 39, 8 },
		{ "Couch", -19, 60, 36 },
		{ "Tire", -11, 28, 48 },
		{ "Bin", 17, 63, 11 },
		{ "Tin", 29, 65, -11 },
		{ "Crate", 2, 39, 2 },
		{ "Workbench", 17, 54, 5 },
		{ "Toolbox", 10, 51, 25 },
		{ "Fence", -31, 62, 75 },
	},
	{
		{ "Van", 0, 32, 179 },
		{ "AirUnit", 16, 49, 28 },
		{ "AirUnit", 30, 54, 7 },
		{ "Crate", 16, 36, 56 },
		{ "Crate", 23, 39, -7 },
		{ "Litter", -12, 46, 34 },
		{ "Drum", -4, 48, 1 },
		{ "Cargo", -18, 58, 24 },
		{ "Tires", 8, 54, 12 },
		{ "Fence", 29, 65, -4 },
	},
}
local freight = {
	{
		{ "Passenger", 0, 86, 8 },
		{ "BenchSeat", -17, 67, 31 },
		{ "Couch", 10, 64, -2 },
		{ "Litter", -1, 72, 22 },
		{ "Van", 49, 66, 18 },
		{ "Tire", 37, 54, 4 },
		{ "Lamp", -28, 64, 92 },
		{ "Toolbox", 53, 53, 1 },
		{ "Tires", 64, 65, 27 },
	},
	{
		{ "HeaderTank", 0, 49, 0 },
		{ "Cistern", 13, 50, -7 },
		{ "Boiler", 40, 70, 12 },
		{ "Drum", 21, 37, 9 },
		{ "Drum", 26, 35, 8 },
		{ "Tin", -11, 54, 85 },
		{ "Van", -30, 48, 78 },
		{ "Valve", 8, 36, -6 },
		{ "Toolbox", -14, 39, 6 },
	},
	{
		{ "Masonry", 5, 61, 8 },
		{ "Cargo", 32, 62, 27 },
		{ "Cargo", 39, 59, 12 },
		{ "Hulk", -27, 59, 26 },
		{ "Crate", -13, 47, 28 },
		{ "Tin", -20, 41, 32 },
		{ "Lamp", 18, 48, 86 },
		{ "Flatbed", 58, 59, 82 },
		{ "Tires", -37, 42, 12 },
	},
}
return function(place, roads, rail)
	-- San Saba recovery camp. Leave an open drive from the service bay
	-- to the crossing, with the loading face on the locomotive side.
	for _, v in
		{
			{ "Buggy", -3469, 491, -53 },
			{ "Shed", -3430, 530, -14 },
			{ "Bench", -3441, 510, -14 },
			{ "Toolbox", -3449, 513, 37 },
			{ "Tire", -3453, 525, 41 },
			{ "Drum", -3414, 522, 8 },
			{ "Crate", -3413, 531, -17 },
			{ "Cistern", -3413, 543, 24 },
			{ "Litter", -3431, 506, 25 },
			{ "Workbench", -3385, 488, 172 },
			{ "Toolbox", -3379, 486, 16 },
			{ "AirUnit", -3406, 508, 8 },
			{ "HeaderTank", -3368, 506, -6 },
			{ "Valve", -3365, 499, 13 },
			{ "Fence", -3372, 520, -11 },
			{ "Fence", -3381, 519, 0 },
			{ "Tire", -3371, 489, 17 },
			{ "Litter", -3394, 484, 28 },
			{ "Stripped", -3357, 486, 55 },
			{ "Tin", -3353, 499, -6 },
			{ "Lamp", -3411, 491, 73 },
			{ "Cargo", -3405, 481, 18 },
			{ "Drum", -3401, 495, 11 },
			{ "Drum", -3406, 493, -4 },
			{ "Bench", -3468, 462, 7 },
			{ "Couch", -3485, 479, 65 },
			{ "Wreck", -3499, 498, 13 },
			-- Scrap sorting beside the wreck, outside the buggy approach.
			{ "Tires", -3513, 504, 27 },
			{ "Workbench", -3516, 493, -12 },
			{ "Toolbox", -3511, 488, 25 },
			{ "Lamp", -3518, 508, 174 },
			{ "Fence", -3523, 501, 79 },
			{ "Fence", -3525, 491, 81 },
			{ "Bin", -3503, 479, -12 },
			{ "Masonry", -3324, 480, 17 },
			{ "Hulk", -3317, 450, 61 },
			{ "Cistern", -3347, 454, 16 },
			{ "Crate", -3353, 465, 9 },
		}
	do
		place(v[1], v[2], v[3], v[4])
	end
	local function compose(x, z, dx, dz, side, scene)
		local yaw = math.deg(math.atan2(-dx * side, -dz * side))
		for _, p in scene do
			place(p[1], x + side * (dx * p[2] - dz * p[3]), z + side * (dz * p[2] + dx * p[3]), yaw + p[4])
		end
	end
	for _, r in roads do
		local dx, dz = r.bx - r.ax, r.bz - r.az
		local length = math.sqrt(dx * dx + dz * dz)
		if length < 460 then
			continue
		end
		dx, dz = dx / length, dz / length
		local rng = Random.new(math.floor(r.ax * 37 + r.bz * 83))
		local d = rng:NextInteger(183, 290)
		local previous = 0
		while d < length - 160 do
			local choice = rng:NextInteger(1, #scenes)
			if choice == previous then
				choice = choice % #scenes + 1
			end
			compose(r.ax + d * dx, r.az + d * dz, dx, dz, if rng:NextNumber() < 0.5 then -1 else 1, scenes[choice])
			previous = choice
			d += rng:NextInteger(230, 430)
		end
	end
	for i, x in
		{ -7100, -6480, -5870, -4820, -4280, -2160, -1380, -795, 875, 1570, 2300, 3010, 4250, 4860, 5710, 6830, 7420 }
	do
		local slope = (rail(x + 32) - rail(x - 32)) / 64
		local dx = 1 / math.sqrt(1 + slope * slope)
		compose(x, rail(x), dx, slope * dx, if i % 2 == 0 then 1 else -1, freight[1 + (i - 1) % #freight])
	end
end
