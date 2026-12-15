-- The old Poseidon tank farm feeds Cracking Unit 4 from the south bank.
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local pi = math.pi
local iron = Color3.fromRGB(60, 60, 57)
local ash = Color3.fromRGB(137, 125, 110)
local porcelain = Color3.fromRGB(210, 194, 157)
local brass = Color3.fromRGB(199, 141, 50)
local oxide = Color3.fromRGB(144, 60, 37)
local green = Color3.fromRGB(83, 109, 99)

return function(root, g, site)
	local model = Instance.new("Model")
	model.Name = "Ordo Machina • Tank Farm"
	local function ground(x, z)
		return g.required(site.x + x, site.z + z).Y
	end
	local function part(name, cf, size, color, solid, cylinder, material)
		local p = Instance.new("Part")
		p.Name = name
		if cylinder then
			p.Shape = Enum.PartType.Cylinder
		end
		p.CFrame = cf
		p.Size = size
		p.Color = color
		p.Anchored = true
		p.CanTouch = false
		p.CanCollide = solid == true
		p.CanQuery = solid == true
		p.CastShadow = solid == true and size.Magnitude > 8
		p.Material = material or Enum.Material.Metal
		p.Parent = model
		return p
	end
	local function drum(frame, name, y, h, d, color, solid, material)
		part(name, frame * F(0, y + h / 2, 0) * A(0, 0, pi / 2), V(h, d, d), color, solid, true, material)
	end
	local function at(x, y, z)
		return V(site.x + x, y, site.z + z)
	end
	local function pipe(a, b, d, color)
		part(
			"Transfer line",
			CFrame.lookAt((a + b) * 0.5, b) * A(0, pi / 2, 0),
			V((b - a).Magnitude + d * 0.65, d, d),
			color,
			true,
			true
		)
	end
	-- The pipe rack clears both the existing boulder and the service truck lane.
	local bends =
		{ { 83, -28 }, { 94, -28 }, { 94, 7 }, { 94, 42 }, { 94, 74 }, { 94, 93 }, { 58, 93 }, { 27, 93 }, { 0, 93 }, {
			-35,
			93,
		} }
	local high = -math.huge
	for _, p in bends do
		high = math.max(high, ground(p[1], p[2]))
	end
	local rack = high + 22
	for j, v in bends do
		local x, z = unpack(v)
		local axial = j < 6
		if j > 1 then
			local prev = bends[j - 1]
			for row = 0, 1 do
				local function joint(q, k)
					local offset = 3.5 * row
					return at(q[1] + (if k < 7 then offset else 0), rack, q[2] + (if k > 5 then offset else 0))
				end
				pipe(joint(prev, j - 1), joint(v, j), if row == 0 then 2.4 else 1.55, if row == 0 then oxide else ash)
			end
		end
		if j >= 3 and j <= 9 then
			local bx, bz = if axial then x + 1.75 else x, if axial then z else z + 1.75
			local floor = ground(bx, bz) - 1
			local cf = F(at(bx, rack - 1.95, bz)) * A(0, if axial then 0 else pi / 2, 0)
			local h = rack - floor - 2
			part("Bent", cf * F(0, -h / 2, 0), V(2, h, 2), iron, true)
			part("Crosshead", cf, V(9, 1.5, 3), iron, true)
			part("Warning band", cf * F(0, 5 - h, 0), V(2.1, 2, 2.1), brass, false)
		end
	end
	-- Ground separate concrete rings on the existing contours.
	local function tank(x, z, d, h, paint)
		local lo, hi = ground(x, z), ground(x, z)
		for k = 0, 11 do
			local a = k * pi / 6
			local foot = ground(x + math.sin(a) * d / 2, z + math.cos(a) * d / 2)
			lo, hi = math.min(lo, foot), math.max(hi, foot)
		end
		local base = F(at(x, hi + 0.8, z))
		local depth = hi - lo + 2
		drum(base, "Ringwall", -depth, depth, d + 2, ash, true, Enum.Material.Concrete)
		drum(base, "Tank", 0, h, d, paint, true)
		for _, y in { 1, h * 0.51, h - 1 } do
			drum(base, "Rivet band", y, 0.65, d + 0.4, iron, false)
		end
		drum(base, "Allocation stripe", h - 6, 2.6, d + 0.2, if paint == oxide then porcelain else oxide, false)
		drum(base, "Floating roof", h, 1, d - 0.9, iron, true)
		drum(base, "Crown", h + 0.9, 0.9, d * 0.78, ash, true)
		local hatch = base * F(-d * 0.23, 0, -d * 0.15)
		drum(hatch, "Hatch", h + 1.5, 1.4, 4, iron, true)
		drum(hatch, "Lid", h + 2.9, 0.45, 4.6, brass, false)
		return base
	end
	local one = tank(-55, 93, 34, 34, porcelain)
	local two = tank(-96, 89, 32, 26, oxide)
	local three = tank(-84, 52, 24, 19, green)
	pipe(at(-35, rack, 93), at(-43, rack, 93), 2.4, oxide)
	pipe(at(-35, rack, 96.5), at(-44, rack, 96.5), 1.55, ash)
	pipe(one.Position + V(-13, 7, 0), two.Position + V(13, 7, 4), 3, iron)
	pipe(two.Position + V(0, 7, -12), three.Position + V(-4, 7, 5), 2, iron)
	-- Brass-faced metering rack on the approach to the tank battery.
	local board = F(at(-27, ground(-27, 63), 63))
	for _, s in { -1, 1 } do
		local y = ground(-27 + 7 * s, 63) - board.Y - 1
		part("Console legs", board * F(7 * s, (12 + y) / 2, 0), V(1.5, 12 - y, 2), iron, true)
	end
	part("Meter cabinet", board * F(0, 6.8, 0), V(15, 8, 2.6), green, true)
	part("Rain hood", board * F(0, 12, -2) * A(-0.09, 0, 0), V(19, 1, 9), oxide, true)
	for i = -1, 1 do
		local gauge = board * F(i * 4.25, 8, -1.5)
		part("Bezel", gauge * A(0, pi / 2, 0), V(0.7, 3.5, 3.5), brass, false, true)
		part("Gauge", gauge * F(0, 0, -0.42) * A(0, pi / 2, 0), V(0.25, 2.9, 2.9), porcelain, false, true)
		part("Needle", gauge * F(0, 0, -0.6) * A(0, 0, 0.6 - i * 0.5), V(0.22, 2.2, 0.18), iron, false)
		part("Control", gauge * F(0, -3.1, 0) * A(0, pi / 2, 0), V(1.3, 1.4, 1.4), oxide, false, true)
	end
	model.Parent = root
	local function put(name, dx, dz, yaw, scale, mode)
		return g.put(model, name, site.x + dx, site.z + dz, yaw, scale, mode)
	end
	put("Lamp", -14, 64, 27, 0.83, "upright")
	put("Crate", -35, 56, 12, 1.1, "solid")
	put("Drum", -39, 59, -9, 1)
	put("Drum", -40, 55, 9, 1)
	put("Bench", -22, 73, -5, 0.87, "solid")
	put("Van", 16, 63, -37, 1.1, "solid")
	put("Shop", 32, 118, 180, 1.24, "building")
	put("Bin", 14, 112, -14, 0.53, "solid")
	put("Pole", 49, 110, 148, 1, "upright")
	put("Fence", 60, 121, 16, 1)
	put("Fence", 68, 119, 7, 1)
	put("Snag", -112, 52, 130, 1.25)
	put("Warning", 58, 87, 180, 1.2, "upright")
	return model
end
