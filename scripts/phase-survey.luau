-- Lightweight, direct samples every 32 studs. No Studio or voxel allocation.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local bible =
	require("@lune/luau").load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
local slots = require("../fresh/Slots")(bible)
local plan = require("../fresh/Plan")(slots)
local noise = require("../strawn-world/WastelandNoise")
local main = require("../fresh/Mainline")
local heights = buffer.create(512 * 512 * 2)
local line = {}
for x = -8192, 8192, 32 do
	table.insert(line, { x, main(x) })
end
for j = 0, 511 do
	local z = j * 32 - 8176
	local row = {}
	for _, b in plan.biomes do
		local radius = b.radius * 1.35 + 32
		if z >= math.min(b.z, b.bz or b.z) - radius and z <= math.max(b.z, b.bz or b.z) + radius then
			table.insert(row, b)
		end
	end
	for i = 0, 511 do
		local s = noise.SampleColumn(i * 32 - 8176, z, plan.seed, plan.craters, {}, {}, row)
		buffer.writei16(heights, 2 * (512 * j + i), math.round(s.height * 64))
	end
end
fs.writeFile("build/phase-relief.bin", buffer.tostring(heights))
fs.writeFile(
	"build/phase-routes.json",
	require("@lune/serde").encode(
		"json",
		{ slots = slots, roads = plan.roads, line = line, spurs = require("../fresh/Spurs")(slots, main) }
	)
)
print("512 x 512 surface samples")
