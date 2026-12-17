-- Offline Creator Store intake. Never run imported character controllers.
local rb, fs = require("@lune/roblox"), require("@lune/fs")
local ids =
	"5864631043 3924238625 10834903291 2514912820 14404618646 86373893517742 121862830213667 10816972274 2634063761 2634090442 10835576795 2634042896 10825050950 10834664341 2634007357 2634025261 4898963707 3924234975 12973853109 5333150509 5333187845 4961530130 5561799749 2635158944 15628216582 5561590843 7450405445 14776506955 6566750082 10817318984 9443891346 6907700426 129632369472672 5708671989 10232339680 4929486819 85549144682884 5189170016"
local frontier = require("@lune/process").args[1] == "frontier"
if frontier then
	ids = "10075631926 5548035445 12005693785 138706089383799 2836790988 121265943696500 73426380112690 2669276207 6482838225 2515051629 2637498203 115318395690689 2633979527 73940446093300 8294284058 4725588371 4729368098"
end
local bank = rb.Instance.new("Folder")
bank.Name = if frontier then "FrontierStock" else "RoadCrewStock"
local seen = {}
local limbs = { "Head", "UpperTorso", "LowerTorso", "HumanoidRootPart" }
for _, side in { "Left", "Right" } do
	for _, part in { "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot" } do
		table.insert(limbs, side .. part)
	end
end
local function intake(m, id)
	if not m:FindFirstChildOfClass("Humanoid") then
		return
	end
	local nodes, proportions, signature = {}, 0, {}
	for _, name in limbs do
		local p = m:FindFirstChild(name)
		if not p or not p:IsA("BasePart") then
			return
		end
		nodes[p] = true
		local scale = p:FindFirstChild("AvatarPartScaleType")
		if scale and scale:IsA("StringValue") and scale.Value:match("^Proportions") then
			proportions += 1
		end
		if p:IsA("MeshPart") then
			table.insert(signature, p.MeshId .. p.TextureID .. tostring(p.Color))
		end
	end
	if (not frontier and proportions < 14) or (frontier and #signature == 0) then
		return
	end
	local reached = { [m.HumanoidRootPart] = true }
	local joints = {}
	for _, v in m:GetDescendants() do
		if v:IsA("Motor6D") and nodes[v.Part0] and nodes[v.Part1] then
			table.insert(joints, v)
		end
	end
	if frontier and #joints ~= 15 then return end
	for _ = 1, 15 do
		for _, j in joints do
			if reached[j.Part0] then
				reached[j.Part1] = true
			end
		end
	end
	for node in nodes do
		if not reached[node] then
			return
		end
	end
	for _, obj in m:GetDescendants() do
		if obj:IsA("Shirt") then
			table.insert(signature, obj.ShirtTemplate)
		elseif obj:IsA("Pants") then
			table.insert(signature, obj.PantsTemplate)
		elseif obj:IsA("Decal") and obj.Parent == m.Head then
			table.insert(signature, obj.Texture)
		elseif obj:IsA("SurfaceAppearance") then
			table.insert(signature, obj.ColorMap)
		end
	end
	local key = table.concat(signature, "|")
	if seen[key] then
		bank:SetAttribute("Source_" .. id, seen[key])
		return
	end

	local rig = m:Clone()
	local function clean(parent)
		for _, p in parent:GetChildren() do
			local body = parent == rig
				and table.find(limbs, p.Name)
				and (p.ClassName == "MeshPart" or p.ClassName == "Part")
			local good = body
				or p:IsA("Motor6D")
				or p:IsA("Attachment")
				or p:IsA("SurfaceAppearance")
				or p:IsA("DataModelMesh")
				or p:IsA("Decal")
				or p:IsA("Shirt")
				or p:IsA("Pants")
				or p:IsA("BodyColors")
				or p:IsA("StringValue") and p.Name == "AvatarPartScaleType"
			if not good then
				p:Destroy()
				continue
			end
			if body then
				p.Anchored = p.Name == "HumanoidRootPart"
				p.Massless = not p.Anchored
				p.CanCollide = false
				p.CanTouch = false
				p.CanQuery = false
			end
			for _, tag in p:GetTags() do
				p:RemoveTag(tag)
			end
			for attr in p:GetAttributes() do
				if not string.match(string.upper(attr), "^RBX") then p:SetAttribute(attr, nil) end
			end
			clean(p)
		end
	end
	clean(rig)
	for _, j in rig:GetDescendants() do
		if j:IsA("Motor6D") and (not j.Part0 or not j.Part1 or j.Part0.Parent ~= rig or j.Part1.Parent ~= rig) then
			j:Destroy()
		end
	end
	for _, tag in rig:GetTags() do
		rig:RemoveTag(tag)
	end
	for attr in rig:GetAttributes() do
		if not string.match(string.upper(attr), "^RBX") then rig:SetAttribute(attr, nil) end
	end
	if frontier then
		for _, motor in rig:GetDescendants() do
			if motor:IsA("Motor6D") then
				motor.Parent = motor.Part1
			end
		end
		local driver = rb.Instance.new("AnimationController")
		driver.Parent = rig
		rb.Instance.new("Animator").Parent = driver
	end
	rig.PrimaryPart = rig.HumanoidRootPart
	rig.Name = id
	local n = 1
	while bank:FindFirstChild(rig.Name) do
		n += 1
		rig.Name = id .. "_" .. n
	end
	rig:SetAttribute("StoreId", id)
	rig.Parent = bank
	seen[key] = rig.Name
	bank:SetAttribute("Source_" .. id, rig.Name)
	print(rig.Name, m.Name)
end
for id in ids:gmatch("%d+") do
	local data = rb.deserializeModel(fs.readFile(".private/fallout16/" .. id .. ".rbxm"))[1]
	for _, m in data:GetDescendants() do
		if m:IsA("Model") and m:FindFirstChild("UpperTorso") then
			intake(m, id)
		end
	end
end
local bytes = rb.serializeModel({ bank })
local check = rb.deserializeModel(bytes)[1]
for _, m in check:GetChildren() do
	local n = 0
	for _, v in m:GetDescendants() do
		assert(not v:IsA("LuaSourceContainer"))
		if v:IsA("Motor6D") then
			n += 1
		end
	end
	assert(n >= 15, m.Name)
end
print("verified", #check:GetChildren(), #bytes)
fs.writeFile("kit/" .. bank.Name .. ".rbxm", bytes)
