-- Optionally pass the pre-change TerrainBuilder source after the place path.
-- Compare WriteVoxels inputs, not a rendering or a timing estimate.
local fs, rb, luau = require("@lune/fs"), require("@lune/roblox"), require("@lune/luau")
local args = require("@lune/process").args
local function read(path)
	return luau.load(fs.readFile(path .. ".luau"), { environment = table.clone(rb) })()
end
local slots = read("fresh/Slots")(read("src/shared/WorldBibleCatalog"))
local cfg = read("fresh/Plan")(slots)
local noise = read("strawn-world/WastelandNoise")
local function builder(source, write)
	local env = table.clone(rb)
	env.game = {
		GetService = function()
			return {}
		end,
	}
	env.script = { Parent = {} }
	env.workspace = { Terrain = { WriteVoxels = write } }
	env.require = function()
		return noise
	end
	env.RaycastParams = {
		new = function()
			return {}
		end,
	}
	env.task = { wait = function() end }
	return luau.load(source, { environment = env })()
end
local source = fs.readFile("strawn-world/TerrainBuilder.luau")
local reference, points, scanned, water, partial = nil, {}, 0, 0, 0
local freshRows, maxHeight = 0, 0
local retained = {}
local baseline = builder(if args[2] then fs.readFile(args[2]) else source, function(_, region, res, mat, occ)
	reference = { region = region, res = res, mat = mat, occ = occ }
end)
local current = builder(source, function(_, region, res, mat, occ)
	assert(
		reference and res == 4 and region.CFrame == reference.region.CFrame and region.Size == reference.region.Size,
		"region mismatch"
	)
	local rows = region.Size.Y / 4
	maxHeight = math.max(maxHeight, rows)
	freshRows += 64 * rows
	for x = 1, 32 do
		assert(#mat[x] == rows and #occ[x] == rows, "stale top rows")
		for y = 1, rows do
			local m, o = mat[x][y], occ[x][y]
			local before, values = reference.mat[x][y], reference.occ[x][y]
			retained[m], retained[o] = true, true
			for z = 1, 32 do
				if before[z] ~= m[z] or values[z] ~= o[z] then
					error(string.format("Changed tile %s voxel %d/%d/%d", tostring(region.CFrame.Position), x, y, z))
				end
				if m[z] == rb.Enum.Material.Water then
					water += 1
				end
				if o[z] > 0 and o[z] < 1 then
					partial += 1
				end
				scanned += 1
			end
		end
	end
	reference = nil
end)
assert(#cfg.pads == 0, "unexpected terrain pads")
local original = table.clone(cfg)
local write = current.NewChunkWriter(cfg)
for _, site in slots do
	table.insert(points, { math.floor(site.x / 128), math.floor(site.z / 128) })
end
-- Cross high ridges, wet channels, road edges and impact rims in both directions.
for _, tile in
	{
		{ -45, -41 },
		{ -46, -39 },
		{ -41, -41 },
		{ 5, 43 },
		{ 8, 43 },
		{ -64, 63 },
		{ 63, -64 },
		{ -14, 2 },
		{ -18, 1 },
		{
			14,
			-30,
		},
		{
			0,
			0,
		},
	}
do
	table.insert(points, tile)
end
local function compare(point)
	local x, z = point[1], point[2]
	local c = table.clone(cfg)
	c.minChunkX, c.maxChunkX, c.minChunkZ, c.maxChunkZ = x, x, z, z
	baseline.BuildRegion(c)
	write(x, z)
	assert(not reference, "missing WriteVoxels call")
end
for _, point in points do
	compare(point)
end
for i = #points, 1, -1 do
	compare(points[i])
end
local seen = 0
for _ in retained do
	seen += 1
end
assert(seen == 64 * maxHeight and seen < freshRows, "row cache exceeds highest tile")
assert(water > 0 and partial > 0, "missing wet or fractional cells")
for key, value in original do
	assert(cfg[key] == value, "world config mutated")
end
print(
	"PASS",
	#points * 2,
	"writes",
	scanned,
	"matching cells",
	water,
	"water",
	partial,
	"partial",
	seen,
	"reused rows versus",
	freshRows,
	"fresh"
)
