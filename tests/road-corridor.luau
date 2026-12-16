-- Headless check of the 52 county segments only, excluding district paths and props.
-- Sample the actual voxel-centre slope used by TerrainBuilder across five tracks.
local rb = require("@lune/roblox")
local bible = require("@lune/luau").load(
	require("@lune/fs").readFile("src/shared/WorldBibleCatalog.luau"),
	{ environment = table.clone(rb) }
)()
local cfg = require("../fresh/Plan")(require("../fresh/Slots")(bible))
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
local worst = { center = 0, shoulder = 0 }
local where = {}
local wet, steep, blocked, sections = 0, 0, 0, 0
assert(#cfg.roads == 52, "Review road list after county layout change")
for id, r in cfg.roads do
	local dx, dz = r.bx - r.ax, r.bz - r.az
	local length = math.sqrt(dx * dx + dz * dz)
	local n = math.ceil(length / 4)
	local flagged = false
	for step = 0, n do
		local unsafe = 0
		local x, z = r.ax + dx * step / n, r.az + dz * step / n
		sections += 1
		for offset = -8, 8, 4 do
			local px, pz = x + offset * dz / length, z - offset * dx / length
			local slope, water = sample(px, pz)
			local track = if offset == 0 then "center" else "shoulder"
			if slope > worst[track] then
				worst[track] = slope
				where[track] = string.format(
					"segment %d, voxel (%d,%d)",
					id,
					math.floor(px / 4) * 4 + 2,
					math.floor(pz / 4) * 4 + 2
				)
			end
			if water then
				wet += 1
			end
			if slope > 0.35 then
				steep += 1
			end
			if water or slope > 0.35 then
				unsafe += 1
			end
		end
		if unsafe == 5 then
			blocked += 1
		end
		if unsafe > 0 and not flagged then
			print(string.format("Inspect segment %d at (%.0f,%.0f), %d/5 tracks outside tolerance", id, x, z, unsafe))
			flagged = true
		end
	end
end
for _, track in { "center", "shoulder" } do
	print(string.format("Peak %s slope %.4f at %s", track, worst[track], where[track]))
end
print(
	string.format(
		"%d segments, %d sections, %d river flags, %d steep samples, %d full-width warnings",
		#cfg.roads,
		sections,
		wet,
		steep,
		blocked
	)
)
assert(blocked == 0, "Full-width road grade or river warning")
assert(steep == 0 and wet == 0, "Localized road slope or river anomaly, inspect flagged segments")
