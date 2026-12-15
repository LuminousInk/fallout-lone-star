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
		local right = basis.LookVector:Cross(normal).Unit
		basis = CFrame.fromMatrix(pos - normal * math.min(0.22, size.Y * 0.045), right, normal)
	end
	for _, p in model:GetChildren() do
		local solid = mode == "building" and p.Size.Magnitude > 4 or mode == "solid"
		p.CanCollide = solid
		p.CanQuery = solid
		p.CastShadow = mode ~= "scatter" and p.Size.Magnitude >= 5
		if key == "Taxi" or key == "Sedan" or key == "Van" then
			p.Color = Color3.fromRGB(202, 162, 119)
		end
	end
	model:PivotTo(basis)
	model.Parent = parent
	return model, basis, size
end
local function dress(root, cx, cz, mainline)
	local random = Random.new(2181 + (cx + 64) * 128 + cz)
	for i = 1, 9 do
		local x, z = cx * 128 + random:NextNumber(6, 122), cz * 128 + random:NextNumber(6, 122)
		if
			(math.abs(x) >= 340 and math.abs(z - mainline(x) + 10.5) < 27)
			or (x / 365) ^ 2 + (z / 309) ^ 2 < 1
			or (math.abs(x) < 550 and math.abs(z) < 510 and (math.abs(z) < 22 or math.abs(x) < 22))
			or (x - 3960) ^ 2 + (z - 1980) ^ 2 < 110 ^ 2
		then
			continue
		end
		local p, n, m = sample(x, z)
		if
			not p
			or n.Y < 0.65
			or m == Enum.Material.Asphalt
			or m == Enum.Material.Pebble
			or m == Enum.Material.Basalt
		then
			continue
		end
		local patch = math.noise(x / 89, z / 107, 7.19)
		local key, scale = "Brush", random:NextNumber(0.85, 2.1)
		if n.Y < 0.92 or patch < -0.23 then
			key = if i % 2 == 0 then "Shale" else "Rock"
			scale = random:NextNumber(0.045, 0.19)
		elseif patch > 0.22 and i <= 2 then
			key = if i == 1 then "Snag" else "Oak"
			scale = random:NextNumber(0.55, 1.15)
		elseif patch < 0.06 then
			continue
		end
		put(root, key, x, z, random:NextNumber(0, 360), scale, "scatter")
	end
end
return { put = put, sample = sample, required = required, dress = dress }
