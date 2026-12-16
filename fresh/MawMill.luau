-- The old digger feeds a cupola built into its transfer tower.
local site = {
	name = "Rust-Maw Mill",
	kind = "scenery",
	x = -5650,
	z = -5140,
	bounds = { -164, 85, -82, 78 },
}

function site.reserved(x, z, radius)
	return (x - site.x) ^ 2 + (z - site.z) ^ 2 < (92 + radius) ^ 2
end

local V, F, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local soot, iron, oxide, ochre = rgb(34, 32, 33), rgb(69, 64, 59), rgb(138, 59, 32), rgb(193, 131, 49)
local heat = rgb(255, 98, 22)
local quarter = math.pi / 2

local function exhaust(lip)
	local vent = Instance.new("Attachment")
	vent.CFrame = F(1.5, 0, 0) * A(0, 0, -quarter)
	vent.Parent = lip
	local smoke = Instance.new("ParticleEmitter")
	smoke.Name = "Slag smoke"
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(soot, rgb(102, 91, 78))
	smoke.Rate = 7
	smoke.Speed = NumberRange.new(13, 18)
	smoke.Lifetime = NumberRange.new(6, 8)
	smoke.Acceleration = V(3, 0, -1)
	smoke.SpreadAngle = Vector2.new(6, 6)
	smoke.Rotation = NumberRange.new(0, 360)
	smoke.RotSpeed = NumberRange.new(-18, 18)
	local key = NumberSequenceKeypoint.new
	smoke.Size = NumberSequence.new({ key(0, 12), key(0.68, 49), key(1, 29) })
	smoke.Transparency = NumberSequence.new({ key(0, 0.28), key(0.55, 0.61), key(1, 1) })
	smoke.Parent = vent
end

function site.build(root, g, salvage)
	local model = Instance.new("Model")
	model.Name = site.name
	local function ground(x, z)
		return g.required(site.x + x, site.z + z).Y
	end
	local y = ground(-4, -12)
	local base = F(site.x, y, site.z)
	local function part(name, cf, size, color, solid, round)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch = solid == true, solid == true, false
		p.CastShadow = size.Magnitude > 6 and color ~= heat
		if round then
			p.Shape = Enum.PartType.Cylinder
		end
		p.Size, p.CFrame = size, base * cf
		p.Material = if color == heat then Enum.Material.Neon else Enum.Material.CorrodedMetal
		p.Color = color
		p.Parent = model
		return p
	end
	local function beam(name, a, b, w, color, solid)
		local up = if math.abs((b - a).Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
		return part(name, CFrame.lookAt((a + b) / 2, b, up), V(w, w, (b - a).Magnitude + 0.25), color, solid)
	end
	local function shell(name, bottom, top, radius, color)
		return part(
			name,
			F(-4, (bottom + top) / 2, -12) * A(0, 0, quarter),
			V(top - bottom, 2 * radius, 2 * radius),
			color,
			true,
			true
		)
	end
	local low = y
	for i = 0, 7 do
		local angle = i * math.pi / 4
		low = math.min(low, ground(-4 + 17 * math.cos(angle), -12 + 17 * math.sin(angle)))
	end
	shell("Slag hearth", low - y - 1, 27, 17, soot)
	shell("Cupola", 27, 79, 14, iron)
	shell("Throat", 79, 106, 10, oxide)
	shell("Flue", 106, 167, 6.5, soot)
	for _, h in { 31, 54, 75 } do
		shell("Tension hoop", h, h + 2, 14.5, oxide)
	end
	for _, h in { 110, 141, 150 } do
		shell("Stack band", h, h + 3, 6.75, iron)
	end
	exhaust(shell("Stack lip", 166, 169, 7.5, soot))

	-- Slatted tap doors face the descending haul road.
	for i = 0, 2 do
		local door = F(-4, 0, -12) * A(0, i * math.pi / 4, 0) * F(0, 8, 17)
		part("Tap door", door, V(10, 13, 2), oxide, true)
		for h = -3, 3, 3 do
			local slit = part("Hot slag", door * F(0, h, 1), V(7, 1.3, 0.25), heat)
			if h == 0 then
				local glow = Instance.new("PointLight")
				glow.Color, glow.Range, glow.Brightness = heat, 18, 2
				glow.Parent = slit
			end
		end
	end
	-- Trestle knees leave the first bay open to foot traffic.
	local corners = { V(-28, 0, -36), V(20, 0, -36), V(20, 0, 12), V(-28, 0, 12) }
	for i, p in corners do
		local q = corners[i % 4 + 1]
		beam("Pier", p + V(0, ground(p.X, p.Z) - y - 1, 0), p + V(0, 82, 0), 2.5, iron, true)
		for j, h in { 20, 50, 80 } do
			local lift = V(0, h, 0)
			beam("Gallery", p + lift, q + lift, 2, oxide, true)
			if j < 3 then
				local a, b = p + lift, q + lift + V(0, 30, 0)
				if (i + j) % 2 == 0 then
					a, b = q + lift, p + lift + V(0, 30, 0)
				end
				beam("Raker", a, b, 1.25, iron)
			end
		end
		beam("Knee", p + V(0, 80, 0), V(-4, 106, -12), 2, iron)
	end
	for _, z in { -24, 0 } do
		beam("Blast riser", V(26, ground(26, z) - y - 1, z), V(26, 83, z), 5, oxide, true)
		beam("Hot blast", V(26, 83, z), V(-4, 97, -12), 5, iron)
		beam("Tuyere", V(26, 18, z), V(-4, 18, -12), 5, soot)
	end

	-- Twin lattice girders carry the conveyor out over the west bench.
	local hub = F(-123, 58, -12)
	part("Conveyor", F(-65, 58, -12), V(116, 3, 12), soot, true)
	for _, z in { -19, -5 } do
		local peak = V(-37, 119, z)
		beam("King post", V(-28, 50, z), peak, 3, oxide)
		beam("Backstay", V(20, 80, z), peak, 1, soot)
		for _, x in { -117, -85 } do
			beam("Lift cable", peak, V(x, 65, z), 0.8, soot)
		end
		for _, h in { 51, 65 } do
			beam("Chord", V(-123, h, z), V(-12, h, z), 2, ochre, true)
		end
		for i = 0, 7 do
			local a = V(-123 + 14 * i, if i % 2 == 0 then 51 else 65, z)
			beam("Web", a, a + V(14, if i % 2 == 0 then 14 else -14, 0), 1.5, oxide)
		end
	end
	part("Pivot", hub * A(0, quarter, 0), V(21, 15, 15), oxide, true, true)
	for i = 0, 11 do
		local spoke = hub * A(0, 0, i * math.pi / 6)
		part("Spoke", spoke * F(0, 15, 0), V(2.5, 26, 4), iron, true)
		part("Rim", spoke * A(0, 0, math.pi / 12) * F(0, 26, 0), V(14.3, 3, 9), oxide, true)
		local scoop = spoke * F(0, 30, 0) * A(0, 0, 0.32)
		part("Bucket", scoop, V(8, 7, 12), if i % 4 == 0 then oxide else ochre, true)
		part("Cutting edge", scoop * F(-4, 3, 0), V(4, 1.5, 13), soot)
	end

	local function put(key, x, z, yaw, scale, mode)
		g.put(model, key, site.x + x, site.z + z, yaw, scale, mode or "solid")
	end
	put("Boiler", 51, -22, 7, 1.22)
	put("HeaderTank", 38, -52, 0, 1.45)
	put("HeaderTank", 50, -50, 0, 1.2)
	put("AirUnit", 21, -55, 90, 1.1)
	put("OilBarrel", 68, 0, 32, 1)
	put("Drum", 63, 3, 9, 1)
	put("Lamp", 54, 6, 165, 0.9)
	put("Shed", -23, -57, -6, 1.26, "building")
	local crate = g.put(model, "Cargo", site.x - 41, site.z - 51, 21, 1, "solid")
	salvage(crate, site.name, "Salvage hoist chain / 4 scrap")
	put("Bin", -55, -27, 12, 0.98)
	put("Bin", -55, -14, 5, 0.92)
	put("Hulk", -63, 13, 66, 1)
	put("Oxide", -47, 27, -23, 1.1)
	put("Stripped", -39, 51, 68, 1)
	put("Tire", -29, 39, 14, 1)
	put("Wreck", -12, 58, 21, 1)
	put("FireDrum", -13, 47, 17, 1)
	put("Fence", -22, 33, 8, 1.3)
	put("Fence", -12, 32, -21, 1.2)
	put("Gravel", -8, 38, 32, 1.6, "scatter")
	model.Parent = root
	return model
end
return site
