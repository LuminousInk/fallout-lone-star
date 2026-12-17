local rb, fs = require("@lune/roblox"), require("@lune/fs")
local function read(id)
	return rb.deserializeModel(fs.readFile("build/supplied/" .. id .. ".rbxm"))[1]
end
local bank = rb.Instance.new("Folder")
bank.Name = "CounterStock"
local pack = read("14964398708")
local guns = pack:FindFirstChild("Guns fallout", true)
local camp = read("287494442")
local V, F, A = rb.Vector3.new, rb.CFrame.new, rb.CFrame.Angles
local function copy(src, m, cf)
	local p = src:Clone()
	for _, c in p:GetChildren() do
		if c:IsA("DataModelMesh") or c:IsA("SurfaceAppearance") or c:IsA("Decal") then
			c:ClearAllChildren()
		else
			c:Destroy()
		end
	end
	for _, v in { p, table.unpack(p:GetChildren()) } do
		for _, tag in v:GetTags() do
			v:RemoveTag(tag)
		end
		for key in v:GetAttributes() do
			v:SetAttribute(key, nil)
		end
	end
	p.CFrame = cf
	p.Anchored = true
	p.CanTouch = false
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	p.Parent = m
	return p
end
local bot = rb.Instance.new("Model")
bot.Name = "Service"
local low = math.huge
local robot = pack:FindFirstChild("Protectron", true)
for _, src in robot:GetDescendants() do
	if src:IsA("BasePart") and src.Transparency < 1 then
		local cf = A(0, -math.pi / 2, 0) * (src.CFrame - robot.Torso.CFrame.Position)
		local half = (
			cf.RightVector:Abs() * src.Size.X
			+ cf.UpVector:Abs() * src.Size.Y
			+ cf.LookVector:Abs() * src.Size.Z
		) / 2
		low = math.min(low, cf.Y - half.Y)
		copy(src, bot, cf)
	end
end
for _, p in bot:GetChildren() do
	p.CFrame -= V(0, low, 0)
end
-- Preserve the four R6 limb appearances without importing the source controller.
for _, src in robot:GetChildren() do
	if src:IsA("CharacterMesh") then
		local limb = rb.Instance.new("CharacterMesh")
		limb.BodyPart = src.BodyPart
		limb.MeshId = src.MeshId
		limb.BaseTextureId = src.BaseTextureId
		limb.OverlayTextureId = src.OverlayTextureId
		limb.Parent = bot
	end
end
assert(#bot:GetChildren() == 20)
bot.WorldPivot = F()
bot.Parent = bank
print("Service", #bot:GetChildren())
for key, name in
	{
		Sidearm = "Meshes/10mm pistol (2)",
		Heavy = "Fat Man",
		Hunter = "Hunting shotgun",
		Long = "Meshes/Antimat",
		Carbine = "MeshPart",
		Laser = "AER-9",
		Revolver = "Revolver",
		BB = "BB gun",
	}
do
	local src = (if key == "Revolver" or key == "BB" then camp else guns):FindFirstChild(name, true)
	local m = rb.Instance.new("Model")
	m.Name = key
	local rot = if key == "Heavy" then A(math.pi / 2, 0, 0) elseif src:IsA("MeshPart") then A(0, math.pi / 2, 0) else F()
	local p = copy(src, m, F() * rot)
	p.Name = "Handle"
	if key == "Sidearm" or key == "Carbine" then
		local sub = guns:FindFirstChild(if key == "Sidearm" then "Meshes/10mm pistol clip" else "Mag", true)
		local offset = src.CFrame:ToObjectSpace(sub.CFrame)
		if offset.Position.Magnitude < 3 then
			copy(sub, m, rot * offset)
		end
	end
	m.WorldPivot = F()
	m.Parent = bank
	print(key, #m:GetChildren())
end
for _, p in bank:GetDescendants() do
	assert(not p:IsA("LuaSourceContainer") and not p:IsA("JointInstance") and not p:IsA("Fire"))
end
fs.writeFile("kit/CounterStock.rbxm", rb.serializeModel({ bank }))
