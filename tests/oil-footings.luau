-- Exercise the actual oil rigs on the lease grades. Lune lacks Roblox's random
-- generator, so the deterministic test layout is a sample of possible sites.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local load = require("@lune/luau").load
local env = table.clone(rb)
local yard = rb.deserializeModel(fs.readFile("yard/Boneyard.rbxm"))[1]
env.workspace = { Boneyard = yard }
env.script = { Parent = { Mainline = require("../fresh/Mainline") } }
env.require = function(m)
	return m
end
env.Random = {
	new = function(seed)
		math.randomseed(seed)
		return {
			NextNumber = function()
				return math.random()
			end,
			NextInteger = function(_, lo, hi)
				return math.random(lo, hi)
			end,
		}
	end,
}
local slots = require("../fresh/Slots")(load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = env })())
local cfg = require("../fresh/Plan")(slots)
local noise = require("../strawn-world/WastelandNoise")
local root = rb.Instance.new("Folder")
local function height(x, z)
	return noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height
end
local V = rb.Vector3.new
local cx, cz
local ground = {}
function ground.required(x, z)
	assert(math.floor(x / 128) == cx and math.floor(z / 128) == cz, "rig outside its own terrain tile")
	return V(x, height(x, z), z)
end
function ground.sample(x, z)
	local n = V(height(x - 2, z) - height(x + 2, z), 4, height(x, z - 2) - height(x, z + 2)).Unit
	return ground.required(x, z), n, rb.Enum.Material.Ground
end
function ground.put(_, _, x, z)
	ground.required(x, z)
end
local build = load(fs.readFile("fresh/OilPatch.luau"), { environment = env })()(root, ground, cfg, slots, function()
	return false
end)
for i = 16, 47 do
	for j = 3, 22 do
		cx, cz = i, j
		build(i, j)
	end
end
local count, gaps, worst = 0, 0, 0
for _, rig in root:GetChildren() do
	if rig.Name ~= "Pumpjack" then
		continue
	end
	local found = 0
	for _, part in rig:GetChildren() do
		if part.Name ~= "Landing" and not (part.Name == "Counterweight" and part.Size.X == 6) then
			continue
		end
		found += 1
		if part.Name == "Counterweight" then
			count += 1
		end
		local maxGap = -math.huge
		for i = -1, 1 do
			for j = -1, 1 do
				local point = part.CFrame * V(part.Size.X * i / 2, -part.Size.Y / 2, part.Size.Z * j / 2)
				local gap = point.Y - height(point.X, point.Z)
				maxGap = math.max(maxGap, gap)
				assert(gap + part.Size.Y > 0.5, "buried footing")
			end
		end
		if maxGap > 0.02 then
			gaps += 1
			worst = math.max(worst, maxGap)
		end
	end
	assert(found == 2, "missing motor housing or wellhead")
end
print(count, "sampled pumpjacks", gaps, "exposed bases, maximum gap", worst)
assert(count >= 40 and gaps == 0, "lease motor footings")
