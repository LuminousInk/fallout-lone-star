local rb = require("@lune/roblox")
local bible = require("@lune/luau").load(
	require("@lune/fs").readFile("src/shared/WorldBibleCatalog.luau"),
	{ environment = table.clone(rb) }
)()
local slots = require("../fresh/Slots")(bible)
local cfg = require("../fresh/Plan")(slots)
local noise = require("../strawn-world/WastelandNoise")
local tiles = {}
local count = 0
local function sample(x, z)
	local a, b = math.floor(x / 128) * 128, math.floor(z / 128) * 128
	local key = a * 32768 + b
	local tile = tiles[key]
	if not tile then
		if count == 12 then
			table.clear(tiles)
			count = 0
		end
		tile = noise.SampleChunkGrid(a, b, 32, 4, cfg.seed, cfg.craters, cfg.roads, {}, cfg.biomes)
		tiles[key] = tile
		count += 1
	end
	local w = tile.cols
	local i = (math.floor((x - a) / 4) + 1) * w + math.floor((z - b) / 4) + 2
	local h = tile.heights
	local dx, dz = h[i + w] - h[i - w], h[i + 1] - h[i - 1]
	return math.sqrt(dx * dx + dz * dz) / 8, tile.riverMask[i] == 2
end
local webb = slots[4]
local peak = 0
for dx = -1374, 40, 4 do
	for offset = -32, 32, 4 do
		local slope, water = sample(webb.x + dx, webb.z - 130 + offset)
		assert(not water, "runway flooded")
		peak = math.max(peak, slope)
	end
end
print("Runway peak terrain slope", peak)
assert(peak < 0.18, "runway crosses a steep slope")
