local rb, fs = require("@lune/roblox"), require("@lune/fs")
local suit = rb.deserializeModel(fs.readFile("build/supplied/118901277308879.rbxm"))[1]
	:FindFirstChild("Frank_Horrigan", true)
local stock = rb.Instance.new("Folder")
stock.Name = "ArmorStock"
local function add(name, source)
	local p = source:Clone()
	p:ClearAllChildren()
	for _, tag in p:GetTags() do
		p:RemoveTag(tag)
	end
	for key in p:GetAttributes() do
		p:SetAttribute(key, nil)
	end
	p.Name = name
	p.Anchored = true
	p.Massless = true
	p.CanTouch = false
	p.CanQuery = false
	p.CanCollide = false
	p.CastShadow = false
	p.CFrame = rb.CFrame.Angles(0, math.pi, 0) * rb.CFrame.new(-45.21456, -98.63813, 1.8030167) * source.CFrame
	p.Parent = stock
end
add("Helmet", suit.Head.Helment)
add("Visor", suit.Head.Helment.Handle)
add("Chest", suit.UpperTorso.Chest_Plate)
add("Shoulders", suit.UpperTorso.Shoulder_Guard)
add("Belt", suit.LowerTorso.Handle)
for _, part in suit:GetChildren() do
	if part:IsA("MeshPart") then
		add(part.Name, part)
		local body = stock[part.Name]
		body.Color = rb.Color3.fromRGB(65, 63, 58)
		body.Material = rb.Enum.Material.Metal
	end
end
assert(#stock:GetChildren() == 20)
-- Strip baked faction markings from the cuirass and pauldrons.
for _, part in { stock.Chest, stock.Shoulders } do
	part.TextureID = ""
	part.Color = rb.Color3.fromRGB(76, 75, 70)
	part.Material = rb.Enum.Material.Metal
end
local prop = rb.deserializeModel(fs.readFile(".private/fallout16/320544239.rbxm"))[1]
local gun = rb.Instance.new("Folder")
gun.Name = "Minigun"
gun.Parent = stock
local origin = rb.CFrame.new(-101, 109, -176.5)
for _, piece in prop:GetDescendants() do
	if piece:IsA("BasePart") then
		add("MinigunPart", piece)
		local part = stock.MinigunPart
		part.CFrame = rb.CFrame.Angles(0, math.pi / 2, 0) * origin:ToObjectSpace(piece.CFrame)
		part.Parent = gun
	end
end
assert(#gun:GetChildren() == 84)
print("Minigun", #gun:GetChildren())
fs.writeFile("kit/ArmorStock.rbxm", rb.serializeModel({ stock }))
print("Armor panels", #stock:GetChildren())
