-- Abandoned oil leases along the county roads. Reuse the yard's baked crane
-- steel and salvage kits. Only the current near tile needs a terrain query.
local mainline = require(script.Parent.Mainline)
local F, A = CFrame.new, CFrame.Angles
local oxide = Color3.fromRGB(131, 64, 38)
local iron = Color3.fromRGB(65, 57, 49)
local enamel = Color3.fromRGB(172, 118, 59)

local function assembly(parent, crane, ground, spot)
	local center = F(spot.x, 0, spot.z) * A(0, math.rad(spot.angle), 0)
	local function level(dx, dz)
		local q = center * Vector3.new(dx, 0, dz)
		return ground.required(q.X, q.Z).Y
	end
	local model = Instance.new("Model")
	model.Name = spot.kind
	local function steel(key, pose, size, tone, solid)
		local p = crane[key]:Clone()
		p.Anchored = true
		p.CanCollide = solid == true
		p.CanQuery = p.CanCollide
		p.CanTouch = false
		p.CastShadow = size.Magnitude > 7
		p.Size = size
		p.Color = tone
		if key ~= "Climb" then
			p.Material = Enum.Material.CorrodedMetal
		end
		p.CFrame = center * pose
		p.Parent = model
		return p
	end
	local function strut(a, b, span, tone, lattice)
		local v = b - a
		local length = if lattice then math.ceil(v.Magnitude / 2) * 2 else v.Magnitude
		steel(
			if lattice then "Climb" else "Mast leg",
			CFrame.lookAt((a + b) / 2, b) * A(math.pi / 2, 0, 0),
			Vector3.new(span, length, span),
			tone,
			true
		)
	end
	local y = level(0, 0)
	if spot.kind == "Derrick" then
		local h = y + spot.height
		local lean = math.sin(spot.angle) * 4
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				local foot = Vector3.new(sx * 8, level(sx * 8, sz * 8) - 1, sz * 8)
				local crown = Vector3.new(lean + sx * 1.8, h, sz * 1.8)
				strut(foot, crown, 2, if sx == sz then oxide else iron, true)
				if sx == 1 or spot.height > 50 then
					strut(
						foot:Lerp(crown, 0.1),
						Vector3.new(lean * 0.6 - sx * 4.3, y + spot.height * 0.6, sz * 4.3),
						0.48,
						oxide,
						false
					)
				end
			end
		end
		steel("Catwalk", F(lean, h, 0), Vector3.new(7, 1, 7), enamel, true)
		steel("Counterweight", F(lean, h + 1.6, 0), Vector3.new(3, 2.2, 4), iron)
		if spot.height > 50 then
			steel("Landing", F(lean * 0.61, y + spot.height * 0.61, 0), Vector3.new(12, 1, 12), oxide, true)
		end
		strut(Vector3.new(0, y - 0.4, 0), Vector3.new(lean, h, 0), 0.48, iron, false)
	else
		local pivot = y + 14
		local rocker = F(0, pivot, 0) * A(0, 0, math.rad(spot.pitch))
		for _, side in { -1, 1 } do
			strut(Vector3.new(0, level(0, side * 4) - 0.7, side * 4), Vector3.new(0, pivot, 0), 2, iron, true)
		end
		steel("Jib", rocker, Vector3.new(23, 1.55, 1.8), oxide, true)
		steel("Counterweight", rocker * F(10.2, -1, 0), Vector3.new(3.2, 5.3, 2.4), enamel)
		steel("Guard", rocker * F(10.9, -4.2, 0) * A(0, 0, 0.55), Vector3.new(2.1, 2.8, 2.4), oxide)
		local head = rocker * Vector3.new(12, -1, 0)
		local foot = level(head.X, 0)
		strut(Vector3.new(head.X, foot, 0), head, 0.27, iron, false)
		steel("Landing", F(head.X, foot + 0.55, 0), Vector3.new(2, 2.5, 2), oxide, true)
		local base = level(-9, 0)
		steel("Counterweight", F(-9, base + 1.6, 0), Vector3.new(6, 4.5, 5), iron, true)
		for _, side in { -1, 1 } do
			strut(Vector3.new(-9, base + 3, side * 2), rocker * Vector3.new(-10, 0, side * 0.8), 0.58, oxide, false)
		end
	end
	model.Parent = parent
end

local function safe(x, z, r, cfg, slots, reserved)
	if math.abs(x) < 610 and math.abs(z) < 580 or math.abs(z - mainline(x) + 10) < 72 + r then
		return false
	end
	for i, site in slots do
		if i ~= 1 and math.abs(x - site.x) < 600 + r and math.abs(z - site.z) < 550 + r then
			return false
		end
	end
	if reserved(x, z, r) then
		return false
	end
	for _, road in cfg.roads do
		local dx, dz = road.bx - road.ax, road.bz - road.az
		local u, v = x - road.ax, z - road.az
		local t = math.clamp((u * dx + v * dz) / math.max(0.01, dx * dx + dz * dz), 0, 1)
		if (u - dx * t) ^ 2 + (v - dz * t) ^ 2 < (road.halfWidth + road.shoulder + r) ^ 2 then
			return false
		end
	end
	return true
end

return function(root, ground, cfg, slots, reserved)
	local crane = workspace.Boneyard["Crane lookout"]
	local tiles = {}
	local rng = Random.new(227741)
	local function plan(kind, x, z, r, angle)
		-- Stay inside the generated tile, including the outermost foot.
		local extra = r + 3
		local a, b = math.floor(x / 128), math.floor(z / 128)
		x = a * 128 + math.clamp(x % 128, extra, 128 - extra)
		z = b * 128 + math.clamp(z % 128, extra, 128 - extra)
		if not safe(x, z, r, cfg, slots, reserved) then
			return
		end
		local key = a * 128 + b
		local list = tiles[key] or {}
		for _, item in list do
			if (x - item.x) ^ 2 + (z - item.z) ^ 2 < (r + item.r) ^ 2 then
				return
			end
		end
		table.insert(
			list,
			{
				kind = kind,
				x = x,
				z = z,
				r = r,
				angle = angle,
				height = rng:NextInteger(39, 72),
				pitch = rng:NextInteger(-22, 18),
			}
		)
		tiles[key] = list
	end
	-- First landmark on the San Saba road. Leave a gap for passing traffic.
	plan("Derrick", -816, -80, 17, -20)
	plan("Pumpjack", -881, -107, 17, 116)
	plan("Pumpjack", -938, -163, 17, 108)
	plan("Pickup", -838, -159, 14, 53)
	plan("Drum", -859, -166, 2, 0)
	plan("Drum", -861, -161, 2, 0)
	local vehicles = { "Van", "Taxi", "Sedan", "Pickup", "Hulk" }
	for _, road in cfg.roads do
		local dx, dz = road.bx - road.ax, road.bz - road.az
		local length = math.sqrt(dx * dx + dz * dz)
		if length < 420 or road.halfWidth ~= 10 then
			continue
		end
		dx, dz = dx / length, dz / length
		local yaw = math.deg(math.atan2(dx, dz))
		local distance = math.min(length * 0.5, rng:NextInteger(280, 610))
		while distance < length - 90 do
			local side = if rng:NextNumber() < 0.5 then -1 else 1
			local function add(kind, along, offset, r, angle)
				plan(
					kind,
					road.ax + dx * (distance + along) - dz * offset * side,
					road.az + dz * (distance + along) + dx * offset * side,
					r,
					angle
				)
			end
			local count = if rng:NextNumber() < 0.34 then 0 else rng:NextInteger(1, 5)
			for i = 1, count do
				local tower = i == 1 and count >= 2
				add(
					if tower then "Derrick" else "Pumpjack",
					(i - 1) * 61 + rng:NextInteger(-9, 9),
					rng:NextInteger(63, 168),
					17,
					yaw + rng:NextInteger(61, 110)
				)
			end
			-- Keep the seed and the clearance of the original five roadside slots.
			local vehicle = vehicles[rng:NextInteger(1, #vehicles)]
			local angle = yaw + rng:NextInteger(-41, 41)
			if vehicle == "Sedan" and side > 0 then
				-- This shell is modelled lengthwise along X.
				vehicle, angle = "Wreck", angle + 90
			end
			add(vehicle, 0, 38, 14, angle)
			for i = 1, rng:NextInteger(1, 3) do
				add("Drum", 18 + i * 4, 32 + rng:NextInteger(-4, 5), 2, 0)
			end
			distance += rng:NextInteger(480, 855)
		end
	end
	return function(cx, cz)
		local list = tiles[cx * 128 + cz]
		if not list then
			return reserved
		end
		for _, spot in list do
			local pos, normal, mat = ground.sample(spot.x, spot.z)
			if not pos or normal.Y < 0.89 or mat == Enum.Material.Water or mat == Enum.Material.Asphalt then
				continue
			end
			if spot.kind == "Derrick" or spot.kind == "Pumpjack" then
				assembly(root, crane, ground, spot)
			else
				local m = ground.put(
					root,
					spot.kind,
					spot.x,
					spot.z,
					spot.angle,
					if spot.kind == "Pickup" then 0.82 else 1,
					"solid"
				)
				if spot.kind == "Pickup" then
					m.Name = "Abandoned work truck"
				end
			end
		end
		return function(x, z, r)
			for _, item in list do
				if (item.x - x) ^ 2 + (item.z - z) ^ 2 < (r + item.r) ^ 2 then
					return true
				end
			end
			return reserved(x, z, r)
		end
	end
end
