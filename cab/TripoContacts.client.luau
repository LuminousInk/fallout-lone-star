-- Build only streamed contacts. Leave the server proxy and Talk prompt intact
-- on devices without an editable mesh budget or with mesh APIs disabled.
local assets = game:GetService("AssetService")
local tags = game:GetService("CollectionService")
local codec = game:GetService("EncodingService")
local compact = require(script.Parent.CompactRig)
local records = {}
local retryAt = setmetatable({}, { __mode = "k" })
local function pigment(raw, offset, srgb)
	local value = buffer.readu8(raw, offset) / 255
	return if srgb then value else math.sqrt(value)
end
local function build(anchor, record)
	local id = anchor:GetAttribute("TripoIndex")
	-- Each guide loads inside its own protected build. A missing module must
	-- only affect that radio proxy. A yield during require can evict the guide.
	assert(type(id) == "number" and id % 1 == 0 and id >= 0 and id < 5, "Invalid contact index")
	local data = require(script.Parent["TripoData" .. id])
	if records[anchor] ~= record then
		return
	end
	local raw = codec:Base64Decode(buffer.fromstring(data))
	local nv, nf = buffer.readu16(raw, 0), buffer.readu16(raw, 2)
	assert(nf < 15000 and buffer.len(raw) == 4 + 9 * nv + 6 * nf, "Invalid contact mesh")
	local mesh = assert(assets:CreateEditableMesh(), "No editable mesh budget")
	record.mesh = mesh
	local vertex, color = {}, {}
	local scale = anchor:GetAttribute("Height") / 32000
	local index = 4
	local start = os.clock()
	local function budget()
		if os.clock() - start > 0.002 then
			task.wait()
			assert(records[anchor] == record, "Contact streamed out")
			start = os.clock()
		end
	end
	for i = 0, nv - 1 do
		vertex[i] = mesh:AddVertex(
			Vector3.new(
				buffer.readi16(raw, index),
				buffer.readi16(raw, index + 2) - 16000,
				buffer.readi16(raw, index + 4)
			) * scale
		)
		color[i] =
			mesh:AddColor(Color3.new(pigment(raw, index + 6, id == 3), pigment(raw, index + 7, id == 3), pigment(raw, index + 8, id == 3)), 1)
		index += 9
		if i % 64 == 0 then
			budget()
		end
	end
	for i = 1, nf do
		local a, b, c = buffer.readu16(raw, index), buffer.readu16(raw, index + 2), buffer.readu16(raw, index + 4)
		local face = mesh:AddTriangle(vertex[a], vertex[b], vertex[c])
		mesh:SetFaceColors(face, { color[a], color[b], color[c] })
		index += 6
		if i % 64 == 0 then
			budget()
		end
	end
	local fixed, mapped = compact(assets, mesh, vertex, 0)
	if records[anchor] ~= record then
		if fixed then
			fixed:Destroy()
		end
		return
	end
	if fixed then
		mesh:Destroy()
		mesh, vertex, record.mesh = fixed, mapped, fixed
	end
	local skin =
		assets:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = Enum.CollisionFidelity.Box })
	if records[anchor] ~= record then
		skin:Destroy()
		return
	end
	record.skin = skin
	skin.Name = "Tripo " .. anchor.Parent.Name
	skin.Anchored = true
	skin.CanCollide, skin.CanTouch, skin.CanQuery = false, false, false
	skin.Color = Color3.new(1, 1, 1)
	skin.Material = Enum.Material.SmoothPlastic
	skin.CFrame = anchor.CFrame
	skin:SetAttribute("Triangles", nf)
	skin.Parent = anchor.Parent
	if id == 3 then
		local attach = require(script.Parent.KitMotion)
		if records[anchor] ~= record then
			return
		end
		local pose = attach(mesh, vertex, raw, scale)
		local player = game:GetService("Players").LocalPlayer
		local elapsed, yaw = 0, 0
		record.motion = game:GetService("RunService").Heartbeat:Connect(function(dt)
			elapsed += dt
			if elapsed < 1 / 20 then
				return
			end
			local step = elapsed
			elapsed %= 1 / 20
			step -= elapsed
			local camera = workspace.CurrentCamera
			if records[anchor] ~= record then
				return
			end
			-- The avatar enters greeting range. Zooming or spectating cannot
			-- trigger a wave. Leave the prompt and the server proxy in place.
			local distance, target = math.huge, 0
			if camera and (camera.CFrame.Position - anchor.Position).Magnitude < 90 then
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				if root and humanoid and humanoid.Health > 0 then
					local offset = anchor.CFrame:PointToObjectSpace(root.Position)
					distance = offset.Magnitude
					if distance < 24 and offset.Z < -0.5 then
						local angle = math.atan2(-offset.X, -offset.Z)
						target = math.clamp(angle, -0.42, 0.42) * math.min(1, (24 - distance) / 6)
					end
				end
			end
			pose(os.clock(), distance)
			if yaw ~= target then
				yaw += (target - yaw) * (1 - math.exp(-5 * step))
				if math.abs(target - yaw) < 0.001 then
					yaw = target
				end
				skin.CFrame = anchor.CFrame * CFrame.Angles(0, yaw, 0)
			end
		end)
	end
	for _, part in anchor.Parent:GetDescendants() do
		if part:IsA("BasePart") and part ~= skin then
			record.hidden[part] = part.LocalTransparencyModifier
			part.LocalTransparencyModifier = 1
		end
	end
end
local function release(anchor)
	local record = records[anchor]
	if not record then
		return
	end
	records[anchor] = nil
	if record.motion then
		record.motion:Disconnect()
	end
	for part, old in record.hidden do
		-- Atomic models can be detached before the tag signal arrives.
		-- Restore the local override even if the proxy currently has no parent.
		part.LocalTransparencyModifier = old
	end
	if record.skin then
		record.skin:Destroy()
	end
	if record.mesh then
		record.mesh:Destroy()
	end
end
local function render(anchor)
	if records[anchor] or not anchor:IsDescendantOf(workspace) then
		return
	end
	local record = { hidden = {} }
	records[anchor] = record
	task.spawn(function()
		local ok, err = pcall(build, anchor, record)
		if not ok and records[anchor] == record then
			release(anchor)
			retryAt[anchor] = os.clock() + 30
			warn("Using contact radio proxy", err)
		end
	end)
end
local removed = tags:GetInstanceRemovedSignal("DepotContact"):Connect(release)
local active = true
script.Destroying:Once(function()
	active = false
	removed:Disconnect()
	for anchor in records do
		release(anchor)
	end
end)
-- Only nearby guides need a live editable source. Never destroy a mesh still
-- backing a visible skin. Keep the radio proxy usable on budget failure.
while task.wait(0.5) and active do
	local camera = workspace.CurrentCamera
	if not camera then
		continue
	end
	local nearby = {}
	for _, anchor in tags:GetTagged("DepotContact") do
		if not anchor:IsDescendantOf(workspace) or (retryAt[anchor] or 0) > os.clock() then
			continue
		end
		local distance = (camera.CFrame.Position - anchor.Position).Magnitude
		if distance < (if records[anchor] then 410 else 340) then
			table.insert(nearby, { anchor = anchor, score = distance - (if records[anchor] then 30 else 0) })
		end
	end
	table.sort(nearby, function(a, b)
		return a.score < b.score
	end)
	local keep = {}
	for i = 1, math.min(2, #nearby) do
		keep[nearby[i].anchor] = true
	end
	for anchor in records do
		if not keep[anchor] then
			release(anchor)
		end
	end
	for anchor in keep do
		render(anchor)
	end
end
