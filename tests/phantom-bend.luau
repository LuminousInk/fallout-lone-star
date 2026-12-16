-- Check placement against the shipped model extents and the live height function.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local env = table.clone(rb)
local bible = luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = env })()
local cfg = require("../fresh/Plan")(require("../fresh/Slots")(bible))
local noise = require("../strawn-world/WastelandNoise")
local site = luau.load(fs.readFile("fresh/PhantomBend.luau"), { environment = env })()
local V = rb.Vector3.new
local incoming = {}
local junction = V(site.x - 50, 0, site.z - 8)
for _, road in cfg.roads do
	local a, b = V(road.ax, 0, road.az), V(road.bx, 0, road.bz)
	if b == junction then
		incoming.WATTZ = (a - b).Unit
	elseif a == junction then
		incoming.PHANTOM = (b - a).Unit
	end
end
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
				assert(math.floor(p.X / 128) == 22 and math.floor(p.Z / 128) == -26, key .. " outside tile")
				local gap = math.huge
				for _, road in cfg.roads do
					local a, b = V(road.ax, 0, road.az), V(road.bx, 0, road.bz)
					local dir = b - a
					local relative = V(p.X, 0, p.Z) - a
					gap = math.min(gap, (relative - dir * math.clamp(relative:Dot(dir) / dir:Dot(dir), 0, 1)).Magnitude)
				end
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
local labels = {}
local model = site.build(rb.Instance.new("Folder"), g, function(p, side, title)
	assert(side == rb.Enum.NormalId.Front, "wrong side")
	local label = string.match(title, "%u+")
	if incoming[label] then
		assert(p.CFrame.LookVector:Dot(incoming[label]) > 0.96, label .. " approach")
	end
	labels[label] = true
end)
assert(labels.WATTZ and labels.PHANTOM and labels.STARLITE, "missing signage")
assert(incoming.WATTZ and incoming.PHANTOM, "missing road connection")
local supports = 0
for _, p in model:GetChildren() do
	if p.Name == "Standard" or p.Name == "Backstay" then
		local foot = if p.Name == "Standard"
			then p.CFrame.Position - V(0, p.Size.Y / 2, 0)
			else p.CFrame.Position - p.CFrame.LookVector * p.Size.Z / 2
		local depth = sample(foot.X, foot.Z).Y - foot.Y
		assert(math.abs(depth - 1) < 0.02, "floating support")
		supports += 1
	end
	assert(p.Anchored and not p.CanTouch and p.CanCollide == p.CanQuery, p.Name)
	check(p.Name, p.CFrame, p.Size)
end
assert(supports == 8, "missing supports")
print("PASS Starlite signs, tile and road center distance", near)
