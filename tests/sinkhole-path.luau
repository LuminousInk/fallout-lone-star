local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local env = table.clone(rb)
local function load(path)
	return luau.load(fs.readFile(path), { environment = env })()
end
local slots = require("../fresh/Slots")(load("src/shared/WorldBibleCatalog.luau"))
local cfg = require("../fresh/Plan")(slots)
local site = slots[7]
local noise = require("../strawn-world/WastelandNoise")
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local V, F = rb.Vector3.new, rb.CFrame.new
local function sample(x, z)
	return V(x, noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height, z)
end
local walls = {}
local function put(_, key, x, z, yaw, scale, mode)
	local item = { name = key, size = bank[key]:GetAttribute("Span") * scale }
	function item:PivotTo(cf)
		self.cf = cf * F(0, self.size.Y / 2, 0)
	end
	item:PivotTo(F(sample(x, z)) * rb.CFrame.Angles(0, math.rad(yaw), 0))
	if mode == "solid" then
		table.insert(walls, item)
	end
	return item
end
local g = { required = sample, put = put }
local model = load("fresh/Sinkhole.luau")(rb.Instance.new("Folder"), g, site)
local entries = require("../fresh/DistrictPlan")(load("fresh/SinkholeBlocks.luau"), site, cfg.roads)
load("fresh/DistrictKit.luau")(model, g, site, entries)
for _, p in model:GetDescendants() do
	if p:IsA("BasePart") and p.CanCollide then
		table.insert(walls, { name = p.Name, cf = p.CFrame, size = p.Size })
	end
end

local function check(x, z, h)
	local pos = V(site.x + x, h + 3.5, site.z + z)
	for _, w in walls do
		if math.abs(w.cf.X - pos.X) > w.size.Magnitude / 2 + 2 then
			continue
		end
		local q = w.cf:PointToObjectSpace(pos)
		if
			math.abs(q.X) < w.size.X / 2 + 2
			and math.abs(q.Y) < w.size.Y / 2 + 2
			and math.abs(q.Z) < w.size.Z / 2 + 2
		then
			error(string.format("%s blocks path at (%0.1f, %0.1f)", w.name, x, z))
		end
	end
end
local points = { { 94, -47 }, { 52, -43 }, { 27, -15 }, { 9, 24 }, { -64, 104 }, { -122, 110 } }
local max = 0
for i = 2, #points do
	local a, b = points[i - 1], points[i]
	local n = math.ceil(math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2))
	local prev
	for j = 0, n do
		local x, z = a[1] + (b[1] - a[1]) * j / n, a[2] + (b[2] - a[2]) * j / n
		local h = sample(site.x + x, site.z + z).Y
		if prev then
			max = math.max(max, math.abs(h - prev))
		end
		prev = h
		check(x, z, h)
	end
end
assert(max < 0.55, "Steep approach at the valet")
local deck = model:GetAttribute("DeckY")
local start = sample(site.x + 35, site.z).Y - 0.28
for x = 35, 866 do
	local h = start + (deck - start) * math.min(1, (x - 35) / 62)
	check(x, 0, h)
	local supported = false
	for _, w in walls do
		if math.abs(w.cf.X - site.x - x) > w.size.Magnitude / 2 then
			continue
		end
		local q = w.cf:PointToObjectSpace(V(site.x + x, h - 0.2, site.z))
		if math.abs(q.X) <= w.size.X / 2 and math.abs(q.Y) <= w.size.Y / 2 and math.abs(q.Z) <= w.size.Z / 2 then
			supported = true
			break
		end
	end
	assert(supported, "Bridge gap at " .. x)
end
print("Sinkhole: Last Fare corridor clear, max rise", max, "bridge support and clearance OK")
