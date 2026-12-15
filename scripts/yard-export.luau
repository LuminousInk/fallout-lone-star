local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local serde = require("@lune/serde")
local noise = require("../strawn-world/WastelandNoise")
local luau = require("@lune/luau")
local bible = luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
local cfg = require("../fresh/Plan")(require("../fresh/Slots")(bible))
local powered = require("@lune/process").args[1] == "powered"
local yard = if powered then require("../tests/governor") else rb.deserializeModel(fs.readFile("yard/Boneyard.rbxm"))[1]
local data = { colors = {}, lights = {}, parts = {}, terrain = {}, wagons = {} }
for _, p in yard:GetDescendants() do
	if p:IsA("PointLight") and p.Parent.Name == "Governor feed" then
		local pos = (p.Parent.Parent.CFrame * p.Parent.CFrame).Position
		table.insert(data.lights, { pos.X, -pos.Z, pos.Y })
	end
	if not p:IsA("BasePart") then
		continue
	end
	local wagon = p.Parent:GetAttribute("Wagon")
	if wagon then
		if p.Name == "Underframe" then
			table.insert(data.wagons, { wagon, { (p.CFrame * rb.CFrame.new(0, -2.65, 0)):GetComponents() } })
		end
		continue
	end
	if p.Parent.Name == "Locomotive_No_6" then
		if p.Name == "Spine" then
			data.engine = { (p.CFrame * rb.CFrame.new(0, 11.3, 0)):GetComponents() }
		end
		continue
	end
	local s, c = p.Size, p.Color
	local cf = p.CFrame
	table.insert(data.parts, {
		{ cf:GetComponents() },
		{ s.X, s.Y, s.Z },
		{ c.R, c.G, c.B },
		p:IsA("Part") and p.Shape == rb.Enum.PartType.Cylinder,
		p.Name,
	})
end
for z = -1008, 912, 8 do
	local row, cols = {}, {}
	for x = -960, 960, 8 do
		local h = noise.SampleColumn(x, z, cfg.seed, cfg.craters, cfg.roads, cfg.pads, cfg.biomes)
		table.insert(row, h.height)
		table.insert(cols, if h.roadMask == 1 then 1 elseif h.tarMask == 1 then 2 else 0)
	end
	table.insert(data.terrain, row)
	table.insert(data.colors, cols)
end
fs.writeFile(if powered then "build/online.json" else "build/yard.json", serde.encode("json", data))
