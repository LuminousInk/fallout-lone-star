-- County transmission lines. Each tower belongs to one near tile. A span exists
-- only after both end towers are grounded, whichever direction the crew came from.
local mainline = require(script.Parent.Mainline)
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local iron, rust, ceramic = Color3.fromRGB(58, 58, 56), Color3.fromRGB(126, 70, 43), Color3.fromRGB(80, 98, 85)
local function bend(x)
	return -1490 + 580 * math.cos((x + 4000) / 2200) + 150 * math.sin((x + 3000) / 1100)
end
-- Survey stations are indexed west to east. Straight runs meet at strain towers.
local function route(knots)
	return function(x)
		local station = (x + 8000) / 384 + 1
		for i = 2, #knots do
			local a, b = knots[i - 1], knots[i]
			if station <= b[1] or i == #knots then
				return a[2] + (b[2] - a[2]) * (station - a[1]) / (b[1] - a[1])
			end
		end
	end
end
local south = route({ { 1, 4288 }, { 10, 5056 }, { 17, 3520 }, { 26, 4160 }, { 34, 2752 }, { 43, 4416 } })
local north = route({ { 1, -5312 }, { 9, -6720 }, { 20, -6464 }, { 28, -4544 }, { 35, -5952 }, { 43, -5056 } })
local function safe(x, z, roads, slots, reserved)
	if math.abs(z - mainline(x)) < 110 or reserved(x, z, 31) then
		return false
	end
	for _, s in slots do
		if math.abs(x - s.x) < 650 and math.abs(z - s.z) < 600 then
			return false
		end
	end
	for _, r in roads do
		local dx, dz = r.bx - r.ax, r.bz - r.az
		local u, v = x - r.ax, z - r.az
		local t = math.clamp((u * dx + v * dz) / math.max(0.01, dx * dx + dz * dz), 0, 1)
		if (u - t * dx) ^ 2 + (v - t * dz) ^ 2 < (r.halfWidth + r.shoulder + 36) ^ 2 then
			return false
		end
	end
	return true
end

local function tower(root, g, stock, node, prefab)
	local model = Instance.new("Model")
	model.Name = if node.bent then "Buckled pylon" else "Transmission tower"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local origin = F(node.x, 0, node.z) * A(0, -node.heading, 0)
	local function steel(key, pose, size, tone, solid)
		local p = stock[key]:Clone()
		p.Size = size
		p.Color = tone
		p.CFrame = origin * pose
		p.Anchored = true
		p.CanCollide = solid == true
		p.CanTouch, p.CanQuery, p.CastShadow = false, p.CanCollide, size.Magnitude > 12
		if key ~= "Climb" then
			p.Material = Enum.Material.CorrodedMetal
		end
		p.Parent = model
		return p
	end
	local function brace(a, b, lattice)
		local length = (b - a).Magnitude
		local size = if lattice then V(2, math.ceil(length / 2) * 2, 2) else V(0.65, length, 0.65)
		steel(
			if lattice then "Climb" else "Mast leg",
			CFrame.lookAt((a + b) / 2, b) * A(math.pi / 2, 0, 0),
			size,
			if lattice then iron else rust,
			lattice
		)
	end
	local feet, base = {}, -math.huge
	for _, v in { V(-10, 0, -10), V(10, 0, -10), V(10, 0, 10), V(-10, 0, 10) } do
		local p = origin * v
		local y = g.required(p.X, p.Z).Y
		base = math.max(base, y)
		local foot = v + V(0, y, 0)
		table.insert(feet, foot)
		steel("Counterweight", F(foot), V(4, 4, 4), iron, true)
	end
	if prefab and not node.bent then
		local mast = prefab:Clone()
		local height = if node.pathId == 1 and (node.index == 18 or node.index == 19) then 160 else 132
		mast.Size = V(46, 23, height)
		mast.CFrame = origin * F(0, base + height / 2 - 1.6, 0) * mast.CFrame.Rotation
		mast.Parent = model
		model:SetAttribute("PackId", "8603984443")
		local ends = {}
		for i, z in { -22, 0, 22 } do
			local hook = Instance.new("Attachment")
			hook.Name = "Line clamp"
			hook.CFrame = mast.CFrame:ToObjectSpace(
				origin * F(0, base + height * (if i == 2 then 0.986 else 0.89), z) * A(0, 0, -math.pi / 2)
			)
			hook.Parent = mast
			ends[i] = hook
		end
		model.Parent = root
		node.ends = ends
		return
	end
	local lean = if node.bent then 8 else 0
	-- The pair on either side of the red-bed pass use extended lattice legs.
	local overPass = node.pathId == 1 and (node.index == 18 or node.index == 19)
	local h = base + (if node.bent then 99 elseif overPass then 138 else 112)
	local top = V(lean, h, 0)
	local corners = {}
	for i, foot in feet do
		corners[i] = top + V(foot.X * 0.21, 0, foot.Z * 0.21)
		brace(foot, corners[i], true)
	end
	for i, foot in feet do
		local j = i % 4 + 1
		local mid = foot:Lerp(corners[i], 0.54)
		brace(feet[j]:Lerp(corners[j], 0.13), mid, false)
		brace(mid, corners[j], false)
	end
	local arm = F(top) * A(if node.bent then -0.23 else 0, 0, 0)
	steel("Jib", arm, V(5, 1.9, 52), rust, true)
	for _, side in { -1, 1 } do
		local leg = if side < 0 then 1 else 3
		brace(corners[leg]:Lerp(feet[leg], 0.15), arm * V(0, 0, side * 21), true)
	end
	local ends = {}
	for i, z in { -23, 0, 23 } do
		local center = if z == 0 then F(top + V(0, 6, 0)) else F(arm * V(0, -3, z))
		local mount = steel("Guard", center, V(1.6, if z == 0 then 12 else 6, 1.6), ceramic, false)
		local hook = Instance.new("Attachment")
		hook.Name = "Line clamp"
		hook.CFrame = F(0, if z == 0 then 6 else -3, 0) * A(0, 0, -math.pi / 2)
		hook.Parent = mount
		ends[i] = hook
	end
	model.Parent = root
	node.ends = ends
end

local function span(left, right)
	if not left or not right or not left.ends or not right.ends then
		return
	end
	local sag = math.clamp(math.sqrt((right.x - left.x) ^ 2 + (right.z - left.z) ^ 2) * 0.052, 12, 24)
	for i, a in left.ends do
		local wire = Instance.new("Beam")
		wire.Name = "County conductor"
		wire.Attachment0, wire.Attachment1 = a, right.ends[i]
		wire.Width0, wire.Width1 = 0.38, 0.38
		wire.CurveSize0, wire.CurveSize1 = sag, -sag
		wire.Segments = 20
		wire.FaceCamera = true
		wire.LightInfluence = 1
		wire.LightEmission = 0
		wire.Color = ColorSequence.new(Color3.fromRGB(40, 38, 35))
		wire.Transparency = NumberSequence.new(0)
		wire.Parent = a
	end
end

return function(root, ground, cfg, slots, reserved)
	local kit = game and game:GetService("ServerStorage"):FindFirstChild("SkylineStock")
	local prefab = kit and kit:FindFirstChild("Pylon")
	local stock = workspace.Boneyard["Crane lookout"]
	local paths, tiles = {}, {}
	for pathId, guide in { bend, south, north } do
		local path = {}
		paths[pathId] = path
		for x = -8000, 8128, 384 do
			local i = (x + 8000) / 384 + 1
			for _, offset in { 0, 128, -128 } do
				local px = x + offset
				local z = guide(px)
				z = math.floor(z / 128) * 128 + math.clamp(z % 128, 31, 97)
				if math.abs(px) < 8192 and safe(px, z, cfg.roads, slots, reserved) then
					local node = { x = px, z = z, index = i, pathId = pathId, bent = (i + 3 * (pathId - 1)) % 9 == 4 }
					path[i] = node
					tiles[math.floor(px / 128) * 128 + math.floor(z / 128)] = node
					break
				end
			end
		end
		for i, node in path do
			local a, b = path[i - 1] or node, path[i + 1] or node
			node.heading = math.atan2(b.z - a.z, b.x - a.x)
		end
	end
	local function visit(cx, cz)
		local node = tiles[cx * 128 + cz]
		if not node or node.ends then
			return
		end
		local path = paths[node.pathId]
		tower(root, ground, stock, node, prefab)
		span(path[node.index - 1], node)
		span(node, path[node.index + 1])
	end
	local function blocked(x, z, r)
		-- Wide outcrops can straddle a tile boundary. Check nearby survey
		-- indices without scanning every tower for every piece of scrub.
		local radius = 22 + r
		local index = (x + 8000) / 384 + 1
		local reach = (128 + radius) / 384
		for i = math.ceil(index - reach), math.floor(index + reach) do
			for _, path in paths do
				local node = path[i]
				if node and (x - node.x) ^ 2 + (z - node.z) ^ 2 < radius ^ 2 then
					return true
				end
			end
		end
		return reserved(x, z, r)
	end
	return visit, blocked
end
