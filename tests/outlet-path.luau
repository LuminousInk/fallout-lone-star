-- Exercise the two entrances and the west loading bay using the actual district and spur.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local env = table.clone(rb)
local function load(path)
	return luau.load(fs.readFile(path), { environment = env })()
end
local slots = require("../fresh/Slots")(load("src/shared/WorldBibleCatalog.luau"))
local cfg = require("../fresh/Plan")(slots)
local spur = require("../fresh/Spurs")(slots, require("../fresh/Mainline"))[1]
local site = slots[3]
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
local sign = load("fresh/FreightSign.luau")
env.require = function()
	return sign
end
env.script = { Parent = { FreightSign = true } }
local model = load("fresh/Wattz.luau")(rb.Instance.new("Folder"), { required = sample, put = put }, site)
local walk = {}
for _, p in model:GetDescendants() do
	if not p:IsA("BasePart") or not p.CanCollide then
		continue
	end
	local item = { name = p.Name, size = p.Size, cf = p.CFrame }
	if p.Name == "Foundation" or p.Name == "Dock ramp" or p.Name == "Sales entrance" or p.Name == "Receiving ramp" then
		table.insert(walk, item)
	else
		table.insert(walls, item)
	end
end
local function path(label, x, first, last)
	local worst = 0
	local blocked = {}
	for offset = -4, 4, 2 do
		local prev
		for z = first, last do
			local pos = sample(site.x + x + offset, site.z + z)
			local y = pos.Y
			for _, p in walk do
				local n = p.cf.UpVector
				local point = pos + V(0, ((p.cf.Position - pos):Dot(n) + p.size.Y / 2) / n.Y, 0)
				local delta = p.cf:PointToObjectSpace(point)
				if math.abs(delta.X) <= p.size.X / 2 and math.abs(delta.Z) <= p.size.Z / 2 then
					y = math.max(y, point.Y)
				end
			end
			if prev then
				worst = math.max(worst, math.abs(y - prev))
			end
			prev = y
			for _, p in walls do
				if (p.cf.Position - pos).Magnitude > p.size.Magnitude / 2 + 15 then
					continue
				end
				for dy = 1, 6 do
					local d = p.cf:PointToObjectSpace(V(pos.X, y + dy, pos.Z))
					if
						math.abs(d.X) < p.size.X / 2
						and math.abs(d.Z) < p.size.Z / 2
						and math.abs(d.Y) < p.size.Y / 2
					then
						blocked[p.name] = true
					end
				end
			end
		end
	end
	assert(next(blocked) == nil, label .. " path obstructed")
	assert(worst < 0.35, label .. " step or slope")
	print("PASS", label, "maximum rise per stud", worst)
end
path("Dock 01", 53, -37, 14)
local dock = spur.points[#spur.points]
assert(dock[1] >= site.x + 185 and dock[2] == site.z + 472, "spur no longer aligned with outlet")
path("Outlet", 185, 352, dock[2] - site.z - 10)
