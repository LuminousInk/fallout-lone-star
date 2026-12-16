-- Inspect the assembled flight line, including DistrictKit and stock bounds.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local env = table.clone(rb)
local function load(name)
	return luau.load(fs.readFile(name .. ".luau"), { environment = env })()
end
local slots = require("../fresh/Slots")(load("src/shared/WorldBibleCatalog"))
local site = slots[4]
local cfg = require("../fresh/Plan")(slots)
local noise = require("../strawn-world/WastelandNoise")
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local V, F = rb.Vector3.new, rb.CFrame.new
local function ground(x, z)
	return V(x, noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height, z),
		V(0, 1, 0),
		rb.Enum.Material.Ground
end
local walls = {}
local function put(_, key, x, z, yaw, scale, mode)
	local item = { name = key, size = bank[key]:GetAttribute("Span") * scale }
	function item:PivotTo(cf)
		self.cf = cf * F(0, self.size.Y / 2, 0)
	end
	item:PivotTo(F((ground(x, z))) * rb.CFrame.Angles(0, math.rad(yaw), 0))
	if mode == "solid" or mode == "building" then
		table.insert(walls, item)
	end
	return item
end
local g = { required = ground, put = put }
local entries = require("../fresh/DistrictPlan")(load("fresh/WebbBlocks"), site, cfg.roads)
local model = load("fresh/Webb")(rb.Instance.new("Folder"), g, site)
local kit = load("fresh/DistrictKit")
kit(model, g, site, entries)
local support, tip, margin = 0, 0, math.huge
local layout = {}
local obstacles = {}
for _, p in model:GetDescendants() do
	if not p:IsA("BasePart") then
		continue
	end
	if p.CanCollide then
		table.insert(walls, { name = p.Name, cf = p.CFrame, size = p.Size })
	end
	if p.Name == "Buckled pressure hull" or (p.Name == "Tail cone" and p.CFrame.X < site.x - 1050) then
		local c = p.CFrame.Position
		local depth = ground(c.X, c.Z).Y - (c.Y - p.Size.Y / 2)
		assert(depth > 0 and depth < 4, p.Name .. " unseated")
		support += 1
	end
	if p.Name == "Wingtip" then
		tip += 1
	end
end
local function extent(cf, s, v)
	local d = cf:VectorToObjectSpace(v)
	return (math.abs(d.X) * s.X + math.abs(d.Y) * s.Y + math.abs(d.Z) * s.Z) / 2
end
for _, w in walls do
	local cf, size = w.cf, w.size
	local x, z = cf.X - site.x, cf.Z - site.z
	local sx, sz = extent(cf, size, V(1, 0, 0)), extent(cf, size, V(0, 0, 1))
	if x + sx < -1375 or x - sx > 40 or z + sz < -335 or z - sz > 80 then
		continue
	end
	if x < -600 and (w.name == "Wingtip" or w.name == "Outer spar") then
		margin = math.min(margin, math.abs(z + 130) - sz - 32)
	end
	assert(z + sz <= -162 or z - sz >= -98, w.name .. " intrudes onto runway")
	local corners = {}
	for _, pair in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
		local v = cf * V(pair[1] * size.X / 2, 0, pair[2] * size.Z / 2)
		table.insert(corners, { v.X - site.x, v.Z - site.z })
	end
	table.insert(layout, { w.name, corners })
	table.insert(obstacles, w)
end
print("Wreck supports", support, "tips", tip, "minimum wing margin", margin)
local route = { { -43, -37 }, { -75, -37 }, { -75, -130 }, { -865, -130 }, { -865, -196 } }
local blocked = {}
for i = 2, #route do
	local a, b = route[i - 1], route[i]
	local step = V(b[1] - a[1], 0, b[2] - a[2])
	local lateral = V(step.Unit.Z, 0, -step.Unit.X)
	local start = V(site.x + a[1], 0, site.z + a[2])
	local near = {}
	for _, w in obstacles do
		local v = w.cf.Position - start
		if math.abs(lateral:Dot(v)) < w.size.Magnitude / 2 + 4 then
			table.insert(near, w)
		end
	end
	for j = 0, step.Magnitude do
		local at = start + step.Unit * j
		local y = ground(at.X, at.Z).Y
		for _, w in near do
			if (w.cf.Position - at).Magnitude > w.size.Magnitude / 2 + math.abs(y) + 12 then
				continue
			end
			for k = -2, 2 do
				local q = w.cf:PointToObjectSpace(at + lateral * k + V(0, y + 3.5, 0))
				if
					math.abs(q.X) < w.size.X / 2
					and math.abs(q.Z) < w.size.Z / 2
					and math.abs(q.Y) < w.size.Y / 2 + 2.5
					and not blocked[w.name]
				then
					print("blocked", w.name, at.X - site.x, at.Z - site.z)
					blocked[w.name] = true
				end
			end
		end
	end
end
fs.writeFile("build/webb-route.json", require("@lune/serde").encode("json", { walls = layout, route = route, margin = margin }))
assert(support == 3 and tip == 3 and margin > 6, "wreck geometry")
assert(next(blocked) == nil, "Ground Crew blocked")
