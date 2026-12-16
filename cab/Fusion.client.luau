-- A local visual follows the streamed, server-owned collision model.
local asset = game:GetService("AssetService")
local encoding = game:GetService("EncodingService")
local data = encoding:Base64Decode(buffer.fromstring(require(script.Parent.Fusion0) .. require(script.Parent.Fusion1)))
local nv, nf = buffer.readu16(data, 0), buffer.readu16(data, 2)
assert(nf < 20000 and buffer.len(data) == 4 + 6 * (nv + nf), "Invalid train geometry")
local mesh
local function build()
	mesh = assert(asset:CreateEditableMesh(), "Mesh budget unavailable")
	local vertex = {}
	local index = 4
	local slice = os.clock()
	local function budget()
		if os.clock() - slice >= 0.003 then
			task.wait()
			slice = os.clock()
		end
	end
	for i = 0, nv - 1 do
		vertex[i] = mesh:AddVertex(
			Vector3.new(buffer.readi16(data, index), buffer.readi16(data, index + 2), buffer.readi16(data, index + 4))
				/ 512
		)
		index += 6
		if i % 64 == 63 then
			budget()
		end
	end
	for i = 1, nf do
		mesh:AddTriangle(
			vertex[buffer.readu16(data, index)],
			vertex[buffer.readu16(data, index + 2)],
			vertex[buffer.readu16(data, index + 4)]
		)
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
	part.Color = Color3.fromRGB(196, 99, 41)
	part.Material = Enum.Material.Metal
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
