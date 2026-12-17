-- Build a display-only kit. Copy visible geometry, never the rig or scripts.
local rb, fs = require("@lune/roblox"), require("@lune/fs")
local function read(path)
	return rb.deserializeModel(fs.readFile(path .. ".rbxm"))[1]
end
local bank = rb.Instance.new("Folder")
bank.Name = "RegisterStock"
local function add(src, key, basis)
	local m = rb.Instance.new("Model")
	m.Name = key
	local n = 0
	for _, v in src:GetDescendants() do
		if not v:IsA("BasePart") or v.Transparency >= 1 or (key == "PipBoy" and not v:IsA("MeshPart")) then
			continue
		end
		local p = v:Clone()
		for _, c in p:GetChildren() do
			if c:IsA("DataModelMesh") or c:IsA("SurfaceAppearance") or c:IsA("Decal") then
				c:ClearAllChildren()
			else
				c:Destroy()
			end
		end
		for _, item in { p, table.unpack(p:GetChildren()) } do
			for _, tag in item:GetTags() do
				item:RemoveTag(tag)
			end
			for attr in item:GetAttributes() do
				item:SetAttribute(attr, nil)
			end
		end
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.CFrame = basis:ToObjectSpace(v.CFrame)
		p.Parent = m
		n += 1
	end
	assert(n > 0)
	print(key, n)
	m.WorldPivot = rb.CFrame.new()
	m.Parent = bank
end
local crew = read("kit/RoadCrewStock")
for key, id in { Scout = "5864631043", Guard = "85549144682884", Mechanic = "6566750082" } do
	local src = crew[id]
	add(src, key, src.Head.CFrame)
end
local pip = read("build/supplied/15948752459").Low
add(pip, "PipBoy", rb.CFrame.new(pip.MainBody_low.CFrame.Position))
local road = read("kit/RoadStock")
for _, key in { "Toolbox", "Workbench", "Jeep" } do
	add(road[key], key, rb.CFrame.new())
end
for _, p in bank:GetDescendants() do
	assert(not p:IsA("LuaSourceContainer") and not p:IsA("JointInstance"))
end
fs.writeFile("kit/RegisterStock.rbxm", rb.serializeModel({ bank }))
