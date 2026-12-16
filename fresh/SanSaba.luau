-- The Dusk Bell, west of the Webb crossing. Keep all three county roads open.
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local stone, trim, base = rgb(196, 164, 114), rgb(226, 202, 159), rgb(128, 107, 84)
local tile, iron, oak, brass = rgb(143, 70, 44), rgb(77, 72, 64), rgb(87, 57, 41), rgb(175, 117, 55)
local lime, steel, wood = Enum.Material.Limestone, Enum.Material.CorrodedMetal, Enum.Material.WoodPlanks
local half = math.pi / 2
return function(root, g, site)
	local zone = Instance.new("Model")
	zone.Name = "Mission San Saba"
	zone.Parent = root
	local function ground(x, z)
		return g.required(site.x + x, site.z + z).Y
	end
	local function put(key, x, z, yaw, scale, mode)
		return g.put(zone, key, site.x + x, site.z + z, yaw, scale, mode)
	end
	local function block(name, cf, w, h, d, c, solid, mat, shape)
		if g.checkpoint then
			g.checkpoint()
		end
		local p = Instance.new("Part")
		p.Name = name
		p.Size = V(w, h, d)
		p.CFrame = F(site.x, 0, site.z) * cf
		p.Color = c
		p.Material = mat or lime
		if shape then
			p.Shape = shape
		end
		p.Anchored = true
		p.CanCollide = solid
		p.CanTouch = false
		p.CanQuery = solid
		p.CastShadow = math.min(w, h, d) >= 0.7
		p.Parent = zone
		return p
	end
	local function disk(name, cf, r, h, c, solid, mat)
		return block(name, cf * A(0, 0, half), h, r * 2, r * 2, c, solid, mat, Enum.PartType.Cylinder)
	end
	local function support(name, x, z, w, d, h, c)
		local bottom = math.huge
		local top = -math.huge
		for i = -1, 1 do
			for j = -1, 1 do
				local y = ground(x + i * w / 2, z + j * d / 2)
				bottom = math.min(bottom, y - 1)
				top = math.max(top, y + h)
			end
		end
		block(name, F(x, (top + bottom) / 2, z), w, top - bottom, d, c, true)
		return F(x, top, z)
	end
	local function cross(cf, s)
		block("Cedar cross", cf, 1.3 * s, 11 * s, 1.2 * s, oak, false, wood)
		block("Crossarm", cf * F(0, 1.7 * s, 0), 6.6 * s, 1.25 * s, 1.3 * s, oak, false, wood)
	end
	-- The Sisters paint directions on repurposed shutters. Signs and the
	-- chapter ledger stay on their walls, with no extra world-space prompts.
	local function plaque(name, frame, width, height, title, caption)
		local board = block(name, frame, width, height, 0.32, iron, false, steel)
		local surface = Instance.new("SurfaceGui")
		surface.Face = Enum.NormalId.Back
		surface.CanvasSize = Vector2.new(800, 800 * height / width)
		surface.MaxDistance = if name == "Cellar ledger" then 80 else 210
		surface.LightInfluence = 0.45
		surface.Parent = board
		local function text(line, y, h, color, font)
			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(0.93, h)
			label.Position = UDim2.fromScale(0.035, y)
			label.BackgroundTransparency = 1
			label.TextScaled = true
			label.TextColor3 = color
			label.Font = font
			label.Text = line
			label.Parent = surface
			return label
		end
		text(title, 0.07, 0.42, rgb(246, 228, 183), Enum.Font.Garamond)
		return text(caption, 0.55, 0.35, rgb(236, 184, 102), Enum.Font.Highway)
	end
	-- Open nave with a raised altar, recessed rose window and shuttered side lights.
	local n = support("Nave footing", -98, 8, 44, 68, 0.3, base)
	block("Sanctuary", n * F(0, 13, -32), 42, 26, 3, stone, true)
	block("Chancel", n * F(0, 0.65, -23), 29, 1.3, 14, trim, true)
	block("Altar", n * F(0, 3, -22), 11, 3.4, 4, base, true)
	cross(n * F(0, 13, -30), 1.35)
	for _, s in { -1, 1 } do
		block("Limewash", n * F(20 * s, 12, 0), 2.5, 24, 66, stone, true)
		block("Roof", n * F(11 * s, 26.3, 0) * A(0, 0, -s * 0.265), 24, 1.8, 70, tile, true, Enum.Material.Brick)
		for _, z in { -23, 0, 23 } do
			block("Buttress", n * F(s * 21, 8, z), 5, 19, 4, base, true)
			block("Pew", n * F(10 * s, 1.3, z * 0.52 + 6), 11, 2.6, 2.8, oak, true, wood)
		end
		for _, z in { -12, 12 } do
			block("Window reveal", n * F(s * 21.3, 14, z), 0.6, 11, 8, trim, false)
			block("Rolled shutter", n * F(s * 21.7, 14, z), 0.5, 9, 6, iron, false, steel)
		end
		block("Facade", n * F(s * 14, 13, 32), 15, 26, 3.2, stone, true)
		block("Portal", n * F(s * 7, 6, 34), 2.1, 12, 2.2, trim, true)
		block("Steel doors", n * F(s * 13, 6, 34), 9.8, 12, 0.65, iron, false, steel)
	end
	block("Ridge cap", n * F(0, 29.5, 0), 2, 1.3, 70, tile, true, Enum.Material.Brick)
	block("Transom", n * F(0, 21, 32), 14, 10, 3, stone, true)
	block("Gable", n * F(0, 27, 32), 30, 5, 3.4, stone, true)
	block("Coping", n * F(0, 29.8, 32), 32, 1, 4, trim, true)
	for i = -4, 4 do
		block("Voussoir", n * F(0, 11, 33) * A(0, 0, i * math.pi / 9) * F(0, 7, 0), 2.95, 2.45, 4.2, trim, true)
	end
	for i, shade in { trim, iron } do
		disk("Oculus", n * F(0, 24, 33.9 + i * 0.25) * A(half, 0, 0), if i == 1 then 4 else 3, 0.48, shade, false)
	end
	cross(n * F(0, 34, 32), 0.86)
	local porch = ground(-98, 50)
	for i = 0, 4 do
		local h = n.Position.Y + (porch - n.Position.Y) * i / 5
		local foot = ground(-98, 43 + i * 2) - 1
		block("Threshold", F(-98, (foot + h) / 2, 43 + i * 2), 16, math.max(0.2, h - foot), 2.04, trim, true)
	end
	-- Four open piers frame the bell above a square limestone tower.
	local b = support("Bell tower", -66, 29, 20, 22, 34, stone)
	block("Cornice", b, 22, 2, 24, trim, true)
	for _, s in { -1, 1 } do
		for _, d in { -1, 1 } do
			block("Belfry pier", b * F(8 * s, 8, 8 * d), 3.4, 16, 3.4, stone, true)
		end
		block("Slit", b * F(4 * s, -11, 11.1), 2, 7, 0.35, iron, false, steel)
	end
	block("Lintel", b * F(0, 15, 0), 21, 3, 21, trim, true)
	block("Bell yoke", b * F(0, 12, 0), 17, 2, 2, oak, false, wood)
	disk("Dusk bell", b * F(0, 8, 0), 3.6, 7, brass, false, Enum.Material.Metal)
	disk("Lip", b * F(0, 5, 0), 4.7, 1.3, brass, false, Enum.Material.Metal)
	disk("Clapper", b * F(0, 3.7, 0), 0.85, 2, iron, false, steel)
	-- Two offset limestone courses give the drum eight projecting corners.
	block("Cupola", b * F(0, 18.55, 0), 8.5, 4.2, 8.5, stone, true, lime)
	block("Cupola cap", b * F(0, 22.55, 0) * A(0, math.pi / 4, 0), 8.5, 4.2, 8.5, trim, true, lime)
	local patina = rgb(88, 112, 96)
	local finial = b * F(0, 28.9, 0)
	block("Copper finial", finial, 0.9, 8.6, 0.9, patina, false, steel)
	block("Copper crossarm", finial * F(0, 1.7, 0), 5.4, 0.85, 0.9, patina, false, steel)
	-- The county junction is east of the tower. The old south face is
	-- edge-on to inbound Strawn traffic and hidden behind the gate from Webb.
	plaque("Order tablet", b * F(10.22, -5.2, 0) * A(0, half, 0), 21, 8, "SAN SABA", "ORDER OF THE LEAD ROSARY")
	-- The Webb road gate opens directly into the clinic courtyard.
	for _, v in
		{
			{ -139, 64, 3, 109 },
			{ -118, 118, 45, 3 },
			{ -54, 118, 41, 3 },
			{ -35, 103, 3, 31 },
			{ -35, 58, 3, 30 },
			{
				-45,
				43,
				22,
				3,
			},
		}
	do
		local cap = support("Court wall", v[1], v[2], v[3], v[4], 6, stone)
		block("Wall cap", cap, v[3] + 0.7, 0.75, v[4] + 0.7, tile, true, Enum.Material.Brick)
		-- Facing the clinic from Strawn, the southbound county road is on the left.
		if v[1] == -35 and v[2] == 58 then
			plaque("Webb turn", cap * F(1.66, -3, 0) * A(0, half, 0), 20, 4.5, "WEBB AIRFIELD", "← SOUTH ROAD")
		end
	end
	local clinicHeight = math.max(ground(-35, 72), ground(-35, 89)) + 11
	for _, z in { 72, 89 } do
		local foot = ground(-35, z) - 1
		block("Gate pier", F(-35, (clinicHeight + foot) / 2, z), 5, clinicHeight - foot, 5, base, true)
	end
	local arch = F(-35, clinicHeight + 3, 80.5) * A(0, half, 0)
	block("Clinic lintel", arch, 22, 6, 3, oak, true, wood)
	local clinic = plaque("Clinic threshold", arch * F(0, 0, 1.68), 21, 5.8, "MERCY RUN", "DRESSINGS INSIDE")
	plaque("Pilgrim route", arch * A(0, math.pi, 0) * F(0, 0, 1.68), 21, 5.8, "MERCY WARD", "LEFT TO WEST BRIDGE")
	-- Face both the clinic trail and the bend back from the west bridge.
	local marker = support("Procession marker", 58, -76, 1.15, 1.15, 8, base)
	local fork = plaque(
		"Mercy fork",
		marker * F(0, -2.2, 0) * A(0, math.rad(15), 0) * F(0, 0, 0.79),
		15,
		4.4,
		"MERCY RUN",
		"← CLINIC    WEST BRIDGE →"
	)
	local w = support("Well plinth", -71, 83, 12, 12, 0.2, base)
	disk("Court well", w * F(0, 1.8, 0), 4.8, 3.6, trim, true)
	disk("Cistern", w * F(0, 3.61, 0), 3.8, 0.1, rgb(44, 72, 65), false, Enum.Material.Glass)
	for _, s in { -1, 1 } do
		block("Windlass", w * F(5 * s, 5, 0), 0.9, 10, 0.9, oak, true, wood)
		block("Well roof", w * F(0, 11, 3 * s) * A(0.38 * s, 0, 0), 14, 1, 7, tile, true, Enum.Material.Brick)
	end
	block("Spindle", w * F(0, 7, 0), 12, 0.85, 0.85, oak, false, wood, Enum.PartType.Cylinder)
	block("Rope", w * F(0, 5.4, 0), 0.25, 3.3, 0.25, oak, false, wood)
	put("Shed", -121, 83, 90, 1.1, "building")
	put("Bench", -84, 60, -8, 1, "solid")
	put("Bench", -107, 63, 9, 1, "solid")
	local _, chest, chestSize = put("Crate", -116, 66, 9, 1, "solid")
	put("Crate", -121, 65, -11, 0.9, "solid")
	put("Drum", -128, 100, 0, 0.96)
	put("Oak", -48, 104, 18, 1.5, "upright")
	put("Brush", -55, 101, 48, 2)
	put("Van", -57, 132, 82, 0.92, "solid")
	put("Fence", -114, 128, 21, 1.25, "solid")
	put("Stump", -112, 135, -15, 1.4)
	put("Shale", -140, 3, 14, 0.22)
	put("Snag", -132, 25, 42, 1.4)
	-- Match the clinic linens to the marked collection chest.
	local strap = F(-site.x, 0, -site.z) * chest * F(0, chestSize.Y, 0)
	local band = block("Mercy band", strap, 1.05, 0.14, chestSize.Z + 0.08, trim, false, Enum.Material.Fabric)
	-- The high irrigation channel follows the southern edge of the old orchard.
	-- Alternating spans drain into a surviving catch cistern at the eastern end.
	local waterZ = 318
	local startX = -462
	local crown = -math.huge
	for k = 0, 9 do
		crown = math.max(crown, ground(startX + 32 * k, waterZ) + 22)
	end
	for k = 0, 9 do
		local x = startX + k * 32
		local low = ground(x, waterZ) - 2
		local hi = crown - 0.34 * k
		block("Aqueduct pier", F(x, (low + hi) / 2, waterZ), 5, hi - low, 8, stone, true)
		block("Spring course", F(x, hi - 10, waterZ), 6, 2, 9, base, true)
		if k < 9 then
			local span = F(x + 16, hi - 0.17, waterZ) * A(0, 0, -0.0106)
			block("Water course", span, 32.4, 3, 8, stone, true)
			for _, side in { -1, 1 } do
				block("Channel lip", span * F(0, 2, side * 3.5), 32.4, 2, 1.25, tile, true, Enum.Material.Brick)
				block("Haunch", span * F(10 * side, -5, 0) * A(0, 0, -side * 0.82), 13, 4, 7, stone, true)
			end
			block("Crown block", span * F(0, -2, 0), 15, 3, 7, trim, true)
		end
	end
	local tank = support("Orchard cistern", -163, 318, 22, 22, 11, stone)
	disk("Catch basin", tank, 10, 1, trim, true)
	disk("Standing water", tank * F(0, 0.52, 0), 8.6, 0.18, rgb(56, 94, 85), false, Enum.Material.Glass)
	-- Dead trees outnumber survivors. Gaps mark the mule track and blight.
	for row, z in { 252, 270, 302 } do
		for i, x in { -430, -391, -356, -266, -218, -182 } do
			if (row * 5 + i) % 7 == 0 then
				continue
			end
			local kind = if i == row or i == 6 then "Oak" elseif (i + row) % 3 == 0 then "Stump" else "Snag"
			put(
				kind,
				x + 3 * math.sin(i * row),
				z + 2 * math.cos(i),
				i * 49 + row * 17,
				1.1 + 0.1 * ((row + i) % 4),
				"upright"
			)
		end
	end
	-- Spaced family plots straddle an unobstructed processional path.
	for _, side in { -1, 1 } do
		support("Cemetery wall", 283 + side * 53, 39, 2, 94, 4, stone)
		support("Gatepost", 271 + side * 10, -7, 4, 4, 8, trim)
		support("Gatepost", 271 + side * 10, 86, 4, 4, 8, trim)
	end
	for _, z in { -7, 86 } do
		support("Low wall", 245, z, 29, 2, 4, stone)
		support("Low wall", 309, z, 53, 2, 4, stone)
	end
	for row = 1, 4 do
		for col, x in { 243, 255, 290, 305, 320 } do
			if col == row and row % 2 == 0 then
				continue
			end
			local z = row * 19 - 9 + math.sin(col * row)
			local head = F(x, ground(x, z), z) * A(0, 0, 0.13 * math.cos(row * col))
			if (row + col) % 3 == 0 then
				cross(head * F(0, 1.8, 0), 0.51)
			else
				block("Headstone", head * F(0, 1.45, 0), 3.3, 4, 1.3, if row == 1 then trim else base, true)
			end
		end
	end
	-- A dry ditch surrounds the eastern convent. Bridge ends follow the two
	-- banks independently, leaving the floor of the ditch open underneath.
	local function crossing(x, z, dx, dz)
		local function bank(sign)
			local px, pz = x + dx * 22 * sign, z + dz * 22 * sign
			return V(px, ground(px, pz) + 0.16, pz)
		end
		local a, farBank = bank(-1), bank(1)
		local frame = CFrame.lookAt((a + farBank) * 0.5, farBank)
		local span = (farBank - a).Magnitude
		block("Drawbridge", frame, 15, 0.8, span + 1, oak, true, wood)
		for _, sign in { -1, 1 } do
			-- Bury each shoe just below the bank, leaving the ditch intact.
			local lip = frame * V(0, 0.4, sign * span / 2)
			local endPoint = lip + frame.ZVector * (sign * 6)
			local shoe = V(endPoint.X, ground(endPoint.X, endPoint.Z) - 0.18, endPoint.Z)
			local ramp = CFrame.lookAt((lip + shoe) * 0.5, shoe)
			block("Bridge apron", ramp * F(0, -0.22, 0), 14, 0.46, (shoe - lip).Magnitude + 0.2, oak, true, wood)
			block("Bridge stringer", frame * F(6 * sign, -0.55, 0), 1.5, 0.8, span, iron, false, steel)
			block("Crossing rail", frame * F(7 * sign, 2.35, 0), 0.6, 0.7, span, oak, true, wood)
			for _, offset in { -20, 0, 20 } do
				block("Handrail upright", frame * F(7 * sign, 1.3, offset), 0.7, 3.5, 0.7, iron, false, steel)
			end
		end
	end
	crossing(168, -306, 1, 0)
	crossing(256, -147, 0, 1)
	-- At the fork below the bridge the Sisters hang a strip of ward linen
	-- under a salvaged lamp. Its post is 4.06 studs behind the kit pivot.
	local lampFoot = support("Pilgrim lamp footing", 123, -280, 2.4, 2.4, 0.55, base) * A(0, math.rad(30), 0)
	local lampFrame = lampFoot * F(0, 0, 4.06 * 0.5)
	local lamp = put("Lamp", lampFrame.X, lampFrame.Z, 30, 0.5, "upright")
	lamp:PivotTo(F(site.x, 0, site.z) * lampFrame)
	local bracket = lampFoot * F(0, 13, 1.85)
	block("Linen rail", bracket, 0.22, 0.22, 4.1, iron, false, steel)
	local linen = bracket * A(0, 0, 0.1) * F(0, -2.5, 0.25)
	block("Pilgrim linen", linen, 0.1, 5, 3.1, trim, false, Enum.Material.Fabric)
	block("Pilgrim hem", linen * F(0, -1.95, 0), 0.13, 0.46, 3.11, tile, false, Enum.Material.Fabric)
	-- Worn limestone curves around the chapel pier. Follow the bank in both
	-- axes so the exposed faces stay flush even where the walk turns uphill.
	for i, step in
		{
			{ 137.3, -304, -14 },
			{ 136.4, -299.8, -12 },
			{ 135.5, -295.7, -18 },
			{ 134, -292, -36 },
			{ 131, -289, -59 },
			{ 127, -287.6, -76 },
			{ 122.5, -286.7, -81 },
			{ 118, -286, -82 },
			{ 113.5, -285.3, -76 },
		}
	do
		local x, z, yaw = step[1], step[2], step[3]
		local normal = V(ground(x - 2, z) - ground(x + 2, z), 4, ground(x, z - 2) - ground(x, z + 2)).Unit
		local right = A(0, math.rad(yaw), 0).LookVector:Cross(normal).Unit
		local bed = CFrame.fromMatrix(V(x, ground(x, z) - 0.18, z), right, normal)
		block("Pilgrim flagstone", bed, 4.4 - i % 3 * 0.28, 0.6, 2.85, if i % 3 == 0 then stone else trim, false)
	end
	-- Convent west gate. The salvaged iron shutters flank the clear span.
	local lintel = math.max(ground(197, -326), ground(197, -286)) + 18
	for _, side in { -1, 1 } do
		local z = -306 + side * 16
		local y = ground(197, z) - 2
		block("Gate keep", F(197, (y + lintel) / 2, z), 16, lintel - y, 13, stone, true)
		block("Iron shutter", F(188.8, lintel - 8, z), 0.8, 14, 10, iron, false, steel)
		block("Rosary standard", F(188.3, lintel + 7, z), 0.6, 11, 8, tile, false, Enum.Material.Fabric)
		block("Standard stripe", F(187.9, lintel + 7, z), 0.3, 8, 1, trim, false)
		block("Standard crossbar", F(187.9, lintel + 8.5, z), 0.3, 1, 5, trim, false)
	end
	local gate = F(197, lintel, -306)
	block("Gate chamber", gate * F(0, 6, 0), 17, 13, 47, base, true)
	block("Copings", gate * F(0, 13, 0), 19, 1.2, 49, trim, true)
	local gallery = {}
	for i = -2, 2 do
		table.insert(gallery, block("Gallery openings", gate * F(-8.7, 6, i * 9), 0.6, 5, 2, iron, false))
		block("Merlon", gate * F(-7, 15.5, i * 10), 3, 4, 6, stone, true)
	end
	cross(gate * F(0, 19, 0) * A(0, half, 0), 1.3)
	local ward =
		plaque("Ward direction", gate * F(-8.66, 10.45, 0) * A(0, -half, 0), 18, 3.8, "WEST GATE", "WARD   /   LEFT")
	-- The order has kept a tally on the inner gate since the eleventh siege.
	local homeward = "CLINIC & STRAWN   /   LEFT AFTER BRIDGE"
	local tally = plaque("Gate tally", gate * F(8.66, 6, 0) * A(0, half, 0), 28, 7, "ELEVEN SIEGES", homeward)
	local function furnish(floor, key, dx, dz, yaw, scale)
		local pivot = floor * F(dx, 0, dz)
		local m = put(key, pivot.X, pivot.Z, yaw, scale, "solid")
		m:PivotTo(F(site.x, 0, site.z) * pivot * A(0, math.rad(yaw), 0))
	end
	-- The chapter house is stepped down the north bank in three connected
	-- bays. A continuous open loggia shelters the approach to the cells.
	local wardStatus, wardFloor
	local deliveries = {}
	for i = -1, 1 do
		local x = 305 + i * 51
		local floor = support("Chapter house", x, -373, 51, 39, 0.28, base)
		-- Bring stretchers through the inner arch of each side bay. Sample
		-- the bank independently so the refectory step never spans the slope.
		if i ~= 0 then
			local lip = V(x - 10 * i, floor.Y, -353.5)
			local toe = V(lip.X, ground(lip.X, -345) - 0.14, -345)
			local ramp = CFrame.lookAt((lip + toe) / 2, toe)
			block("Chapter approach", ramp * F(0, -0.21, 0), 11, 0.44, (lip - toe).Magnitude + 0.2, trim, true)
		end
		local h = if i == 0 then 40 else 31
		block("Chapter rear", floor * F(0, h / 2, -18), 51, h, 3, stone, true)
		block("Cell floor", floor * F(0, 14, 0), 51, 2, 38, base, true)
		block("Upper facade", floor * F(0, (h + 14) / 2, 15), 51, h - 14, 3, stone, true)
		block("Balcony ledge", floor * F(0, 15.5, 17), 51, 1.6, 5, trim, true)
		for _, k in { -1, 1 } do
			block("Vault return", floor * F(24 * k, h / 2, -5), 3, h, 27, stone, true)
			block(
				"Tile eaves",
				floor * F(0, h + 3, 10 * k) * A(k * 0.29, 0, 0),
				51,
				1.2,
				22,
				tile,
				true,
				Enum.Material.Brick
			)
		end
		for j = -1, 1 do
			block("Loggia pier", floor * F(18 * j, 7, 16), 2.6, 14, 3, trim, true)
			local cf = floor * F(j * 15, 23, 16.6)
			block("Convent shutter", cf, 6, 10, 0.7, oak, false, wood)
			block("Carved lintel", cf * F(0, 5.4, 0), 8, 1.6, 1.4, trim, false)
		end
		-- Hang the shutters flush against the front of the central pier.
		local board = floor * F(0, 10.95, 17.66)
		if i == 0 then
			cross(floor * F(0, 35, 17), 1.25)
			plaque(
				"Cellar ledger",
				floor * F(0, 6.7, -16.24),
				19,
				8,
				"SACRISTY   /   24 OCT 2077",
				"42 CHILDREN    19 MOTHERS    6 TROOPERS\nTHE LEAD SHUTTERS HELD"
			)
			for _, k in { -1, 1 } do
				furnish(floor, "Bench", k * 15, -4, 90 * k, 1.06)
				block("Votive cloth", floor * F(k * 15, 7, -16.2), 4, 11, 0.24, tile, false, Enum.Material.Fabric)
				cross(floor * F(k * 15, 7, -15.8), 0.49)
			end
		elseif i == -1 then
			-- The ward is still in use. Folded linen on the occupied side,
			-- a torn divider at the foot of the last bed and stock at the door.
			wardFloor = floor
			wardStatus = plaque("Hospice board", board, 26, 4, "MERCY WARD", "CLINIC VIA WEST GATE")
			for index, z in { -11, -2, 7 } do
				local bed = floor * F(-14, 0, z)
				-- The foot of each bed receives one sterile parcel.
				table.insert(deliveries, bed * F(3.45, 2.42, 0))
				block("Cot", bed * F(0, 1.05, 0), 11, 2.1, 5, oak, true, wood)
				block(
					"Wool cover",
					bed * F(1, 2.26, 0),
					8.7,
					0.32,
					5.1,
					if index == 3 then base else trim,
					false,
					Enum.Material.Fabric
				)
				block("Folded linen", bed * F(-4, 2.42, 0), 1.7, 0.64, 4.6, trim, false, Enum.Material.Fabric)
			end
			block("Ward divider", floor * F(-15, 8.75, 2.5), 14, 8.5, 0.15, base, false, Enum.Material.Fabric)
			furnish(floor, "Drum", 18, -10, 14, 1)
			furnish(floor, "Crate", 12, -9, -9, 1.05)
			furnish(floor, "Bench", 16, 1, -87, 0.95)
			furnish(floor, "Scrapper", 9, 6, -37, 0.86)
		else
			-- Refectory benches face in. Leave the west aisle open to the stores.
			plaque("Refectory board", board, 26, 4, "COMMON TABLE", "AFTER THE DUSK BELL")
			block("Refectory table", floor * F(6, 1.65, -2), 6, 3.3, 22, oak, true, wood)
			for _, k in { -1, 1 } do
				for _, z in { -7, 3 } do
					furnish(floor, "Bench", 6 + 7 * k, z, k * 90, 1.05)
				end
			end
			furnish(floor, "Crate", -16, -11, 6, 1.1)
			furnish(floor, "Drum", -11, -11, 6, 0.87)
		end
	end
	-- The southeast curtain breaks at the causeway. The collapsed section
	-- of the eastern curtain leaves a second way out near the cemetery.
	local south = support("Curtain wall", 220, -165, 49, 5, 8, stone)
	plaque("South gate", south * F(11, -3, 2.66), 22, 5, "WASH COURT", "WEST GATE   /   BEAR LEFT")
	for _, wall in
		{
			{ 194, -253, 5, 61, 11 },
			{ 194, -188, 5, 68, 12 },
			{ 275, -165, 15, 5, 10 },
			{ 407, -174, 102, 5, 10 },
			{ 466, -206, 5, 63, 11 },
			{ 466, -272, 5, 64, 6 },
			{ 466, -349, 5, 55, 14 },
			{ 414, -394, 48, 5, 9 },
		}
	do
		support("Curtain wall", wall[1], wall[2], wall[3], wall[4], wall[5], stone)
	end
	local watch = support("Eastern keep", 452, -388, 24, 24, 29, base)
	block("Machicolation", watch * F(0, 1, 0), 28, 2, 28, trim, true)
	for _, x in { -10, 10 } do
		for _, z in { -10, 10 } do
			block("Lookout pier", watch * F(x, 8, z), 3, 13, 3, stone, true)
		end
	end
	block("Lookout roof", watch * F(0, 15, 0), 26, 2, 26, tile, true, Enum.Material.Brick)
	cross(watch * F(0, 22, 0), 1.2)
	local _, receiving, boxSize = put("Crate", 210, -341, 17, 1.15, "solid")
	-- A reserve bundle stays on the delivery chest, in view of the courier.
	local box = F(-site.x, 0, -site.z) * receiving
	table.insert(deliveries, box * F(0, boxSize.Y, 0))
	-- Repeat the clinic's linen mark on the side facing the returning crew.
	local sash = block(
		"Receiving band",
		box * F(0, boxSize.Y / 2, boxSize.Z / 2 + 0.03),
		1.05,
		boxSize.Y,
		0.08,
		trim,
		false,
		Enum.Material.Fabric
	)
	sash.Transparency = 1
	put("Drum", 216, -339, 21, 1)
	put("Bench", 231, -185, 178, 1, "solid")
	put("Snag", 423, -368, 62, 1.3)
	put("Brush", 424, -370, 15, 1.9)
	put("Lamp", 212, -279, 15, 1, "upright")
	-- The laundry by the cemetery lost its roof. The Sisters now work under
	-- the south arcade. Hang the wash from the columns, above the ramps.
	local function line(walk, x)
		local low = walk * F(x, 9.45, 0)
		local slope = math.atan2(0.95, 10.5)
		for _, sign in { -1, 1 } do
			local rope = low * A(0, 0, sign * slope) * F(sign * 5.25, 0, 0)
			block("Wash line", rope, 10.55, 0.12, 0.12, oak, false, Enum.Material.Fabric)
		end
		return function(offset, width, length, tilt, color)
			local pin = low * A(0, 0, math.sign(offset) * slope) * F(offset, 0, 0) * A(tilt, 0, 0)
			local cloth = pin * F(0, -length / 2, 0)
			block("Cloister wash", cloth, width, length, 0.09, color, false, Enum.Material.Fabric)
			return cloth
		end
	end
	local wardLine
	-- Two raised cloister walks rise toward the belfry. Leave the center open
	-- to the hospice and north gallery. Every threshold has its own short stair.
	for _, z in { -319, -251 } do
		local walk = support("Cloister terrace", 315, z, 134, 14, 1, stone)
		local side = if z == -319 then 1 else -1
		-- The outer ramps meet the loggia and the south causeway between columns.
		local x = if z == -319 then 304.5 else 262.5
		local lip = V(x, walk.Y, z - 7 * side)
		local endZ = z - 21 * side
		local foot = V(x, ground(x, endZ) - 0.18, endZ)
		local ramp = CFrame.lookAt((lip + foot) / 2, foot)
		local name = if z == -319 then "Chapter approach" else "Terrace approach"
		block(name, ramp * F(0, -0.28, 0), 12, 0.58, (foot - lip).Magnitude + 0.25, stone, true)
		if z == -251 then
			furnish(walk, "StreetBarrel", -42, -4, 13, 0.85)
			furnish(walk, "Scrapper", -48.5, -3.7, -127, 0.89)
			local wash = line(walk, -52.5)
			wash(-6.2, 4.7, 3.1, 0.18, trim)
			wash(-1.9, 2.2, 1.95, 0.29, tile)
			wash(2.5, 3.1, 2.65, 0.12, patina)
			wash(6.6, 3.2, 2.9, 0.23, stone)
			wardLine = line(walk, -31.5)
		end
		for i = 0, 6 do
			local localX = (i - 3) * 21
			block("Cloister column", walk * F(localX, 5.75, 0), 2.45, 11.5, 2.45, trim, true)
			block("Abacus", walk * F(localX, 11, 0), 4.5, 1.6, 4.5, stone, true)
			if i < 6 then
				local y = ground(315 + localX + 10.5, z + 18 * side)
				local drop = walk.Y - y + 0.3
				block(
					"Terrace approach",
					walk * F(localX + 10.5, -drop / 2 - 0.3, 12.5 * side) * A(side * math.atan2(drop, 11), 0, 0),
					13,
					0.65,
					math.sqrt(121 + drop * drop) + 0.4,
					stone,
					true
				)
			end
		end
		block("Arcade beam", walk * F(0, 12, 0), 134, 2, 3.6, base, true)
		for _, k in { -1, 1 } do
			block(
				"Clay tiles",
				walk * F(0, 13, k * 4) * A(0.29 * k, 0, 0),
				136,
				1.3,
				9.4,
				tile,
				true,
				Enum.Material.Brick
			)
		end
	end
	local basin = support("Font", 348, -284, 17, 17, 0.35, base)
	disk("Pilgrim basin", basin * F(0, 1, 0), 8, 2, stone, true)
	disk("Water", basin * F(0, 2, 0), 6.8, 0.15, rgb(75, 104, 88), false, Enum.Material.Glass)
	disk("Stem", basin * F(0, 4, 0), 1.6, 5, base, true)
	disk("Upper font", basin * F(0, 6.5, 0), 4, 1.2, trim, true)
	-- FieldJobs owns progression and payment. This listener only dresses
	-- the ward, so a joining player sees the same stock as the courier.
	-- FieldStep is monotonic, but a host restore can change where the extra
	-- stock went. Keep the three original parcels and both speakers untouched.
	local shift
	local function dressWard()
		local plan = zone:GetAttribute("DressingPlan")
		if plan ~= 2 and shift then
			shift:Destroy()
			shift = nil
		end
		if plan == 1 then
			clinic.Text = "RESERVE SENT TO STRAWN"
			wardStatus.Text = "STRAWN    /    45s RECOVERY"
		elseif plan == 2 then
			clinic.Text = "EXTRA STOCK AT WARD"
			wardStatus.Text = "1 INJURED RETURNS PER VICTORY"
			if shift then
				return
			end
			shift = Instance.new("Folder")
			shift.Name = "Ward shift"
			local function actor(name, scale, pose, coat)
				local cf = F(site.x, 0, site.z) * wardFloor * pose
				local model, _, span = g.put(shift, "Scrapper", cf.X, cf.Z, 0, scale, "upright")
				model.Name = name
				model:PivotTo(if name == "Ward patient" then cf + V(0, span.Z / 2, 0) else cf)
				for _, part in model:GetChildren() do
					if part:IsA("BasePart") then
						part.CanTouch = false
						if part.Name == "UpperTorso" or part.Name:match("UpperArm$") then
							part.Color = coat
						end
					end
				end
				model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
				model:SetAttribute("DistrictRole", model.Name)
				model:SetAttribute("DistrictFaction", 3)
				model:AddTag("DistrictStaff")
			end
			-- Scrapper faces local +Z. Lay the patient face up on the near
			-- blanket, between the folded pillow and the parcel at the foot.
			local scale = 0.77

			local bed = F(-14 + 1.85, 2.42, 7)
			actor("Ward patient", scale, bed * CFrame.fromMatrix(V(0, 0, 0), V(0, 0, -1), V(-1, 0, 0)), patina)
			actor("Ward medic", 0.9, F(-9, 0, 11) * A(0, math.rad(-126), 0), trim)
			shift.Parent = zone
		else
			clinic.Text = "WARD SUPPLIED"
			wardStatus.Text = "CLEAN DRESSINGS    /    ALL BEDS"
		end
	end
	local link
	link = zone:GetAttributeChangedSignal("FieldStep"):Connect(function()
		local stage = zone:GetAttribute("FieldStep")
		if stage == 2 or stage == 3 then
			band.Transparency = 1
		end
		if stage == 2 then
			-- A new visitor can deliver even if the player who collected the
			-- dressings has left. Direct both arrivals to the shared chest.
			clinic.Text = "DELIVER AT WEST GATE"
			fork.Text = "DRESSINGS   /   WEST GATE →"
			sash.Transparency = 0
			-- A courier coming in over the bridge and one coming from the
			-- wash court see opposite sides of the same gate.
			ward.Text = "CRATE   /   LEFT INSIDE"
			tally.Text = "DRESSINGS   /   CRATE ON RIGHT"
			wardStatus.Text = "LEAVE DRESSINGS AT WEST GATE"
		elseif stage == 3 then
			link:Disconnect()
			-- The west bridge looks straight into the five lights over the arch.
			for _, window in gallery do
				window.Color = rgb(245, 181, 100)
				window.Material = Enum.Material.Neon
			end
			fork.Text = "← CLINIC & ROAD    WEST BRIDGE →"
			sash:Destroy()
			ward.Text = "WARD   /   LEFT"
			tally.Text = homeward
			wardStatus.TextColor3 = rgb(174, 222, 178)
			zone:GetAttributeChangedSignal("DressingPlan"):Connect(dressWard)
			dressWard()
			-- One change of linen per cot. The red hem matches the parcel seals.
			for i, offset in { -6.4, -2.1, 4.7 } do
				local sheet = wardLine(offset, 3.7, 2.9, 0.09 * i, rgb(231, 214, 177))
				block("Ward hem", sheet * F(0, -1.11, 0), 3.71, 0.28, 0.12, tile, false, Enum.Material.Fabric)
			end
			for _, cf in deliveries do
				block(
					"Clean dressings",
					cf * F(0, 0.32, 0),
					2.8,
					0.64,
					3.6,
					rgb(231, 214, 177),
					false,
					Enum.Material.Fabric
				)
				block("Order seal", cf * F(0, 0.33, 0), 0.59, 0.69, 3.64, tile, false, Enum.Material.Fabric)
			end
		end
	end)
	return zone
end
