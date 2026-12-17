-- Former filling station on the northeast corner of the I-20 interchange.
local F, A, V = CFrame.new, CFrame.Angles, Vector3.new
local rgb = Color3.fromRGB
local ivory, red, gold = rgb(226, 208, 165), rgb(161, 52, 34), rgb(226, 154, 46)
local iron, oil, slab = rgb(59, 65, 66), rgb(34, 37, 38), rgb(152, 140, 121)
local metal, steel, stone = Enum.Material.Metal, Enum.Material.CorrodedMetal, Enum.Material.Concrete
local quarter = math.pi / 2
local clubTime = 24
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
	if board.Name == "Advisory" then
		ink.TextScaled = true
	end
	ink.Font = Enum.Font.Highway
	ink.Parent = sign
	return ink
end
return function(root, g, site)
	local shop = Instance.new("Model")
	shop.Name = "Asphalt Comanches"
	shop.Parent = root
	local function ground(x, z)
		return g.required(site.x + x, site.z + z).Y
	end
	local function prop(id, x, z, yaw, scale, mode)
		return g.put(shop, id, site.x + x, site.z + z, yaw, scale, mode)
	end
	local function make(name, cf, w, h, d, c, solid, material, round)
		if g.checkpoint then
			g.checkpoint()
		end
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
	local function footing(x, z, w, d, offset, driveable)
		local lo, hi = math.huge, -math.huge
		local nx, nz = math.ceil(w / 24), math.ceil(d / 24)
		for i = -nx, nx do
			for j = -nz, nz do
				local y = ground(x + i * w / (2 * nx), z + j * d / (2 * nz))
				lo, hi = math.min(lo, y - 0.8), math.max(hi, y + offset)
			end
		end
		local base = make("Plinth", F(x, (lo + hi) / 2, z), w, hi - lo, d, slab, true, stone)
		-- Cab samples only terrain and tagged surfaces. Keep wheels on the shop floor.
		if driveable then
			base:AddTag("CountyDeck")
		end
		return hi
	end
	-- Short steel plates bridge the slab lips without cutting the shoulder.
	local function apron(x, y, z, w, d, yaw)
		local origin = F(x, y, z) * A(0, yaw or 0, 0)
		local function toe(offset)
			local point = origin * V(offset, 0, d)
			return ground(point.X, point.Z)
		end
		local endY = math.min(toe(-w / 2), toe(0), toe(w / 2)) - 0.18
		local fall = y - endY
		local frame = origin * F(0, -fall / 2, d / 2) * A(math.atan2(fall, d), 0, 0)
		local ramp = make(
			"Apron",
			frame * F(0, -0.25, 0),
			w,
			0.5,
			math.sqrt(d * d + fall * fall) + 0.15,
			iron,
			true,
			Enum.Material.DiamondPlate
		)
		ramp:AddTag("CountyDeck")
		for _, side in { -1, 1 } do
			make("Bay guide", frame * F(side * (w / 2 - 0.48), 0.02, 0), 0.65, 0.045, d - 2, gold, false)
		end
	end
	local function hand(x, y, z, angle)
		local robot = prop("Scrapper", x, z, angle, 0.92, "upright")
		robot:PivotTo(F(site.x + x, y, site.z + z) * A(0, math.rad(angle), 0))
	end
	local clocks = {}
	local function lapBoard(frame)
		local clock = legend(make("Lap clock", frame, 26, 7, 0.65, oil, false, steel), "", 76, gold)
		table.insert(clocks, clock)
	end
	local function tire(x, y, z)
		make("Retread", F(x, y, z) * A(0, 0, quarter), 1.25, 4, 4, oil, true, Enum.Material.SmoothPlastic, true)
		make("Bore", F(x, y + 0.64, z) * A(0, 0, quarter), 0.08, 2, 2, iron, false, metal, true)
	end
	-- Reviewed static kit, local floor at zero and entrance toward +Z.
	local station = game and game:GetService("ServerStorage"):FindFirstChild("ComancheStation")
	local function installStation()
		if not station or not station:IsA("Model") then
			return false
		end
		local count = 0
		for _, item in station:GetDescendants() do
			if item:IsA("LuaSourceContainer") then
				return false
			elseif item:IsA("BasePart") then
				count += 1
				local cf, half = item.CFrame, item.Size / 2
				for _, x in { -half.X, half.X } do
					for _, y in { -half.Y, half.Y } do
						for _, z in { -half.Z, half.Z } do
							local v = cf * V(x, y, z)
							if math.abs(v.X) > 45 or math.abs(v.Z) > 45 or v.Y < -1 or v.Y > 80 then
								return false
							end
						end
					end
				end
			end
		end
		if count == 0 then
			return false
		end
		local copy = station:Clone()
		local width = if station:GetAttribute("PackId") == "7924004700" then 41 else 90
		local y = footing(98, -98, width, 90, 0.08, true)
		local origin = F(site.x + 98, y, site.z - 98)
		for _, item in copy:GetDescendants() do
			if item:IsA("BasePart") then
				item.Anchored = true
				item.CanTouch = false
				item.CanQuery = item.CanCollide
				item.CFrame = origin * item.CFrame
			end
		end
		copy.Parent = shop
		if width == 41 then
			apron(77.5, y, -123, 23, 12, -quarter)
			apron(77.5, y, -93, 29, 16, -quarter)
			apron(118.5, y, -93, 29, 16, quarter)
			prop("Van", 137, -123, 17, 1, "solid")
			prop("Fence", 126, -137, -9, 1.1, "solid")
			prop("Drum", 123, -127, 3, 1)
			prop("Drum", 126, -125, 31, 0.9)
			prop("Crate", 124, -119, -12, 1.05, "solid")
			prop("Stripped", 55, -67, 63, 0.84, "solid")
			for i, point in { {54,-62}, {62,-70}, {74,-57}, {122,-60}, {126,-131}, {141,-120} } do
				prop("Gravel", point[1], point[2], i * 29, 1.3)
				prop("Brush", point[1]+2, point[2]-2, i * 47, 1.5)
			end
		else
			apron(98, y, -53, 32, 10)
		end
		return true
	end
	local function buildOriginalStation()
		-- Two service bays, one with the door buckled above the tow lane.
		local floor = footing(97, -118, 64, 44, 0.08, true)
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
		-- The club moved its dispatch office above the old service bays.
		-- Seat the recovered stock directly on the roof's top face.
		local function rooftop(key, x, z, yaw, scale)
			local item = prop(key, x, z, yaw, scale, "solid")
			item:PivotTo(F(site.x, 0, site.z) * bay(x, 20.9, z) * A(0, math.rad(yaw), 0))
		end
		rooftop("Shed", 113, -124, 180, 1.02)
		rooftop("AirUnit", 76, -134, 4, 0.87)
		rooftop("AirUnit", 87, -134, -3, 0.72)
		rooftop("Bench", 80, -111, -17, 0.94)
		rooftop("Cargo", 95, -121, 12, 0.88)
		rooftop("Crate", 101, -111, -7, 0.86)
		rooftop("Drum", 120, -109, 0, 0.86)
		rooftop("Drum", 124, -110, 0, 0.86)
		local mast = bay(72, 20.9, -120)
		make("Dispatch mast", mast * F(0, 17, 0), 1, 34, 1, iron, true)
		for i = 1, 3 do
			make("Aerial", mast * F(0, 29 + i * 1.5, 0) * A(0, 0.3, 0), 12 - i * 2, 0.22, 0.22, slab, false)
		end
		for _, x in { 68, 91, 124 } do
			make("Shade post", bay(x, 26, -108), 0.55, 10.2, 0.55, iron, true)
		end
		make("Shade rail", bay(96, 31, -108), 57, 0.6, 0.65, iron, false)
		make("Canvas fly", bay(80, 32, -114) * A(0.16, 0, 0), 25, 0.25, 13, rgb(126, 93, 59), false, Enum.Material.Fabric)
		local colors = make("Dispatch colors", mast * F(7.4, 22, 0), 14, 9, 0.28, red, false, Enum.Material.Fabric)
		legend(colors, "ASPHALT\nCOMANCHES", 95, ivory)
		local flank = make("Office plate", bay(122.1, 29, -123) * A(0, quarter, 0), 17, 6, 0.6, oil, false)
		legend(flank, "DISPATCH", 100, gold)
		make("Entablature", bay(97, 18, -97), 64, 5, 3, red, true)
		legend(make("Shop sign", bay(97, 22, -96), 36, 6, 0.8, ivory, true), "TIRES   /   SERVICE", 70, oil)
		make("Jam", bay(111, 13.6, -98) * A(0, 0, -0.08), 21.6, 4.6, 1, iron, true, steel)
		make("Stop strip", bay(111, 11.4, -98) * A(0, 0, -0.08), 21.6, 0.6, 1.2, gold, false)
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
		-- Rawls pays his crews in fuel and first claim on the wrecks.
		apron(111, floor, -96, 18, 9)
		hand(119, floor, -128, -58)
		legend(
			make("Rawls ledger", bay(111, 10, -137.5), 24, 9, 0.66, oil, false, steel),
			"CUTTER RAWLS   /   FUEL BOOK\n03     PAID IN SALVAGE\n04     OWES TWO CANS",
			69,
			ivory
		)
		local can = prop("Drum", 123, -134, 0, 0.9, "solid")
		can:PivotTo(F(site.x + 123, floor, site.z - 134))
		local spares = prop("Crate", 104, -133, 0, 0.55, "upright")
		spares:PivotTo(F(site.x + 104, floor + 4.6, site.z - 133) * A(0, 0.16, 0))
		lapBoard(bay(82, 10, -137.5))
		-- Butterfly canopy over two pump islands. The center lane is open.
		-- Leave turning room for the rear bumper when backing out to the grid.
		local roof = math.max(ground(67, -70), ground(122, -70)) + 18
		for _, s in { -1, 1 } do
			local x = if s < 0 then 67 else 122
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
		-- Ruined streamline marquee, supported by the original service bay lintel.
		for _, x in { 70, 89, 110, 126 } do
			make("Letter rack", bay(x, 27, -100), 0.6, 14, 1, iron, false, steel)
		end
		for _, h in { 25, 31 } do
			make("Marquee rail", bay(98, h, -100), 61, 0.7, 1, iron, false, steel)
		end
		for i, c in { "R", "E", "D", "R", "O", "C", "K", "E", "T" } do
			local x = 67 + i * 6 + (if i > 3 then 3 else 0)
			local cf = bay(x, 29, -99) * A(0, 0, if i == 6 then -0.34 else -0.055)
			local panel = make("Channel letter", cf, 6.1, 9, 0.6, iron, false, steel)
			panel.Transparency = 1
			local face = Instance.new("SurfaceGui")
			face.Face = Enum.NormalId.Back
			face.CanvasSize = Vector2.new(128, 188)
			face.LightInfluence = 0.72
			face.MaxDistance = 520
			face.Parent = panel
			local mark = Instance.new("TextLabel")
			mark.Size = UDim2.fromScale(1, 1)
			mark.BackgroundTransparency = 1
			mark.Font = Enum.Font.GothamBlack
			mark.TextSize = 161
			mark.Text = c
			mark.TextColor3 = if i == 6 then rgb(112, 62, 42) else rgb(199, 59, 31)
			mark.TextStrokeTransparency = 0.08
			mark.TextStrokeColor3 = rgb(57, 30, 24)
			mark.Parent = face
		end
		-- Torn outer corner, cantilevered over the abandoned pumps.
		local torn = F(143, roof + 1.85, -70) * A(0, -0.05, -0.19)
		make("Sagging soffit", torn, 24, 1.4, 28, slab, true, steel)
		make("Faded stripe", torn * F(0, 0, 14), 24, 2.7, 1, red, false, steel)
		for _, x in { -11, -3, 10 } do
			make("Canopy stringer", torn * F(17, 0, x), 18, 0.9, 1.3, iron, false, steel)
		end
		for i = 1, 5 do
			make("Peeling enamel", bay(64.65, 1.5 + i * 0.73, -105 - i * 4), 0.65, 1.6, 4.3, iron, false, steel)
		end
		local post = footing(53, -57, 6, 6, 0.7)
		-- Readable from both the Strawn fork and the east side of the interchange.
		local pylon = F(53, post, -57) * A(0, 0.76, 0.045)
		make("Roadside mast", pylon * F(0, 18.5, 0), 2, 38, 2, iron, true, steel)
		-- The old enamel header faces inbound traffic above the crew's tire board.
		local header = pylon * F(0, 37, -2) * A(0, math.pi, 0)
		legend(make("Station header", header, 28, 7, 2, ivory, true), "RED ROCKET", 114, red)
		for i = -1, 1 do
			local span = 5 + i * 1.5
			make("Speed stripe", header * F(-14 - span / 2, i * 2, 0), span, 1.1, 1, gold, false)
		end
		legend(make("Fuel sign", pylon * F(0, 28, 2), 22, 10, 2, red, true), "RED ROCKET\nLAST EXIT", 132, ivory)
		legend(
			make("Service turn", pylon * F(0, 28, -2) * A(0, math.pi, 0), 22, 10, 2, red, false, steel),
			"TIRES  /  SERVICE\nNEXT LEFT",
			92,
			ivory
		)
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
		prop("Stripped", 129, -47, -11, 0.82, "solid")
		prop("Oxide", 38, -76, 74, 0.89, "solid")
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
	end
	if not installStation() then
		buildOriginalStation()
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
	-- The painted stop line leaves the aisle to the wreck and trader open.
	for i = 0, 3 do
		local strip = road(45, 20 + 8 * i, 20, 8, oil)
		for _, side in { -8, 8 } do
			make("Freight stripe", strip * F(side, 0.38, 0), 0.6, 0.1, 7.6, gold, false)
		end
		if i == 3 then
			make("Unload line", strip * F(0, 0.38, 2), 16, 0.1, 1, ivory, false)
		end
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
	local function gantry(x, name, fromService)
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
				if s == 1 and fromService then fromService else name,
				80,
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
	gantry(-457, "DRAG STRIP   //   GRID")
	gantry(-171, "SERVICE   /   EAST", "<<  RACE RAMP")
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
	local pit = footing(-330, 261, 153, 58, 0.17, true)
	for i = 0, 4 do
		local x = -404 + i * 37
		make("Bay portal", F(x, pit + 11, 287), 2.5, 22, 3, iron, true)
		make("Portal paint", F(x, pit + 4, 287), 2.8, 6, 3.2, red, true)
		if i < 4 then
			-- The empty bay has its lift arms folded clear of a stock pickup.
			local guide, tray = if i == 2 then 10 else 6, if i == 2 then 9 else 5
			for _, s in { -1, 1 } do
				make("Lift guide", F(x + 18 + s * guide, pit + 4, 257), 1.6, 8, 2.5, gold, true)
				make("Lift tray", F(x + 18 + s * tray, pit + 1.3, 258), 4, 0.7, 20, iron, true)
			end
			if i ~= 2 then
				local shell = prop(
					if i == 0 then "Buggy" elseif i == 3 then "Stripped" else "Husk",
					x + 18,
					258,
					i * 180,
					0.97,
					"solid"
				)
				shell:PivotTo(F(site.x + x + 18, pit + 1.66, site.z + 258) * A(0, i * math.pi, 0))
			end
		end
	end
	make("Rear wall", F(-330, pit + 11, 234), 151, 22, 2, slab, true, stone)
	make("Cantilever", F(-369, pit + 22, 265), 79, 1.5, 67, iron, true, steel)
	make("Remaining roof", F(-275, pit + 22, 265), 39, 1.5, 67, iron, true, steel)
	make("Sheared sheet", F(-310, pit + 17, 242) * A(0.52, 0, -0.12), 32, 1.2, 23, slab, true, steel)
	for _, x in { -330, -293 } do
		make("Exposed rafter", F(x, pit + 22, 265), 1.7, 2, 67, iron, true, steel)
	end
	make("Rear girder", F(-311, pit + 22, 234), 38, 2, 2, iron, true, steel)
	-- Leave the west corner of the apron free for pickups reversing out of 03.
	for i, x in { -401, -363, -338, -289 } do
		prop("Drum", x, 300, 21 * i, 1)
		prop("Crate", x + 4, 302, 17 * i, 1.13, "solid")
	end
	legend(
		make("Pit fascia", F(-330, pit + 21, 297), 149, 6, 2, red, true),
		"01                  02                  03                  04",
		24,
		ivory
	)

	-- Bay 03 stays open. Two service bots work the salvage line on either side.
	apron(-312, pit, 290, 24, 14)
	hand(-394, pit, 263, -22)
	hand(-340, pit, 254, 22)
	for _, x in { -395, -344, -270 } do
		local drum = prop("Drum", x, 240, 0, 1, "solid")
		drum:PivotTo(F(site.x + x, pit, site.z + 240))
	end
	legend(
		make("Outrider board", F(-386, pit + 11, 235.5), 30, 9, 0.7, red, false, steel),
		"OUTRIDERS\nFIRST PICK   /   NO CREDIT",
		72,
		ivory
	)
	for _, x in { -361, -338 } do
		make("Clock stay", F(x, pit + 26, 296), 0.75, 10, 0.8, iron, false, steel)
	end
	lapBoard(F(-349.5, pit + 29, 296.7))
	-- The wreck over Bay 04 is the club trophy. Its legs bear directly on
	-- the two front portals through the surviving section of the roof.
	local rack = F(-274.5, pit + 22.75, 290)
	for _, side in { -1, 1 } do
		make("Trophy stanchion", rack * F(18.5 * side, 5.5, 0), 1.6, 11, 3, iron, true, steel)
		make("Trophy brace", rack * F(15.5 * side, 8, 0) * A(0, 0, side * 0.785), 1, 8.6, 1, iron, false)
	end
	make("Trophy carrier", rack * F(0, 11.75, 0), 40, 1.5, 12, iron, true, Enum.Material.DiamondPlate)
	local crown = prop("Husk", -274.5, 287, 90, 1.78, "solid")
	crown:PivotTo(F(site.x, 0, site.z) * rack * F(0, 12.3, 0) * A(0, quarter, 0))
	local plate = make("Tin Crown", rack * F(0, 6.75, 5.9) * A(0.15, 0, 0), 34, 10, 0.9, oil, false)
	local champion = legend(plate, "", 80, gold)
	local approach = F(-216, ground(-216, 48), 48) * A(0, -quarter - 0.93, 0)
	make("Trial post", approach * F(0, 6, 0), 1.4, 15, 1.4, iron, true, steel)
	local trial = legend(make("Trial rules", approach * F(0, 11, 1.05), 26, 10, 0.75, red, true, steel), "", 67, ivory)
	local function update()
		local seconds = root:GetAttribute("LastExitBest")
		local result = if seconds then string.format("%.1f", seconds) else nil
		local text = "LAST EXIT   /   BEST\n" .. (if result then result .. " SEC" else "OPEN   --.-")
		for _, clock in clocks do
			clock.Text = text
		end
		-- Score to the same precision as the timing boards. Rawls keeps ties.
		-- 23.95 can print as 23.9 even when multiplying by ten rounds to 240.
		local crew = result and (tonumber(result) or clubTime) < clubTime
		local holder = if crew then "CREW" else "RAWLS"
		local target = if crew then result else string.format("%.1f", clubTime)
		champion.Text = string.format("TIN CROWN\n%s   /   %s SEC", holder, target)
		trial.Text = string.format("I-20   /   TIN CROWN\nBEAT %s   %s SEC\n5 SCRAP   /   90 SEC", holder, target)
		plate.Color = if crew then red else oil
		champion.TextColor3 = if crew then ivory else gold
	end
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
		{
			{ 262, -340, 7 },
			{ 288, -332, 1 },
			{ 327, -341, -9 },
			{ 358, -318, -17 },
			{ 261, -307, 10 },
			{ 316, -302, 3 },
		}
	do
		prop(if i % 2 == 0 then "Sedan" else "Van", v[1], v[2], v[3], 0.93, "solid")
	end

	-- I-20 cloverleaf. The last span is patched over the broken concrete teeth.
	local deck = Instance.new("Model")
	deck.Name = "TrackDeck"
	local high = -math.huge
	for _, d in { -20, 0, 20 } do
		for _, x in { -50, 16, 50, 84 } do
			high = math.max(high, ground(x, 72 + d) + 31)
		end
	end
	local deckWidth = 32
	local barrierOffset = deckWidth / 2 - 0.8
	local previous = V(96, high, 72)
	local function link(nextPoint, extra)
		local mid = (previous + nextPoint) * 0.5
		local cf = CFrame.lookAt(mid, nextPoint)
		local length = (nextPoint - previous).Magnitude
		local roadbed =
			make("Asphalt", cf * F(0, -0.4, 0), deckWidth, 0.8, length + extra, oil, true, Enum.Material.Asphalt)
		roadbed.Parent = deck
		make("Deck edge", cf * F(0, -2, 0), deckWidth, 2.4, length + extra, slab, true, stone)
		make("Worn stripe", cf * F(0, 0.04, 0), 0.55, 0.08, math.min(12, length * 0.65), gold, false)
		for _, side in { -1, 1 } do
			make("Barrier", cf * F(barrierOffset * side, 1, 0), 1.2, 2.2, length + extra, slab, true, stone)
		end
		previous = nextPoint
		return cf
	end
	-- Dead sodium lights, bolted through the outer parapet. The struck mast
	-- folds away from the traffic lane and has lost its fixture.
	local function streetlight(span, lean, broken)
		local base = span * F(-barrierOffset, 2, 0)
		make("Lamp shoe", base, 1.6, 0.8, 1.9, iron, false, steel)
		local mast = base * A(0, 0, lean)
		local h = if broken then 8 else 22
		make("Light standard", mast * F(0, h / 2, 0), 0.72, h, 0.72, iron, false, steel)
		if broken then
			make("Buckled mast", mast * F(0, h, 0) * A(0, 0, 1.42) * F(0, 6, 0), 0.6, 12, 0.6, iron, false, steel)
			return
		end
		local arm = mast * F(0, h, 0) * A(0, 0, 0.23)
		make("Swan neck", arm * F(4, 0, 0), 9, 0.48, 0.48, iron, false, steel)
		local hood = arm * F(9, 0, 0) * A(0, 0, -0.23)
		make("Lamp hood", hood, 4.2, 0.9, 1.85, slab, false, steel)
		make("Clouded lens", hood * F(0, -0.58, 0), 3.6, 0.42, 1.46, ivory, false, Enum.Material.Glass)
	end
	local function support(pos)
		local y = ground(pos.X, pos.Z) - 1
		local h = pos.Y - y - 3
		if h > 2 then
			make("Fluted pier", F(pos.X, y + h / 2, pos.Z), 6, h, 6, slab, true, stone)
			make("Pier collar", F(pos.X, y + h - 2, pos.Z), 11, 4, 11, iron, true, steel)
		end
	end
	streetlight(link(V(154, high, 72), 0.25), 0.035, false)
	support(previous)
	local exitHeight = math.min(ground(20, 178), ground(20, 192), ground(20, 206)) - 0.4
	local entry = math.max(high - 5, exitHeight + 14)
	local chords = 18
	local step = math.pi / chords
	local quarterJoint = math.floor(chords / 4)
	for j = 1, chords do
		local a = j * step
		local span = link(V(154 + 60 * math.sin(a), high + (entry - high) * j / chords, 132 - 60 * math.cos(a)), 4.2)
		if j == 4 or j == 10 or j == 16 then
			streetlight(span, if j == 10 then 0.34 else 0.004 * j, j == 10)
		end
		-- Set piers under the joints nearest the quarter turns and under the exit joint.
		if j == quarterJoint or j == chords / 2 or j == chords - quarterJoint or j == chords then
			support(previous)
		end
		if j % 3 == 2 then
			local markerPost = span * V(-barrierOffset - 0.2, 0, 0)
			local cf = F(markerPost) * A(0, -(a - step / 2) - 1.02, 0)
			make("Curve stake", cf * F(0, 4, 0), 0.6, 10, 0.6, iron, true, steel)
			legend(make("Advisory", cf * F(0, 6.4, 0), 8, 6, 0.6, oil, false), ">>", 350, gold)
		end
	end
	link(V(20, exitHeight, 192), 0.35)
	support(V(87, (entry + exitHeight) * 0.5, 192))
	-- Drivers from Strawn leave the highway at the old interstate fork.
	-- The crew reused crosswalk hardware where the spur crosses the drag strip.
	-- Angle the frame between the diagonal approach and the straight return from the pits.
	local fork = F(-187, ground(-187, -307), -307) * A(0, -math.pi + math.rad(17), 0)
	for _, side in { -1, 1 } do
		local leg = fork * F(12 * side, 0, 0)
		local foot = ground(leg.X, leg.Z) - 1.2
		local h = fork.Y + 26 - foot
		make("Fork upright", F(leg.X, foot + h / 2, leg.Z) * fork.Rotation, 1.2, h, 1.2, iron, true, steel)
	end
	legend(
		make("Club colors", fork * F(0, 21, 1), 34, 10, 0.8, red, false, steel),
		"ASPHALT COMANCHES\nSERVICE   /   RUN >>",
		69,
		ivory
	)
	legend(
		make("Strawn turn", fork * F(0, 21, -1) * A(0, math.pi, 0), 34, 10, 0.8, oil, false, steel),
		"<<  STRAWN\nEAST GATE",
		91,
		ivory
	)
	local function salvage(key, x, z, yaw, tint)
		local item = prop(key, x, z, yaw, 1, "solid")
		local mesh = item:FindFirstChildWhichIsA("BasePart")
		local finish = mesh:FindFirstChildOfClass("SurfaceAppearance")
		if finish then
			finish.Color = tint
		end
	end
	salvage("StreetSignal", -211, 18, 174, rgb(172, 142, 106))
	salvage("StreetBarrel", -225, 26, 19, rgb(219, 176, 118))
	salvage("StreetBarrel", -217, 94, 7, rgb(198, 141, 93))
	salvage("StreetBarrel", -205, 97, -31, rgb(230, 191, 135))
	-- Steel timing portals use the same elevations as the two ramp spans.
	local low = math.min(ground(-198, 52), ground(-198, 72), ground(-198, 92)) - 1
	local function portal(x, z, y, yaw, half, caption)
		local frame = F(x, y, z) * A(0, yaw, 0)
		for _, s in { -1, 1 } do
			local leg = frame * F(s * half, 0, 0)
			make("Timing upright", leg * F(0, 8, 0), 1.4, 18, 1.5, iron, true, steel)
			make("Safety paint", leg * F(0, 3, 0), 1.5, 3, 1.6, gold, false)
			make("Knee brace", leg * F(-s * 2.5, 12, 0) * A(0, 0, s * 0.77), 0.9, 7, 1, iron, false)
		end
		make("Gantry truss", frame * F(0, 16, 0), 2 * half + 2, 4, 2, red, true, steel)
		local board = make("Race legend", frame * F(0, 16, 1.1), 2 * half - 2, 4.7, 0.4, oil, false)
		legend(board, caption, 72, ivory)
		for i = -3, 3 do
			make("Timing stripe", frame * F(i * 3, 13.55, 1.2), 3, 0.7, 0.35, if i % 2 == 0 then ivory else iron, false)
		end
	end
	portal(-145, 72, low + (high - low) * 53 / 148, -quarter, 18, "LAST EXIT  /  START")
	portal(48, 192, exitHeight + (entry - exitHeight) * 28 / 134, quarter, deckWidth / 2 - 0.5, "FINISH")
	local function marker(x, z, yaw, label, paint, reverse, textSize)
		local frame = F(x, ground(x, z), z) * A(0, yaw, 0)
		local lift = if reverse then 10 else 0
		make("Pit marker post", frame * F(0, 5 + lift / 2, 0), 0.85, 12 + lift, 0.85, iron, true, steel)
		local function mount(cf, text, color)
			local h = if text:find("\n") then 8 else 5
			local board = make("Directions", cf * F(0, 9 + lift, 0.55), 22, h, 0.45, color, false)
			legend(board, text, textSize or 86, ivory)
			return board
		end
		local front = mount(frame, label, paint)
		if reverse then
			mount(frame * A(0, math.pi, 0), reverse, oil)
		end
		return front
	end
	-- The shop roof hides the service mast from the north freight road.
	marker(28, -214, math.pi - math.atan(230 / 814), "I-20 LOOP\nPIT ROW", red, "WATTZ\nFREIGHT RD")
	local unloading = "LAST EXIT MARKET\nFREIGHT  /  UNLOAD"
	local board = marker(63, 46, -3 * math.pi / 4, unloading, red, nil, 60)
	-- The market is installed before the district streams in. The freight bay
	-- stays usable even when the repair crew has no power.
	local market = root:FindFirstChild("Last Exit Market")
	local marketSignal, planSignal
	if market then
		local cap = F(-site.x, 0, -site.z) * board.CFrame * F(0, 4.25, 0)
		make("Signal hood", cap, 22.4, 0.5, 1.4, iron, false, steel)
		local bar = make("Market signal", cap * F(0, -0.55, 0.4), 20, 0.6, 0.3, oil, false)
		local assignment, detail
		local function deploy(plan)
			if assignment == plan then
				return
			end
			assignment = plan
			if detail then
				detail:Destroy()
				detail = nil
			end
			if plan == 0 then
				return
			end
			detail = Instance.new("Folder")
			detail.Name = "Loop crew"
			local function place(id, role, x, z, yaw, scale)
				local asset = g.put(detail, id, site.x + x, site.z + z, yaw, scale, "upright")
				asset.Name = role
				if id == "Scrapper" then
					asset.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
					asset:SetAttribute("DistrictRole", asset.Name)
					asset:SetAttribute("DistrictFaction", 6)
					asset:AddTag("DistrictStaff")
				end
			end
			if plan == 1 then
				-- Stage parcels east of the driver's aisle and unload stripe.
				place("Crate", "Outbound freight", 68, 33, -7, 0.64)
				place("Crate", "Parcel", 72, 36, 12, 0.46)
				place("Meter", "Dispatch box", 76, 33, -83, 0.9)
				place("Scrapper", "Loader", 64, 33, 77, 0.96)
				place("Scrapper", "Dispatcher", 73, 32, 72, 1)
			else
				-- Keep the marshal and spare tires north of both launch lanes.
				place("StreetBarrel", "Timing barrel", -202, 37, 14, 0.95)
				place("Scrapper", "Marshal", -198, 39, -8, 1)
				place("Tire", "Front spare", -192, 36, -16, 0.84)
				place("Tire", "Rear spare", -186, 34, 8, 0.93)
				place("Scrapper", "Tire hand", -190, 40, 157, 0.96)
			end
			detail.Parent = shop
		end
		local function power()
			local open = market:GetAttribute("Stage") == "open"
			local choice = market:GetAttribute("LoopPlan")
			local plan = if open and (choice == 1 or choice == 2) then choice else 0
			deploy(plan)
			bar.Material = if open then Enum.Material.Neon else metal
			bar.Color = if plan == 2 then gold elseif open then rgb(140, 237, 162) else oil
			board.Color = if open then rgb(34, 77, 60) else red
			board.Paint.LightInfluence = if open then 0 else 0.5
			local bonus = if plan == 1 then "\nAUTO CARAVANS +20%" elseif plan == 2 then "\nVEHICLES +10%" else ""
			board.Paint.Lettering.TextSize = if plan == 0 then 60 else 48
			board.Paint.Lettering.Text = if open then unloading .. "\nREPAIRS OPEN" .. bonus else unloading
		end
		marketSignal = market:GetAttributeChangedSignal("Stage"):Connect(power)
		planSignal = market:GetAttributeChangedSignal("LoopPlan"):Connect(power)
		power()
	end
	-- Follow the diner shoulder south, then pass the open third bay.
	marker(-73, 175, quarter, "<<  PIT ROW", red)
	marker(-69, 325, math.pi, "03  LIFT    >>\n04  CROWN  >>", red)
	marker(-241, 339, -quarter, "<<  REJOIN\n<<  BONEYARD", oil, "BONEYARD  >>")
	marker(-259, 58, 0, "BONEYARD  ↑\nRACE  >>", oil)
	marker(-257, 87, math.pi, "<<  RACE START", red)
	update()
	deck.Parent = root
	local scoreboard = root:GetAttributeChangedSignal("LastExitBest"):Connect(update)
	shop:GetPropertyChangedSignal("Parent"):Once(function()
		scoreboard:Disconnect()
		if marketSignal then
			marketSignal:Disconnect()
			planSignal:Disconnect()
		end
	end)
	return shop
end
