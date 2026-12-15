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
	legend(make("Shop sign", bay(97, 22, -96), 36, 6, 0.8, ivory, true), "TIRES   •   SERVICE", 70, oil)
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
	shop.Parent = root
	return shop
end
