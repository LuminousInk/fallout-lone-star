-- Both supplied packs contain the same twelve shop variants.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local v = rb.Vector3.new
local stock = rb.Instance.new("Folder")
stock.Name = "BrickStock"
local names = {
	"brick shop",
	"brick shop2",
	"brick shop3",
	"brick shop4",
	"brick shop5",
	"brick shop6",
	"brick shop 7",
	"brick shop 8",
	"brick shop 9",
	"brick shop 10",
	"wood brick7",
	"brick shop2 Destroyed",
}
local total = 0
for batch, id in { "8812190537", "12015661880" } do
	local root = rb.deserializeModel(fs.readFile("build/supplied/" .. id .. ".rbxm"))[1]
	for i, name in names do
		if (i <= 6) ~= (batch == 1) then
			continue
		end
		local source = assert(root:FindFirstChild(name, true), name)
		local model = rb.Instance.new("Model")
		model.Name = "BrickShop" .. i
		model:SetAttribute("PackId", id)
		model:SetAttribute("SourceName", name)
		local lo, hi = v(1e6, 1e6, 1e6), v(-1e6, -1e6, -1e6)
		for _, part in source:GetDescendants() do
			if part.ClassName ~= "MeshPart" then
				continue
			end
			local p = part:Clone()
			p:ClearAllChildren()
			for _, tag in p:GetTags() do
				p:RemoveTag(tag)
			end
			p.Anchored = true
			p.CanTouch = false
			p.CanCollide = p.Size.Magnitude > 3
			p.CanQuery = p.CanCollide
			p.CastShadow = p.Size.Magnitude > 4
			p.CollisionFidelity = rb.Enum.CollisionFidelity.PreciseConvexDecomposition
			for x = -1, 1, 2 do
				for y = -1, 1, 2 do
					for z = -1, 1, 2 do
						local q = p.CFrame * (v(x, y, z) * p.Size * 0.5)
						lo, hi = lo:Min(q), hi:Max(q)
					end
				end
			end
			p.Parent = model
			total += 1
		end
		local center = (hi + lo) * 0.5
		-- The authored +X storefront sits above a deep concrete basement.
		local offset = v(center.X, lo.Y + 10.4, center.Z)
		local turn = rb.CFrame.Angles(0, -math.pi / 2, 0)
		for _, p in model:GetChildren() do
			p.CFrame = turn * (p.CFrame - offset)
		end
		local size = hi - lo
		model:SetAttribute("Span", v(size.Z, size.Y - 10.4, size.X))
		model.Parent = stock
	end
end
assert(total == 106, "expected 106 shop meshes")
fs.writeFile("kit/BrickStock.rbxm", rb.serializeModel({ stock }))
print(#stock:GetChildren(), total)
