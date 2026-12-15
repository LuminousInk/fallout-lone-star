-- Build each wagon once per client. A streamed car keeps its server collision parts.
local tags = game:GetService("CollectionService")
local asset = game:GetService("AssetService")
local encoding = game:GetService("EncodingService")
local bank = script.Parent:WaitForChild("Wagons")
local templates = {}
local skins = {}
local function prepare(source, mesh)
	local bytes = encoding:Base64Decode(buffer.fromstring(require(source)))
	local count, faces = buffer.readu16(bytes, 0), buffer.readu16(bytes, 2)
	assert(buffer.len(bytes) == 4 + 6 * count + 9 * faces and faces < 20000, "Invalid freight data")
	local v, ids, colors = {}, {}, {}
	local lo, hi = Vector3.one * 100, -Vector3.one * 100
	local k = 4
	local slice = os.clock()
	local function budget()
		if os.clock() - slice >= 0.003 then
			task.wait()
			slice = os.clock()
		end
	end
	for i = 0, count - 1 do
		local p = Vector3.new(buffer.readi16(bytes, k), buffer.readi16(bytes, k + 2), buffer.readi16(bytes, k + 4))
			/ 512
		lo, hi = lo:Min(p), hi:Max(p)
		v[i] = p
		ids[i] = mesh:AddVertex(p)
		k += 6
		if i % 64 == 63 then
			budget()
		end
	end
	for i = 1, faces do
		local a, b, c = buffer.readu16(bytes, k), buffer.readu16(bytes, k + 2), buffer.readu16(bytes, k + 4)
		local normal = (v[b] - v[a]):Cross(v[c] - v[a])
		if normal.Magnitude > 0 then
			local face = mesh:AddTriangle(ids[a], ids[b], ids[c])
			local n = mesh:AddNormal(normal.Unit)
			mesh:SetFaceNormals(face, { n, n, n })
			local r, g, blue = buffer.readu8(bytes, k + 6), buffer.readu8(bytes, k + 7), buffer.readu8(bytes, k + 8)
			local index = r * 65536 + g * 256 + blue
			local color = colors[index] or mesh:AddColor(Color3.fromRGB(r, g, blue), 1)
			colors[index] = color
			mesh:SetFaceColors(face, { color, color, color })
		end
		k += 9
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
	part.Name = source.Name
	part.Color = Color3.new(1, 1, 1)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	return { part = part, mesh = mesh, offset = CFrame.new((lo + hi) / 2 - Vector3.new(0, 2.65, 0)) }
end
local function display(model)
	if skins[model] or not model:IsDescendantOf(workspace) then
		return
	end
	local template = templates[model:GetAttribute("Wagon")]
	local base = model:FindFirstChild("Underframe")
	if not template or not base then
		return
	end
	local skin = template.part:Clone()
	skin.CFrame = base.CFrame * template.offset
	skin.Parent = workspace
	skins[model] = skin
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") then
			child.LocalTransparencyModifier = 1
		end
	end
end
tags:GetInstanceAddedSignal("StrawnWagon"):Connect(display)
tags:GetInstanceRemovedSignal("StrawnWagon"):Connect(function(model)
	local skin = skins[model]
	if skin then
		skin:Destroy()
		skins[model] = nil
	end
end)
for _, source in bank:GetChildren() do
	local mesh
	local ok, result = pcall(function()
		mesh = assert(asset:CreateEditableMesh(), "No available mesh memory")
		return prepare(source, mesh)
	end)
	if ok then
		templates[source.Name] = result
		for _, model in tags:GetTagged("StrawnWagon") do
			display(model)
		end
	else
		if mesh then
			mesh:Destroy()
		end
		warn("Keeping freight proxy", source.Name, result)
	end
end
