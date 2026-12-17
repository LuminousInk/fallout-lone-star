local rb, fs = require("@lune/roblox"), require("@lune/fs")
local V, F, A = rb.Vector3.new, rb.CFrame.new, rb.CFrame.Angles
local bank = rb.Instance.new("Folder")
bank.Name = "BadlandsStock"
local function read(id)
	return rb.deserializeModel(fs.readFile(".private/fallout16/" .. id .. ".rbxm"))[1]:GetChildren()[1]
end
local function strip(p)
	for _, tag in p:GetTags() do
		p:RemoveTag(tag)
	end
	for key in p:GetAttributes() do
		p:SetAttribute(key, nil)
	end
end
local function take(parent, group, name, solid, rotation)
	local m = rb.Instance.new("Model")
	m.Name = name
	local lo, hi = V(1e6, 1e6, 1e6), V(-1e6, -1e6, -1e6)
	for _, src in group:GetDescendants() do
		if not src:IsA("BasePart") or src.Transparency >= 0.98 or src:IsA("Seat") or src:IsA("VehicleSeat") then
			continue
		end
		local p = src:Clone()
		strip(p)
		for _, c in p:GetChildren() do
			if c:IsA("DataModelMesh") or c.ClassName == "Decal" or c:IsA("SurfaceAppearance") then
				c:ClearAllChildren()
				strip(c)
			else
				c:Destroy()
			end
		end
		p.Anchored = true
		p.CanTouch = false
		p.CanCollide = solid and p.Size.Magnitude > 4
		p.CanQuery = p.CanCollide
		p.CastShadow = p.Size.Magnitude > 2
		local cf = rotation * src.CFrame
		local half = (cf.RightVector:Abs() * p.Size.X + cf.UpVector:Abs() * p.Size.Y + cf.LookVector:Abs() * p.Size.Z)
			* 0.5
		lo, hi = lo:Min(cf.Position - half), hi:Max(cf.Position + half)
		p.CFrame = cf
		if name == "Sister" and src.Name == "Head" and not p:FindFirstChildOfClass("Decal") then
			local face = rb.Instance.new("Decal")
			face.Texture = "rbxasset://textures/face.png"
			face.Parent = p
		end
		p.Name = "Panel"
		p.Parent = m
	end
	if #m:GetChildren() == 0 then
		return
	end
	local center = V((lo.X + hi.X) / 2, lo.Y, (lo.Z + hi.Z) / 2)
	for _, p in m:GetChildren() do
		p.CFrame -= center
	end
	m:SetAttribute("Origin", center)
	m:SetAttribute("Span", hi - lo)
	m.WorldPivot = F()
	m.Parent = parent
	return m
end
local morph = read(1199692396).Normal
local boss = rb.Instance.new("Folder")
boss.Name = "Scrapjaw"
boss.Parent = bank
for key, joint in
	{
		Head_ = "Head",
		Torso_ = "UpperTorso",
		LeftArm = "LeftUpperArm",
		RightArm = "RightUpperArm",
		LeftLeg = "LeftUpperLeg",
		RightLeg = "RightUpperLeg",
	}
do
	local m = take(boss, morph[key], joint, false, A(0, -math.pi / 2, 0))
	local offset = m:GetAttribute("Origin") - V(-1.1, -0.638, -7.15)
	for _, p in m:GetChildren() do
		p.CFrame += offset
	end
end
local camp = rb.Instance.new("Folder")
camp.Name = "Outpost"
camp.Parent = bank
local lo, hi = V(1e5, 1e5, 1e5), V(-1e5, -1e5, -1e5)
for i, group in read(11533712815):GetChildren() do
	if not group:IsA("Model") or group:FindFirstChildWhichIsA("Humanoid", true) then
		continue
	end
	local m = take(camp, group, group.Name .. i, true, F())
	if m then
		local pos = m:GetAttribute("Origin")
		lo, hi = lo:Min(pos), hi:Max(pos)
	end
end
camp:SetAttribute("Center", (lo + hi) / 2)
local forge = take(bank, read(376735446)["Orc Forge"], "Forge", true, F())
local sister = take(bank, read(2786966058), "Sister", false, A(0, -math.pi / 2, 0))
assert(sister:FindFirstChildWhichIsA("Decal", true))
print(
	"Sister",
	#sister:GetChildren(),
	sister:GetAttribute("Span"),
	"forge",
	#forge:GetChildren(),
	"camp",
	#camp:GetChildren(),
	hi - lo
)
local bytes = rb.serializeModel({ bank })
local check = rb.deserializeModel(bytes)[1]
for _, v in check:GetDescendants() do
	assert(not v:IsA("LuaSourceContainer") and not v:IsA("JointInstance"))
end
fs.writeFile("kit/BadlandsStock.rbxm", bytes)
