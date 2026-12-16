-- Retain the atomic wagon tags so the freight client reuses its existing meshes.
local mainline = require(script.Parent.Mainline)
local V = Vector3.new
local rust = Color3.fromRGB(126, 64, 40)
local stock = { "Freight_3", "Freight_6", "West reserve", "Freight_1", "Repair van", "West work train" }

local function clear(cfg, reserved, x, z)
	if reserved(x, z, 26) then
		return false
	end
	for _, road in cfg.roads do
		local dx, dz = road.bx - road.ax, road.bz - road.az
		local u, v = x - road.ax, z - road.az
		local t = math.clamp((dx * u + dz * v) / math.max(0.01, dx * dx + dz * dz), 0, 1)
		if (u - t * dx) ^ 2 + (v - t * dz) ^ 2 < (road.halfWidth + road.shoulder + 27) ^ 2 then
			return false
		end
	end
	return true
end

local function wreck(root, ground, source, x, z, angle, roll)
	local direction = V(math.cos(angle), 0, math.sin(angle))
	local center = V(x, 0, z)
	local a, b = center - direction * 16, center + direction * 16
	local low, high = ground.sample(a.X, a.Z), ground.sample(b.X, b.Z)
	if not low or not high or math.abs(low.Y - high.Y) > 9 then
		return
	end
	local frame = CFrame.lookAt((low + high) * 0.5, high) * CFrame.Angles(0, 0, math.rad(roll))
	-- A tipped car rests on its flank, not on its old wheel datum. Fit the
	-- lower outline at both ends and at midspan, allowing a little burial.
	local lift = -math.huge
	local function contact(u, v, w)
		local p = frame * V(u, v, w)
		local hit = ground.sample(p.X, p.Z)
		if hit then
			lift = math.max(lift, hit.Y - p.Y)
		end
	end
	local side = if roll > 0 then -1 else 1
	for _, w in { -16, 0, 16 } do
		contact(side * 5.8, -0.875, w)
		if source:FindFirstChild("Tank") then
			local r = math.rad(roll)
			contact(-5.35 * math.sin(r), 5.9 - 5.35 * math.cos(r), w)
		else
			contact(side * 5.85, 0.72, w)
			contact(side * 5.85, source:FindFirstChild("Flat deck") and 1.3 or 12.2, w)
		end
	end
	for _, w in { -12, 12 } do
		contact(side * 4.35, -2.65, w)
	end
	if lift == -math.huge or lift > 11 then
		return
	end
	local car = source:Clone()
	local base = car.Underframe
	car.Name = "Derailment - " .. source.Name
	-- The detailed client mesh replaces every proxy part. Carry the
	-- oxidation through that swap without recoloring the shared template.
	car:SetAttribute(
		"WreckTint",
		rust:Lerp(Color3.fromRGB(226, 179, 139), math.clamp(math.abs(roll) / 110, 0.35, 0.85))
	)
	car:PivotTo((frame + V(0, lift - 0.55, 0)) * base.CFrame:ToObjectSpace(car:GetPivot()))
	for _, p in car:GetChildren() do
		if p:IsA("BasePart") then
			p.CanTouch = false
			if not p.CanCollide then
				p.CanQuery = false
				p.CastShadow = false
			end
			if p.Name ~= "Axle" then
				p.Material = Enum.Material.CorrodedMetal
				p.Color = p.Color:Lerp(rust, 0.35)
			end
		end
	end
	car.Parent = root
	local debris = center + V(-direction.Z, 0, direction.X) * side * 17
	ground.put(root, source:FindFirstChild("Tank") and "Drum" or "Crate", debris.X, debris.Z, roll, 0.91, "scatter")
end

return function(root, ground, cfg, _slots, reserved)
	local yard = workspace:WaitForChild("Boneyard")
	local sources, named = {}, {}
	for _, name in stock do
		local source = yard:FindFirstChild(name, true)
		if source and source:FindFirstChild("Underframe") then
			table.insert(sources, source)
			named[name] = source
		end
	end
	-- Keep an entire car inside the tile that owns it. No neighbor requests
	-- or per-player respawns. Paired cars splay apart after leaving the rails.
	local byTile = {}
	-- North of the San Saba crossing, the tank car rolled right over.
	-- The trailing boxcar came to rest on its trucks at the edge of the wash.
	local west = {}
	for _, entry in { { "Freight_6", -3681, 187, 32, -92 }, { "Freight_3", -3634, 205, 9, -23 } } do
		local id, x, z, yaw, roll = table.unpack(entry)
		if named[id] and clear(cfg, reserved, x, z) then
			table.insert(west, { named[id], x, z, math.rad(yaw), roll })
		end
	end
	byTile[-29 * 128 + 1] = west
	for _, cx in { -61, -55, -48, -45, -38, -32, -24, -19, -12, -6, 5, 9, 15, 21, 26, 34, 42, 46, 53, 60 } do
		local rng = Random.new(3181 + cx)
		local first = if cx % 2 == 0 then 1 else -1
		local number = if math.abs(cx) <= 6 or rng:NextNumber() < 0.63 then 2 else 1
		for i = 1, number do
			local x = cx * 128 + (if number == 1 then 64 elseif i == 1 then 36 else 92)
			local line = mainline(x)
			for _, side in { first, -first } do
				local z = line + (if side == 1 then 0 else -21) + side * rng:NextNumber(41, 65)
				local cz = math.floor(z / 128)
				z = math.clamp(z, cz * 128 + 29, cz * 128 + 99)
				if (z - line) * side < (if side == 1 then 37 else 58) or not clear(cfg, reserved, x, z) then
					continue
				end
				local key = cx * 128 + cz
				byTile[key] = byTile[key] or {}
				local turn = math.atan2(mainline(x + 16) - mainline(x - 16), 32) + math.rad(rng:NextNumber(-26, 26))
				local roll = side * (if i == 1 then rng:NextNumber(82, 102) else rng:NextNumber(17, 43))
				if #sources > 0 then
					table.insert(byTile[key], { sources[rng:NextInteger(1, #sources)], x, z, turn, roll })
				end
				break
			end
		end
	end
	-- Retain only compact exclusion circles once a tile has been dressed.
	-- The oil lease planner and wild scatter both use this same mask.
	local columns = {}
	for _, batch in byTile do
		for _, args in batch do
			local x, z = args[2], args[3]
			local col = math.floor(x / 128)
			columns[col] = columns[col] or {}
			table.insert(columns[col], Vector2.new(x, z))
		end
	end
	local function blocked(x, z, radius)
		local reach = 26 + radius
		for col = math.floor((x - reach) / 128), math.floor((x + reach) / 128) do
			local list = columns[col]
			if list then
				for _, p in list do
					if (p.X - x) ^ 2 + (p.Y - z) ^ 2 < reach ^ 2 then
						return true
					end
				end
			end
		end
		return reserved(x, z, radius)
	end
	local function visit(cx, cz)
		local key = cx * 128 + cz
		local batch = byTile[key]
		if not batch then
			return
		end
		byTile[key] = nil
		for _, args in batch do
			wreck(root, ground, table.unpack(args))
		end
	end
	return visit, blocked
end
