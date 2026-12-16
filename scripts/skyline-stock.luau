local rb, fs = require("@lune/roblox"), require("@lune/fs")
local V, F = rb.Vector3.new, rb.CFrame
local stock = rb.Instance.new("Folder")
stock.Name = "SkylineStock"
local function source(id)
	return rb.deserializeModel(fs.readFile("build/supplied/" .. id .. ".rbxm"))[1]
end
local function mesh(p)
	assert(p.ClassName == "MeshPart", "expected mesh")
	local m = p:Clone()
	m:ClearAllChildren()
	for _, tag in m:GetTags() do
		m:RemoveTag(tag)
	end
	m.Anchored = true
	m.CanTouch = false
	m.CanQuery = true
	m.CanCollide = true
	m.CollisionFidelity = rb.Enum.CollisionFidelity.PreciseConvexDecomposition
	return m
end
local tower = mesh(source("8603984443"):FindFirstChild("ElectricalTowerGS01:0", true))
tower.Name = "Pylon"
tower.Size = V(46, 23, 132)
tower.CFrame = F.Angles(0, math.pi / 2, 0) * tower.CFrame.Rotation
tower.Parent = stock
local pack = source("8581118227")
local hull = rb.Instance.new("Model")
hull.Name = "Airliner"
hull.Parent = stock
local count = 0
for _, name in { "plane main body", "plane back", "plane semi back", "plane right wing", "plane left wing" } do
	for _, p in pack:FindFirstChild(name, true):GetDescendants() do
		if not p:IsA("MeshPart") then
			continue
		end
		local item = mesh(p)
		item.Size *= 0.48
		item.CFrame = p.CFrame.Rotation + (p.CFrame.Position - V(-124, 0, -117)) * 0.48
		item.Name = name
		item.Parent = hull
		count += 1
	end
end
assert(count == 25, "unexpected Flight 27 geometry")
fs.writeFile("kit/SkylineStock.rbxm", rb.serializeModel({ stock }))
print("Airliner meshes", count, "Tower", tower.MeshId)
