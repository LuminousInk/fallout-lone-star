-- Offline terrain-only proof, without collisions, vehicles, or a Studio client.
-- Lune run tests/field-passes. Sample the same 4-stud cells as TerrainBuilder.
local rb = require("@lune/roblox")
local bible = require("@lune/luau").load(
	require("@lune/fs").readFile("src/shared/WorldBibleCatalog.luau"),
	{ environment = table.clone(rb) }
)()
local slots = require("../fresh/Slots")(bible)
local cfg = require("../fresh/Plan")(slots)
local noise = require("../strawn-world/WastelandNoise")
local ravine = slots[7]
local tiles = {}
local function sample(x, z)
	local a, b = math.floor(x / 128) * 128, math.floor(z / 128) * 128
	local key = a * 32768 + b
	local tile = tiles[key]
	if not tile then
		tile = noise.SampleChunkGrid(a, b, 32, 4, cfg.seed, cfg.craters, cfg.roads, {}, cfg.biomes)
		tiles[key] = tile
	end
	local w = tile.cols
	local i = ((x - a - 2) / 4 + 1) * w + (z - b - 2) / 4 + 2
	local h = tile.heights
	local dx, dz = h[i + w] - h[i - w], h[i + 1] - h[i - 1]
	local wet = tile.riverMask[i] == 2
		or (x >= ravine.x and x <= ravine.x + 1152 and math.abs(z - ravine.z) < cfg.shaft.radius * 1.15 and h[i] < -28)
	return h[i], math.sqrt(dx * dx + dz * dz) / 8, wet
end
local failures = {}
-- Four-connected search. No diagonal corner cuts, leaps or shortcuts through flooded cells.
local function check(name, sx, sz, ex, ez, margin, limit)
	local x0, z0 = math.min(sx, ex) - margin, math.min(sz, ez) - margin
	local width, depth = (math.abs(sx - ex) + 2 * margin) / 4 + 1, (math.abs(sz - ez) + 2 * margin) / 4 + 1
	local function index(x, z)
		return (x - x0) / 4 * depth + (z - z0) / 4 + 1
	end
	local function cell(i)
		return sample(x0 + 4 * math.floor((i - 1) / depth) + 2, z0 + 4 * ((i - 1) % depth) + 2)
	end
	local start, goal = index(sx, sz), index(ex, ez)
	local queue, prev = { start }, { [start] = 0 }
	local neighbors = { -depth, depth, -1, 1 }
	local cursor = 1
	while cursor <= #queue do
		local i = queue[cursor]
		cursor += 1
		local h, g, wet = cell(i)
		if wet or g > limit then
			continue
		end
		if i == goal then
			local peak = 0
			local distance = 0
			while i ~= start do
				local a, s = cell(i)
				i = prev[i]
				local b, t = cell(i)
				peak = math.max(peak, s, t, math.abs(a - b) / 4)
				distance += 4
			end
			print(string.format("PASS %s, %d studs, maximum grade %.3f", name, distance, peak))
			return
		end
		for _, delta in neighbors do
			local j = i + delta
			if j < 1 or j > width * depth or prev[j] then
				continue
			end
			if delta == 1 and i % depth == 0 or delta == -1 and j % depth == 0 then
				continue
			end
			if math.abs(cell(j) - h) <= limit * 4 then
				prev[j] = i
				table.insert(queue, j)
			end
		end
	end
	table.insert(failures, name)
end
check("Mile 47 north saddle", 3392, 248, 3408, -84, 104, 0.35)
check("Trinity gravel reach", 6656, 224, 7744, 224, 100, 0.35)
check("Devil's Sinkhole west approach", 392, 5580, 720, 5580, 84, 0.75)
check("Devil's Sinkhole east approach", 2240, 5580, 1904, 5580, 100, 0.75)
check("North crater west exit", 96, -5344, -320, -5344, 120, 0.75)
check("North crater east exit", 96, -5344, 512, -5344, 120, 0.75)
-- The bridge and tram use world points, while check takes cell origins.
-- Keep both searches on the rim, within one extra cell of the approach.
local function rim(name, bridgeX, winchX)
	local function cellX(dx)
		return math.floor((-1430 + dx) / 4) * 4
	end
	check(name, cellX(bridgeX), 760, cellX(winchX), 836, 4, 0.35)
end
rim("Copper Breaks west winch", -70, -92)
rim("Copper Breaks east winch", 70, 104)
assert(#failures == 0, "Blocked terrain routes: " .. table.concat(failures, ", "))
