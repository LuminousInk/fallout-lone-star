-- Webb 3. The open flight line faces north, with the old foam depot south of the county road.
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local pi = math.pi
local iron = Color3.fromRGB(50, 52, 50)
local olive = Color3.fromRGB(95, 97, 77)
local ash = Color3.fromRGB(141, 137, 118)
local rust = Color3.fromRGB(140, 70, 42)
local rescue = Color3.fromRGB(178, 65, 38)
local stripe = Color3.fromRGB(230, 164, 49)
local chalk = Color3.fromRGB(220, 211, 177)
local concrete = Enum.Material.Concrete
local steel = Enum.Material.Metal
local ribbed = Enum.Material.DiamondPlate

return function(root, g, site)
	local model = Instance.new("Model")
	model.Name = "Webb Airfield / Hangar 3"
	model.Parent = root
	local function h(x, z)
		return g.required(site.x + x, site.z + z).Y
	end
	local function place(key, dx, dz, yaw, scale, mode)
		return g.put(model, key, site.x + dx, site.z + dz, yaw, scale, mode)
	end
	local function box(name, cf, w, t, d, color, solid, material, round)
		if g.checkpoint then
			g.checkpoint()
		end
		local p = if name == "Gable infill" then Instance.new("WedgePart") else Instance.new("Part")
		p.Name = name
		if round then
			p.Shape = Enum.PartType.Cylinder
		end
		p.Size = V(w, t, d)
		p.Color = color
		p.Material = material or steel
		p.Anchored = true
		p.CanTouch = false
		p.CanCollide = solid == true
		p.CanQuery = solid == true
		p.CastShadow = solid == true and math.min(w, t, d) > 0.6
		p.CFrame = cf
		if name == "Apron" or name == "Alert floor" or name == "Rescue pad" or name == "Rescue ramp" then
			p:AddTag("CountyDeck")
		end
		p.Parent = model
		return p
	end
	local function slab(name, x, z, w, d, minimumFloor)
		local low, high = math.huge, -math.huge
		for i = -3, 3 do
			for j = -2, 2 do
				local y = h(x + i * w / 6, z + j * d / 4)
				low, high = math.min(low, y), math.max(high, y)
			end
		end
		if minimumFloor then
			high = math.max(high, minimumFloor - 0.25)
		end
		local floor = F(site.x + x, high + 0.25, site.z + z)
		local depth = high - low + 1.5
		box(name, floor * F(0, -depth / 2, 0), w, depth, d, ash, true, concrete)
		return floor
	end
	-- Runway 09/27. Each painted slab follows the existing crossfall. The worn
	-- surface is visual only so driving remains on terrain through the gaps.
	local function pavement(x, z, width, depth, paint, raised)
		local sx = (h(x + width / 2, z) - h(x - width / 2, z)) / width
		local sz = (h(x, z + depth / 2) - h(x, z - depth / 2)) / depth
		local up = V(-sx, 1, -sz).Unit
		local cf = CFrame.fromMatrix(V(site.x + x, h(x, z) + 0.11, site.z + z), V(1, sx, 0).Unit, up)
		return box(
			"Runway",
			cf * F(0, raised or -0.22, 0),
			width,
			0.48,
			depth,
			paint,
			false,
			if raised then concrete else Enum.Material.Asphalt
		)
	end
	local asphalt = Color3.fromRGB(76, 75, 69)
	-- The 64-stud asphalt bed is a material mask on smooth terrain.
	-- Project each surviving narrow marking onto its own patch of crossfall.
	local function stencil(panel, face, text, range)
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.CanvasSize = Vector2.new(680, 194)
		gui.MaxDistance = range or 260
		gui.LightInfluence = 0.64
		gui.Parent = panel
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.Highway
		label.TextColor3 = chalk
		label.TextScaled = true
		label.Text = text
		label.Parent = gui
		return label
	end
	local function taskLight(cf, color)
		local lens = box("Strip light", cf, 11, 0.35, 1.35, color, false, Enum.Material.Neon)
		local lamp = Instance.new("SurfaceLight")
		lamp.Face = Enum.NormalId.Bottom
		lamp.Angle = 123
		lamp.Range = 33
		lamp.Brightness = 2.2
		lamp.Color = color
		lamp.Parent = lens
	end
	-- The 312th reuse four dead runway lamps as reversible search markers.
	-- Space them within sight of the next station even in blowing dust.
	local markers = {}
	local reliefExit, hangarTurn
	for j = 0, 58 do
		local x = -1363 + j * 24
		if j == 0 or j == 58 then
			for k = -4, 4 do
				if k ~= 0 then
					pavement(x, -130 + k * 6, 17, 2.9, chalk, -0.20)
				end
			end
		elseif j % 2 == 0 and j ~= 12 and j ~= 38 then
			pavement(x, -130, 14, 1.4, chalk, -0.20)
		end
		if j % 3 == 0 then
			for _, side in { -1, 1 } do
				local z = -130 + side * 34
				if side == -1 and (j == 21 or j == 30 or j == 36 or j == 45) then
					local stand = F(site.x + x, h(x, z - 7), site.z + z - 7) * A(0, -pi / 2, 0)
					box("Search stake", stand * F(0, 2.5, 0), 0.7, 6.8, 0.65, iron, false)
					local flag = box("Search marker", stand * F(0, 5, 0), 12, 4.8, 0.6, olive, false, ribbed)
					local face = stencil(flag, Enum.NormalId.Front, "27   /   CLOSED")
					local reverse = stencil(flag, Enum.NormalId.Back, "H3   /   EAST")
					table.insert(markers, { sign = flag, west = face, east = reverse, turn = j == 21 })
				elseif j == 39 and side == -1 then
					-- One diagonal fixture faces both the westbound flight line
					-- and the crews returning down the relief taxiway.
					local stem = F(site.x + x, h(x, z - 8), site.z + z - 8) * A(0, pi / 4, 0)
					box("Relief stake", stem * F(0, 2.5, 0), 0.7, 6.8, 0.65, iron, false)
					local fork = box("Relief turn", stem * F(0, 5, 0), 14, 4.8, 0.6, rescue, false, ribbed)
					stencil(fork, Enum.NormalId.Back, "180 SHELTER  >>")
					reliefExit = stencil(fork, Enum.NormalId.Front, "<<  H3 EAST")
				elseif j == 51 and side == 1 then
					-- The log shed hides the windsock sign on the return from W 19.
					-- Reuse the final south edge fixture before the H3 taxiway.
					local y = math.min(h(x, z - 1.5), h(x, z + 4), h(x, z + 9.5))
					local frame = F(site.x + x, y + 2, site.z + z + 4) * A(0, pi / 2, 0)
					local turn = box("H3 turnoff", frame, 11, 4.5, 1.5, stripe, true)
					hangarTurn = stencil(turn, Enum.NormalId.Front, "H3  >>", 240)
					hangarTurn.TextColor3 = iron
				else
					box("Edge light", F(site.x + x, h(x, z) + 0.35, site.z + z), 1.4, 1.15, 1.4, stripe, false)
				end
			end
		end
	end
	for _, x in { -416, -256, -82 } do
		for j = 1, 4 do
			local pad = pavement(x, -118 + j * 21, 21, 21.1, asphalt)
			box("Taxi line", pad.CFrame * F(0, 0.29, 0), 0.7, 0.12, 19, stripe, false, concrete)
		end
	end

	-- A tapered lookout cab and striped signal mast dominate the north apron.
	local tower = slab("Tower pad", -45, -220, 29, 27)
	local function cab(name, x, y, z, w, t, d, c)
		return box(name, tower * F(x, y, z), w, t, d, c, true, if c == ash then concrete else steel)
	end
	cab("Tower core", 0, 38, 0, 17, 76, 17, ash)
	cab("Cable chase", -9, 39, 0, 4, 78, 9, olive)
	for level = 12, 60, 12 do
		cab("Stair light", 0, level, 8.5, 8, 3, 1, iron)
	end
	cab("Operations", 0, 72, 0, 23, 9, 22, olive)
	cab("Gallery", 0, 77, 0, 36, 2, 33, iron)
	cab("Control desk", 0, 80, 0, 27, 5, 23, rescue)
	local glazing = cab("Observation glass", 0, 86, 0, 28, 7, 24, Color3.fromRGB(52, 73, 76))
	for _, s in { -1, 1 } do
		for j = -2, 2 do
			cab("Glazing bar", 6.9 * j, 86, s * 12, 0.6, 8, 0.6, ash)
		end
		cab("Guardrail", 0, 81, s * 16, 35, 0.5, 0.65, stripe)
		for _, k in { -1, 1 } do
			cab("Guard post", 17 * k, 79.5, s * 16, 0.65, 3, 0.65, stripe)
		end
	end
	cab("Cab roof", 0, 90, 0, 33, 1.4, 30, ash)
	for j = 1, 5 do
		cab("Signal mast", -9, 88 + j * 5, 5, 1.3, 5, 1.3, if j % 2 == 0 then chalk else rescue)
	end
	cab("Crossbar", -9, 110, 5, 10, 0.6, 0.7, iron)

	-- Hardened alert pens have battered, sloped concrete sides and low crowns.
	local shelterBoard
	for i, x in { -483, -419, -355 } do
		local pen = slab("Dispersal pad", x, -373, 58, 86)
		for _, s in { -1, 1 } do
			box("Blast shell", pen * F(22 * s, 11, 0) * A(0, 0, s * 0.48), 5, 27, 84, ash, true, concrete)
			box(
				"Reveal",
				pen * F(22 * s, 11, 42) * A(0, 0, s * 0.48),
				5.2,
				27,
				2,
				if i == 2 then rescue else olive,
				true
			)
		end
		box("Armored roof", pen * F(0, 23, -5), 38, 4, 76, olive, true, concrete)
		box("End dam", pen * F(0, 11, -41), 40, 22, 2, iron, true)
		if i ~= 2 then
			box("Lip", pen * F(0, 23, 37), 38, 4, 8, olive, true, concrete)
		else
			-- The center pen lost its lip. Highway 180 evacuees now sleep under
			-- the reinforced part of the roof, clear of the old tug lane.
			local banner = box("Shelter colors", pen * F(0, 19, 32.8), 26, 5, 0.35, rescue, false, Enum.Material.Fabric)
			stencil(banner, Enum.NormalId.Back, "312th   /   HWY 180 SHELTER")
			shelterBoard = stencil(banner, Enum.NormalId.Front, "FLIGHT LOG   /   H3 EAST")
			taskLight(pen * F(-4, 20.81, 14), Color3.fromRGB(255, 195, 125))
			local roll = box("Evacuee roll", pen * F(0, 10, -39.7), 22, 9, 0.5, iron, false)
			stencil(roll, Enum.NormalId.Back, "HWY 180   /   GRASS FIRE\n11 BROUGHT IN\n11 SENT HOME")
			local function shelter(key, dx, dz, yaw, scale)
				local stock = place(key, x + dx, -373 + dz, yaw, scale, "solid")
				stock:PivotTo(pen * F(dx, 0, dz) * A(0, math.rad(yaw), 0))
			end
			shelter("Bench", 11, 16, -90, 1.1)
			shelter("Bench", -11, -13, 90, 1.1)
			shelter("Cargo", 10, -30, 8, 0.85)
			shelter("Drum", -12, -31, -6, 1)
			shelter("Scrapper", -10, 20, 55, 1.18)
			for side = -1, 1, 2 do
				local bay = pen * F(side * 11, 0, -side * 3)
				box("Cot box", bay * F(0, 0.85, 0), 4.4, 1.7, 10, olive, true, ribbed)
				box("Canvas bed", bay * F(0, 1.97, 0), 4.5, 0.54, 10, ash, false, Enum.Material.Fabric)
				box("Bedroll", bay * F(0, 2.79, -4), 4.2, 1.1, 1.1, rust, false, Enum.Material.Fabric, true)
			end
			local toe = math.min(h(x - 6, -310), h(x, -310), h(x + 6, -310)) - 0.36
			local rise = pen.Y - toe
			local slope = pen * F(0, -rise / 2, 53) * A(math.atan2(rise, 20), 0, 0)
			box(
				"Shelter threshold",
				slope * F(0, -0.6, 0),
				12,
				1.2,
				math.sqrt(400 + rise ^ 2) + 0.08,
				ash,
				true,
				concrete
			)
		end
		box("Revetted seam", pen * F(0, 25, -11), 39, 0.6, 4, ash, false)
	end

	local base = slab("Alert floor", -82, 61, 112, 78)
	-- Eight barrel roof panels meet at chords of the same arch as the exposed front truss.
	local function arch(i)
		local a = pi * (i - 4) / 16
		return V(78 * math.sin(a), 24 + 78 * (math.cos(a) - math.cos(pi / 4)), 0)
	end
	local function span(name, a, b, width, depth, color, solid)
		local v = b - a
		box(
			name,
			base * F((a + b) * 0.5) * A(0, 0, math.atan2(v.Y, v.X)),
			v.Magnitude + 0.25,
			width,
			depth,
			color,
			solid
		)
	end
	for i = 0, 7 do
		local a, b = arch(i), arch(i + 1)
		local panel = if i == 1 or i == 6 then rust elseif i == 2 then iron else olive
		if i == 5 then
			-- Torn sheet in the rear quarter leaves daylight over the work bay.
			span("Split roof", a + V(0, 0, -13), b + V(0, 0, -13), 1.25, 56, panel, true)
			span("Patch", a + V(0, 0, 34), b + V(0, 0, 34), 1, 12, ash, true)
		else
			span("Barrel roof", a, b, 1.25, 82, panel, true)
		end
		local rear = math.min(a.Y, b.Y)
		box("Gable", base * F((a.X + b.X) / 2, rear / 2, 38), b.X - a.X + 0.2, rear, 1.4, olive, true)
		-- Close the triangular gaps above the rear wall along each roof chord.
		local rise = math.abs(b.Y - a.Y)
		box(
			"Gable infill",
			base * F((a.X + b.X) / 2, rear + rise / 2, 38) * A(0, if b.Y > a.Y then math.pi / 2 else -math.pi / 2, 0),
			1.4,
			rise,
			b.X - a.X,
			olive,
			true
		)
		span("Arch rib", a + V(0, 0, -41), b + V(0, 0, -41), 2.1, 2, iron, true)
		local chord = V(a.X, 25, -40)
		span("Web", chord, b + V(0, 0, -40), 0.8, 1, iron, false)
		if i > 0 then
			span("Strut", chord, a + V(0, 0, -40), 0.8, 1, iron, false)
		end
	end
	box("Door rail", base * F(0, 24, -40), 112, 2.5, 3, iron, true)
	box("Warning band", base * F(0, 24, -41.6), 112, 0.85, 0.25, stripe, false)
	-- The shed hides the log desk from the taxiway. Facing the hangar,
	-- turn left on the apron to reach the desk and its tray.
	local header = box("H3 dispatch", base * F(0, 24, -41.9), 27, 5, 0.36, iron, false)
	local apronCue = stencil(header, Enum.NormalId.Front, "<<  FLIGHT LOG")
	for _, s in { -1, 1 } do
		box("Wall", base * F(s * 55, 12, 0), 2, 24, 78, olive, true, ribbed)
		box("Curtain", base * F(s * 55, 3, 0), 2.7, 6, 78, iron, true, concrete)
		for j = -2, 2 do
			box("Post", base * F(s * 55, 12, 19 * j), 3, 24, 2.25, iron, true)
		end
		local w = if s < 0 then 27 else 14
		local x = s * (55 - w / 2)
		box("Sliding door", base * F(x, 11.5, -39), w, 23, 1.5, if s < 0 then rust else olive, true, ribbed)
		box("Sill", base * F(x, 3, -39.9), w, 5, 0.45, iron, false)
		box("Door edge", base * F(s * (55 - w), 11, -40), 1.25, 22, 1, stripe, true)
		for j = -1, 1 do
			box("Window", base * F(x + j * w * 0.29, 19, -39.9), w * 0.25, 3, 0.4, iron, false)
		end
		box("Guide", base * F(19 * s, 0.035, 0), 0.55, 0.07, 73, stripe, false)
		for _, z in { -22, 22 } do
			span("Knee", V(54 * s, 16, z), V(42 * s, 33, z), 1.3, 1.7, iron, true)
		end
	end
	-- Stencilled hangar number remains visible at long range without a GUI.
	for _, y in { 6.5, 11, 15.5 } do
		box("Three", base * F(-42, y, -39.95), 7, 1.6, 0.25, chalk, false)
	end
	box("Three", base * F(-44.7, 11, -39.95), 1.6, 9, 0.25, chalk, false)
	-- Fit three courses of apron panels over the existing hump. The inner
	-- edges share elevations across the wheel path and meet the hangar slab.
	local seams = {}
	for i = 0, 3 do
		local z = -32 + i * 18
		local crest = -math.huge
		for u = -12, 12, 4 do
			crest = math.max(crest, h(-82 + u, z))
		end
		seams[i] = if i == 3 then base.Y else crest + (if i == 0 then 0.15 else 0.59)
	end
	for lane = -2, 2 do
		local x = -82 + lane * 16
		-- Survey the full width of each outside panel. Let the toe follow
		-- crossfall and ease the higher shoulder into the shared inner seams.
		local function edgeHeight(j)
			if lane == 0 or j == 3 then
				return seams[j]
			end
			local crest = -math.huge
			for dx = -8, 8, 4 do
				crest = math.max(crest, h(x + dx, -32 + j * 18))
			end
			if j == 0 then
				return crest + 0.22
			end
			return math.max(seams[j], crest + 0.59)
		end
		local y0 = edgeHeight(0)
		-- Let the long pickup's front axle start climbing before its bumper
		-- reaches the concrete lip. Bury the outer end in the existing taxi lane.
		if math.abs(lane) <= 1 then
			local toe = math.min(h(x - 7, -62), h(x, -62), h(x + 7, -62)) - 0.45
			local dy = y0 - toe
			local pose = F(site.x + x, (toe + y0) / 2, site.z - 47) * A(-math.atan2(dy, 30), 0, 0)
			local thickness = 1.6
			for _, offset in { -7, 0, 7 } do
				for dz = 0, 30, 5 do
					thickness = math.max(thickness, toe + dy * dz / 30 - h(x + offset, dz - 62) + 0.35)
				end
			end
			box(
				"Apron",
				pose * F(0, -thickness / 2, 0),
				15.98,
				thickness,
				math.sqrt(900 + dy * dy) + 0.06,
				ash,
				true,
				concrete
			)
		end
		for j = 1, 3 do
			local z = -41 + j * 18
			local y1 = edgeHeight(j)
			local rise = y1 - y0
			local cf = F(site.x + x, (y0 + y1) / 2, site.z + z) * A(-math.atan2(rise, 18), 0, 0)
			local depth = 1.25
			for _, dx in { -7, 0, 7 } do
				for _, dz in { -9, 0, 9 } do
					depth = math.max(depth, y0 + rise * (dz + 9) / 18 - h(x + dx, z + dz) + 0.45)
				end
			end
			box(
				"Apron",
				cf * F(0, -depth / 2, 0),
				15.98,
				depth,
				math.sqrt(rise ^ 2 + 324) + 0.04,
				if lane == -1 and j ~= 2 then olive else ash,
				true,
				concrete
			)
			if j == 3 then
				box("Threshold", cf * F(0, 0.05, -1), 2, 0.1, 11, chalk, false)
			end
			if lane == 0 then
				box("Centerline", cf * F(0, 0.05, 0), 0.65, 0.1, 8, stripe, false)
			end
			y0 = y1
		end
	end
	-- Crash-rescue station. A covered service lane beside two foam vessels.
	local depot = slab("Rescue pad", 122, 80, 56, 37)
	for _, dx in { -19, -7 } do
		box("Foam", depot * F(dx, 7, 0) * A(0, pi / 2, 0), 28, 10, 10, chalk, true, steel, true)
		for _, dz in { -9, 9 } do
			box("Saddle", depot * F(dx, 1.5, dz), 9, 3, 3, iron, true)
			box("Rescue band", depot * F(dx, 7, dz) * A(0, pi / 2, 0), 2, 10.3, 10.3, rescue, false, steel, true)
		end
		box("Filler", depot * F(dx, 12, 0) * A(0, 0, pi / 2), 2, 3, 3, iron, true, steel, true)
	end
	for _, dx in { 1, 27 } do
		for _, dz in { -16, 16 } do
			box("Awning post", depot * F(dx, 8, dz), 1.4, 16, 1.4, iron, true)
			box("Post band", depot * F(dx, 4, dz), 1.5, 3, 1.5, stripe, false)
		end
	end
	box("Rescue awning", depot * F(14, 16, 0), 31, 1.5, 39, rescue, true)
	box("Rescue fascia", depot * F(14, 15, -19), 30, 4, 1, iron, true)
	box("Cross", depot * F(14, 15, -19.6), 3.3, 1, 0.2, chalk, false)
	box("Cross", depot * F(14, 15, -19.6), 1, 3.3, 0.2, chalk, false)
	-- Two abandoned airframes. The buried keel follows the surveyed pitch
	-- and roll. The severed tail rests independently on the far bank.
	-- Reclaim the old east-facing control tower for the incoming convoy.
	local callsign = box(
		"Tower callsign",
		tower * F(8.85, 58, 0) * A(0, -pi / 2, 0),
		15,
		18,
		0.38,
		rescue,
		false,
		Enum.Material.Fabric
	)
	stencil(callsign, Enum.NormalId.Front, "312", 520)
	callsign.SurfaceGui.CanvasSize = Vector2.new(330, 396)
	-- The civilian field board survives on the left shoulder before the
	-- runway turn. Ground each leg separately on the crossfall.
	local fieldFrame = F(site.x + 173, h(173, -153) + 12, site.z - 153) * A(0, -pi / 6, 0)
	for _, x in { -9, 9 } do
		local head = fieldFrame * F(x, 2, 0.8)
		local length = head.Y - g.required(head.X, head.Z).Y + 1
		box("Field post", head * F(0, -length / 2, 0), 0.8, length, 1, rust, true)
	end
	local field = box("Webb Field", fieldFrame, 26, 7, 0.8, olive, true)
	stencil(field, Enum.NormalId.Front, "WEBB FIELD", 330)
	local arrow = box("East taxiway", fieldFrame * F(0, -5.8, 0), 20, 4, 0.8, stripe, true)
	stencil(arrow, Enum.NormalId.Front, "H3  >>").TextColor3 = iron
	-- A seized propeller bolted to the outer end of the fascia.
	box("Prop mount", fieldFrame * F(15.5, 0, 0), 5, 2, 0.8, rust, true)
	local hub = fieldFrame * F(17, 0, -0.85)
	box("Spinner", hub * A(0, pi / 2, 0), 1.8, 2.4, 2.4, rescue, false, steel, true)
	for blade = 0, 2 do
		local axis = hub * A(0, 0, blade * 2 * pi / 3 + 0.32)
		box("Prop blade", axis * F(0, 3, 0), 1, 5, 0.38, ash, false)
		box("Prop tip", axis * F(0, 6, 0), 1, 1, 0.38, stripe, false)
	end
	local dispatch = box("Return lane", depot * F(14, 15, 19), 30, 4, 1, iron, true)
	stencil(dispatch, Enum.NormalId.Back, "WEBB   /   312th HELLFIGHTERS")
	-- The Bell Ranch highway passes west of the tanks. Trucks enter from
	-- the north service road, queue under the awning and return to the south.
	for _, side in { -1, 1 } do
		local tip = 80 + side * 42.5
		local toe = math.min(h(126, tip), h(136, tip), h(146, tip)) - 0.45
		local climb = depot.Y - toe
		local ramp = depot * F(14, -climb / 2, side * 30.5) * A(side * math.atan2(climb, 24), 0, 0)
		local depth = 1.25
		for i = 0, 24, 4 do
			for _, x in { 126, 136, 146 } do
				depth = math.max(depth, toe + climb * i / 24 - h(x, tip - side * i) + 0.4)
			end
		end
		local length = math.sqrt(24 ^ 2 + climb ^ 2)
		box("Rescue ramp", ramp * F(0, -depth / 2, 0), 20, depth, length + 0.08, ash, true, concrete)
		for _, k in { -1, 1 } do
			box("Bay stripe", ramp * F(k * 9, 0.05, 0), 0.55, 0.1, length, stripe, false, concrete)
		end
	end
	-- The 312th patched a field infirmary out of canvas and flight-line stock.
	-- The liner is open toward the service lane so a stretcher can turn in.
	-- Extend the foundation downhill to keep the eight-stud crossing walkable.
	local aid = slab("Aid pad", 177, 80, 38, 29, depot.Y - 2.4)
	local fabric = Enum.Material.Fabric
	local worn = Enum.Material.CorrodedMetal
	for _, x in { -17, 17 } do
		for _, z in { -12, 12 } do
			box("Tent frame", aid * F(x, 6.75, z), 0.65, 13.5, 0.65, iron, true, worn)
		end
	end
	for _, side in { -1, 1 } do
		box(
			"Field canvas",
			aid * F(0, 15, side * 7.5) * A(side * math.atan2(5, 15), 0, 0),
			40,
			0.42,
			15.95,
			olive,
			true,
			fabric
		)
		box("Tent ridge post", aid * F(17 * side, 15.4, 0), 0.65, 4.2, 0.65, iron, false, worn)
		box("Lintel", aid * F(17 * side, 13, 0), 0.8, 0.8, 25, iron, true, worn)
	end
	box("Windbreak", aid * F(16.8, 6.5, 0), 0.32, 12.5, 24, olive, true, fabric)
	box("Curtain rail", aid * F(0, 13, 12), 34, 0.45, 0.45, iron, false, worn)
	box("South curtain", aid * F(4, 7.75, 12), 26, 10.5, 0.35, olive, true, fabric)
	local flag = box("Charter banner", aid * F(0, 11, -12), 35, 4.4, 0.45, rescue, false, fabric)
	stencil(flag, Enum.NormalId.Front, "312th HELLFIGHTERS   /   AID")
	local ledger = box("Charter ledger", aid * F(16.4, 7, 0) * A(0, pi / 2, 0), 14, 6, 0.45, iron, false, worn)
	local clinicNotice = stencil(ledger, Enum.NormalId.Front, "MUTUAL AID   /   W 19\n6 HOME   /   2 MISSING")
	for _, x in { -7, 3 } do
		for _, z in { 4, 11 } do
			box("Cot foot", aid * F(x, 1, z), 3.7, 2, 0.45, iron, true, worn)
		end
		box("Flight cot", aid * F(x, 2.25, 7.5), 4, 0.5, 8.4, ash, true, fabric)
		box("Rolled blanket", aid * F(x, 3, 10.65), 3.8, 1.1, 1.1, olive, false, fabric, true)
	end
	local function supply(key, x, z, yaw, scale)
		local item = place(key, 177 + x, 80 + z, yaw, scale, "solid")
		item:PivotTo(aid * F(x, 0, z) * A(0, math.rad(yaw), 0))
	end
	supply("Scrapper", 9, -3, -68, 1.08)
	supply("Bench", -6, -9, 0, 1)
	supply("Crate", 13, 7, -4, 1.08)
	supply("Crate", 13, -8, 11, 0.9)
	supply("Drum", -14, 9, 30, 1)
	-- Join the two independently grounded slabs without a step for the crew.
	local delta = aid.Y - depot.Y
	local access = aid * F(-23, -delta / 2, 0) * A(0, 0, math.atan2(delta, 8))
	box("Triage threshold", access * F(0, -0.65, 0), math.sqrt(64 + delta ^ 2) + 0.08, 1.3, 10, ash, true, concrete)

	local stock = game and game:GetService("ServerStorage"):FindFirstChild("WebbStock")
	local function frame(px, pz, angle, sink)
		local orientation = A(0, angle, 0)
		local function bed(a, b)
			local offset = orientation * V(a, 0, b)
			return h(px + offset.X, pz + offset.Z)
		end
		local sx = (bed(20, 0) - bed(-20, 0)) / 40
		local sz = (bed(0, 15) - bed(0, -15)) / 30
		local center = V(site.x + px, bed(0, 0) + sink, site.z + pz)
		return CFrame.fromMatrix(center, orientation * V(1, sx, 0).Unit, orientation * V(-sx, 1, -sz).Unit)
	end
	local function parked(key, x, z, yaw, sink)
		local shell = stock[key]:Clone()
		local transform = frame(x, z, yaw, -sink)
		if key ~= "Wreck" then
			-- Use both wheel meshes to fit pitch. The runway shoulder falls away
			-- behind the main gear, so a centerline slope alone lifts the tail.
			local wheels = {}
			for _, panel in shell:GetChildren() do
				if panel.Name:find("wheel") then
					table.insert(wheels, panel)
				end
			end
			local function gap(panel)
				local cf = transform * panel.CFrame
				local half = (
					cf.RightVector:Abs() * panel.Size.X
					+ cf.UpVector:Abs() * panel.Size.Y
					+ cf.LookVector:Abs() * panel.Size.Z
				) * 0.5
				return cf.Y - half.Y - h(cf.X - site.x, cf.Z - site.z) + 0.32
			end
			for _ = 1, 3 do
				local a, b = wheels[1], wheels[2]
				local u, v = gap(a), gap(b)
				local pitch = (v - u) / (b.CFrame.Z - a.CFrame.Z)
				transform = transform * A(pitch, 0, 0) - V(0, u - pitch * a.CFrame.Z, 0)
			end
		end
		for _, panel in shell:GetChildren() do
			panel.CFrame = transform * panel.CFrame
		end
		shell.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		shell.Parent = model
	end
	local function wreck(x, z, yaw, broken)
		if stock then
			parked(if broken then "W08" else "W19", x, z, yaw + pi / 2, if broken then 2.5 else 1.25)
			return
		end
		local fuselage = frame(x, z, yaw, 4.4)
		local skin = if broken then rust else olive
		local alloy = Enum.Material.CorrodedMetal
		local function drum(label, cf, length, dia, paint, solid)
			box(label, cf, length, dia, dia, paint, solid, alloy, true)
		end
		drum("Buckled pressure hull", fuselage, 54, 14, skin, true)
		drum("Forward bulkhead", fuselage * F(-31, 0, 0), 10, 12, ash, true)
		local cap = box("Nose fairing", fuselage * F(-36, 0, 0), 10, 11, 11, skin, true, alloy)
		cap.Shape = Enum.PartType.Ball
		box("Flight deck", fuselage * F(-27, 5, 0), 13, 5.5, 9, iron, true)
		box("Canopy crown", fuselage * F(-26, 8, 0), 11, 0.65, 9, ash, false)
		box("Blind windscreen", fuselage * F(-34, 5, 0) * A(0, 0, 0.66), 6.5, 0.7, 8, iron, false)
		for _, u in { -29, -24 } do
			box("Windscreen frame", fuselage * F(u, 6, 0), 0.6, 4, 9.2, ash, false)
		end
		for _, u in { 18, 24 } do
			drum("Identification band", fuselage * F(u, 0, 0), 2, 14.15, chalk, false)
		end
		for _, side in { -1, 1 } do
			local roll = if broken and side > 0 then -0.18 else -0.028 * side
			local wing = fuselage * F(-5, 2, side * 6) * A(roll, side * 0.13, 0)
			box("Wing root", wing * F(0, 0, side * 14), 19, 2.5, 30, skin, true, alloy)
			box("Outer spar", wing * F(1, -0.3, side * 39), 13, 1.8, 23, ash, true, alloy)
			if not broken or side < 0 then
				box("Wingtip", wing * F(2, -0.5, side * 53), 10, 1.4, 7, rescue, true, alloy)
				box("Seized flap", wing * F(9, -1.1, side * 38) * A(0, 0, -0.42), 4, 0.7, 19, iron, false)
			end
			for _, v in { 10, 28 } do
				local pod = wing * F(-6, -1.4, side * v)
				drum("Engine nacelle", pod, 19, 7, ash, true)
				drum("Cowling", pod * F(-8, 0, 0), 5, 7.6, iron, true)
				drum("Radial hub", pod * F(-11, 0, 0), 2, 3, rust, false)
				if not broken or v == 10 then
					box("Bent propeller", pod * F(-12, 0, 0) * A(side * v * 0.11, 0, 0), 0.7, 12, 1, iron, false)
				end
			end
		end
		local aft = fuselage * F(36, 1, 0) * A(0, 0, 0.1)
		if broken then
			drum("Torn ring", fuselage * F(27, 0, 0), 0.6, 12, iron, false)
			aft = frame(x - 40, z - 19, yaw - 0.48, 2.7)
		end
		drum("Tail cone", aft, 22, 10, skin, true)
		drum("Empennage", aft * F(14, 1, 0), 14, 7, ash, true)
		box("Tailplane", aft * F(14, 2, 0), 10, 1.6, 39, skin, true, alloy)
		for _, side in { -1, 1 } do
			local fin = aft * F(15, 7, side * 16) * A(0, 0, -0.22)
			box("Twin fin", fin, 10, 15, 1.5, skin, true, alloy)
			box("Fin flash", fin * F(0, 4.5, 0), 10.2, 2, 1.7, rescue, false)
			local panel = box("Tail number", fin * F(0, 1, side * 0.78), 8, 3, 0.12, iron, false)
			stencil(
				panel,
				if side > 0 then Enum.NormalId.Back else Enum.NormalId.Front,
				if broken then "W  08" else "W  19"
			)
		end
	end
	wreck(-800, -236, 0.19, false)
	wreck(-1130, -25, pi - 0.23, true)
	-- The missing starboard tip rests off the taxi surface. Its two broken
	-- spars point back toward the second hull.
	local tip = F(site.x - 1097, h(-1097, -69) + 0.5, site.z - 69) * A(0.08, -0.63, -0.09)
	box("Sheared tip", tip, 9, 1.4, 7, rescue, true, Enum.Material.CorrodedMetal)
	for _, side in { -1, 1 } do
		box("Torn spar", tip * F(2.7 * side, 0, 5), 0.7, 0.8, 5, iron, false, steel)
	end
	-- Transfer the recorder itself from the recovery tray to the log desk.
	-- Both trays sit on existing posts, clear of the crew's approach.
	local trays, boards = {}, {}
	for i, mark in { { -43, -48, "H3   /   FLIGHT LOG" }, { -856, -207, "LOG FIRST  /  H3 EAST" } } do
		local x, z, text = mark[1], mark[2], mark[3]
		local post = F(site.x + x, h(x, z), site.z + z)
		box("Marker post", post * F(0, 3, 0), 0.55, 7.5, 0.55, rust, false, steel)
		local panel = box("Ground crew", post * F(0, 6, 0.45), 11, 3.2, 0.42, iron, false, steel)
		boards[i] = stencil(panel, Enum.NormalId.Back, text)
		trays[i] = post * F(0, 3.05, 1.25)
		box("Transfer tray", trays[i], 4.4, 0.22, 2.5, olive, false, ribbed)
		box("Tray support", post * F(0, 2.3, 1) * A(-0.66, 0, 0), 0.3, 0.32, 2.25, iron, false)
	end
	local recorder = box("W19 recorder", trays[2] * F(0, 0.84, 0), 2.9, 1.46, 1.65, Color3.fromRGB(238, 92, 18), false)
	local sleeve = box("Recorder sleeve", recorder.CFrame * F(-0.82, 0, 0), 0.36, 1.51, 1.7, chalk, false)
	stencil(recorder, Enum.NormalId.Back, "   W 19")
	-- The log desk holds the tape until the crew moves it to the east test
	-- bench. Leave the yellow lanes and the driver-to-dispatch aisle free.
	local bay, choice
	local waiting = {}
	local function showPlan()
		local plan = model:GetAttribute("WebbPlan")
		if plan ~= 1 and plan ~= 2 then
			plan = 0
		end
		local count = if plan == 1 then math.clamp(math.floor(model:GetAttribute("WebbWaiting") or 0), 0, 2) else 0
		if choice == plan and #waiting == count then
			return
		end
		local function stage(key, name, x, z, yaw, scale, tint)
			local pose = base * F(x, 0, z) * A(0, math.rad(yaw), 0)
			local prop = g.put(bay, key, pose.X, pose.Z, yaw, scale, "upright")
			prop.Name = name
			prop:PivotTo(pose)
			if tint then
				prop.UpperTorso.Color = tint
			end
			if key == "Scrapper" then
				prop.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
				prop:SetAttribute("DistrictRole", prop.Name)
				prop:SetAttribute("DistrictFaction", 1)
				prop:AddTag("DistrictStaff")
			end
			return prop
		end
		if choice ~= plan then
			if bay then
				bay:Destroy()
			end
			table.clear(waiting)
			choice, bay = plan, nil
			if plan ~= 0 then
				bay = Instance.new("Folder")
				bay.Name = "H3 detail"
				if plan == 1 then
					stage("Scrapper", "Recorder examiner", 48, -18, 0, 0.95, chalk)
					stage("Meter", "Test console", 45, -18, 90, 1.25)
				else
					stage("Scrapper", "Fleet mechanic", 35, 2, -90, 0.98, olive)
					stage("Van", "Service van", 28, 2, 4, 0.9)
					stage("Tire", "Spare", 35, 7, 0, 0.81)
				end
				bay.Parent = model
			end
			-- Top of the bench is 4.3 studs above the slab.
			recorder.CFrame = if plan == 1 then base * F(48, 5.03, -9) * A(0, pi, 0) else trays[1] * F(0, 0.84, 0)
			sleeve.CFrame = recorder.CFrame * F(-0.82, 0, 0)
		end
		for i = 2, count + 1, -1 do
			if waiting[i] then
				waiting[i]:Destroy()
				waiting[i] = nil
			end
		end
		for i = 1, count do
			if not waiting[i] then
				waiting[i] = stage(
					"Scrapper",
					"Evacuee " .. i,
					24 + i * 4,
					-9,
					-120,
					0.88 + 0.06 * i,
					if i == 1 then rescue else ash
				)
			end
		end
		if plan == 1 then
			boards[1].Text = "W 19   /   2 FOUND\nH3 EAST BENCH"
			local status = if count > 0 then count .. " WAITING   /   BEDS & WATER" else "2 AT STRAWN"
			apronCue.Text = "W 19   /   2 FOUND\n" .. status
			clinicNotice.Text = "6 HOME   /   2 FOUND\n" .. status
		elseif plan == 2 then
			boards[1].Text = "W 19   /   PARTS SALVAGED"
			apronCue.Text = "FLEET PARTS   /   STRAWN\n14 CAPS   /   REFIT 3"
			clinicNotice.Text = "W 19   /   PARTS SALVAGED\n6 HOME   /   2 MISSING"
		else
			boards[1].Text = "W 19   /   RECOVERED"
			apronCue.Text = "<<  W 19 TAPE"
			clinicNotice.Text = "MUTUAL AID   /   W 19\nRECORDER AT H3"
		end
	end
	local listener
	local function dispatchRecorder()
		local step = model:GetAttribute("FieldStep")
		for _, marker in markers do
			if step == 2 then
				marker.sign.Color = rescue
				marker.west.Text = if marker.turn then "W 19   /   RIGHT" else "W 19   /   WEST"
				marker.east.Text = if marker.turn then "W 19   /   LEFT" else "W 19   /   TURN BACK"
			elseif step == 3 then
				marker.sign.Color = iron
				marker.west.Text = "H3   /   TURN BACK"
				marker.east.Text = "H3   /   EAST"
				marker.east.TextColor3 = stripe
			end
		end
		if step == 2 then
			arrow.SurfaceGui.TextLabel.Text = "W 19  >>"
			shelterBoard.Text = "SEARCH   /   W 19 WEST"
			reliefExit.Text = "W 19 WEST  >>"
			hangarTurn.Text = "W 19 WEST\nTURN BACK"
			apronCue.Text = hangarTurn.Text
			clinicNotice.Text = "W 19 WEST   /   SEARCH\n6 HOME   /   2 MISSING"
			-- A direct bearing crosses the parked sedan and wreckage.
			boards[1].Text = "RUNWAY FIRST\nW 19 WEST 820"
			boards[2].Text = "W 19   /   PICKUP"
		elseif step == 3 then
			-- A warm watch room marks the return from either road. The strip stays closed.
			glazing.Color = Color3.fromRGB(238, 177, 104)
			glazing.Material = Enum.Material.Neon
			arrow.SurfaceGui.TextLabel.Text = "H3  >>"
			shelterBoard.Text = "W 19 TAPE   /   H3 EAST"
			reliefExit.Text = "<<  H3 EAST"
			hangarTurn.Text = "H3  >>"
			boards[2].Text = "SOUTH TO RUNWAY\nTAPE AT H3 EAST"
			model:GetAttributeChangedSignal("WebbPlan"):Connect(showPlan)
			model:GetAttributeChangedSignal("WebbWaiting"):Connect(showPlan)
			showPlan()
			listener:Disconnect()
		end
	end
	listener = model:GetAttributeChangedSignal("FieldStep"):Connect(dispatchRecorder)
	dispatchRecorder()
	place("Van", -875, -218, 48, 0.93, "solid")
	place("Drum", -865, -211, 17, 1)
	place("Crate", -865, -202, 24, 1.3, "solid")
	place("Snag", -1174, 7, 68, 1.2)
	place("Brush", -1167, 4, 51, 1.7)
	local van = place("Van", 108, 39, 14, 1.05, "solid")
	place("Pump", 119, 39, -4, 2.7, "upright")
	place("Drum", 117, 48, 0, 1)
	place("Drum", 113, 50, 0, 1)
	place("Lamp", 152, 54, 45, 0.8, "upright")
	place("Shed", -42, -62, 178, 1.18, "building")
	place("Pole", -57, -51, 10, 1, "upright")
	place("Crate", -43, -43, 8, 1, "solid")
	place("Crate", -49, -42, 25, 0.8, "solid")
	place("Sedan", -117, -61, -32, 0.9, "solid")
	place("Snag", -134, -33, 19, 1.12)
	place("Lamp", -127, 9, 45, 0.92, "upright")
	place("Fence", -37, 9, 14, 1)
	place("Fence", -30, 6, 28, 1)
	-- The overhaul rig and test benches share the slab datum with the old freight.
	-- Stay outside both yellow guides so the open throat remains a drive lane.
	local weather = Enum.Material.CorrodedMetal
	local hoist = base * F(-35, 0, -16)
	for _, s in { -1, 1 } do
		local x = s * 12
		box("Gantry shoe", hoist * F(x, 0.5, 0), 3.5, 1, 13, iron, true, ribbed)
		box("Upright", hoist * F(x, 10, 0), 1.8, 19, 2, rust, true, weather)
		box("Hazard paint", hoist * F(x, 4, -1.04), 1.8, 4, 0.12, stripe, false)
		box("Knee brace", hoist * F(x - s * 2, 17, 0) * A(0, 0, s * pi / 4), 1, 6, 1, iron, false)
		box("Lift strap", hoist * F(0, 14, s * 3), 0.38, 8, 0.8, iron, false)
	end
	box("Travel beam", hoist * F(0, 20, 0), 28, 2, 2, rescue, true, weather)
	box("Carriage", hoist * F(0, 18.4, 0), 5, 2, 8, stripe, true)
	taskLight(hoist * F(0, 17.2, 0), Color3.fromRGB(255, 195, 125))
	-- A stripped nacelle on slings. Inset vanes face the open hangar door.
	local engine = hoist * F(0, 7, 0)
	local function casing(z, length, diameter, color, material)
		box("Nacelle", engine * F(0, 0, z) * A(0, pi / 2, 0), length, diameter, diameter, color, true, material, true)
	end
	casing(0, 11, 10, olive, weather)
	casing(-5, 1.4, 10.5, ash, steel)
	casing(-5.8, 0.3, 9.2, iron, steel)
	for i = 0, 4 do
		box("Fan", engine * F(0, 0, -6) * A(0, 0, i * pi / 5), 8.6, 0.5, 0.26, ash, false, steel)
	end
	casing(-6.2, 1.2, 2.6, stripe, steel)
	for _, z in { -9, 21 } do
		local rack = base * F(48, 0, z)
		box("Workbench", rack * F(0, 2, 0), 5, 4, 13, olive, true, weather)
		box("Bench top", rack * F(0, 4.15, 0), 5.6, 0.3, 14, ash, true, ribbed)
		-- Cantilever the work lights off the rear of the bench. The log
		-- desk's longer arm also lights the families waiting on the apron.
		local east = z == -9
		box("Lamp upright", rack * F(2.4, 8, 0), 0.55, 8.5, 0.65, iron, false)
		box("Light arm", rack * F(if east then -8 else -1.5, 12, 0), if east then 28 else 15, 0.75, 1.6, iron, false)
		if east then
			span("Lamp brace", V(50.4, 8, z), V(40, 12, z), 0.42, 0.5, iron, false)
			taskLight(rack * F(-16.3, 11.48, 0), Color3.fromRGB(255, 211, 158))
		end
		taskLight(rack * F(-2, 11.48, 0) * A(0, pi / 2, 0), Color3.fromRGB(182, 215, 239))
	end
	for _, v in
		{
			{ "Van", -32, 14, 159, 1.12 },
			{ "Crate", -29, 28, 6, 1.2 },
			{ "Crate", -38, 27, -15, 1 },
			{ "Drum", -22, 29, 0, 1 },
			{ "Drum", -25, 25, 0, 1 },
			{ "Bench", 43, -8, -89, 1.2 },
			{ "Pump", 42, 23, 90, 3 },
			{ "Crate", 41, 11, 7, 1.35 },
			{ "Scrapper", 39, -22, -101, 1.24 },
			{ "Drum", 38, -9, 9, 0.86 },
			{ "Crate", -45, -29, 17, 0.93 },
			{ "Bench", -48, 10, 83, 1.07 },
		}
	do
		local prop = place(v[1], v[2] - 82, v[3] + 61, v[4], v[5], "solid")
		prop:PivotTo(base * F(v[2], 0, v[3]) * A(0, math.rad(v[4]), 0))
	end
	-- South checkpoint. Across is measured from the painted county road.
	-- Both arms are stranded upright so freight can pass in either lane.
	local gateYaw = math.atan2(197, 370)
	local function gatePoint(across, along)
		return 116 + across * math.cos(gateYaw) + along * math.sin(gateYaw),
			218 - across * math.sin(gateYaw) + along * math.cos(gateYaw)
	end
	local function gateBase(across, along)
		local x, z = gatePoint(across, along)
		return F(site.x + x, h(x, z), site.z + z) * A(0, gateYaw, 0)
	end
	if stock then
		for _, row in { { -36, -45, 0.08 }, { -76, 0, -0.15 }, { 76, -15, 3.04 } } do
			local x, z = gatePoint(row[1], row[2])
			parked("Wreck", x, z, gateYaw + row[3], 0.58)
		end
	end
	local bx, bz = gatePoint(-36, 0)
	local hut = slab("Inspection footing", bx, bz, 20, 20) * A(0, gateYaw, 0)
	box("Duty booth", hut * F(0, 2.5, 0), 13, 5, 13, olive, true)
	box("Tinted glazing", hut * F(0, 7, 0), 12.6, 4, 12.6, Color3.fromRGB(43, 57, 57), true, Enum.Material.Glass)
	for _, x in { -6.3, 6.3 } do
		for _, z in { -6.3, 6.3 } do
			box("Window mullion", hut * F(x, 7, z), 0.52, 4.2, 0.52, iron, false)
		end
	end
	box("Inspection roof", hut * F(0, 9.4, 0), 16, 0.8, 16, iron, true, ribbed)
	box("Faded trim", hut * F(0, 9.9, 0), 16, 0.35, 16, stripe, false)
	local sign = box("Gate house sign", hut * F(0, 11.8, 6.8), 15, 4, 0.6, olive, true)
	stencil(sign, Enum.NormalId.Back, "WEBB   /   SOUTH GATE")
	stencil(box("Permit board", hut * F(0, 2.7, 6.6), 11, 3.4, 0.3, rescue, false), Enum.NormalId.Back, "CREW ONLY")
	taskLight(hut * F(0, 8.8, 7.2), Color3.fromRGB(244, 196, 120))
	for _, side in { -1, 1 } do
		local post = gateBase(19 * side, 6)
		box("Gate housing", post * F(0, 1.65, 0), 2.6, 5.5, 2.6, olive, true)
		local arm = post * F(0, 3.6, 0) * A(0, 0, side * 0.18)
		box("Raised arm", arm * F(0, 7, 0), 0.7, 14, 0.65, chalk, false)
		for i = 1, 13, 4 do
			box("Gate stripe", arm * F(0, i, 0), 0.75, 1.9, 0.7, rescue, false)
		end
		for _, d in { 17, 30 } do
			local block = gateBase(19 * side, d)
			box("Gate barrier", block * F(0, 0.85, 0), 2.3, 3.6, 11.5, ash, true, concrete)
			box("Reflector", block * F(0, 2.4, 0), 2.4, 0.34, 11.6, stripe, false)
		end
	end
	for _, p in { { "Van", 41, 0, 17 }, { "Crate", 25, 14, 12 }, { "Drum", 29, 17, -4 }, { "Husk", -32, 29, 38 } } do
		local x, z = gatePoint(p[2], p[3])
		place(p[1], x, z, p[4] + math.deg(gateYaw), 1, "solid")
	end
	return model, van
end
