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

	-- Taper the four faces around the boiler yard. Leave the bottom bay
	-- open for the tanks and the middle of the crown clear for the ropes.
	local function node(sx, sz, tier)
		return V(54 + sx * (21 - 2 * tier), 47 * tier, -28 + sz * (40 - 6 * tier))
	end
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local foot = node(sx, sz, 0)
			local bottom = ground(foot.X, foot.Z) - y - 2
			part("Hoist footing", F(foot.X, (bottom + 5) / 2, foot.Z), V(9, 5 - bottom, 9), iron, true).Material =
				Enum.Material.Concrete
			beam("Headframe leg", foot, node(sx, sz, 5), 3.6, soot, true)
			for tier = 1, 4 do
				local a = node(sx, sz, tier)
				local function opposite(level)
					return if sx == sz then node(-sx, sz, level) else node(sx, -sz, level)
				end
				beam("Headframe tie", a, opposite(tier), 2.5, oxide)
				beam("Headframe brace", a, opposite(tier + 1), 2, iron)
			end
		end
	end
	for _, side in { -1, 1 } do
		part("Bearing girder", F(54, 235, -28 + side * 10), V(32, 4, 4), ochre)
		part("Crown post", F(54 + side * 11, 240, -28), V(4, 13, 24), oxide)
	end
	part("Hoist axle", F(54, 245, -28), V(32, 5, 5), soot, false, true)
	local bed = ground(54, 47) - y - 2
	part("Winch bed", F(54, (bed + 4) / 2, 47), V(30, 4 - bed, 18), iron, true).Material = Enum.Material.Concrete
	for _, side in { -1, 1 } do
		local x = 54 + 6 * side
		part("Head sheave", F(x, 245, -28), V(4, 22, 22), ochre, false, true)
		part("Winch drum", F(x, 10, 47), V(10, 12, 12), soot, true, true)
		for _, offset in { -5, 5 } do
			part("Drum flange", F(x + offset, 10, 47), V(1.5, 15, 15), oxide, true, true)
		end
		beam("Winding rope", V(x, 10, 53), V(x, 249, -18), 1, soot)
		local h = if side == 1 then 136 else 64
		beam("Skip rope", V(x, 245, -39), V(x, h, -39), 1, soot)
		part("Ore skip", F(x, h - 7, -39), V(9, 15, 9), oxide)
		part("Skip lip", F(x, h, -39), V(10, 2, 10), ochre)
	end

	-- Unequal stayed jibs reach over the shed and the scrap yard.
	for _, side in { -1, 1 } do
		local tier = if side == -1 then 4 else 2
		local hinge = node(-1, side, tier)
		local tip = if side == -1 then V(-68, 213, -73) else V(9, 125, 69)
		local depth = V(0, 9, 0)
		beam("Jib heel", hinge, hinge + depth, 3, oxide)
		beam("Crane boom", hinge, tip, 3, ochre)
		beam("Crane rail", hinge + depth, tip + depth, 2, oxide)
		for i = 0, 7 do
			local a, b = hinge:Lerp(tip, i / 8), hinge:Lerp(tip, (i + 1) / 8)
			beam("Jib diagonal", if i % 2 == 0 then a else a + depth, if i % 2 == 0 then b + depth else b, 1.5, iron)
		end
		beam("Jib stay", node(-1, side, tier + 1), tip + depth, 1.2, soot)
		local block = tip - V(0, if side == -1 then 67 else 49, 0)
		beam("Crane line", tip + depth, block, 0.9, soot)
		part("Hook block", F(block), V(5, 7, 5), ochre)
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
	salvage(crate, site.name, "Recover ore / 4 scrap")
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
