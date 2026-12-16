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
	model.Name = "Ordo Machina - Poseidon Works"
	model.Parent = root
	local function ground(x, z)
		return g.required(site.x + x, site.z + z).Y
	end
	local function part(name, cf, size, color, solid, cylinder, material)
		if g.checkpoint then
			g.checkpoint()
		end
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
		return part(name, frame * F(0, y + h / 2, 0) * A(0, 0, pi / 2), V(h, d, d), color, solid, true, material)
	end
	local function at(x, y, z)
		return V(site.x + x, y, site.z + z)
	end
	local function pipe(a, b, d, color, name)
		return part(
			name or "Transfer line",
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

	-- The Chapter took over the cracked turbine blocks around the accumulator.
	local summit = ground(-139, -151) + 105
	local function block(label, x, z, w, d, h, c, underside)
		local y = ground(x, z)
		local floor = F(at(x, y, z))
		local bottom = if underside then underside - y else -8
		part(label, floor * F(0, (h + bottom) / 2, 0), V(w, h - bottom, d), c, true, false, Enum.Material.Concrete)
		part("Parapet", floor * F(0, h + 0.6, 0), V(w + 2, 1.5, d + 2), iron, true)
		for j = -1, 1 do
			part(
				"Slatted condenser",
				floor * F(j * w * 0.29, h * 0.61, d / 2 + 0.3),
				V(w * 0.21, h * 0.43, 0.9),
				iron,
				false
			)
			part("Portico", floor * F(j * w * 0.29, h * 0.83, d / 2 + 1.5), V(w * 0.23, 1.3, 4), oxide, false)
		end
		return floor * F(0, h, 0)
	end
	local base = block("Turbine A", -145, -148, 68, 58, 37, ash)
	block("Spent cells", -161, -93, 45, 46, 24, green)
	block("Scrubber bank", 133, -145, 51, 43, 34, ash)
	-- Steel cage and interlaced braces beneath the elevated pressure vessel.
	for _, side in { -1, 1 } do
		for _, rear in { -1, 1 } do
			local x, z = -145 + side * 19, -148 + rear * 18
			pipe(at(x, base.Y, z), at(x, summit, z), 3, iron)
			pipe(at(x, base.Y, z), at(-145 - side * 19, summit, z), 1.25, iron)
			pipe(at(x, base.Y, z), at(x, summit, -148 - rear * 18), 1.25, iron)
		end
	end
	local vessel = F(at(-145, summit, -148))
	drum(vessel, "Poseidon accumulator", 0, 36, 56, green, true)
	for _, y in { 0, 9, 29, 36 } do
		drum(vessel, "Pressure band", y, 2, if y == 0 then 67 else 59, if y == 29 then oxide else iron, true)
	end
	drum(vessel, "Service crown", 38, 7, 34, ash, true)
	drum(vessel, "Cap", 45, 2, 37, oxide, true)
	local marquee = part("Enamel letters", vessel * F(0, 19, 28), V(76, 15, 2), iron, false)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local plate = Instance.new("SurfaceGui")
		plate.Face = face
		plate.CanvasSize = Vector2.new(1200, 230)
		plate.LightInfluence = 0.87
		plate.Parent = marquee
		local text = Instance.new("TextLabel")
		text.Size = UDim2.fromScale(1, 1)
		text.BackgroundTransparency = 1
		text.Text = "POSEIDON  ENERGY"
		text.TextColor3 = Color3.fromRGB(229, 143, 83)
		text.Font = Enum.Font.Highway
		text.TextScaled = true
		text.Parent = plate
	end
	-- The tallest flues mark both banks from the road, above the tank farm.
	local beacons = {}
	for i, v in
		{
			{ -174, -215, 182, 16 },
			{ -136, -237, 149, 13 },
			{ -203, -146, 113, 11 },
			{ 114, -194, 156, 12 },
			{
				149,
				-187,
				87,
				9,
			},
		}
	do
		local x, z, h, d = unpack(v)
		local foot = F(at(x, ground(x, z), z))
		drum(foot, "Kiln", -4, 22, d + 9, iron, true)
		drum(foot, "Firebrick", 18, h * 0.55, d + 3, if i % 2 == 0 then ash else oxide, true, Enum.Material.Brick)
		drum(foot, "Flue", h * 0.55 + 18, h * 0.45 - 18, d, ash, true)
		drum(foot, "Faded stripe", h - 24, 7, d + 0.2, oxide, false)
		local upper = drum(foot, "Faded stripe", h - 10, 7, d + 0.2, oxide, false)
		if h >= 140 then
			table.insert(beacons, upper)
		end
		drum(foot, "Split lip", h, 2, d + 2, iron, true)
		drum(foot, "Soot", h + 2, 0.1, d - 2, Color3.fromRGB(23, 21, 19), false)
	end
	-- The red and green condensate returns wrap the rear of the accumulator.
	-- Their high loops break the skyline without obscuring the old enamel sign.
	for i, data in { { -174, -215, -153, 59, 27, 7, oxide }, { -136, -237, -138, 51, 16, 5, green } } do
		local x, z, port, rise, inlet, bore, paint = table.unpack(data)
		local crest = summit + rise
		local axis = summit + inlet
		local points = {
			at(port, summit + 42, -151),
			at(port, crest - 6, -151),
			at(port, crest, -157),
			at(port, crest, -181),
			at(port, crest - 7, -188),
			at(port, axis + 6, -188),
			at(port, axis, -194),
			at(x, axis, z),
		}
		for k = 2, #points do
			local line = pipe(points[k - 1], points[k], bore, paint, "Crown return")
			line.Material = if k == 6 or k == 3 then Enum.Material.CorrodedMetal else Enum.Material.Metal
		end
		for _, y in { axis + 7, crest - 8 } do
			drum(F(at(port, y, -188)), "Clamp", -0.75, 1.5, bore + 1.4, iron, false)
		end
		local foot = F(at(x, axis, z))
		drum(foot, "Stack inspection ring", -5, 1.5, if i == 1 then 25 else 21, iron, true, Enum.Material.DiamondPlate)
		drum(foot, "Soot band", -3.5, 3, if i == 1 then 16.6 else 13.6, oxide, false, Enum.Material.CorrodedMetal)
	end
	-- The original machine floor spans a ledge. Its intake doors still connect
	-- the vigil court to the northern receiving road beneath the condensers.
	local low, crest = math.huge, -math.huge
	for x = -33.5, 33.5, 8.375 do
		for z = -20.5, 20.5, 5.125 do
			local y = ground(-88 + x, -209 + z)
			low, crest = math.min(low, y), math.max(crest, y)
		end
	end
	local choir = F(at(-88, crest + 0.55, -209))
	local roof = block("Machine choir", -88, -209, 67, 41, 44, oxide, choir.Y + 13).Y
	local depth = choir.Y - low + 1.5
	part("Choir foundation", choir * F(0, -depth / 2, 0), V(67, depth, 41), ash, true, false, Enum.Material.Concrete)
	for _, side in { -1, 1 } do
		part("Choir return", choir * F(32.5 * side, 6.5, 0), V(2, 13, 41), iron, true, false, Enum.Material.Brick)
		for _, jamb in { -1, 1 } do
			part(
				"Choir bay",
				choir * F(19.75 * jamb, 6.5, 19.5 * side),
				V(23.5, 13, 2),
				oxide,
				true,
				false,
				Enum.Material.Brick
			)
		end
		local toe = math.huge
		for x = -94, -82, 3 do
			toe = math.min(toe, ground(x, -209 + side * 38.5))
		end
		local drop = choir.Y - toe + 0.35
		local run = math.sqrt(18 * 18 + drop * drop)
		local ramp = choir * F(0, -drop / 2, 29.5 * side) * A(math.atan2(side * drop, 18), 0, 0)
		part("Choir ramp", ramp * F(0, -0.45, 0), V(13, 0.9, run + 0.1), iron, true, false, Enum.Material.DiamondPlate)
		for _, edge in { -6, 6 } do
			part("Choir ramp stripe", ramp * F(edge, 0.03, 0), V(0.45, 0.06, run), brass, false)
		end
	end
	-- The north facade still carries the feed from the lease road. Heat
	-- discoloration separates the two vent banks above the entrance canopy.
	local north = choir * F(0, 0, -20.5)
	local crownHeight = roof - choir.Y
	part("Choir canopy", north * F(0, 17.8, -3), V(26, 0.65, 6.6), iron, false, false, Enum.Material.DiamondPlate)
	for i, x in { -21, 17 } do
		local grille = north * F(x, crownHeight - 9, -0.55)
		part("Exhaust bank", grille, V(16, 10, 1.4), iron, false, false, Enum.Material.CorrodedMetal)
		for row = -1, 1 do
			part("Louver", grille * F(0, row * 2.9, -1) * A(0.45, 0, 0), V(16.3, 2, 0.47), green, false)
		end
		local riser = north * F(if i == 1 then -31 else 29, 0, -1.3)
		local paint = if i == 1 then green else brass
		pipe(riser * V(0, 5, 1.4), riser * V(0, 7, -1), 2.6, iron, "Return bend")
		pipe(riser * V(0, 7, -1), riser * V(0, crownHeight + 3, -1), 2.5, paint, "Heat exchanger")
		pipe(riser * V(0, crownHeight + 3, -1), riser * V(0, crownHeight + 3, 9), 2.5, iron, "Roof return")
		pipe(riser * V(0, crownHeight + 3, 9), riser * V(0, crownHeight, 9), 2.5, paint, "Roof return")
		drum(riser * F(0, 0, -1), "Expansion joint", 11, 1.4, 3.3, iron, false)
	end
	-- Dead field lines enter the west gallery, then share the existing flue.
	local collector = choir * F(-21, 9, 0)
	pipe(collector * V(0, 0, -13), collector * V(0, 0, 13), 3, green, "Field manifold")
	pipe(collector * V(0, 0, 8), collector * V(0, 4, 8), 4, oxide, "Choir throat")
	for i, z in { -13, -4, 5, 13 } do
		local tap = collector * F(0, 0, z)
		local paint = if i == 3 then brass else oxide
		pipe(tap * V(-11, -6, 0), tap * V(-3, -6, 0), 2.5, iron, "Field intake")
		pipe(tap * V(-3, -6, 0), tap * V(0, -3, 0), 2.5, paint, "Field elbow")
		pipe(tap * V(0, -3, 0), tap.Position, 2.5, paint, "Field riser")
		drum(tap, "Well collar", -2.5, 0.5, 3.4, porcelain, false)
	end
	-- A lower feed from the machine choir roof terminates in the west flue.
	local feedY = summit - 18
	local conduit = {
		at(-109, roof, -201),
		at(-109, feedY - 6, -201),
		at(-115, feedY, -201),
		at(-194, feedY, -201),
		at(-203, feedY, -192),
		at(-203, feedY, -146),
	}
	for i = 2, #conduit do
		pipe(conduit[i - 1], conduit[i], 5, if i == 3 or i == 5 then oxide else ash, "Choir feed")
	end
	-- Swept elbow bundles rise across the courtyard into two different cooling banks.
	local gantries = { -98, 7, 95 }
	-- Leave room for a hanger above the highest pipe, clear of the roof beam.
	local roofY = base.Y + 49
	local function hardware(name, frame, size)
		part(name, frame, size, iron, false, false, Enum.Material.CorrodedMetal)
	end
	for j = 0, 4 do
		local y = base.Y + 20 + 6 * j
		local z = -168 + 8 * j
		local x = 113 + 9 * j
		local color = ({ oxide, iron, green, brass, ash })[j + 1]
		local points = {
			at(-145, summit + 6, z),
			at(-145, y + 10, z),
			at(-135, y, z),
			at(x - 12, y, z),
			at(x - 4, y - 3, z),
			at(x, y - 11, z),
			at(x, ground(x, z) + 3, z),
		}
		local diameter = if j == 1 then 6 else 4
		for k = 2, #points do
			pipe(points[k - 1], points[k], diameter, color)
		end
		local radius = diameter / 2
		local lowerBend, cap = y - radius + 0.15, y + radius + 0.1
		local mount = roofY - 1.4
		for _, gantryX in gantries do
			local hanger = F(at(gantryX, (cap + mount) / 2, z))
			hardware("Court pipe hanger", hanger, V(0.45, mount - cap, 0.45))
			for _, barY in { lowerBend, cap } do
				hardware("Court pipe clamp", F(at(gantryX, barY, z)), V(0.7, 0.25, diameter + 0.4))
			end
			for _, side in { -1, 1 } do
				local leg = F(at(gantryX, (lowerBend + cap) / 2, z + side * (radius + 0.075)))
				hardware("Court pipe clamp", leg, V(0.7, cap - lowerBend, 0.25))
			end
		end
	end
	for _, x in gantries do
		for _, z in { -174, -129 } do
			local foot = ground(x, z)
			part("Gantry leg", F(at(x, (foot + roofY) / 2, z)), V(2.6, roofY + 2 - foot, 2.6), iron, true)
		end
		part("Header", F(at(x, base.Y + 16, -152)), V(4, 4, 55), iron, true)
		part("Roof beam", F(at(x, roofY, -152)), V(3, 3, 52), iron, true)
		-- Ties sit between the pipe runs, with extra space for the larger bore.
		for _, z in { -155.75, -140 } do
			pipe(at(x, base.Y + 16, z), at(x, roofY, z), 1.4, iron)
		end
	end
	for _, x in { -98, 95 } do
		part("Ordo pennant", F(at(x, base.Y + 5, -126)), V(12, 31, 0.5), oxide, false, false, Enum.Material.Fabric)
		part("Tarnished cog", F(at(x, base.Y + 8, -125)) * A(0, pi / 2, 0), V(0.5, 9, 9), brass, false, true)
		part("Oculus", F(at(x, base.Y + 8, -124.6)) * A(0, pi / 2, 0), V(0.5, 5, 5), iron, false, true)
	end
	-- A decommissioned return header now carries the chapter's shift bell.
	-- Each riser seats on its own footing above the grade of the old works.
	local crown = math.max(ground(60, -185), ground(84, -185)) + 24
	for _, x in { 60, 84 } do
		local foot = ground(x, -185)
		local pedestal = F(at(x, foot, -185))
		drum(pedestal, "Bell footing", -1, 3, 5, ash, true, Enum.Material.Concrete)
		pipe(at(x, foot + 1, -185), at(x, crown, -185), 2.6, green)
		drum(pedestal, "Register flange", 3, 1, 3.8, oxide, false)
		drum(pedestal, "Header flange", crown - foot - 3, 0.7, 3.6, brass, false)
	end
	pipe(at(60, crown, -185), at(84, crown, -185), 2.6, green)
	local bell = F(at(72, crown, -185))
	drum(bell, "Belfry spindle", -4, 4, 1.2, iron, false)
	drum(bell, "Shift bell", -8, 5, 5, brass, false)
	drum(bell, "Bell skirt", -9, 1.3, 7, brass, false)
	drum(bell, "Clapper", -10, 1.5, 1.5, iron, false)
	for _, side in { -1, 1 } do
		local banner = bell * F(7 * side, -7, 0)
		part("Processional cloth", banner, V(4.5, 13, 0.3), oxide, false, false, Enum.Material.Fabric)
		part("Porcelain stripe", banner * F(0, -4, 0), V(4.6, 0.8, 0.4), porcelain, false)
	end
	-- Recovery lines crowd the low corner of the plant. The aisle to the
	-- override stays open below the overhead return pipes.
	local condenser = block("Reclaimer", -105, -69, 31, 44, 27, iron)
	for j = 0, 3 do
		local x = -170 + j * 12
		local y = summit - 18 - j * 9
		local z = -56 + j * 6
		local paint = ({ green, oxide, porcelain, iron })[j + 1]
		local joints = {
			at(x, y, -135),
			at(x, y, -90),
			at(x, y - 4, -79),
			at(x, y - 12, -74),
			at(x, condenser.Y - 9, -74),
			at(x, condenser.Y - 16, -66),
			at(x, condenser.Y - 16, z),
			at(x, ground(x, z), z),
		}
		for k = 2, #joints do
			pipe(joints[k - 1], joints[k], 5.5, paint)
		end
		drum(F(at(x, ground(x, z), z)), "Bell flange", -1, 4, 9, iron, true)
		drum(F(at(x, y - 16, -74)), "Compression collar", 0, 2, 7, brass, false)
	end
	for j = 0, 2 do
		local y = summit + 13 + j * 6
		local x = -164 + j * 15
		local a = at(x, y, -135)
		local b = at(x, y, -113)
		local c = at(x, y - 6, -107)
		pipe(a, b, 3, oxide)
		pipe(b, c, 3, oxide)
		pipe(c, at(x, base.Y, -107), 3, oxide)
	end
	local vault = F(at(-30, ground(-30, -162), -162))
	drum(vault, "Induction plinth", -4, 9, 32, iron, true)
	drum(vault, "Scarred pressure cell", 5, 32, 23, oxide, true)
	for _, y in { 7, 19, 34 } do
		drum(vault, "Containment hoop", y, 2, 25, ash, false)
	end
	drum(vault, "Transfer throat", 37, 6, 13, iron, true)
	pipe(vault.Position + V(0, 43, 0), at(-30, base.Y + 26, -162), 6, green)
	for i = 0, 4 do
		local theta = math.pi * (i - 2) / 6
		local torch = vault * A(0, theta, 0) * F(0, 0, 14)
		drum(torch, "Cell shroud", 2, 18, 3, iron, true)
		drum(torch, "Plasma glass", 20, 7, 2, Color3.fromRGB(74, 191, 142), false, Enum.Material.Neon)
		drum(torch, "Cell cap", 27, 3, 3, brass, false)
	end
	local function put(name, dx, dz, yaw, scale, mode)
		return g.put(model, name, site.x + dx, site.z + dz, yaw, scale, mode)
	end
	-- The last west well was cut out of the return. Its missing spool and
	-- wheel lie on the highway side of the two exposed flanges.
	put("Horsehead", -459, -48, 180, 0.9, "building")
	-- The kit's polished rod is offset (-21.66, -3.99) from its pivot.
	local well = F(at(-439.5, ground(-439.5, -44.4), -44.4))
	drum(well, "Well casing", -1, 6, 2.4, iron, true)
	drum(well, "Packing gland", 4.8, 0.65, 3, brass, false)
	local outlet = well * V(0, 4, 0)
	local neck = at(-425, outlet.Y, -44.4)
	local elbow = at(-425, manifold - 6, -44.4)
	pipe(outlet, outlet + V(4, 0, 0), 1.8, oxide, "Cut outlet")
	pipe(neck - V(4, 0, 0), neck, 1.8, oxide, "Cut return")
	pipe(neck, elbow, 1.8, oxide, "Isolated riser")
	local riserFoot = ground(-425, -44.4) - 1
	drum(F(at(-425, riserFoot, -44.4)), "Riser shoe", 0, outlet.Y - riserFoot, 2.3, iron, true)
	pipe(elbow, at(-421.4, manifold, -44.4), 1.8, iron, "Isolated elbow")
	for _, x in { -435, -429.5 } do
		part("Open flange", F(at(x, outlet.Y, -44.4)), V(0.5, 3, 3), ash, false, true)
		local face = x + (if x == -435 then 0.26 else -0.26)
		part("Empty bore", F(at(face, outlet.Y, -44.4)), V(0.08, 1.5, 1.5), Color3.fromRGB(25, 22, 19), false, true)
	end
	local function rest(x, z)
		return at(x, ground(x, z) + 0.78, z)
	end
	pipe(rest(-434, -38), rest(-430, -36), 1.8, oxide, "Removed spool")
	put("Valve", -435, -35.8, 37, 1.3, "scatter")
	-- Odessa's vigil. An old pressure gauge became the chapter's clock.
	-- Its brass needle still follows the override on the western approach.
	local function inscription(backing, words, paint)
		local panel = Instance.new("SurfaceGui")
		panel.Face = Enum.NormalId.Back
		panel.CanvasSize = Vector2.new(720, 720 * backing.Size.Y / backing.Size.X)
		panel.LightInfluence = 0.46
		panel.MaxDistance = 130
		panel.Parent = backing
		local text = Instance.new("TextLabel")
		text.BackgroundTransparency = 1
		text.Size = UDim2.fromScale(0.92, 0.88)
		text.Position = UDim2.fromScale(0.04, 0.06)
		text.TextScaled = true
		text.TextWrapped = true
		text.Font = Enum.Font.Code
		text.TextColor3 = paint
		text.Text = words
		text.Parent = panel
		return text
	end
	-- The choir keeps the last operator clocked in until the crew ends the watch.
	for _, side in { -1, 1 } do
		local door = choir * F(0, 15, side * 20.8) * A(0, if side == 1 then 0 else pi, 0)
		inscription(part("Choir lintel", door, V(21, 3.6, 0.7), green, false), "MACHINE CHOIR   /   09", porcelain)
		local seat = put("Bench", -74, -209 + 11 * side, 0, 1, "solid")
		seat:PivotTo(choir * F(14, 0, 11 * side) * A(0, side * pi / 2, 0))
	end
	local clock = choir * F(30, 6, 0) * A(0, -pi / 2, 0)
	part("Timekeeper cabinet", clock, V(18, 12, 3), green, true)
	local timecard = inscription(
		part("Last timecard", clock * F(0, 0, 1.6), V(16, 7, 0.3), iron, false),
		"POSEIDON   /   FIELD 09\nALL WELLS SILENT\nM. REYES   /   ON SHIFT",
		brass
	)
	local lamp = part("Overtime lamp", clock * F(0, 4.7, 1.7), V(8, 0.8, 0.5), brass, false, false, Enum.Material.Neon)
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range = brass, 1.2, 22
	light.Shadows = false
	light.Parent = lamp
	inscription(
		part("Odessa's charge", choir * F(18, 6, -18.3), V(16, 6, 0.5), iron, false),
		"Leave his lamp on until the watch ends.\n- Odessa Lamb",
		porcelain
	)
	-- The old time office faces the dispatch arrival, beyond the road shoulder.
	-- Its newspaper dispenser now holds the chapter's printed shift orders.
	local lintel = math.max(ground(-9, -26), ground(9, -26)) + 11
	for _, x in { -9, 9 } do
		local foot = ground(x, -26) - 1
		part(
			"Time office upright",
			F(at(x, (lintel + 2 - foot) / 2 + foot, -26)),
			V(0.85, lintel + 2 - foot, 0.85),
			iron,
			true,
			false,
			Enum.Material.CorrodedMetal
		)
	end
	local notice = F(at(0, lintel, -25.3))
	local chapter = inscription(part("Chapter name", notice, V(21, 4, 0.6), oxide, false), "ORDO MACHINA", porcelain)
	local duty = inscription(part("Shift directions", notice * F(0, -4, 0), V(21, 4, 0.6), green, false), "", porcelain)
	put("NewsRack", -6, -23, 8, 1, "solid")
	-- The time office faces dispatch. Drivers from Lease 17 must turn before
	-- they reach it. Reuse the chapter's yellow maintenance route to the watch.
	local function shiftBoard(name, x, z, yaw, width, height, words)
		local post = F(at(x, ground(x, z) - 1, z)) * A(0, yaw, 0)
		part(name .. " mast", post * F(0, 6, 0), V(0.85, 12, 0.85), iron, false, false, Enum.Material.CorrodedMetal)
		local enamel = part(name, post * F(0, 11, 0.62), V(width, height, 0.5), brass, false)
		return inscription(enamel, words, iron)
	end
	local lease = shiftBoard("Lease turn", -56, -21, -1.23, 17, 9, "")
	-- The loading apron lies between the time office and the governor crate.
	local assignment, shift
	local function assign(plan)
		if assignment == plan then
			return
		end
		assignment = plan
		if shift then
			shift:Destroy()
			shift = nil
		end
		if plan == 0 then
			chapter.Text = "ORDO MACHINA"
			return
		end
		shift = Instance.new("Folder")
		shift.Name = "Perdido shift"
		local function place(id, role, x, z, yaw, scale)
			local asset = g.put(shift, id, site.x + x, site.z + z, yaw, scale, "upright")
			asset.Name = role
			if id == "Scrapper" or role == "Reserve guard" then
				asset.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
				asset:SetAttribute("DistrictRole", asset.Name)
				asset:SetAttribute("DistrictFaction", 5)
				asset:AddTag("DistrictStaff")
			end
		end
		if plan == 1 then
			chapter.Text = "ORDO MACHINA   /   WORKS\n1 LESS SCRAP PER SHIFT"
			place("Crate", "Feedstock", 20, -35, 12, 0.6)
			place("Crate", "Sorted scrap", 25, -37, -9, 0.45)
			place("Scrapper", "Sorter", 24, -33, -135, 0.98)
			place("Scrapper", "Loader", 29, -36, -100, 1)
		else
			chapter.Text = "ORDO MACHINA   /   NO. 6\nBREACH +1   /   +2 WITH REACTOR"
			place("Drum", "Reserve tank", 23, -36, -12, 1.45)
			place("OilBarrel", "Fuel", 30, -37, 0, 0.87)
			place("Scrapper", "Tank operator", 28, -33, -120, 1)
			place("Sentry", "Reserve guard", 18, -30, -25, 1)
		end
		shift.Parent = model
	end
	-- The governor can leave on the train while the chapter is still
	-- streaming. Its destination and the watch state change independently.
	local function directions()
		local stage = root:GetAttribute("GovernorStage")
		local online = stage == "online"
		local plan = root:GetAttribute("PerdidoPlan")
		assign(if online and (plan == 1 or plan == 2) then plan else 0)
		for _, band in beacons do
			band.Color = if online then Color3.fromRGB(110, 243, 220) else oxide
			band.Material = if online then Enum.Material.Neon else Enum.Material.Metal
		end
		local offline = model:GetAttribute("PumpWatchOffline")
		local desk, junction = "GOVERNOR  >", "GOVERNOR ↑"
		-- A teammate can finish in Strawn while the rest are still walking back.
		if stage == "deliver" or stage == "online" then
			local handoff = if stage == "deliver" then "FIT GOVERNOR AT NO. 6" else "NO. 6 ONLINE"
			desk = "STRAWN RAIL ↘\n" .. handoff
			junction = "RAIL TO STRAWN ↑\n" .. handoff
		end
		duty.Text = (if offline then "< VIGIL     " else "< OVERRIDE    ") .. desk
		lease.Text = (if offline then "← WATCH AT REST" else "← SHIFT OVERRIDE")
			.. "\n← MACHINE CHOIR\n"
			.. junction
	end
	directions()
	if root:GetAttribute("GovernorStage") then
		local changed = root:GetAttributeChangedSignal("GovernorStage"):Connect(directions)
		local allocation = root:GetAttributeChangedSignal("PerdidoPlan"):Connect(directions)
		model.Destroying:Once(function()
			changed:Disconnect()
			allocation:Disconnect()
		end)
	end
	shiftBoard("Watch fork", -62, -93, 0, 24, 4, "← CHOIR 09    VALVE 9 →")
	for z = -16, -76, -15 do
		local a, b = ground(-65, z - 3), ground(-65, z + 3)
		local frame = F(at(-65, (a + b) / 2, z)) * A(math.atan2(a - b, 6), 0, 0)
		part("Shift trail", frame, V(1.15, 0.34, 6), brass, false, false, Enum.Material.Concrete)
	end
	local altar = F(at(-30, ground(-30, -140), -140))
	drum(altar, "Valve 9 footing", -1, 2, 10, ash, true, Enum.Material.Concrete)
	drum(altar, "Valve 9 riser", 1, 11, 4.1, green, true, Enum.Material.CorrodedMetal)
	drum(altar, "Service flange", 5, 1, 5.1, brass, false)
	pipe(altar.Position + V(0, 9, 0), vault.Position + V(0, 9, 12), 2, green, "Gauge return")
	local dial = altar * F(0, 12, 0)
	local sideways = A(0, pi / 2, 0)
	part("Valve 9 bezel", dial * sideways, V(3, 10, 10), brass, true, true)
	part("Dial face", dial * F(0, 0, 1.55) * sideways, V(0.25, 8.8, 8.8), porcelain, false, true)
	for i = -3, 3 do
		part(
			"Pressure mark",
			dial * A(0, 0, i * 0.51) * F(0, 3.72, 1.7),
			V(0.33, 0.91, 0.09),
			if i < -1 then oxide else iron,
			false
		)
	end
	local needle = part("Valve 9 hand", dial * A(0, 0, -1.16) * F(0, 1.5, 1.8), V(0.23, 3.7, 0.18), oxide, false)
	part("Valve 9 pivot", dial * F(0, 0, 1.9) * sideways, V(0.45, 1.1, 1.1), iron, false, true)
	local register = part("Watch register", altar * F(0, 6, 2.7), V(10, 2.6, 0.35), iron, false)
	local state = inscription(register, "09   /   WATCH ACTIVE", brass)
	model:GetAttributeChangedSignal("PumpWatchOffline"):Once(function()
		timecard.Text = "M. REYES   /   CLOCKED OUT\nTHE CHOIR WILL KEEP\nYOUR HOURS"
		timecard.TextColor3 = porcelain
		light.Enabled = false
		lamp.Material, lamp.Color = Enum.Material.Metal, iron
		needle.CFrame = dial * A(0, 0, 1.19) * F(0, 1.5, 1.8)
		state.Text = "09   /   WATCH AT REST"
		state.TextColor3 = porcelain
		directions()
	end)

	-- The surviving checklist hangs open on an old drum lid facing the nave.
	local lectern = F(at(-30, ground(-30, -133), -133))
	drum(lectern, "Oil lectern", -0.4, 3.7, 3.2, oxide, true, Enum.Material.CorrodedMetal)
	local book = lectern * F(0, 3.55, 0) * A(-0.97, 0, 0)
	part("Field binding", book, V(6.6, 3.5, 0.27), iron, false)
	for side, words in { [-1] = "POSEIDON\nUNIT 04\nSHIFT BOOK", [1] = "OIL AT DAWN\nRING AT DUSK\nWAIT FOR THE SIGH" } do
		local page = part(
			"Laminated verse",
			book * F(side * 1.56, 0, 0.22) * A(0, -0.08 * side, 0),
			V(3.05, 3.2, 0.13),
			porcelain,
			false
		)
		inscription(page, words, iron)
	end
	for _, side in { -1, 1 } do
		local x = -30 + 12 * side
		put("Bench", x, -122, -side * 16, 1.15, "solid")
		put("Bench", x, -114, -side * 13, 1.12, "solid")
		put("Scrapper", x, -127, 180 + side * 32, 0.94, "upright")
		local wick = F(at(x, ground(x, -134), -134))
		drum(wick, "Vigil stand", -0.5, 4.5, 1.7, iron, true)
		drum(wick, "Brass socket", 4, 0.48, 2.5, brass, false)
		drum(wick, "Votive cell", 4.48, 1.5, 0.8, Color3.fromRGB(131, 195, 156), false, Enum.Material.Glass)
	end
	put("Drum", -48, -130, 14, 0.95, "solid")
	put("Crate", -51, -127, 26, 0.88, "solid")
	put("Pump", -45, -127, -18, 1.72, "upright")
	-- Follow both edges of the grade so the yellow threshold never cuts a pad.
	for i = -2, 2 do
		local x = -30 + 6 * i
		local a, b = ground(x - 3, -103), ground(x + 3, -103)
		local frame = F(at(x, (a + b) / 2, -103)) * A(0, 0, math.atan2(b - a, 6))
		part("Vigil boundary", frame, V(5.84, 0.34, 1.25), brass, false, false, Enum.Material.Concrete)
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
	-- The north receiving pier stands on the bank, clear of the spur.
	local top = ground(68, -397) + 7
	local bottom = math.huge
	for x = 36, 166, 10 do
		for _, z in { -408, -396 } do
			local y = ground(x, z)
			top, bottom = math.max(top, y + 2), math.min(bottom, y - 1)
		end
	end
	local function pier(x, y, z)
		return F(at(x, top + y, z))
	end
	part(
		"Receiving pier",
		pier(101, (bottom - top) / 2, -402),
		V(130, top - bottom, 12),
		ash,
		true,
		false,
		Enum.Material.Concrete
	)
	local rise = top - ground(68, -356) + 0.45
	local length = math.sqrt(40 ^ 2 + rise ^ 2)
	local slope = pier(68, -rise / 2, -376) * A(math.atan2(rise, 40), 0, 0)
	part(
		"Receiving ramp",
		slope * F(0, -0.55, 0),
		V(14, 1.1, length + 0.18),
		iron,
		true,
		false,
		Enum.Material.DiamondPlate
	)
	for _, side in { -1, 1 } do
		part("Ramp stripe", slope * F(side * 6.45, 0.03, 0), V(0.6, 0.06, length), brass)
	end
	for x = 41, 161, 20 do
		part("Rub rail", pier(x, -1, -408), V(8, 2, 0.55), iron)
		part("Pier marking", pier(x, 0.035, -407.5), V(9, 0.07, 0.75), brass)
	end
	-- Twin oil headers with paired drop legs over the cargo end.
	for _, x in { 87, 119, 151 } do
		for _, z in { -406, -398 } do
			part("Rack leg", pier(x, 9, z), V(1.2, 18, 1.2), iron, true)
		end
		part("Pipe saddle", pier(x, 17, -402), V(2, 1, 12), ash, true)
	end
	for i, z in { -404, -400 } do
		local color = if i == 1 then oxide else green
		local axis = top + 19
		pipe(at(84, axis, z), at(158, axis, z), 2.8, color)
		pipe(at(158, axis, z), at(158, top, z), 2.8, color)
		for _, x in { 92, 116, 143 } do
			part("Coupling", pier(x, 19, z), V(0.9, 3.7, 3.7), iron, false, true)
		end
	end
	local plate = part("Receiving board", pier(119, 13.5, -406.7), V(55, 5.8, 0.5), green, false)
	local face = Instance.new("SurfaceGui")
	face.Face = Enum.NormalId.Front
	face.CanvasSize = Vector2.new(1300, 140)
	face.LightInfluence = 0.45
	face.MaxDistance = 420
	face.Parent = plate
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.Highway
	label.Text = "POSEIDON    /    RECEIVING   04"
	label.TextSize = 86
	label.TextColor3 = porcelain
	label.Parent = face
	-- The long enamel board is edge-on from Strawn. Bolt the warning to
	-- the west end of the concrete, off the ballast and below the deck.
	local endPlate = pier(35.9, -3.3, -402) * A(0, -pi / 2, 0)
	inscription(
		part("Perdido terminus", endPlate, V(11, 5.6, 0.2), oxide, false, false, Enum.Material.CorrodedMetal),
		"PERDIDO\nTRACK ENDS",
		porcelain
	)
	-- Keep six studs open past the hose station and between the paired legs.
	for _, spec in
		{
			{ "Crate", 44, -399, 13, 1 },
			{ "Drum", 49, -398, 0, 1 },
			{ "OilBarrel", 53, -399.2, 0, 0.75 },
			{ "Crate", 99, -397.6, -4, 0.74 },
			{ "OilBarrel", 103, -397.6, 0, 0.62 },
			{ "Crate", 136, -397.6, 5, 0.74 },
		}
	do
		local cargo = put(spec[1], spec[2], spec[3], spec[4], spec[5], "solid")
		cargo:PivotTo(pier(spec[2], 0, spec[3]) * A(0, math.rad(spec[4]), 0))
	end
	-- The hose station sits at the outer rack, clear of the receiving ramp.
	local hydrant = put("Hydrant", 84, -398.2, 0, 1, "solid")
	hydrant:PivotTo(pier(84, 0, -398.2))
	put("Lamp", 57, -385, -14, 1, "upright")
	return model
end
