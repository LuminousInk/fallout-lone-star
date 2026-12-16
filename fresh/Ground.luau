--!nonstrict
local stock = game:GetService("ServerStorage"):WaitForChild("Salvage")
local V, F = Vector3.new, CFrame.new
local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Include
ground.FilterDescendantsInstances = { workspace.Terrain }
local belowWater = RaycastParams.new()
belowWater.FilterType = Enum.RaycastFilterType.Include
belowWater.FilterDescendantsInstances = { workspace.Terrain }
belowWater.IgnoreWater = true
local function bed(x, z)
	local hit = workspace:Raycast(V(x, 400, z), V(0, -512, 0), belowWater)
	assert(hit, "Missing submerged terrain")
	return hit.Position.Y
end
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
-- The three parked vehicles carry one baked color atlas each. Tint the
-- original texture, preserving the painted livery, windows and tire detail.
-- The drivable kits instead have named, independently finishable panels.
local rgb = Color3.fromRGB
local parked = { Taxi = rgb(199, 157, 111), Sedan = rgb(188, 135, 92), Van = rgb(176, 149, 119) }
local fleet = {
	Pickup = { rgb(134, 90, 60), rgb(93, 109, 99), rgb(164, 142, 102) },
	Buggy = { rgb(101, 97, 71), rgb(139, 80, 47), rgb(84, 93, 85) },
}
local oxide, silt = rgb(132, 72, 42), rgb(187, 151, 111)
local repair = { "LF_door", "RR_door", "RF_door", "LR_door" }
-- Mix the placement before choosing paint. Regular parking intervals otherwise
-- repeat both the enamel and the repaired door on every vehicle in a row.
local function finishSeed(x, z, yaw)
	local seed = bit32.bxor(math.floor(x * 16) * 73856093, math.floor(z * 16) * 19349663, math.floor(yaw) * 83492791)
	seed = bit32.bxor(seed, bit32.rshift(seed, 16)) * 40503
	return bit32.bxor(seed, bit32.rshift(seed, 13))
end
local function weather(p, key, variant)
	local name = p.Name
	p.Reflectance = 0
	local wear = bit32.extract(variant, 9, 5) / 31
	local fade = bit32.extract(variant, 16, 4) / 15
	if parked[key] then
		p.Color = parked[key]:Lerp(rgb(226, 209, 181), fade * 0.68):Lerp(oxide, wear * 0.48)
		p.Material = Enum.Material.CorrodedMetal
	elseif name == "tire" then
		p.Color = rgb(150, 135, 118):Lerp(silt, wear * 0.45)
	elseif name:find("glass", 1, true) then
		p.Color = rgb(86, 82, 68)
		p.Transparency = 0.53 - wear * 0.29
	elseif name == "light_white" or name == "light_red" or name == "light_tail_red" then
		p.Material = Enum.Material.Metal
		p.Color = if name == "light_white" then rgb(193, 170, 126) else rgb(126, 43, 29)
	elseif
		name == "body"
		or name == "roof"
		or name == "hood"
		or name:match("_door$")
		or name:match("_fender$")
		or name:match("_mirror_frame$")
	then
		local enamel = fleet[key][variant % 3 + 1]:Lerp(silt, fade * 0.24)
		local exposed = name == "roof" or name == "hood"
		local patched = (wear > 0.22 and name == repair[variant % 4 + 1]) or (wear > 0.4 and name:match("_fender$"))
		p.Material = if patched or exposed then Enum.Material.CorrodedMetal else Enum.Material.Metal
		p.Color = if patched
			then enamel:Lerp(oxide, 0.41 + wear * 0.43)
			elseif exposed then enamel:Lerp(silt, 0.18 + fade * 0.37)
			else enamel
	elseif name:match("_wheel_trim$") or name == "trim_silver" or name:match("_mirror$") then
		p.Color = rgb(131, 116, 96)
		p.Material = Enum.Material.CorrodedMetal
	elseif name:match("_wheel$") or p.Material == Enum.Material.DiamondPlate then
		p.Color = rgb(82, 67, 54)
		p.Material = Enum.Material.CorrodedMetal
	else
		p.Color = p.Color:Lerp(silt, 0.16)
	end
end
-- A consistent patched truck across return trips and streaming boundaries.
-- Dust the glass lightly enough to see who is riding inside.
local function finishCaravan(panel)
	weather(panel, "Pickup", 0x9B203)
	if panel.Name == "glass" or panel.Name:match("_door_glass$") then
		panel.Transparency = 0.68
	end
end
-- These six meshes share a pale polygon atlas. On placed copies let the
-- surface material show through instead, keeping the source kit intact.
local stone = { Shale = true, Rock = true, Talus = true, Outcrop = true, Scree = true, Gravel = true }
local mat = Enum.Material
local function finishStone(p, key, pos, surface)
	local layer = math.noise(pos.X / 121, pos.Z / 121, pos.Y / 24)
	local grain = math.noise(pos.X / 9, pos.Z / 9, 7.18)
	local slate = surface == mat.Slate or key == "Shale"
	local dark = surface == mat.Basalt or surface == mat.CrackedLava
	local pale = surface == mat.Salt or surface == mat.Limestone
	local tone = if dark
		then rgb(74, 65, 60)
		elseif slate then rgb(101, 89, 79)
		elseif pale then rgb(145, 124, 97)
		else rgb(128, 93, 71)
	local dust = if key == "Gravel" or key == "Scree" then 0.28 else 0.1
	if
		p:IsA("MeshPart")
		and (key == "Shale" or p.TextureID == "rbxassetid://6341664856")
		and not p:FindFirstChildOfClass("SurfaceAppearance")
	then
		p.TextureID = ""
	end
	p.Material = if dark then mat.Basalt elseif slate then mat.Slate elseif pale then mat.Limestone else mat.Sandstone
	p.Reflectance = 0
	p.Color = tone:Lerp(silt, math.clamp(dust + grain * 0.18, 0, 0.42))
		:Lerp(rgb(49, 41, 37), math.clamp(0.2 + layer * 0.34, 0, 0.49))
	p.CastShadow = p.Size.Magnitude > 12
end
-- Broad drainage bands continue across chunk edges. Local soil adds a smaller
-- moisture bias so plants thin out progressively across the sand line.
local function moisture(x, z, surface)
	local soil = if surface == Enum.Material.LeafyGrass
		then 0.16
		elseif surface == Enum.Material.Mud then 0.12
		elseif surface == Enum.Material.Sand then -0.08
		else 0
	return math.noise((x + z * 0.35) / 338, z / 196, 17.26) * 0.56 + soil
end

-- Sunburn and oxide on stripped bodies. The derelicts never use fleet paint.
local shells = { Oxide = true, Stripped = true, Husk = true }
-- The imported buggy's front axle sits 0.401 studs above the rear tire
-- datum. Move the wheel, trim and tire together on the clone before scaling.
local function settleBuggy(parts)
	local drop = 0
	for _, p in parts do
		if p.Name == "tire" and p.CFrame.Z < 0 then
			drop = math.max(drop, p.CFrame.Y - p.Size.Y * 0.5)
		end
	end
	for _, p in parts do
		if (p.Name == "tire" and p.CFrame.Z < 0) or p.Name:match("^[LR]F_wheel") then
			p.CFrame -= V(0, drop, 0)
		end
	end
end
local function put(parent, key, x, z, yaw, scale, mode)
	local source = stock[key]
	local size = source:GetAttribute("Span") * scale
	local pos, normal, surface = required(x, z)
	local basis = F(pos) * CFrame.Angles(0, math.rad(yaw), 0)
	local model = source:Clone()
	model.WorldPivot = F()
	if key == "Buggy" then
		settleBuggy(model:GetChildren())
	end
	if scale ~= 1 then
		model:ScaleTo(scale)
	end
	if mode == "building" then
		local low, high = pos.Y, pos.Y
		-- Wider housing spans can cross a narrow shelf between the corners.
		local steps = if key == "Tenement" then 2 else 1
		for i = -steps, steps do
			for j = -steps, steps do
				local p = basis * V(i * size.X * 0.49 / steps, 0, j * size.Z * 0.49 / steps)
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
		foot.CanCollide = true
		foot.CanQuery = true
		foot.CanTouch = false
		foot.CastShadow = false
		foot.Material = Enum.Material.Concrete
		foot.Color = Color3.fromRGB(117, 94, 75)
		foot.CFrame = basis * F(0, -depth / 2, 0)
		foot.Parent = parent
	elseif mode ~= "upright" then
		local sink = math.min(0.22, size.Y * 0.045)
		if fleet[key] then
			-- Match the road-contact pivot used by Cab on its first driving step.
			sink = 0
		elseif key == "Litter" then
			-- A single decal carrier. Keep it just above the voxel skin.
			sink = -0.08
		elseif shells[key] or key == "Bus" or key == "Hulk" or key == "Wreck" then
			sink = if key == "Bus" then 0.49 else 0.33
		elseif key == "Pole" or key == "Snag" or key == "Oak" then
			normal = V(0, 1, 0):Lerp(normal, 0.12).Unit
			sink = 0.4
		elseif key == "Rock" and size.Y > 8 then
			sink = size.Y * 0.23
		elseif key == "Shale" or key == "Outcrop" or key == "Talus" then
			normal = V(0, 1, 0):Lerp(normal, 0.85).Unit
			sink = math.min(0.65, size.Y * 0.4)
		elseif key == "Van" or key == "Taxi" or key == "Sedan" then
			sink = 0.35
		end
		local right = basis.LookVector:Cross(normal).Unit
		basis = CFrame.fromMatrix(pos - normal * sink, right, normal)
	end
	local vehicle = parked[key] or fleet[key]
	local variant = if vehicle then finishSeed(x, z, yaw) else 0
	for _, p in model:GetChildren() do
		local solid = mode == "building" and p.Size.Magnitude > 4 or mode == "solid"
		p.CanCollide = solid
		p.CanTouch = false
		p.CanQuery = solid
		p.CastShadow = mode ~= "scatter" and p.Size.Magnitude >= 5
		if key == "Tenement" then
			-- Preserve the two original atlases. Vary sun bleaching by address.
			local mix = finishSeed(x, z, yaw) % 101 / 100
			p.Color = rgb(190, 190, 177):Lerp(rgb(255, 235, 207), mix)
		elseif vehicle then
			weather(p, key, variant)
		elseif shells[key] then
			local mix = finishSeed(x, z, yaw) % 100 / 100
			p.Reflectance = 0
			p.Material = mat.CorrodedMetal
			if key == "Husk" then
				-- The stripped unibody has no glass, upholstery or tires left.
				p.TextureID = ""
				local skin = p:FindFirstChildOfClass("SurfaceAppearance")
				if skin then
					skin:Destroy()
				end
				p.Color = rgb(87, 55, 40):Lerp(rgb(151, 82, 44), mix)
			else
				p.Color = rgb(165, 126, 99):Lerp(rgb(227, 205, 177), mix)
			end
		elseif key == "Tire" then
			p.Color = rgb(91, 75, 61)
			p.Reflectance = 0
		elseif key == "Fence" then
			p.Color = Color3.fromRGB(133, 114, 87)
		elseif stone[key] then
			finishStone(p, key, pos, surface)
		elseif key == "Brush" then
			-- The package needs the actual leaf mesh, with its pivot at soil level.
			p.PivotOffset = F(p.CFrame:PointToObjectSpace(Vector3.zero))
			p:AddTag("WindShake")
			local damp = math.clamp(0.4 + moisture(x, z, surface) + math.noise(x / 17, z / 17, 4.8) * 0.22, 0, 1)
			p.Color = rgb(190, 144, 88):Lerp(rgb(115, 117, 74), damp)
			local finish = p:FindFirstChildOfClass("SurfaceAppearance")
			if finish then
				finish.Color = p.Color
			end
		elseif key == "Couch" and p.Name == "Fabric" then
			if p:IsA("UnionOperation") then
				p.UsePartColor = true
			end
			p.Color = rgb(133, 81, 59)
		elseif key == "Crate" then
			local finish = p:FindFirstChildOfClass("SurfaceAppearance")
			if finish then
				finish.Color =
					rgb(166, 138, 98):Lerp(rgb(149, 128, 88), math.noise(x * 0.13, z * 0.17, 6.21) * 0.5 + 0.5)
			end
			p.Color = Color3.fromRGB(154, 123, 91)
		elseif key == "Drum" then
			p.Color = if p.Size.Magnitude < 4.5 then rgb(77, 67, 55) else oxide
			p.Material = Enum.Material.CorrodedMetal
		end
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
	local function scatter(key, x, z, angle, scale, hero)
		local span = stock[key]:GetAttribute("Span")
		local r = 0.5 * scale * math.sqrt(span.X ^ 2 + span.Z ^ 2)
		if math.floor(x / 128) ~= cx or math.floor(z / 128) ~= cz then
			return false
		end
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
		if (key == "Snag" or key == "Oak") and (n.Y < 0.953 or m == material.Salt) then
			return false
		end
		if key == "Brush" and (n.Y < 0.91 or m == material.Salt) then
			return false
		end
		if hero and (n.Y < 0.94 or m == material.Mud or m == material.Salt) then
			return false
		end
		local mode = if key == "Rock" and scale >= 0.3 then "solid" elseif hero then "detail" else "scatter"
		put(root, key, x, z, angle, scale, mode)
		table.insert(placed, { x = x, z = z, radius = r })
		left -= 1
		return true
	end
	-- Spend part of the existing tile budget on one roadside windbreak.
	-- Project onto the road, then pick the verge facing this tile's center.
	local mx, mz = cx * 128 + 64, cz * 128 + 64
	for _, road in roads or {} do
		local dx, dz = road.bx - road.ax, road.bz - road.az
		local length = math.sqrt(dx * dx + dz * dz)
		if road.halfWidth < 9 or length < 110 then
			continue
		end
		dx, dz = dx / length, dz / length
		local u, v = mx - road.ax, mz - road.az
		local t = u * dx + v * dz + range(-31, 31)
		if t < 40 or t > length - 40 then
			continue
		end
		local side = if v * dx > u * dz then 1 else -1
		local offset = side * (road.halfWidth + road.shoulder + range(13, 28))
		local x, z = road.ax + dx * t - dz * offset, road.az + dz * t + dx * offset
		if math.max(math.abs(x - mx), math.abs(z - mz)) > 48 then
			continue
		end
		local pick = random:NextInteger(1, 10)
		local key = ({ "Husk", "Stripped", "Oxide", "Snag", "Oak", "Fall", "Shale", "Shale", "Rock", "Branch" })[pick]
		local yaw = math.deg(math.atan2(dx, dz)) + range(-32, 32)
		local scale = if pick >= 7 and pick <= 9 then range(0.17, 0.29) else range(0.85, 1.24)
		if not scatter(key, x, z, if pick <= 3 then yaw + (if pick == 3 then 90 else 0) else range(0, 360), scale, true) then
			continue
		end
		for j = 1, 5 do
			local a = j * 2.4 + range(-0.45, 0.45)
			local d = range(6, 14)
			local item = if j == 1 then (if pick <= 3 then "Tire" else "Scree") elseif j == 2 then "Gravel" else "Brush"
			scatter(item, x + math.cos(a) * d, z + math.sin(a) * d, range(0, 360), if j > 2 then range(1.6, 3.3) else range(0.65, 1.1))
		end
		break
	end
	-- Broken limestone shelves on the open prairie. Align scattered
	-- boulders with the same fold across tile boundaries. Preserve room
	-- for vegetation, and keep these out of road, rail and district lots.
	local seam = math.noise(mx / 280, mz / 360, 43.57)
	if left >= 5 and math.abs(seam) < 0.16 then
		local x, z = mx + range(-26, 26), mz + range(-26, 26)
		local pos, normal, surface = sample(x, z)
		if pos and normal.Y > 0.97 and surface ~= material.Mud and surface ~= material.Salt then
			local angle = math.noise(x / 510, z / 410, 22.7) * 2.1
			local yaw = -math.deg(angle)
			local scale = range(0.3, 0.57)
			if scatter("Rock", x, z, yaw, scale) then
				local dx, dz = math.cos(angle), math.sin(angle)
				local reach = 10 + scale * 18
				scatter("Shale", x + dx * reach, z + dz * reach, yaw + 8, range(0.19, 0.32))
				scatter("Rock", x - dx * reach, z - dz * reach, yaw - 25, range(0.12, 0.24))
				scatter("Scree", x - dz * 14, z + dx * 14, yaw, 1.38)
			end
		end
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
		local damp = moisture(x, z, m)
		local patch = math.noise(x / 89, z / 107, 7.19) * 0.76 + math.noise(x / 34, z / 41, 9.23) * 0.24 + damp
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
				-- Twin strands of washed-up twigs and sedge against a drift log.
				local a = math.rad(angle)
				for j = 1, 2 do
					local d = j * 4 + range(1, 3)
					scatter(
						if j == 1 then "Brush" else "Branch",
						x + d * math.cos(a),
						z + d * math.sin(a),
						angle + range(-14, 14),
						range(0.7, 1.35)
					)
				end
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
			-- Sparse plants rooted in pockets of fine soil at the foot of caprock.
			if n.Y > 0.82 and patch > 0.03 then
				for j = 1, 3 do
					local a = slope + range(-1.3, 1.3)
					local d = range(6, 12)
					scatter("Brush", x + d * math.cos(a), z + d * math.sin(a), angle + j * 71, range(0.82, 1.52))
				end
			end
		elseif patch > -0.1 or m == material.LeafyGrass then
			local woodThreshold = if m == material.Sand then 0.21 elseif m == material.LeafyGrass then -0.03 else 0.12
			if i == 1 and patch > woodThreshold then
				local wood = { "Snag", "Stump", "Oak", "Log", "Fall" }
				scatter(wood[math.floor(range(1, 5.999))], x, z, angle, range(0.66, 1.13))
			else
				scatter("Brush", x, z, angle, range(1.45, 2.45))
			end
			local stems = if patch > 0.24 then 4 elseif patch > 0.04 then 3 else 1
			for j = 1, stems do
				local a = math.rad(angle) + j * 2.4 + range(-0.7, 0.7)
				local d = range(4, 11)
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
-- Check a short shoulder section against the streamed terrain and solid props.
local function clearBypass(x, z, dx, dz, walkX, walkZ)
	local center, normal = sample(x, z)
	local walk = sample(walkX, walkZ)
	if not center or not walk or normal.Y < 0.9 then
		return nil
	end
	local right = V(dx, 0, dz):Cross(normal).Unit
	local cf = CFrame.fromMatrix(center, right, normal)
	for _, side in { -3.1, 3.1 } do
		for _, axle in { -6.4, 6.4 } do
			local p = cf * V(side, 0, axle)
			local contact, _, surface = sample(p.X, p.Z)
			if not contact or surface == Enum.Material.Water or math.abs(contact.Y - p.Y) > 0.85 then
				return nil
			end
		end
	end
	if workspace.GetPartBoundsInBox then
		local function blocked(frame, size)
			for _, part in workspace:GetPartBoundsInBox(frame, size) do
				if part.Anchored and part.CanCollide then
					return true
				end
			end
			return false
		end
		if blocked(cf * F(0, 4, 0), V(8.5, 6.5, 21)) or blocked(F(walk + V(0, 3, 0)), V(4, 5, 6)) then
			return nil
		end
	end
	return cf
end
return { put = put, finishCaravan = finishCaravan, sample = sample, required = required, dress = dress, bed = bed, clearBypass = clearBypass }
