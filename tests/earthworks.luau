local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local n = require("../strawn-world/WastelandNoise")
local bible =
	require("@lune/luau").load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
local slots = require("../fresh/Slots")(bible)
local c = require("../fresh/Plan")(slots)
local uncut = {}
local trench = {}
for _, feature in c.biomes do
	table.insert(if feature.kind == "Trench" then trench else uncut, feature)
end
local function depth(x, z)
	local function height(b)
		return n.SampleColumn(x, z, c.seed, c.craters, {}, {}, b).height
	end
	return height(uncut) - height(c.biomes)
end
assert(#trench == 13, "Incomplete convent moat")
for _, t in trench do
	assert(math.abs(depth(t.x, t.z) - 7) < 0.01, "Trench corner must be cut only once")
	assert(math.abs(depth((t.x + t.bx) / 2, (t.z + t.bz) / 2) - 7) < 0.01, "Broken trench")
end
for _, v in { { 168, -306, 22, 0 }, { 256, -147, 0, 22 } } do
	local x, z = slots[2].x + v[1], slots[2].z + v[2]
	assert(depth(x, z) > 6.9, "Missing bridge crossing")
	for _, side in { -1, 1 } do
		assert(depth(x + side * v[3], z + side * v[4]) == 0, "Unstable bridge bank")
	end
end
print("Convent perimeter and four bridge landings verified")
