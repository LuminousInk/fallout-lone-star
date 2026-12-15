local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local noise = require("../strawn-world/WastelandNoise")
local function module(path)
	return luau.load(fs.readFile(path .. ".luau"), { environment = table.clone(rb) })()
end
local slots = require("../fresh/Slots")(module("src/shared/WorldBibleCatalog"))
local cfg = require("../fresh/Plan")(slots)
local highways = cfg.roads
local function column(x, z)
	return noise.SampleColumn(x, z, cfg.seed, cfg.craters, cfg.roads, cfg.pads, cfg.biomes)
end
local function required(x, z)
	return rb.Vector3.new(x, column(x, z).height, z)
end
local stock = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
for _, job in
	{
		{ "SanSaba", 2, -80, 30 },
		{ "Phantom", 6, 0, -76 },
		{ "Webb", 4, -62, 56 },
		{ "Sinkhole", 7, 102, 0 },
		{ "Wattz", 3, 0, 0 },
		{ "Ordo", 5, 0, 0 },
		{ "Comanches", 8, 0, 0 },
		{ "Flyover", 8, -20, 72 },
		{ "CrackingUnit", 5, 72, -29 },
	}
do
	local name, slot, dx, dz = unpack(job)
	if not fs.isFile("fresh/" .. name .. ".luau") then
		continue
	end
	local site = slots[slot]
	local full = name ~= "CrackingUnit" and name ~= "Flyover"
	local entries = {}
	cfg.roads = table.clone(highways)
	if full then
		dx, dz = 0, 0
		entries = require("../fresh/DistrictPlan")(
			module("fresh/" .. (if name == "SanSaba" then "Mission" else name) .. "Blocks"),
			site,
			cfg.roads
		)
	end
	local x, z = site.x + dx, site.z + dz
	local origin = required(x, z)
	local root = rb.Instance.new("Folder")
	local placed = 0
	local function put(_parent, key, px, pz, yaw, scale)
		local source = assert(stock:FindFirstChild(key), key)
		-- Store meshes are Studio-only. Record transform calls without drawing a bounding box.
		local prop = {
			PivotTo = function(self, cf)
				self.cf = cf
			end,
		}
		placed += 1
		local basis = rb.CFrame.new(required(px, pz)) * rb.CFrame.Angles(0, math.rad(yaw), 0)
		return prop, basis, source:GetAttribute("Span") * scale
	end
	local build = module("fresh/" .. name)
	local ground = { required = required, sample = required, put = put }
	if type(build) == "function" then
		build(root, ground, site, entries)
	else
		build.build(root, ground, site)
	end
	-- Keep adjacent structures visible where the new work connects to them.
	if name == "Ordo" then
		module("fresh/CrackingUnit").build(root, ground, site)
	end
	if name == "Comanches" then
		module("fresh/Flyover").build(root, ground, site)
	end
	if full then
		module("fresh/DistrictKit")(root, ground, site, entries)
	end
	local radius = if full then 800 else 420
	local data = { parts = {}, terrain = {}, colors = {}, radius = radius }
	for _, p in root:GetDescendants() do
		if not p:IsA("BasePart") or p.Transparency == 1 then
			continue
		end
		local s, c = p.Size, p.Color
		local label = if slot == 8 and name == "Flyover" then p:FindFirstChildWhichIsA("TextLabel", true) else nil
		table.insert(data.parts, {
			{ (p.CFrame - origin):GetComponents() },
			{ s.X, s.Y, s.Z },
			{ c.R, c.G, c.B },
			if p:IsA("Part") and p.Shape == rb.Enum.PartType.Ball
				then "ball"
				else p:IsA("Part") and p.Shape == rb.Enum.PartType.Cylinder,
			p.Name,
			label and label.Text or "",
		})
	end
	for j = -radius, radius, 5 do
		local row, cols = {}, {}
		for i = -radius, radius, 5 do
			local h = column(x + i, z + j)
			table.insert(row, h.height - origin.Y)
			table.insert(
				cols,
				if h.roadMask == 1 then 1 elseif h.tarMask == 1 then 2 elseif h.dirtRoadMask == 1 then 0.42 else 0
			)
		end
		table.insert(data.terrain, row)
		table.insert(data.colors, cols)
	end
	fs.writeFile("build/" .. name .. ".json", require("@lune/serde").encode("json", data))
	print(name, #data.parts, placed, origin)
end
