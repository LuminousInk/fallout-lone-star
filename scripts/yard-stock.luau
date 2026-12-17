local rb, fs = require("@lune/roblox"), require("@lune/fs")
local V, F, A = rb.Vector3.new, rb.CFrame.new, rb.CFrame.Angles
local bank = rb.Instance.new("Folder")
bank.Name = "YardStock"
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
		if not src:IsA("BasePart") or src.Name == "ClickPart" or (name ~= "Bush" and src.Transparency >= 0.98) or src:IsA("Seat") or src:IsA("VehicleSeat") then
			continue
		end
		local p = src:Clone()
		strip(p)
		for _, c in p:GetChildren() do
			if c:IsA("DataModelMesh") or c:IsA("Decal") or c:IsA("Texture") or c:IsA("SurfaceAppearance") then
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
local function add(id, index, name)
	local src = read(id)
	if index then src = src:GetChildren()[index] end
	if src:IsA("BasePart") then
		local holder = rb.Instance.new("Folder")
		src.Parent = holder
		src = holder
	end
	local m = assert(take(bank, src, name, name ~= "Bush", F()))
	m:SetAttribute("Listing", tostring(id))
	print(name, m:GetAttribute("Span"):Ceil())
	return m
end

local gate = add(1425380377, nil, "Gate")
local panels = {}
for _, p in gate:GetChildren() do
	if p.Size.X > 11 and p.Size.Z > 11 then table.insert(panels, p) end
end
assert(#panels == 2)
local center = (panels[1].CFrame.Position + panels[2].CFrame.Position) / 2
for _, part in gate:GetChildren() do
	part.CFrame -= V(center.X, 0, center.Z)
end
gate:SetAttribute("Width", math.abs(panels[1].CFrame.X - panels[2].CFrame.X) + panels[1].Size.X)
for _, p in panels do
	p:SetAttribute("Slide", math.sign(p.CFrame.X - center.X))
end
add(7942654072, 1, "Loader")
add(92537461377809, 5, "Forklift")
add(92537461377809, 4, "Crane")
add(8027789247, 1, "Sunset")
add(14090992432, 3, "Bench")
add(14081044642, nil, "Cabinet")
add(377135574, nil, "Bush")
local bytes = rb.serializeModel({bank})
for _, v in rb.deserializeModel(bytes)[1]:GetDescendants() do
	assert(not v:IsA("LuaSourceContainer") and not v:IsA("JointInstance"))
end
fs.writeFile("kit/YardStock.rbxm", bytes)
