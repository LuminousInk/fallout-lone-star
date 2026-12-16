-- Headless terrain only. Follow the 16-stud spans with three tracks of
-- 4-stud voxel samples across the bed. No model or streaming claims.
local rb = require("@lune/roblox")
local bible = require("@lune/luau").load(
	require("@lune/fs").readFile("src/shared/WorldBibleCatalog.luau"),
	{ environment = table.clone(rb) }
)()
local slots = require("../fresh/Slots")(bible)
local cfg = require("../fresh/Plan")(slots)
local noise = require("../strawn-world/WastelandNoise")
local main = require("../fresh/Mainline")
local cache = {}
local function sample(x, z)
	local a, b = math.floor(x / 128) * 128, math.floor(z / 128) * 128
	local key = a * 32768 + b
	local grid = cache[key]
	if not grid then
		grid = noise.SampleChunkGrid(a, b, 32, 4, cfg.seed, cfg.craters, cfg.roads, {}, cfg.biomes)
		cache[key] = grid
	end
	local w, h = grid.cols, grid.heights
	local i = (math.floor((x - a) / 4) + 1) * w + math.floor((z - b) / 4) + 2
	local dx, dz = h[i + w] - h[i - w], h[i + 1] - h[i - 1]
	-- The Shaft 92 water table lies far outside the freight corridor.
	return math.sqrt(dx * dx + dz * dz) / 8, grid.riverMask[i] == 2
end
local failures = {}
local function survey(name, points)
	local peak, peakX, peakZ, wet, steep = 0, 0, 0, 0, 0
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		for offset = 2, 14, 4 do
			local x = a[1] + offset
			local center = a[2] + (b[2] - a[2]) * offset / 16
			for side = -4, 4, 4 do
				local z = math.floor((center + side) / 4) * 4 + 2
				local slope, flood = sample(x, z)
				if slope > peak then
					peak, peakX, peakZ = slope, x, z
				end
				if flood then
					wet += 1
					if wet == 1 then
						warn(name, "first wet cell", x, z)
					end
				end
				if slope > 0.35 then
					steep += 1
				end
			end
		end
	end
	print(
		string.format(
			"%s: %d spans, peak terrain slope %.3f at (%d,%d), steep %d, wet %d",
			name,
			#points - 1,
			peak,
			peakX,
			peakZ,
			steep,
			wet
		)
	)
	if wet > 0 or steep > 0 then
		table.insert(failures, name)
	end
end
for _, shift in { 0, -21 } do
	local points = {}
	for x = -8192, 8192, 16 do
		table.insert(points, { x, main(x) + shift })
	end
	survey(if shift == 0 then "South main" else "North main", points)
end
for _, branch in require("../fresh/Spurs")(slots, main) do
	survey(branch.name, branch.points)
end
assert(#failures == 0, "Inspect rail terrain in " .. table.concat(failures, ", "))
