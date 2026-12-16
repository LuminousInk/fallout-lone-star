-- Check placement against the shipped model extents and the live height function.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local env = table.clone(rb)
local bible = luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = env })()
local slots = require("../fresh/Slots")(bible)
local cfg = require("../fresh/Plan")(slots)
local road = cfg.roads[#cfg.roads]
local dx, dz = road.bx - road.ax, road.bz - road.az
local noise = require("../strawn-world/WastelandNoise")
local stop = luau.load(fs.readFile("fresh/Ranch.luau"), { environment = env })()
local V, F = rb.Vector3.new, rb.CFrame.new
local function source(name)
	return luau.load(fs.readFile("fresh/" .. name .. ".luau"), { environment = env })()
end
local function sample(x, z)
	return V(x, noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height, z), V(0, 1, 0)
end
local origin = F(stop.x, 0, stop.z) * rb.CFrame.Angles(0, -math.atan(dz / dx), 0)
local layout = {}
local nearest = math.huge
local function footprint(key, cf, size, solid)
	local corners = {}
	for _, pair in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
		local p = cf * V(size.X * pair[1] / 2, 0, size.Z * pair[2] / 2)
		assert(math.floor(p.X / 128) == -23 and math.floor(p.Z / 128) == 31, key .. " exceeds streamed tile")
		local d = math.abs((p.Z - road.az) * dx - (p.X - road.ax) * dz) / math.sqrt(dx ^ 2 + dz ^ 2)
		nearest = math.min(nearest, d)
		assert(d > 15, key .. " blocks the road shoulder")
		table.insert(corners, { p.X, p.Z })
	end
	if solid then
		for z = 1, 33 do
			for _, x in { 0, 20, 22, 24 } do
				local delta = origin * V(x, 0, z) - cf.Position
				local separated = false
				-- Project the entire tilted part onto the ground, including tall pump legs.
				for _, axis in { cf.RightVector, cf.UpVector, cf.LookVector } do
					local normal = V(axis.Z, 0, -axis.X)
					if normal.Magnitude < 0.001 then
						continue
					end
					local n = normal.Unit
					local span = math.abs(n:Dot(cf.RightVector)) * size.X
						+ math.abs(n:Dot(cf.UpVector)) * size.Y
						+ math.abs(n:Dot(cf.LookVector)) * size.Z
					if math.abs(delta:Dot(n)) > span / 2 + 1.6 then
						separated = true
						break
					end
				end
				assert(separated, key .. " blocks access")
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
	assert(box.key == "Crate" and title == stop.name and action == "Recover fence wire · 4 scrap", "wrong crate")
	calls += 1
end, source("RanchHouse"), source("WindPump"), function() end)
assert(calls == 1, "one shared claim")
for _, part in model:GetDescendants() do
	if part:IsA("BasePart") then
		assert(part.Anchored and not part.CanTouch and part.CanQuery == part.CanCollide, part.Name)
		footprint(part.Name, part.CFrame, part.Size, part.CanCollide)
	end
end
fs.writeFile("build/ranch-layout.json", require("@lune/serde").encode("json", layout))
assert(nearest < 110, "ranch no longer beside road")
print("PASS ranch gate, driveway and shared claim binding. Nearest road center distance", nearest)
