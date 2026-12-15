-- Former filling station on the northeast corner of the I-20 interchange.
local F, A, V = CFrame.new, CFrame.Angles, Vector3.new
local rgb = Color3.fromRGB
local ivory, red, gold = rgb(226, 208, 165), rgb(161, 52, 34), rgb(226, 154, 46)
local iron, oil, slab = rgb(59, 65, 66), rgb(34, 37, 38), rgb(152, 140, 121)
local metal, steel, stone = Enum.Material.Metal, Enum.Material.CorrodedMetal, Enum.Material.Concrete
local quarter = math.pi / 2
local function legend(board, text, size, color)
	local sign = Instance.new("SurfaceGui")
	sign.Name = "Paint"
	sign.Face = Enum.NormalId.Back
	sign.CanvasSize = Vector2.new(720, 720 * board.Size.Y / board.Size.X)
	sign.MaxDistance = 440
	sign.LightInfluence = 0.5
	sign.Parent = board
	local ink = Instance.new("TextLabel")
	ink.Name = "Lettering"
	ink.BackgroundTransparency = 1
	ink.Size = UDim2.fromScale(0.94, 0.94)
	ink.Position = UDim2.fromScale(0.03, 0.03)
	ink.Text = text
	ink.TextColor3 = color
	ink.TextSize = size
	ink.Font = Enum.Font.Highway
	ink.Parent = sign
end
return function(root, g, site)
	local shop = Instance.new("Model")
	shop.Name = "Asphalt Comanches"
	local function ground(x, z)
		return g.required(site.x + x, site.z + z).Y
	end
	local function prop(id, x, z, yaw, scale, mode)
		return g.put(shop, id, site.x + x, site.z + z, yaw, scale, mode)
	end
	local function make(name, cf, w, h, d, c, solid, material, round)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanTouch = false
		p.CanCollide = solid
		p.CanQuery = solid
		p.CastShadow = math.min(w, h, d) > 0.7
		p.Size = V(w, h, d)
		p.Material = material or metal
		p.CFrame = F(site.x, 0, site.z) * cf
		p.Color = c
		if round then
			p.Shape = Enum.PartType.Cylinder
		end
		p.Parent = shop
		return p
	end
	local function footing(x, z, w, d, offset)
		local lo, hi = math.huge, -math.huge
		for i = -1, 1 do
			for j = -1, 1 do
				local y = ground(x + i * w / 2, z + j * d / 2)
				lo, hi = math.min(lo, y - 0.8), math.max(hi, y + offset)
			end
		end
		make("Plinth", F(x, (lo + hi) / 2, z), w, hi - lo, d, slab, true, stone)
		return hi
	end
	local function tire(x, y, z)
		make("Retread", F(x, y, z) * A(0, 0, quarter), 1.25, 4, 4, oil, true, Enum.Material.SmoothPlastic, true)
		make("Bore", F(x, y + 0.64, z) * A(0, 0, quarter), 0.08, 2, 2, iron, false, metal, true)
	end
	-- Two service bays, one with the door buckled halfway down.
	local floor = footing(97, -118, 64, 44, 0.08)
	local function bay(x, y, z)
		return F(x, floor + y, z)
	end
	make("Shop rear", bay(97, 10, -139), 64, 20, 2, ivory, true, stone)
	for _, x in { 66, 128 } do
		make("Block wall", bay(x, 10, -118), 2, 20, 42, ivory, true, Enum.Material.Brick)
		make("Tile course", bay(x, 4, -118), 2.4, 8, 43, red, true)
	end
	for _, x in { 69, 97, 125 } do
		make("Portal", bay(x, 9, -98), 6, 18, 4, slab, true, stone)
		make("Skirt", bay(x, 3, -97), 6.2, 6, 3, red, true)
	end
	make("Shop roof", bay(97, 20, -118), 67, 1.8, 46, iron, true, steel)
	make("Entablature", bay(97, 18, -97), 64, 5, 3, red, true)
	legend(make("Shop sign", bay(97, 22, -96), 36, 6, 0.8, ivory, true), "TIRES   â€¢   SERVICE", 70, oil)
	make("Jam", bay(111, 11.7, -98) * A(0, 0, -0.08), 21.6, 8, 1, iron, true, steel)
	make("Stop strip", bay(111, 7.8, -98) * A(0, 0, -0.08), 21.6, 0.6, 1.2, gold, false)
	for _, x in { 76, 90 } do
		make("Lift post", bay(x, 6, -118), 1.5, 12, 2.5, iron, true)
		make("Lift shoe", bay(x, 1, -118), 6, 1.2, 3, gold, true)
	end
	local car = prop("Sedan", 83, -118, 0, 1, "solid")
	car:PivotTo(F(site.x + 83, floor, site.z - 118))
	make("Tool chest", bay(110, 2, -133), 17, 4, 5, red, true)
	make("Bench", bay(110, 4.3, -133), 18, 0.6, 6, iron, true)
	for i = 0, 3 do
		tire(121, floor + 0.625 + 1.25 * i, -113)
	end
	-- Butterfly canopy over two pump islands. The center lane is open.
	local roof = math.max(ground(67, -70), ground(119, -70)) + 18
	for _, s in { -1, 1 } do
		local x = 93 + s * 26
		local island = footing(x, -70, 7, 21, 0.42)
		make("Canopy column", F(x, (roof + island) / 2, -70), 2.3, roof - island, 2.3, iron, true)
		make("Column boot", F(x, island + 2, -70), 3, 4, 3, red, true)
		for _, z in { -77, -63 } do
			local pump = F(x, island, z)
			make("Dispenser", pump * F(0, 2, 0), 3.6, 4, 2.9, red, true, steel)
			make("Register", pump * F(0, 5.1, 0), 4, 2.7, 3.3, ivory, true)
			make("Dial", pump * F(0, 5.3, 1.7), 3, 0.95, 0.16, oil, false)
			make("Hose", pump * F(s * 2.1, 3, 0), 0.3, 4.4, 0.4, oil, false)
		end
		local wing = F(93 + s * 19, roof + 1, -70) * A(0, 0, s * 0.09)
		make("Wing", wing, 38.5, 1.5, 29, ivory, true)
		make("Fascia", wing * F(0, 0.1, 14), 38.5, 2.6, 1.6, red, true)
		make("Pinstripe", wing * F(0, -0.6, 14.85), 38.5, 0.26, 0.24, gold, false)
	end
	local post = footing(53, -57, 6, 6, 0.7)
	local pylon = F(53, post, -57) * A(0, -0.23, 0.045)
	make("Roadside mast", pylon * F(0, 15, 0), 2, 31, 2, iron, true, steel)
	legend(make("Fuel sign", pylon * F(0, 28, 2), 22, 10, 2, red, true), "LAST EXIT\nFUEL", 132, ivory)
	legend(make("Price sign", pylon * F(0, 18, 1.92), 15, 6.5, 1.8, oil, true), "METHANOL\nSOLD OUT", 106, gold)
	prop("Bench", 51, -83, 82, 1, "solid")
	prop("Crate", 57, -90, 18, 1.15, "solid")
	prop("Drum", 55, -97, 3, 1)
	prop("Drum", 58, -100, 0, 1)
	prop("Van", 138, -99, 6, 1, "solid")
	prop("Fence", 141, -127, 18, 1.36, "solid")
	prop("Crate", 137, -118, 27, 1.1, "solid")
	prop("Brush", 140, -121, 0, 2.4)
	prop("Lamp", 144, -71, 90, 0.79, "upright")
	prop("Snag", 137, -58, -13, 1.4)
	-- The old pump queue is off the through road. Leave the central pair of lanes open.
	prop("Taxi", 122, -47, -11, 0.88, "solid")
	prop("Sedan", 38, -76, 164, 0.89, "solid")
	prop("Pole", 146, -58, 93, 1.04, "scatter")
	prop("Bin", 43, -92, 69, 0.7, "solid")
	prop("Log", 62, -41, 65, 0.57, "scatter")
	for i, spot in { { 52, -54 }, { 61, -82 }, { 130, -47 }, { 35, -65 }, { 143, -90 }, { 136, -131 }, { 127, -141 } } do
		local x, z = spot[1], spot[2]
		prop("Gravel", x, z, 37 * i, 1.28)
		prop("Scree", x - 2, z + 4, -39 * i, 0.83)
		for j = 1, 3 do
			local a = i * 2.73 + j * 1.33
			prop("Brush", x + math.sin(a) * (2 + j), z + math.cos(a) * 4, a * 57, 0.8 + 0.41 * j)
		end
	end
	-- Twin launch lanes. The scarred asphalt and timing paint touch terrain,
	-- leaving vehicle suspension to follow the original ground.
	local function road(x, z, w, d, c)
		local sx = (ground(x + w / 2, z) - ground(x - w / 2, z)) / w
		local sz = (ground(x, z + d / 2) - ground(x, z - d / 2)) / d
		local cf = CFrame.fromMatrix(V(x, ground(x, z) - 0.21, z), V(1, sx, 0).Unit, V(-sx, 1, -sz).Unit)
		make("Drag strip", cf, w, 0.68, d, c, false, Enum.Material.Asphalt)
		return cf
	end
	for i = 0, 17 do
		local x = -501 + i * 22
		if i ~= 11 then
			local cf = road(x, -13, 22, 34, if i % 4 == 1 then iron else oil)
			make("Lane divider", cf * F(0, 0.38, 0), 13, 0.1, 0.56, gold, false)
			if i == 2 or i == 15 then
				for k = 0, 11 do
					make(
						"Timing squares",
						cf * F(if k % 2 == 0 then -1.4 else 1.4, 0.39, -15.4 + k * 2.8),
						2.8,
						0.12,
						2.8,
						ivory,
						false
					)
				end
			end
		end
	end
	local function gantry(x, name)
		local h = math.max(ground(x, 9), ground(x, -35)) + 23
		for _, z in { -35, 9 } do
			local low = ground(x, z) - 1
			make("Gantry", F(x, (low + h) / 2, z), 2, h - low, 2, iron, true)
			make("Pillar paint", F(x, low + 5, z), 2.15, 4, 2.15, gold, false)
		end
		local sign = F(x, h, -13) * A(0, quarter, 0)
		make("Race bridge", sign, 48, 4, 3, iron, true)
		for _, s in { -1, 1 } do
			legend(
				make(
					"Race legend",
					sign * F(0, 1, 1.8 * s) * A(0, if s < 0 then math.pi else 0, 0),
					43,
					7,
					0.7,
					red,
					true
				),
				name,
				98,
				ivory
			)
		end
		for _, lane in { -1, 1 } do
			for i, c in { red, gold, Color3.fromRGB(84, 129, 103) } do
				make("Timing lamp", sign * F(8.5 * lane + (i - 2) * 2.7, -4, -0.4) * A(0, quarter, 0), 3, 2, 2, c, true)
			end
			make("Lamp bar", sign * F(lane * 8.5, -3, 0), 10, 2, 2, iron, true)
		end
	end
	gantry(-457, "LAST EXIT   //   START")
	gantry(-171, "I-20   //   FINISH")
	-- Banked grandstand, with the remains of a press box hanging above the seats.
	local stand = footing(-331, 47, 116, 43, 0.1)
	for j = 0, 5 do
		local z = 31 + 6 * j
		local t = 2 + 2 * j
		make("Bleacher", F(-331, stand + t / 2, z), 114, t, 6, slab, true, stone)
		for _, x in { -362, -300 } do
			make("Bench", F(x, stand + t + 0.6, z), 49, 1.2, 2, if j % 2 == 0 then red else ivory, true, metal)
		end
	end
	for _, x in { -383, -344, -317, -279 } do
		make("Canopy post", F(x, stand + 15, 65), 2.5, 30, 2.5, iron, true)
		make("Diagonal", F(x, stand + 23, 53) * A(-0.5, 0, 0), 1.5, 1.5, 28, iron, true)
	end
	make("Grandstand shade", F(-331, stand + 28, 48) * A(-0.1, 0, 0), 118, 1.5, 39, red, true)
	make("Press booth", F(-331, stand + 34, 54), 32, 10, 18, ivory, true)
	make("Booth glazing", F(-331, stand + 35, 44.8), 29, 5, 0.6, oil, false)
	make("Booth roof", F(-331, stand + 40, 54), 36, 2, 21, iron, true)
	-- A giant roadside retread identifies the pit lane from the flyover.
	local ty = ground(-198, -62)
	make("Tyre mast", F(-198, ty + 20, -62), 5, 42, 4, iron, true)
	local wheel = F(-198, ty + 49, -62) * A(0, 0.6, 0)
	make("Retread", wheel, 11, 36, 36, oil, true, Enum.Material.SmoothPlastic, true)
	make("Rim", wheel, 11.6, 23, 23, ivory, true, metal, true)
	make("Hub", wheel, 12.3, 13, 13, red, true, metal, true)
	legend(make("Retread sign", F(-198, ty + 25, -62) * A(0, 0.6, 0), 32, 9, 5, red, true), "PIT ROW", 134, ivory)
	-- South-side garage row with deep overhanging roofs and four open repair pits.
	local pit = footing(-330, 261, 153, 58, 0.17)
	for i = 0, 4 do
		local x = -404 + i * 37
		make("Bay portal", F(x, pit + 11, 287), 2.5, 22, 3, iron, true)
		make("Portal paint", F(x, pit + 4, 287), 2.8, 6, 3.2, red, true)
		if i < 4 then
			for _, s in { -1, 1 } do
				make("Lift guide", F(x + 18 + s * 6, pit + 4, 257), 1.6, 8, 2.5, gold, true)
				make("Lift tray", F(x + 18 + s * 5, pit + 1.3, 258), 4, 0.7, 20, iron, true)
			end
			if i ~= 2 then
				local shell = prop(if i == 3 then "Taxi" else "Sedan", x + 18, 258, i * 180, 0.97, "solid")
				shell:PivotTo(F(site.x + x + 18, pit + 1.66, site.z + 258) * A(0, i * math.pi, 0))
			end
		end
	end
	make("Rear wall", F(-330, pit + 11, 234), 151, 22, 2, slab, true, stone)
	make("Cantilever", F(-330, pit + 22, 265), 157, 1.5, 67, iron, true)
	legend(
		make("Pit fascia", F(-330, pit + 21, 297), 149, 6, 2, red, true),
		"01                  02                  03                  04",
		24,
		ivory
	)

	-- The motel's old drive-in screen faces south toward the arriving traffic.
	local screen = footing(308, -372, 132, 12, 0.2)
	for i = -2, 2 do
		make("Screen post", F(308 + i * 30, screen + 39, -372), 3, 78, 3, iron, true)
		make("Backstay", F(308 + i * 30, screen + 23, -387) * A(0.57, 0, 0), 1.6, 55, 2, iron, true)
	end
	make("Screen", F(308, screen + 47, -369), 131, 62, 4, ivory, true)
	make("Picture", F(308, screen + 47, -366.6), 119, 51, 1, oil, false)
	legend(make("Drive in", F(308, screen + 47, -365.8), 108, 37, 0.7, oil, false), "LAST EXIT\nDRIVE-IN", 98, gold)
	for i, v in
		{ { 262, -340, 7 }, { 288, -332, 1 }, { 327, -341, -9 }, { 358, -318, -17 }, { 261, -307, 10 }, { 316, -302, 3 } }
	do
		prop(if i % 2 == 0 then "Sedan" else "Van", v[1], v[2], v[3], 0.93, "solid")
	end

	shop.Parent = root
	return shop
end
