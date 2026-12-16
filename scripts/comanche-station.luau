-- Input is the unmodified Red Rocket pack extracted from Requested-Models.zip.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local source = rb.deserializeModel(fs.readFile("build/supplied/7924004700.rbxm"))[1]
local stop = assert(source:FindFirstChild("Red Rocket Truck Stop", true))
local model = rb.Instance.new("Model")
model.Name = "ComancheStation"
model:SetAttribute("PackId", "7924004700")
local v, cf = rb.Vector3.new, rb.CFrame
local low, high = v(1e5, 1e5, 1e5), v(-1e5, -1e5, -1e5)
local count = 0
for _, p in stop:GetChildren() do
	if p.ClassName ~= "Part" and p.ClassName ~= "MeshPart" then
		continue
	end
	for _, child in p:GetChildren() do
		if child.ClassName ~= "Texture" then
			child:Destroy()
		end
	end
	p.Anchored = true
	p.CanTouch = false
	p.CanCollide = p:IsA("MeshPart")
	p.CanQuery = p.CanCollide
	if p:IsA("MeshPart") then
		count += 1
		p.CollisionFidelity = rb.Enum.CollisionFidelity.PreciseConvexDecomposition
	end
	p.CFrame = cf.Angles(0, math.pi / 2, 0) * p.CFrame
	for x = -1, 1, 2 do
		for y = -1, 1, 2 do
			for z = -1, 1, 2 do
				local point = p.CFrame * (p.Size * v(x, y, z) * 0.5)
				low, high = low:Min(point), high:Max(point)
			end
		end
	end
	p.Parent = model
end
assert(count == 13 and #model:GetChildren() == 20, "Expected 13 meshes and seven surfaces")
local center = (low + high) * 0.5
local scale = 89 / (high.Z - low.Z)
for _, p in model:GetChildren() do
	p.CFrame = p.CFrame.Rotation + (p.CFrame.Position - v(center.X, low.Y, center.Z)) * scale
	p.Size *= scale
	for _, texture in p:GetChildren() do
		texture.StudsPerTileU *= scale
		texture.StudsPerTileV *= scale
	end
end
print("ComancheStation", count, (high - low) * scale)
fs.writeFile("kit/ComancheStation.rbxm", rb.serializeModel({ model }))
