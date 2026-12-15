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
	model.Name = "Ordo Machina â€¢ Tank Farm"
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
	local bends = {
		{ 83, -28 },
		{ 94, -28 },
		{ 94, 7 },
		{ 94, 42 },
		{ 94, 74 },
		{ 94, 93 },
		{ 58, 93 },
		{ 27, 93 },
		{ 0, 93 },
		{
			-35,
			93,
		},
	}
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
	-- The vapor train rises beyond the tar. It feeds a pipe bridge into Unit 4,
	-- not another row of freestanding storage silos.
	local columns = { { 302, -205, 26, 103 }, { 302, -132, 20, 138 }, { 302, -56, 29, 88 } }
	local header = ground(302, -132) + 54
	for i, v in columns do
		local x, z, d, h = unpack(v)
		local y = ground(x, z)
		local frame = F(at(x, y, z))
		drum(frame, "Equipment base", -4, 8, d + 10, ash, true, Enum.Material.Concrete)
		drum(frame, "Skirt", 4, 13, d + 2, iron, true)
		drum(frame, "Distiller", 17, h - 17, d, if i == 2 then porcelain else green, true)
		drum(frame, "Reducer", h, 4, d * 0.85, oxide, true)
		drum(frame, "Vapor outlet", h + 4, 8, 6, iron, true)
		for j = 1, 4 do
			local deck = 18 + (h - 24) * (j / 4)
			drum(frame, "Inspection collar", deck, 1.7, d + 7, iron, true)
			drum(frame, "Toe guard", deck + 1.7, 0.85, d + 7, brass, false)
			drum(frame, "Course", deck - 6, 1, d + 0.6, ash, false)
		end
		for _, s in { -1, 1 } do
			local u = x + s * (d * 0.5 + 5)
			pipe(at(u, y + 5, z), at(u, y + h - 10, z), 2.5, oxide)
			pipe(at(x, y + h - 10, z), at(u, y + h - 10, z), 2.5, oxide)
			pipe(at(x, y + 5, z), at(u, y + 5, z), 2.5, iron)
		end
		-- Overhead cooling header discharges along the length of the plant.
		pipe(at(x, y + h + 12, z), at(336, y + h + 12, z), 5, ash)
		pipe(at(336, y + h + 12, z), at(336, header, z), 5, ash)
		pipe(at(336, header, z), at(x, header, z), 4, oxide)
	end
	local bridgeY = math.max(rack + 6, ground(302, -56) + 32)
	local function rackSpan(x, z, ex, ez, level)
		local start = at(x, level, z)
		local finish = at(ex, level, ez)
		local span = (finish - start).Magnitude
		local cf = CFrame.lookAt((start + finish) / 2, finish)
		for _, side in { -1, 1 } do
			local offset = cf.RightVector * side * 3.4
			pipe(start + offset, finish + offset, 4, if side == 1 then oxide else porcelain)
			part("Stringer", cf * F(side * 5, -4, 0), V(1, 3.5, span), iron, true)
		end
		local n = math.ceil(span / 42)
		for i = 0, n do
			local mid = start:Lerp(finish, i / n)
			-- Leave the east highway under the suspended pipe crossing.
			if x == -418 and i == n then
				continue
			end
			local foot = ground(mid.X - site.x, mid.Z - site.z) - 1.5
			local height = level - foot - 4
			local bent = cf + mid - cf.Position
			part("Pipe sleeper", bent * F(0, -3, 0), V(14, 2, 3), iron, true)
			part(
				"Bent pier",
				bent * F(0, -4 - height / 2, 0),
				V(4, height, 4),
				ash,
				true,
				false,
				Enum.Material.Concrete
			)
			part("Foundation", bent * F(0, foot - level + 2, 0), V(9, 5, 8), iron, true)
		end
	end
	rackSpan(336, -205, 336, -56, header)
	rackSpan(86, -56, 302, -56, bridgeY)
	pipe(at(86, bridgeY, -56), at(86, bridgeY, -28), 5, oxide)
	pipe(at(86, bridgeY, -28), at(86, rack, -28), 4, oxide)
	rackSpan(302, -205, 302, -301, bridgeY)
	pipe(at(302, bridgeY, -301), at(337, bridgeY, -301), 4, oxide)
	-- Detached west-side settling vessels vent into the twin stacks.
	for j = 0, 2 do
		local x = -462 + j * 52
		local f = tank(x, 197, 37, 26 + 4 * j, if j == 1 then porcelain else oxide)
		if j > 0 then
			pipe(f.Position + V(-47, 6, 0), f.Position + V(0, 6, 0), 4, iron)
		end
	end
	local manifold = math.max(ground(-421, -62), ground(-418, 37)) + 28
	rackSpan(-418, -218, -418, 43, manifold)
	pipe(at(-418, manifold, 43), at(-418, manifold, 197), 4, oxide)
	pipe(at(-418, manifold, 197), at(-418, ground(-418, 197) + 17, 197), 4, oxide)
	for _, z in { 84, 129, 166 } do
		local y = ground(-418, z) - 1
		drum(F(at(-418, y, z)), "Riser rack", 0, manifold - y, 4, iron, true)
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
