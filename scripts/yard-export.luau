local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local serde = require("@lune/serde")
local noise = require("../strawn-world/WastelandNoise")
local yard = rb.deserializeModel(fs.readFile("yard/Boneyard.rbxm"))[1]
local data = { parts = {}, terrain = {}, wagons = {} }
for _, p in yard:GetDescendants() do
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
	local row = {}
	for x = -960, 960, 8 do
		table.insert(row, noise.SampleColumn(x, z, 2294, {}, {}, {}, {}).height)
	end
	table.insert(data.terrain, row)
end
fs.writeFile("build/yard.json", serde.encode("json", data))
