-- Check placement against the shipped model extents and the live height function.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local env = table.clone(rb)
local bible = luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = env })()
local cfg = require("../fresh/Plan")(require("../fresh/Slots")(bible))
local noise = require("../strawn-world/WastelandNoise")
local site = luau.load(fs.readFile("fresh/Rescue.luau"), { environment = env })()
local road = cfg.roads[#cfg.roads]
local V = rb.Vector3.new
local along = V(road.bx - road.ax, 0, road.bz - road.az).Unit
local normal = V(along.Z, 0, -along.X)
local start = V(road.ax, 0, road.az)
local function sample(x, z)
	return V(x, noise.SampleColumn(x, z, cfg.seed, cfg.craters, cfg.roads, {}, cfg.biomes).height, z)
end
local near = math.huge
local function check(key, cf, size)
	for _, x in { -1, 1 } do
		for _, y in { -1, 1 } do
			for _, z in { -1, 1 } do
				local p = cf * (V(x, y, z) * size / 2)
				assert(site.reserved(p.X, p.Z, 0), key .. " outside reservation")
				assert(math.floor(p.X / 128) == -9 and math.floor(p.Z / 128) == 37, key .. " outside tile")
				local gap = (p - start):Dot(normal)
				assert(gap > 15, key .. " blocks road")
				near = math.min(near, gap)
			end
		end
	end
end
local g = { required = sample }
function g.put(_, key, x, z, yaw, scale)
	check(
		key,
		rb.CFrame.new(sample(x, z)) * rb.CFrame.Angles(0, math.rad(yaw), 0),
		bank[key]:GetAttribute("Span") * scale
	)
end
local signs = 0
local model = site.build(rb.Instance.new("Folder"), g, function(p, side, title)
	local facing = p.CFrame.LookVector:Dot(along) * (if side == rb.Enum.NormalId.Front then 1 else -1)
	assert((title == "SINKHOLE" and facing < -0.99) or (title == "WEBB FIELD" and facing > 0.99), "direction")
	signs += 1
end)
assert(signs == 2, "two directions")
for _, p in model:GetChildren() do
	assert(p.Anchored and not p.CanTouch and p.CanCollide == p.CanQuery, p.Name)
	check(p.Name, p.CFrame, p.Size)
end
print("PASS rescue signs, tile and road center distance", near)
