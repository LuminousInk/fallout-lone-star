--!nonstrict
-- The gameplay rig remains authoritative. A single skinned mesh follows the
-- same signals on each client, including on user-created Studio test servers.
local Asset = game:GetService("AssetService")
local Encoding = game:GetService("EncodingService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Run = game:GetService("RunService")
local Skin = {}
local cache, failures = {}, {}
local loading = false
local function readMesh(source, mesh)
	local bytes = Encoding:DecompressBuffer(
		Encoding:Base64Decode(buffer.fromstring(require(source))),
		Enum.CompressionAlgorithm.Zstd
	)
	local at = 0
	local function u8()
		local n = buffer.readu8(bytes, at)
		at += 1
		return n
	end
	local function u16()
		local n = buffer.readu16(bytes, at)
		at += 2
		return n
	end
	local function i16()
		local n = buffer.readi16(bytes, at)
		at += 2
		return n / 4096
	end
	local function f32()
		local n = buffer.readf32(bytes, at)
		at += 4
		return n
	end
	local vertexCount, triCount, nPal, nBones = u16(), u16(), u8(), u8()
	local palette, bind, ids = {}, {}, {}
	for i = 0, nPal - 1 do
		palette[i] = Color3.fromRGB(u8(), u8(), u8())
	end
	for i = 1, nBones do
		local len, parent = u8(), u8()
		local p = Vector3.new(f32(), f32(), f32())
		local name = buffer.readstring(bytes, at, len)
		at += len
		local cf = CFrame.new(p)
		local args = { Name = name, Virtual = false, CFrame = cf }
		if parent ~= 0 then
			args.ParentId = ids[parent]
		end
		ids[i] = mesh:AddBone(args)
		bind[i] = { name = name, p = p, parent = parent }
	end
	local v, n, shading, colors = {}, {}, {}, {}
	local function shade(id, c)
		local a = shading[id]
		local key = c * 16 + a
		if not colors[key] then
			colors[key] = mesh:AddColor(palette[c]:Lerp(Color3.new(), 1 - a / 15), 1)
		end
		return colors[key]
	end
	local start = os.clock()
	local function frameBudget()
		if os.clock() - start < 0.004 then
			return
		end
		Run.Heartbeat:Wait()
		start = os.clock()
	end
	for k = 0, vertexCount - 1 do
		local pos = Vector3.new(i16(), i16(), i16())
		local a, b, w, ao = u8() + 1, u8() + 1, u8() / 255, u8()
		local id = mesh:AddVertex(pos)
		v[k] = id
		n[k] = mesh:AddNormal()
		shading[k] = ao
		if w == 1 or a == b then
			mesh:SetVertexBones(id, { ids[a] })
			mesh:SetVertexBoneWeights(id, { 1 })
		else
			mesh:SetVertexBones(id, { ids[a], ids[b] })
			mesh:SetVertexBoneWeights(id, { w, 1 - w })
		end
		if k % 256 == 0 then
			frameBudget()
		end
	end
	for k = 1, triCount do
		local a, b, c, paint = u16(), u16(), u16(), u8()
		local tri = mesh:AddTriangle(v[a], v[b], v[c])
		mesh:SetFaceNormals(tri, { n[a], n[b], n[c] })
		mesh:SetFaceColors(tri, { shade(a, paint), shade(b, paint), shade(c, paint) })
		if k % 256 == 0 then
			frameBudget()
		end
	end
	assert(at == buffer.len(bytes), "Unexpected skin data")
	local center = mesh:GetCenter()
	-- MeshParts use a centred origin. Translate both the vertices and the
	-- mesh-space bind poses by the same amount. Bone instances instead use
	-- coordinates relative to their parent, computed at attachment time.
	for i = 1, nBones do
		mesh:SetBoneCFrame(ids[i], CFrame.new(bind[i].p - center))
	end
	for k = 0, vertexCount - 1 do
		mesh:SetPosition(v[k], mesh:GetPosition(v[k]) - center)
		if k % 512 == 0 then
			frameBudget()
		end
	end
	-- Compact populated geometry once. Bones keep moving even on fixed topology.
	local compact = Asset:CreateEditableMeshAsync(Content.fromObject(mesh), { FixedSize = true })
	local active = compact or mesh
	local ok, part = pcall(function()
		return Asset:CreateMeshPartAsync(Content.fromObject(active), { CollisionFidelity = Enum.CollisionFidelity.Box })
	end)
	if not ok then
		if compact then
			compact:Destroy()
		end
		error(part)
	end
	if compact then
		mesh:Destroy()
	end
	part.Name = "PortraitMesh"
	part.Massless = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Color = Color3.new(1, 1, 1)
	part.Material = Enum.Material.SmoothPlastic
	part.CastShadow = true
	part:SetAttribute("Triangles", triCount)
	part:SetAttribute("Vertices", vertexCount)
	return { mesh = active, base = part, center = center, bind = bind, instances = 0, last = os.clock() }
end
local function discard(name)
	local record = cache[name]
	if record and record.instances == 0 then
		record.base:Destroy()
		record.mesh:Destroy()
		cache[name] = nil
	end
end
local function reclaim(actors, eye, nearest)
	-- Free all copies of the farthest costume only if even its nearest
	-- wearer is well behind the incoming speaker. Avoid distance thrash.
	local distance = {}
	for _, a in actors do
		if a.portrait and a.root.Parent then
			distance[a.kind] = math.min(distance[a.kind] or math.huge, (a.root.Position - eye).Magnitude)
		end
	end
	local candidate, limit = nil, nearest + 15
	for key, d in distance do
		if d > limit then
			candidate = key
			limit = d
		end
	end
	if not candidate then
		return false
	end
	for _, a in actors do
		if a.kind == candidate then
			Skin.remove(a)
		end
	end
	discard(candidate)
	return true
end
local function build(source, name, actors, eye, nearest)
	local mesh = Asset:CreateEditableMesh()
	if not mesh then
		for key in cache do
			discard(key)
		end
		mesh = Asset:CreateEditableMesh()
	end
	if not mesh and reclaim(actors, eye, nearest) then
		mesh = Asset:CreateEditableMesh()
	end
	if not mesh then
		error("Mesh memory budget reached")
	end
	local ok, record = pcall(readMesh, source, mesh)
	if not ok then
		mesh:Destroy()
		error(record)
	end
	cache[name] = record
end
local function dress(model, actor, record)
	local root = actor.root
	local part = record.base:Clone()
	local scale = actor.scale
	local bind, bones, tree = record.bind, {}, {}
	local shift = CFrame.new(record.center * scale)
	part.Size = part.MeshSize * scale
	part.CFrame = root.CFrame * shift
	for i, data in bind do
		local b = Instance.new("Bone")
		b.Name = data.name
		local parent = data.parent
		b.CFrame = CFrame.new((data.p - (if parent == 0 then record.center else bind[parent].p)) * scale)
		b.Parent = tree[parent] or part
		bones[b.Name] = b
		tree[i] = b
	end
	local weld = Instance.new("Weld")
	weld.C0 = shift
	weld.Part0 = root
	weld.Part1 = part
	weld.Parent = part
	local hidden = {}
	for _, piece in model:GetChildren() do
		if piece:IsA("BasePart") and piece ~= root then
			hidden[piece] = piece.LocalTransparencyModifier
			piece.LocalTransparencyModifier = 1
		end
	end
	record.instances += 1
	actor.portrait = { part = part, bones = bones, record = record, hidden = hidden }
	part.Parent = model
end
function Skin.remove(actor)
	local skin = actor and actor.portrait
	if not skin then
		return
	end
	actor.portrait = nil
	for p, old in skin.hidden do
		if p.Parent then
			p.LocalTransparencyModifier = old
		end
	end
	skin.record.instances -= 1
	skin.record.last = os.clock()
	skin.part:Destroy()
end
function Skin.drive(actor, now)
	local skin = actor.portrait
	if not skin then
		return
	end
	local bones = skin.bones
	for key, b in bones do
		local m = actor.motor[key]
		if m then
			b.Transform = m.Transform
		end
	end
	local blink = math.max(0, 1 - math.abs((now + actor.offset) % 4.19 - 0.13) / 0.111)
	bones.Lids.Transform = CFrame.Angles(-0.67 * blink, 0, 0)
	local untilTime = actor.root:GetAttribute("SpeakingUntil") or 0
	local speech = if os.clock() < untilTime
		then 0.061 * (0.5 + 0.5 * math.sin(now * 19)) * (0.6 + 0.4 * math.cos(now * 7))
		else 0
	bones.Jaw.Transform = CFrame.Angles(-speech, 0, 0)
end
-- Load one unique rig at a time, nearest first. Duplicate residents share the
-- same immutable geometry and have independent Bone transforms.
function Skin.refresh(actors, eye)
	local nearest, name, source = 145, nil, nil
	local now = os.clock()
	for unit, a in actors do
		if not a.root.Parent then
			continue
		end
		local distance = (a.root.Position - eye).Magnitude
		if a.portrait then
			if distance > 180 then
				Skin.remove(a)
			end
		elseif distance < 145 then
			local record = cache[a.kind]
			if record then
				dress(unit, a, record)
				Skin.drive(a, workspace:GetServerTimeNow())
			elseif not loading and distance < nearest and (failures[a.kind] or 0) <= now then
				local data = Shared:FindFirstChild("Mesh" .. a.kind)
				if data then
					nearest = distance
					name = a.kind
					source = data
				end
			end
		end
	end
	for key, r in cache do
		if r.instances == 0 and now - r.last > 18 then
			discard(key)
		end
	end
	if source then
		loading = true
		task.spawn(function()
			local ok, msg = pcall(build, source, name, actors, eye, nearest)
			if not ok then
				if not failures[name] then
					warn("Cast mesh", name, msg)
				end
				failures[name] = os.clock() + (if string.find(tostring(msg), "memory budget", 1, true) then 4 else 60)
			end
			loading = false
		end)
	end
end
return Skin
