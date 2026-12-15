local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local noise = require("../strawn-world/WastelandNoise")
local function module(path)
	return luau.load(fs.readFile(path .. ".luau"), { environment = table.clone(rb) })()
end
local slots = require("../fresh/Slots")(module("src/shared/WorldBibleCatalog"))
local cfg = require("../fresh/Plan")(slots)
local function column(x, z)
	return noise.SampleColumn(x, z, cfg.seed, cfg.craters, cfg.roads, cfg.pads, cfg.biomes)
end
local function required(x, z)
	return rb.Vector3.new(x, column(x, z).height, z)
end
for _, job in { { "Flyover", 8, -20, 72 }, { "CrackingUnit", 5, 72, -29 } } do
	local name, slot, dx, dz = unpack(job)
	if not fs.isFile("fresh/" .. name .. ".luau") then
		continue
	end
	local site = slots[slot]
	local x, z = site.x + dx, site.z + dz
	local origin = required(x, z)
	local root = rb.Instance.new("Folder")
	module("fresh/" .. name).build(root, { required = required, sample = required }, site)
	local data = { parts = {}, terrain = {}, colors = {} }
	for _, p in root:GetDescendants() do
		if not p:IsA("BasePart") or p.Transparency == 1 then
			continue
		end
		local s, c = p.Size, p.Color
		local label = p:FindFirstChildWhichIsA("TextLabel", true)
		table.insert(
			data.parts,
			{
				{ (p.CFrame - origin):GetComponents() },
				{ s.X, s.Y, s.Z },
				{ c.R, c.G, c.B },
				p:IsA("Part") and p.Shape == rb.Enum.PartType.Cylinder,
				p.Name,
				label and label.Text or "",
			}
		)
	end
	for j = -420, 420, 5 do
		local row, cols = {}, {}
		for i = -420, 420, 5 do
			local h = column(x + i, z + j)
			table.insert(row, h.height - origin.Y)
			table.insert(cols, if h.roadMask == 1 then 1 elseif h.tarMask == 1 then 2 else 0)
		end
		table.insert(data.terrain, row)
		table.insert(data.colors, cols)
	end
	fs.writeFile("build/" .. name .. ".json", require("@lune/serde").encode("json", data))
	print(name, #data.parts, origin)
end
