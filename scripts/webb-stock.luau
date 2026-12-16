local rb, fs = require("@lune/roblox"), require("@lune/fs")
local V = rb.Vector3.new
local kit = rb.Instance.new("Folder")
kit.Name = "WebbStock"
local function import(id, group, key, expected)
	local source = rb.deserializeModel(fs.readFile("build/supplied/" .. id .. ".rbxm"))[1]
	local pack = assert(source:FindFirstChild(group, true), group)
	local model = rb.Instance.new("Model")
	model.Name = key
	model.Parent = kit
	model:SetAttribute("PackId", id)
	local lo, hi = V(1e6, 1e6, 1e6), V(-1e6, -1e6, -1e6)
	for _, p in pack:GetDescendants() do
		if not p:IsA("BasePart") or p.Transparency >= 1 then
			continue
		end
		local item = p:Clone()
		for _, c in item:GetChildren() do
			if
				c.ClassName == "SpecialMesh"
				or c.ClassName == "SurfaceAppearance"
				or c.ClassName == "Texture"
				or c.ClassName == "Decal"
			then
				c:ClearAllChildren()
			else
				c:Destroy()
			end
		end
		for _, tag in item:GetTags() do
			item:RemoveTag(tag)
		end
		item.Anchored = true
		item.CanTouch = false
		item.CanCollide = item.Size.Magnitude > 5
		item.CanQuery = item.CanCollide
		item.CastShadow = item.Size.Magnitude > 3
		if item:IsA("MeshPart") then
			item.CollisionFidelity = rb.Enum.CollisionFidelity.PreciseConvexDecomposition
		end
		local cf = item.CFrame
		local half = (
			cf.RightVector:Abs() * item.Size.X
			+ cf.UpVector:Abs() * item.Size.Y
			+ cf.LookVector:Abs() * item.Size.Z
		) * 0.5
		lo, hi = lo:Min(cf.Position - half), hi:Max(cf.Position + half)
		item.Parent = model
	end
	local center = (hi + lo) * 0.5
	for _, part in model:GetChildren() do
		part.CFrame -= V(center.X, lo.Y, center.Z)
	end
	model:SetAttribute("Span", hi - lo)
	print(key, #model:GetChildren(), hi - lo)
	assert(#model:GetChildren() == expected, "asset changed")
end
import("129964071449311", "Fallout 4 US Tank (Paintable)", "Wreck", 123)
import("8634056928", "open wings", "W19", 30)
import("8634056928", "folded wings", "W08", 28)
fs.writeFile("kit/WebbStock.rbxm", rb.serializeModel({ kit }))
