local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local F, V = rb.CFrame, rb.Vector3
local stock = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local yard = rb.deserializeModel(fs.readFile("yard/Boneyard.rbxm"))[1]
local cfg = require("../fresh/Plan")(
	require("../fresh/Slots")(
		luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
	)
)
local terrain = require("../strawn-world/WastelandNoise")
local function height(x, z)
	return terrain.SampleColumn(x, z, cfg.seed, cfg.craters, {}, cfg.pads, cfg.biomes).height
end
local blocked = {}
local function reserve(name, basis, size)
	table.insert(blocked, { name, basis, size })
end
local function prop(key, x, z, yaw, scale)
	reserve(key, F.new(x, 0, z) * F.Angles(0, math.rad(yaw), 0), stock[key]:GetAttribute("Span") * scale)
end
for _, p in yard:GetDescendants() do
	if
		p:IsA("BasePart")
		and math.abs(p.CFrame.X) < 110 + p.Size.Magnitude
		and math.abs(p.CFrame.Z - 130) < 75 + p.Size.Magnitude
		and p.CFrame.Y - p.Size.Y / 2 < 16
	then
		reserve(p.Name, p.CFrame, p.Size)
	end
end
for _, row in require("../fresh/Scenes").home do
	prop(table.unpack(row))
end
prop("Meter", -41, 74, 0, 1.6)
reserve("Desk", F.new(-41, 0, 74), V.new(7, 4, 4))
for _, gate in { { -15, 120, 90 }, { 15, 120, 90 }, { 122, -15, 0 }, { -122, 15, 0 } } do
	prop("Fence", gate[1], gate[2], gate[3], 1)
end
for _, road in cfg.roads do
	local a, b = V.new(road.ax, 0, road.az), V.new(road.bx, 0, road.bz)
	reserve("highway", F.lookAt((a + b) / 2, b), V.new(2 * (road.halfWidth + road.shoulder), 2, (b - a).Magnitude))
end
local function conflict(cf, size)
	for _, row in blocked do
		local name, other, span = table.unpack(row)
		local delta = cf.Position - other.Position
		delta = V.new(delta.X, 0, delta.Z)
		local function extent(axis, t, s)
			return (
				math.abs(t.RightVector:Dot(axis)) * s.X
				+ math.abs(t.LookVector:Dot(axis)) * s.Z
				+ math.abs(t.UpVector:Dot(axis)) * s.Y
			) * 0.5
		end
		local overlap = true
		for _, axis in { cf.RightVector, cf.LookVector, other.RightVector, other.LookVector } do
			local flat = V.new(axis.X, 0, axis.Z)
			if
				flat.Magnitude > 0.01
				and math.abs(delta:Dot(flat)) >= extent(flat, cf, size) + extent(flat, other, span)
			then
				overlap = false
				break
			end
		end
		if overlap then
			return name
		end
	end
end
local env = table.clone(rb)
local obstruction
env.workspace = {
	Terrain = {},
	GetServerTimeNow = function()
		return 0
	end,
	GetPartBoundsInBox = function(self, cf, size)
		local name = conflict(cf, size)
		local results = { self.Terrain }
		if name or (obstruction and obstruction(cf, size)) then
			table.insert(results, name or "occupant")
		end
		return results
	end,
	Raycast = function(_, start)
		local x, z = start.X, start.Z
		local n = V.new(height(x - 1, z) - height(x + 1, z), 2, height(x, z - 1) - height(x, z + 1)).Unit
		return { Position = V.new(x, height(x, z), z), Normal = n, Material = rb.Enum.Material.Sand }
	end,
}
env.RaycastParams = {
	new = function()
		return {}
	end,
}
env.game = {
	GetService = function()
		return {
			Salvage = stock,
			WaitForChild = function()
				return stock
			end,
		}
	end,
}
local function load(name)
	return luau.load(fs.readFile("fresh/" .. name .. ".luau"), { environment = env })()
end
local sites = load("BuildSites")
local ground = load("Ground")
rb.implementMethod("Model", "ScaleTo", function() end)
rb.implementMethod("Model", "PivotTo", function(model, cf)
	model.WorldPivot = cf
end)
local root = rb.Instance.new("Folder")
local fake = {
	required = ground.required,
	put = function(parent, key, x, z, yaw, scale)
		if parent.Name ~= "Cabin" and parent.Name ~= "Water" then
			prop(key, x, z, yaw, scale)
		end
		local model = stock[key]:Clone()
		model.Parent = parent
		return model, F.new(x, 0, z), stock[key]:GetAttribute("Span") * scale
	end,
}
env.script = { Parent = { Pacts = require("../fresh/Pacts"), BuildSites = sites } }
env.require = function(m)
	return m
end
env.script.Parent.BodyRig = load("BodyRig")
local update = load("Workforce")(root, fake, sites, function()
	return 0
end)
local town = {
	population = 12,
	injured = 0,
	militia = 4,
	workers = 4,
	drivers = 4,
	housing = 3,
	water = 3,
	allies = 4527,
	shift = 1,
	goods = 1,
	turret = 1,
}
update(town, true, "Packing", nil, 3)
local function exercise(i)
	local basis, size = sites.sample(ground, i)
	assert(basis, "unsupported site " .. i)
	local x, z, yaw = table.unpack(sites[i])
	local cabin = i <= 5
	local _, placed, span = ground.put(
		root,
		if cabin then "Shed" elseif i <= 10 then "Cistern" else "Crate",
		x,
		z,
		yaw,
		if cabin or i > 10 then 0.86 else 0.89,
		if cabin then "building" else "scatter"
	)
	assert(
		placed.Position:FuzzyEq(basis.Position, 0.001)
			and placed.UpVector:FuzzyEq(basis.UpVector, 0.001)
			and placed.LookVector:FuzzyEq(basis.LookVector, 0.001)
			and size:FuzzyEq(span, 0.001),
		"preview mismatch " .. i
	)
	local entry = basis * F.new(if i <= 5 then 3 else 0, 3, -size.Z / 2 - 2)
	local access = V.new(4, 6, 4)
	local name = conflict(basis, size) or conflict(entry, access)
	assert(not name, "site " .. i .. " overlaps " .. tostring(name))
	assert(sites.clear(basis, size, i), "empty site rejected")
	for _, point in { basis.Position, entry.Position } do
		obstruction = function(cf, box)
			local rel = cf:PointToObjectSpace(point)
			return math.abs(rel.X) < box.X / 2 and math.abs(rel.Z) < box.Z / 2
		end
		assert(not sites.clear(basis, size, i), "occupied site allowed")
	end
	obstruction = nil
	reserve("building " .. i, basis, size)
	reserve("entry " .. i, entry, access)
end
assert(#sites == 13, "site count")
for i = 1, 13 do
	exercise(i)
end
assert(not sites.sample(ground, 0) and not sites.sample(ground, 14), "invalid site")
assert(not sites.sample({
	sample = function()
		return nil
	end,
}, 1), "missing terrain")
assert(not sites.sample({
	sample = function(x, z)
		return V.new(x, 0, z), V.yAxis, rb.Enum.Material.Water
	end,
}, 6), "submerged site")
assert(not sites.sample({
	sample = function(x, z)
		return V.new(x, if x > 31 then 4 else 0, z), V.yAxis, rb.Enum.Material.Sand
	end,
}, 1), "unsupported corner")
print(
	"PASS thirteen surveyed sites, Ground.put parity, yard, road, gates, full crew, access and occupied-site rejection"
)
