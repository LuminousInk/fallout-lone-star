local rb, fs = require("@lune/roblox"), require("@lune/fs")
local id = "113154974223040"
local source = rb.deserializeModel(fs.readFile(".private/fallout16/" .. id .. ".rbxm"))[1].Armor
local stock = rb.Instance.new("Folder")
stock.Name = "CavalierStock"
stock:SetAttribute("StoreId", id)
-- Pose relative to the source mannequin's chest, facing Roblox forward.
local origin = rb.CFrame.new(-11.356, 3, -4.14) * rb.CFrame.Angles(0, math.pi, 0)
for _, name in { "Vest", "Back", "LLeg", "RR", "LArm", "RArm" } do
	local piece = source[name]
	assert(piece:IsA("MeshPart"))
	local p = piece:Clone()
	p:ClearAllChildren()
	local finish = piece:FindFirstChildOfClass("SurfaceAppearance"):Clone()
	finish:ClearAllChildren()
	finish.Parent = p
	for _, obj in { p, finish } do
		for _, tag in obj:GetTags() do
			obj:RemoveTag(tag)
		end
		for key in obj:GetAttributes() do
			obj:SetAttribute(key, nil)
		end
	end
	p.CFrame = origin:ToObjectSpace(piece.CFrame)
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.Parent = stock
end
local data = rb.serializeModel({ stock })
local check = rb.deserializeModel(data)[1]
assert(#check:GetChildren() == 6 and #check:GetDescendants() == 12)
fs.writeFile("kit/CavalierStock.rbxm", data)
print("Cavalier: six panels, six surface appearances")

-- The supplied X-03 has an invisible head datum and sixteen visible panels.
local pack = rb.deserializeModel(fs.readFile("build/supplied/14964398708.rbxm"))[1]
local helmet = pack:FindFirstChild("X-03", true).Helmet
local shell = rb.Instance.new("Folder")
shell.Name = "RescueHelmet"
shell:SetAttribute("StoreId", "14964398708")
for _, piece in helmet:GetChildren() do
	if piece:IsA("MeshPart") and piece.Transparency < 1 then
		local panel = piece:Clone()
		panel:ClearAllChildren()
		for _, tag in panel:GetTags() do
			panel:RemoveTag(tag)
		end
		for key in panel:GetAttributes() do
			panel:SetAttribute(key, nil)
		end
		panel.CFrame = helmet.Middle.CFrame:ToObjectSpace(piece.CFrame)
		panel.Anchored = true
		panel.CanCollide = false
		panel.CanTouch = false
		panel.CanQuery = false
		panel.Massless = true
		panel.Parent = shell
	end
end
local bytes = rb.serializeModel({ shell })
assert(#rb.deserializeModel(bytes)[1]:GetDescendants() == 16)
fs.writeFile("kit/RescueHelmet.rbxm", bytes)
print("X-03: sixteen helmet panels")
