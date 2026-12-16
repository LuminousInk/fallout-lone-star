-- Run from rebuild with lune run tests/relay-rim
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local bible =
	require("@lune/luau").load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
local slots = require("../fresh/Slots")(bible)
local cfg = require("../fresh/Plan")(slots)
local noise = require("../strawn-world/WastelandNoise")
local mainline = require("../fresh/Mainline")
local baseline = {}
for _, biome in cfg.biomes do
	if not biome.relay then
		table.insert(baseline, biome)
	end
end
assert(#baseline < #cfg.biomes, "Missing relay biomes")

local function rise(x, z)
	local function height(biomes)
		return noise.SampleColumn(x, z, cfg.seed, cfg.craters, cfg.roads, {}, biomes).height
	end
	return height(cfg.biomes) - height(baseline)
end

local function unchanged(x, z)
	local delta = rise(x, z)
	assert(delta == 0, string.format("Mile 47 surface shifted by %.6f at %.2f, %.2f", delta, x, z))
end

for x = 3336, 3448, 4 do
	for z = 261, 327, 2 do
		unchanged(x, z)
	end
end

-- Include both interpolation endpoints used by the offline track builder.
local function rail(x, z)
	local base = math.floor(z / 16) * 16
	unchanged(x, base)
	unchanged(x, z)
	unchanged(x, base + 16)
end
for x = 2896, 3792, 16 do
	rail(x, mainline(x))
	rail(x, mainline(x) - 21)
end
local checkedSpur = false
for _, spur in require("../fresh/Spurs")(slots, mainline) do
	for _, pt in spur.points do
		if pt[1] >= 2896 and pt[1] <= 3792 then
			rail(pt[1], pt[2])
			checkedSpur = true
		end
	end
end
assert(checkedSpur, "Missing refinery spur")

local peak = -math.huge
for x = 3200, 3600, 4 do
	for z = -40, 210, 4 do
		peak = math.max(peak, rise(x, z))
	end
end
assert(peak >= 40, "Northern escarpment too low: " .. peak)
print(string.format("PASS Mile 47 station and rails unchanged, northern rise %.1f studs", peak))
