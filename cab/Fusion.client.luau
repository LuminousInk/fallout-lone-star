-- A local visual follows the streamed, server-owned collision model.
local asset = game:GetService("AssetService")
local encoding = game:GetService("EncodingService")
local data = encoding:Base64Decode(buffer.fromstring(require(script.Parent.Fusion0) .. require(script.Parent.Fusion1)))
local nv, nf = buffer.readu16(data, 0), buffer.readu16(data, 2)
assert(nf < 20000 and buffer.len(data) == 4 + 6 * (nv + nf), "Invalid train geometry")
local mesh
-- Local +Z points at the pilot. The mesh origin sits 15.3 studs above rail.
local function paint(x, y, z)
	local height = y + 15.3
	local radius = math.sqrt(x * x + y * y)
	local streak = math.noise(x * 0.65, y * 0.1, z * 0.65)
	local wear = math.noise(x * 0.19, y * 0.28, z * 0.19) + 0.52 * streak
	local finish
	if height < 6.6 then
		finish = if z > 48 then 4 else 1 -- pilot and running gear
	elseif z > 46 and radius < 6 then
		finish = if radius < 3 then 6 else 1 -- cold reactor insert
	elseif height < 8.2 or (z > 45 and radius < 8.5) then
		finish = 5 -- worn yellow sill and pilot ring
	elseif height > 23 or (z < -30 and height > 18 and height < 24) then
		finish = 1 -- chimney soot and cab glass
	elseif z < -29 or z > 42 then
		finish = 4
	elseif (z + 25) % 11 < 1.7 or math.abs(x) > 7 then
		finish = 2 -- jacket collars and side pipes
	else
		finish = 3
	end
	if wear > 0.38 or (height < 4 and wear > 0.13) then
		finish = 7
	end
	local shade = math.clamp(math.floor(3.5 + wear * 4 + streak * 3), 0, 7)
	return (finish - 1) * 8 + shade + 1
end
local function build()
	mesh = assert(asset:CreateEditableMesh(), "Mesh budget unavailable")
	local vertex, color, palette = {}, {}, {}
	for _, base in {
		Color3.fromRGB(49, 47, 43),
		Color3.fromRGB(117, 111, 97),
		Color3.fromRGB(72, 93, 93),
		Color3.fromRGB(146, 65, 44),
		Color3.fromRGB(209, 157, 77),
		Color3.fromRGB(124, 164, 160),
		Color3.fromRGB(115, 68, 43),
	} do
		for shade = 0, 7 do
			local k = 0.67 + shade * 0.09
			table.insert(palette, mesh:AddColor(Color3.new(base.R * k, base.G * k, base.B * k), 1))
		end
	end
	local index = 4
	local slice = os.clock()
	local function budget()
		if os.clock() - slice >= 0.003 then
			task.wait()
			slice = os.clock()
		end
	end
	for i = 0, nv - 1 do
		local p = Vector3.new(buffer.readi16(data, index), buffer.readi16(data, index + 2), buffer.readi16(data, index + 4)) / 512
		vertex[i] = mesh:AddVertex(p)
		color[i] = palette[paint(p.X, p.Y, p.Z)]
		index += 6
		if i % 64 == 63 then
			budget()
		end
	end
	for i = 1, nf do
		local a, b, c = buffer.readu16(data, index), buffer.readu16(data, index + 2), buffer.readu16(data, index + 4)
		local face = mesh:AddTriangle(vertex[a], vertex[b], vertex[c])
		mesh:SetFaceColors(face, { color[a], color[b], color[c] })
		index += 6
		if i % 64 == 63 then
			budget()
		end
	end
	-- Freeze topology once built to release the editable mesh allocation.
	local fixed = asset:CreateEditableMeshAsync(Content.fromObject(mesh), { FixedSize = true })
	if fixed then
		mesh:Destroy()
		mesh = fixed
	end
	local part = asset:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = Enum.CollisionFidelity.Box })
	part.Name = "No 6 • Fusion"
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Color = Color3.new(1, 1, 1)
	part.Material = Enum.Material.Concrete
	part:SetAttribute("Triangles", nf)
	return part
end
local yard = workspace:WaitForChild("Boneyard")
-- A streamed train can be absent until the player reaches the yard.
while not yard:FindFirstChild("Locomotive_No_6") do
	yard.ChildAdded:Wait()
end
local ok, skin = pcall(build)
if not ok then
	if mesh then
		mesh:Destroy()
	end
	warn("Using locomotive proxy", skin)
	return
end
local function refresh()
	local train = yard:FindFirstChild("Locomotive_No_6")
	local spine = train and train:FindFirstChild("Spine")
	if not spine then
		skin.Parent = nil
		return
	end
	skin.CFrame = spine.CFrame * CFrame.new(0, 11.3, 0)
	skin.Parent = workspace
	for _, part in train:GetChildren() do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = 1
		end
	end
end
yard.ChildAdded:Connect(refresh)
yard.ChildRemoved:Connect(refresh)
refresh()
