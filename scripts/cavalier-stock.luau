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

-- Only the two hand groups. Their hidden Middle parts define grip space.
local pack = rb.deserializeModel(fs.readFile("build/supplied/14964398708.rbxm"))[1]:FindFirstChild("X-03", true)
local gloves = rb.Instance.new("Folder")
gloves.Name = "GauntletStock"
for key, side in { lhand = "Left", rhand = "Right" } do
	local hand = pack[key]
	local count = 0
	for _, piece in hand:GetChildren() do
		if piece:IsA("MeshPart") and piece.Transparency < 1 then
			local panel = piece:Clone()
			panel:ClearAllChildren()
			for _, tag in panel:GetTags() do
				panel:RemoveTag(tag)
			end
			for attr in panel:GetAttributes() do
				panel:SetAttribute(attr, nil)
			end
			panel.CFrame = hand.Middle.CFrame:ToObjectSpace(piece.CFrame)
			panel.Name = side .. "Hand"
			panel.Anchored = true
			panel.CanCollide = false
			panel.CanTouch = false
			panel.CanQuery = false
			panel.Parent = gloves
			count += 1
		end
	end
	assert(count == 3)
end
fs.writeFile("kit/GauntletStock.rbxm", rb.serializeModel({ gloves }))
print("Paired gauntlets: six panels")
