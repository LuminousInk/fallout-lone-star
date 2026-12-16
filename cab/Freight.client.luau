-- Stream a single local template for each wagon style currently in view.
local tags = game:GetService("CollectionService")
local asset = game:GetService("AssetService")
local encoding = game:GetService("EncodingService")
local bank = script.Parent:WaitForChild("Wagons")
local templates = {}
local skins = {}
local function prepare(source, record)
	local mesh = assert(asset:CreateEditableMesh(), "No available mesh memory")
	record.mesh = mesh
	local bytes = encoding:Base64Decode(buffer.fromstring(require(source)))
	local count, faces = buffer.readu16(bytes, 0), buffer.readu16(bytes, 2)
	assert(buffer.len(bytes) == 4 + 6 * count + 9 * faces and faces < 20000, "Invalid freight data")
	local v, ids, colors = {}, {}, {}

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
		record.mesh = fixed
	end
	local part = asset:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = Enum.CollisionFidelity.Box })
	record.part = part
	part.Name = source.Name
	part.Color = Color3.new(1, 1, 1)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
end
local function release(record)
	if record.part then
		record.part:Destroy()
	end
	if record.mesh then
		record.mesh:Destroy()
	end
end

local function display(model, template)
	local base = model:FindFirstChild("Underframe")
	if skins[model] or not base or not model:IsDescendantOf(workspace) then
		return
	end
	local skin = template.part:Clone()
	local tint = model:GetAttribute("WreckTint")
	if tint then
		skin.Material = Enum.Material.CorrodedMetal
		skin.Color = tint
	end
	skin.CFrame = base.CFrame * CFrame.new(0, -2.65, 0)
	skin.Parent = workspace
	local hidden = {}
	skins[model] = { part = skin, hidden = hidden }
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") then
			hidden[child] = child.LocalTransparencyModifier
			child.LocalTransparencyModifier = 1
		end
	end
end

-- Atomic wagon models can leave while the asset service is yielding. Keep
-- only the demand in the event handlers and let one worker allocate meshes.
local demand, pending, styles = {}, {}, {}
local busy = false
local function drain()
	while next(pending) do
		local name = next(pending)
		pending[name] = nil
		local source = bank:FindFirstChild(name)
		if not source or not demand[name] then
			continue
		end
		local record = {}
		local ok, message = pcall(prepare, source, record)
		pending[name] = nil
		if not ok or not demand[name] then
			release(record)
			if not ok then
				warn("Keeping freight proxy", name, message)
			end
			continue
		end
		templates[name] = record
		for model in demand[name] do
			display(model, record)
		end
	end
	busy = false
end
local function add(model)
	local name = model:GetAttribute("Wagon")
	if type(name) ~= "string" or not model:IsDescendantOf(workspace) then
		return
	end
	if not demand[name] then
		demand[name] = {}
		pending[name] = true
		if not busy then
			busy = true
			task.defer(drain)
		end
	end
	styles[model] = name
	demand[name][model] = true
	if templates[name] then
		display(model, templates[name])
	end
end
local function remove(model)
	local skin = skins[model]
	if skin then
		for child, old in skin.hidden do
			child.LocalTransparencyModifier = old
		end
		skin.part:Destroy()
		skins[model] = nil
	end
	local name = styles[model]
	styles[model] = nil
	local group = demand[name]
	if not group then
		return
	end
	group[model] = nil
	if not next(group) then
		demand[name], pending[name] = nil, nil
		if templates[name] then
			release(templates[name])
			templates[name] = nil
		end
	end
end
local added = tags:GetInstanceAddedSignal("StrawnWagon"):Connect(add)
local removed = tags:GetInstanceRemovedSignal("StrawnWagon"):Connect(remove)
script.Destroying:Once(function()
	added:Disconnect()
	removed:Disconnect()
	for _, group in demand do
		for model in group do
			remove(model)
		end
	end
end)
for _, model in tags:GetTagged("StrawnWagon") do
	add(model)
end
