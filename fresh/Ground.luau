--!nonstrict
local stock = game:GetService("ServerStorage"):WaitForChild("Salvage")
local V, F = Vector3.new, CFrame.new
local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Include
ground.FilterDescendantsInstances = { workspace.Terrain }
local function sample(x, z)
	local hit = workspace:Raycast(V(x, 400, z), V(0, -512, 0), ground)
	if hit then
		return hit.Position, hit.Normal, hit.Material
	end
	return nil
end
local function required(x, z)
	local pos, normal, material = sample(x, z)
	assert(pos, "Missing ground " .. x .. ", " .. z)
	return pos, normal, material
end
local function put(parent, key, x, z, yaw, scale, mode)
	local source = stock[key]
	local size = source:GetAttribute("Span") * scale
	local pos, normal = required(x, z)
	local basis = F(pos) * CFrame.Angles(0, math.rad(yaw), 0)
	local model = source:Clone()
	model.WorldPivot = F()
	if scale ~= 1 then
		model:ScaleTo(scale)
	end
	if mode == "building" then
		local low, high = pos.Y, pos.Y
		for i = -1, 1 do
			for j = -1, 1 do
				local p = basis * V(i * size.X * 0.49, 0, j * size.Z * 0.49)
				local y = required(p.X, p.Z).Y
				low, high = math.min(low, y), math.max(high, y)
			end
		end
		basis = basis + V(0, high - pos.Y + 0.04, 0)
		local depth = high - low + 0.55
		local foot = Instance.new("Part")
		foot.Name = "Footing"
		foot.Size = V(size.X, depth, size.Z)
		foot.Anchored = true
		foot.CanTouch = false
		foot.CastShadow = false
		foot.Material = Enum.Material.Concrete
		foot.Color = Color3.fromRGB(117, 94, 75)
		foot.CFrame = basis * F(0, -depth / 2, 0)
		foot.Parent = parent
	elseif mode ~= "upright" then
		local sink = math.min(0.22, size.Y * 0.045)
		if key == "Pole" or key == "Snag" then
			normal = V(0, 1, 0):Lerp(normal, 0.12).Unit
			sink = 0.4
		elseif key == "Shale" or key == "Outcrop" or key == "Talus" then
			normal = V(0, 1, 0):Lerp(normal, 0.85).Unit
			sink = math.min(0.65, size.Y * 0.4)
		elseif key == "Van" or key == "Taxi" or key == "Sedan" then
			sink = 0.35
		end
		local right = basis.LookVector:Cross(normal).Unit
		basis = CFrame.fromMatrix(pos - normal * sink, right, normal)
	end
	for _, p in model:GetChildren() do
		local solid = mode == "building" and p.Size.Magnitude > 4 or mode == "solid"
		p.CanCollide = solid
		p.CanQuery = solid
		p.CastShadow = mode ~= "scatter" and p.Size.Magnitude >= 5
		if key == "Taxi" or key == "Sedan" or key == "Van" then
			p.Color = Color3.fromRGB(168, 131, 97)
		elseif key == "Fence" then
			p.Color = Color3.fromRGB(133, 114, 87)
		elseif key == "Shale" or key == "Rock" or key == "Talus" or key == "Outcrop" or key == "Scree" then
			p.Color = Color3.fromRGB(136, 113, 93)
		elseif key == "Brush" then
			p.Color = Color3.fromRGB(182, 144, 88)
		elseif key == "Crate" then
			p.Color = Color3.fromRGB(154, 123, 91)
		end
	end
	if key == "Brush" then
		model:AddTag("WindShake")
	end
	model:PivotTo(basis)
	model.Parent = parent
	return model, basis, size
end
-- Clip the scatter footprint, including the shoulders of unpaved and broken roads.
local function clear(x, z, r, mainline, roads)
	if
		(math.abs(x) + r >= 340 and math.abs(z - mainline(x) + 10.5) < 27 + r * 1.3)
		or (x / (365 + r)) ^ 2 + (z / (309 + r)) ^ 2 < 1
		or (math.abs(x) < 550 + r and math.abs(z) < 510 + r and (math.abs(z) < 22 + r or math.abs(x) < 22 + r))
	then
		return false
	end
	if roads then
		for _, road in roads do
			local limit = road.halfWidth + road.shoulder + r
			local dx, dz = road.bx - road.ax, road.bz - road.az
			local u, v = x - road.ax, z - road.az
			local t = math.clamp((u * dx + v * dz) / math.max(dx * dx + dz * dz, 0.001), 0, 1)
			if (u - dx * t) ^ 2 + (v - dz * t) ^ 2 < limit ^ 2 then
				return false
			end
		end
	end
	return true
end

local material = Enum.Material
local bare = {
	[material.Asphalt] = true,
	[material.Rock] = true,
	[material.Basalt] = true,
	[material.Cobblestone] = true,
	[material.Water] = true,
}
local function dress(root, cx, cz, mainline, roads, reserved)
	local random = Random.new(2181 + (cx + 64) * 128 + cz)
	local function range(a, b)
		return random:NextNumber(a, b)
	end
	-- Only the road segments whose shoulders touch this tile can disqualify a
	-- seed. Include oversize rock footprints at the tile edges.
	if roads and #roads > 24 then
		local localRoads = {}
		local x0, z0 = cx * 128, cz * 128
		for _, road in roads do
			local margin = road.halfWidth + road.shoulder + 48
			if
				math.max(road.ax, road.bx) + margin >= x0
				and math.min(road.ax, road.bx) - margin <= x0 + 128
				and math.max(road.az, road.bz) + margin >= z0
				and math.min(road.az, road.bz) - margin <= z0 + 128
			then
				table.insert(localRoads, road)
			end
		end
		roads = localRoads
	end
	local left = 8
	local placed = {}
	local function scatter(key, x, z, angle, scale)
		local span = stock[key]:GetAttribute("Span")
		local r = 0.5 * scale * math.sqrt(span.X ^ 2 + span.Z ^ 2)
		if left == 0 or not clear(x, z, r, mainline, roads) then
			return false
		end
		if reserved then
			local blocked, edge = reserved(x, z, r)
			if blocked or (edge and key ~= "Brush" and key ~= "Gravel" and key ~= "Scree") then
				return false
			end
		end
		for _, other in placed do
			if (x - other.x) ^ 2 + (z - other.z) ^ 2 < (0.68 * (r + other.radius)) ^ 2 then
				return false
			end
		end
		local pos, n, m = sample(x, z)
		if not pos or bare[m] or n.Y < 0.65 then
			return false
		end
		if (key == "Talus" or key == "Outcrop") and (n.Y > 0.912 or n.Y < 0.715) then
			return false
		end
		if (key == "Brush" or key == "Snag" or key == "Oak") and (n.Y < 0.91 or m == material.Salt) then
			return false
		end
		put(root, key, x, z, angle, scale, "scatter")
		table.insert(placed, { x = x, z = z, radius = r })
		left -= 1
		return true
	end
	-- Grow small groups from three separated seeds. Noise joins patches across tiles.
	for i = 1, 3 do
		local x, z = cx * 128 + range(18, 110), cz * 128 + range(18, 110)
		if left == 0 or not clear(x, z, 1, mainline, roads) then
			continue
		end
		local pos, n, m = sample(x, z)
		if not pos or bare[m] or n.Y < 0.65 then
			continue
		end
		local edge
		if reserved then
			local blocked, district = reserved(x, z, 1)
			if blocked then
				continue
			end
			edge = district
		end
		local patch = math.noise(x / 89, z / 107, 7.19) * 0.76 + math.noise(x / 34, z / 41, 9.23) * 0.24
		local angle = range(0, 360)
		if edge then
			-- Small colonies only. Keep the central approaches legible and avoid
			-- large rocks or trees obscuring the silhouette of a landmark.
			local industrial = edge == 3 or edge == 4 or edge == 5 or edge == 8
			local dry = n.Y < 0.94 or m == material.Salt or patch < (if industrial then 0.08 else -0.2)
			local heading = math.rad(angle)
			for j = 0, 2 do
				local a = heading + j * 2.4
				local d = if j == 0 then 0 else range(5, 9)
				local key = if dry then (if j == 0 then "Gravel" else "Scree") else "Brush"
				scatter(
					key,
					x + math.cos(a) * d,
					z + math.sin(a) * d,
					range(0, 360),
					if dry then range(0.48, 0.82) elseif industrial then range(0.75, 1.15) else range(0.85, 1.6)
				)
			end
		elseif m == material.Salt or m == material.Mud then
			-- Exposed salt crust stays barren. Silt catches driftwood on the wash margins.
			if m == material.Mud and n.Y > 0.96 and patch > 0.12 then
				scatter(if i == 1 then "Log" else "Branch", x, z, angle, range(0.65, 1.14))
			else
				scatter("Gravel", x, z, angle, range(0.5, 1.25))
			end
		elseif
			n.Y < 0.92
			or patch < -0.19
			or m == material.Slate
			or m == material.Sandstone
			or m == material.Limestone
		then
			-- Shale beds follow the contour. Smaller fragments descend along the fall line.
			local slope = math.atan2(n.Z, n.X)
			if n.Y > 0.995 then
				slope = math.rad(angle)
			end
			local yaw = -math.deg(slope)
			local shale = m == material.Slate or (m ~= material.Limestone and range(0, 1) < 0.62)
			local high = n.Y < 0.84 and patch < 0
			scatter(
				if high then "Outcrop" elseif shale then "Shale" else "Rock",
				x,
				z,
				yaw,
				if high then range(0.22, 0.38) elseif shale then range(0.12, 0.19) else range(0.105, 0.195)
			)
			for j = 1, 2 do
				local a = slope + range(-0.85, 0.85)
				local d = range(4, 7) + j * 2
				scatter(
					if j == 1 then "Talus" else "Scree",
					x + math.cos(a) * d,
					z + math.sin(a) * d,
					yaw + range(-22, 22),
					if j == 1 then range(0.14, 0.29) else range(0.62, 1.32)
				)
			end
		elseif patch > -0.05 or m == material.LeafyGrass then
			local woodThreshold = if m == material.Sand then 0.3 elseif m == material.LeafyGrass then -0.08 else 0.16
			if i == 1 and patch > woodThreshold then
				local wood = { "Snag", "Stump", "Oak", "Log", "Fall" }
				scatter(wood[math.floor(range(1, 5.999))], x, z, angle, range(0.66, 1.13))
			else
				scatter("Brush", x, z, angle, range(1.45, 2.45))
			end
			for j = 1, 2 do
				local a = math.rad(angle) + j * 2.4 + range(-0.7, 0.7)
				local d = range(3, 8)
				scatter(
					if j == 2 and patch > 0.21 then "Branch" else "Brush",
					x + math.cos(a) * d,
					z + math.sin(a) * d,
					range(0, 360),
					range(0.76, 1.54)
				)
			end
		else
			-- Fine gravel accumulates in the transition from rock to prairie.
			scatter("Gravel", x, z, angle, range(0.65, 1.25))
			scatter("Scree", x + range(-6, 6), z + range(-6, 6), angle + 41, range(0.5, 1))
		end
	end
end
return { put = put, sample = sample, required = required, dress = dress }
