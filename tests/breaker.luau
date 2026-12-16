-- Check placement against the shipped model extents and the live height function.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local env = table.clone(rb)
local bible = luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = env })()
local cfg = require("../fresh/Plan")(require("../fresh/Slots")(bible))
local noise = require("../strawn-world/WastelandNoise")
local stop = luau.load(fs.readFile("fresh/Breaker.luau"), { environment = env })()
local V, F = rb.Vector3.new, rb.CFrame.new
local slots = require("../fresh/Slots")(bible)
local main = require("../fresh/Mainline")
local branch = require("../fresh/Spurs")(slots, main)[1]
local function sample(x, z)
	return V(x, noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height, z), V(0, 1, 0)
end
local origin = F(stop.x, 0, stop.z)
local layout = {}
local nearest = math.huge
local function footprint(key, cf, size, solid)
	local corners = {}
	for _, pair in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
		local p = cf * V(size.X * pair[1] / 2, 0, size.Z * pair[2] / 2)
		assert(math.floor(p.X / 128) == 8 and math.floor(p.Z / 128) == 0, key .. " exceeds streamed tile")
		local d = math.abs(main(p.X) - 21 - p.Z)
		for _, pt in branch.points do
			d = math.min(d, math.sqrt((pt[1] - p.X) ^ 2 + (pt[2] - p.Z) ^ 2))
		end
		assert(stop.reserved(p.X, p.Z, 0), key .. " outside reservation")
		assert(d > 40, key .. " blocks freight")
		nearest = math.min(nearest, d)
		table.insert(corners, { p.X, p.Z })
	end
	if solid then
		for z = -13, 45 do
			for _, x in { -4, 0, 4 } do
				local at = cf:PointToObjectSpace(origin * V(x, 0, z))
				assert(math.abs(at.X) > size.X / 2 + 1.6 or math.abs(at.Z) > size.Z / 2 + 1.6, key .. " blocks access")
			end
		end
	end
	table.insert(layout, { key = key, corners = corners })
end
local g = { required = sample }
function g.put(_, key, x, z, yaw, scale, mode)
	local cf = F((sample(x, z))) * rb.CFrame.Angles(0, math.rad(yaw), 0)
	footprint(key, cf, bank[key]:GetAttribute("Span") * scale, mode == "solid")
	return { key = key }
end
local calls = 0
local model = stop.build(rb.Instance.new("Folder"), g, function(box, title, action)
	assert(box.key == "Crate" and title == stop.name and action == "Strip copper leads · 4 scrap", "wrong crate")
	calls += 1
end, function() end)
assert(calls == 1, "one shared claim")
for _, part in model:GetDescendants() do
	if part:IsA("BasePart") then
		assert(part.Anchored and not part.CanTouch and part.CanQuery == part.CanCollide, part.Name)
		footprint(part.Name, part.CFrame, part.Size, part.CanCollide)
	end
end
fs.writeFile("build/breaker-layout.json", require("@lune/serde").encode("json", layout))
print("PASS Last Pull aisle and recovery. Closest rail sample", nearest)
