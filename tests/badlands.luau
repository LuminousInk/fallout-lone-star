-- Relief as seen from five travel corridors. Roads only change the surface mask.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local load = require("@lune/luau").load
local bible = load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
local cfg = require("../fresh/Plan")(require("../fresh/Slots")(bible))
local noise = require("../strawn-world/WastelandNoise")
assert(#cfg.pads == 0, "unexpected terrain pad")
local function height(x, z)
	local top = noise.SampleColumn(x, z, cfg.seed, cfg.craters, cfg.roads, cfg.pads, cfg.biomes)
	local bare = noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes)
	assert(top.height == bare.height and top.padMask == 0, "road changed elevation")
	return top.height
end
for _, transect in
	{
		{ "Junction", 1060, -3820, 1060, -4170 },
		{ "Bus", 1982, -3410, 1982, -3820 },
		{ "Caliche", 1240, 3400, 1790, 3280 },
		{ "Perdido south", 3710, 1420, 3710, 1900 },
		{ "West bank", -3420, -1800, -4240, -1650 },
	}
do
	local low, high = math.huge, -math.huge
	for i = 0, 48 do
		local u = i / 48
		local h = height(transect[2] + (transect[4] - transect[2]) * u, transect[3] + (transect[5] - transect[3]) * u)
		low, high = math.min(low, h), math.max(high, h)
	end
	print(transect[1], math.round(high - low), "studs of relief")
	assert(high - low >= 45, "flat approach at " .. transect[1])
end
print("PASS exposed ridges, road-independent elevation and no pads")
