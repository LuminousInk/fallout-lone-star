-- The late shift never made the last showing. Each roadside scene fits one streamed tile.
local V, F = Vector3.new, CFrame.new
local face = require(script.Parent.Signs).face
local iron = Color3.fromRGB(98, 72, 52)
local oxide = Enum.Material.CorrodedMetal
local function steel(model, name, cf, size, color)
	local part = Instance.new("Part")
	part.Name, part.CFrame, part.Size = name, cf, size
	part.Anchored, part.CanTouch = true, false
	part.CanCollide, part.CanQuery, part.CastShadow = false, false, false
	part.Color, part.Material = color, oxide
	part.Parent = model
	return part
end
local function sign(model, ground)
	local frame = CFrame.lookAt(V(1094, 0, -3819), V(19, 0, -4519))
	local cap = ground.required(1094, -3819).Y + 19
	local sill = cap - 11.8
	for _, x in { -9, 9 } do
		local point = frame * V(x, 0, 0)
		local base = ground.required(point.X, point.Z).Y - 1
		steel(model, "Standard", frame * F(x, (base + sill) / 2, 0), V(0.85, sill - base, 0.85), iron)
	end
	local cf = frame * F(0, cap - 6, 0)
	local board = steel(model, "Saddle turn", cf, V(29, 12, 0.85), Color3.fromRGB(36, 71, 65))
	board.Material = Enum.Material.Metal
	face(board, Enum.NormalId.Front, "STARLITE  \u{2196}", "WATTZ  \u{2198}")
	face(board, Enum.NormalId.Back, "PHANTOM  \u{2191}", "VIA DRY JACK")
	steel(model, "Rust cap", cf * F(0, 6.04, 0), V(30, 0.4, 1.4), iron)
	ground.put(model, "Stripped", 1084, -3825, 123, 0.88, "solid")
	ground.put(model, "Snag", 1105, -3827, -32, 1.55, "scatter")
	ground.put(model, "Talus", 1102, -3824, -8, 0.54, "scatter")
	ground.put(model, "Branch", 1066, -3827, 79, 0.8, "scatter")
	ground.put(model, "Scree", 1078, -3815, 52, 0.79, "scatter")
	ground.put(model, "Gravel", 1089, -3814, 45, 1.28, "scatter")
	ground.put(model, "Fence", 1065, -3823, -28, 1.25, "solid")
	ground.put(model, "Fence", 1073, -3818, -46, 1, "solid")
	ground.put(model, "Drum", 1068, -3824, 17, 0.85, "solid")
	ground.put(model, "Brush", 1087, -3815, 12, 2.6, "scatter")
	ground.put(model, "Brush", 1084, -3816, 0, 1.3, "scatter")
	ground.put(model, "Brush", 1069, -3820, 67, 1.8, "scatter")
	ground.put(model, "Litter", 1091, -3811, 17, 0.8, "scatter")
end

-- Reclaimed telephone poles carry the wide boards. Seat both independently
-- and use the shorter pole for the clamps on sloping verges.
local function highBoard(model, ground, name, x, z, yaw, scale)
	local cf = F(x, 0, z) * CFrame.Angles(0, math.rad(yaw), 0)
	local top = math.huge
	for _, side in { -1, 1 } do
		local p = cf * V(20.5 * side, 0, 0)
		local _, base, size = ground.put(model, "Pole", p.X, p.Z, yaw, scale, "upright")
		top = math.min(top, base.Y + size.Y)
	end
	local center = cf * F(0, top - 15, 0)
	local plate = steel(model, name, center, V(30, 13, 0.82), Color3.fromRGB(37, 69, 64))
	plate.Material = Enum.Material.Metal
	for _, dy in { -6.52, 6.52 } do
		steel(model, "Clamp", center * F(0, dy, 0), V(42.5, 0.65, 1.2), iron)
	end
	return plate
end

-- The two returning roads share the west sign but need different turns.
local function divide(model, ground)
	local plate = highBoard(model, ground, "Return fork", 1258, -3641, -45, 1)
	face(plate, Enum.NormalId.Front, "DRY JACK  ↗", "←  WATTZ")
	face(plate, Enum.NormalId.Back, "↖  DRY JACK", "STARLITE  →")
end

local function vergeBoard(model, ground, name, frame, color)
	local top = ground.required(frame.X, frame.Z).Y + 15
	for _, dx in { -7, 7 } do
		local p = frame * V(dx, 0, 0)
		local base = ground.required(p.X, p.Z).Y - 1
		steel(model, "Upright", frame * F(dx, (base + top) / 2, 0), V(0.6, top - base, 0.6), iron)
	end
	local center = frame * F(0, top - 4.5, 0)
	steel(model, "Rain lip", center * F(0, 5.1, 0), V(23, 0.4, 1.35), iron)
	return steel(model, name, center, V(22, 10, 0.88), color)
end

-- A dry radiator shop halfway down the long grade. The tank pair breaks
-- the skyline in both directions. Nothing here adds a pin or a reward.
local function radiator(model, g)
	g.put(model, "HeaderTank", 1486, -2240, -16, 1.75, "building")
	g.put(model, "HeaderTank", 1498, -2226, 26, 1.31, "building")
	g.put(model, "Shed", 1480, -2266, -110, 1.1, "building")
	g.put(model, "Stripped", 1514, -2263, -38, 1.05, "solid")
	g.put(model, "Tire", 1508, -2253, 72, 0.86, "scatter")
	g.put(model, "Drum", 1496, -2256, 42, 1.13, "solid")
	g.put(model, "Cistern", 1480, -2224, -21, 1.06, "solid")
	g.put(model, "Fence", 1474, -2233, 78, 1.24, "solid")
	g.put(model, "Fence", 1473, -2243, 93, 1.15, "solid")
	g.put(model, "Tumble", 1477, -2236, 24, 1.2, "scatter")
	g.put(model, "Brush", 1473, -2249, 17, 3.5, "scatter")
	g.put(model, "Litter", 1511, -2236, 64, 0.83, "scatter")
	g.put(model, "Brush", 1522, -2241, -35, 2.1, "scatter")
	local frame = F(1518, 0, -2220) * CFrame.Angles(0, math.rad(14.5), 0)
	local ad = vergeBoard(model, g, "Radiator service", frame, Color3.fromRGB(119, 57, 39))
	face(ad, Enum.NormalId.Front, "RADIATORS", "WATER  5¢")
	face(ad, Enum.NormalId.Back, "WATER  5¢", "SOLD OUT")
end

-- Southbound drivers crest the railway just before the junction. Keep
-- the bottom line above the crest and the whole structure west of traffic.
local function freightSplit(model, g)
	local plate = highBoard(model, g, "Freight fork", 1822, 525, -20, 1.34)
	face(plate, Enum.NormalId.Front, "←  WATTZ", "I-20  ↑")
	face(plate, Enum.NormalId.Back, "SADDLE  ↑", "WATTZ  →")
end

local function freightReturn(model, g)
	local frame = F(1997, 0, 570) * CFrame.Angles(0, math.rad(-87), 0)
	local blade = vergeBoard(model, g, "County turn", frame, Color3.fromRGB(47, 73, 65))
	face(blade, Enum.NormalId.Front, "SADDLE  →", "←  I-20")
	face(blade, Enum.NormalId.Back, "WATTZ  ↑", "FREIGHT ROAD")
	g.put(model, "Hulk", 1972, 579, 99, 1.02, "solid")
	g.put(model, "Brush", 1980, 585, 11, 3.15, "scatter")
	g.put(model, "Tire", 1987, 583, 57, 0.9, "scatter")
	g.put(model, "Snag", 1966, 566, 30, 1.4, "scatter")
end

-- Abandoned double crossing. Reuse the City Props poles on the two
-- outside shoulders. Both marks face the oncoming lane.
local function crossbuck(x, z, yaw, plateHeight)
	return function(model, g)
		local _, post = g.put(model, "Pole", x, z, yaw, 0.57, "upright")
		local paint = Color3.fromRGB(190, 170, 129)
		for i, angle in { -32, 32 } do
			local cf = post * F(0, 13.6, -0.68 - i * 0.28) * CFrame.Angles(0, 0, math.rad(angle))
			local slat = steel(model, "Crossbuck", cf, V(12.2, 1.55, 0.26), paint)
			slat.Material = Enum.Material.Wood
		end
		local count = steel(model, "Track count", post * F(0, plateHeight or 7, -0.97), V(8.5, 2.4, 0.34), iron)
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.CanvasSize = Vector2.new(425, 120)
		gui.MaxDistance = 220
		gui.LightInfluence = 0.62
		local text = Instance.new("TextLabel")
		text.BackgroundTransparency = 1
		text.Size = UDim2.fromScale(1, 1)
		text.Font = Enum.Font.Highway
		text.TextSize = 76
		text.TextColor3 = paint
		text.Text = "2 TRACKS"
		text.Parent = gui
		gui.Parent = count
	end
end

local function lastShift(model, ground)
	local function put(key, x, z, yaw, scale, mode)
		return ground.put(model, key, x, z, yaw, scale, mode or "solid")
	end
	put("Bus", 1982, -3410, 74, 1)
	put("Husk", 2019, -3399, 58, 1.17)
	put("Couch", 1973, -3392, 188, 0.86)
	put("Cargo", 1992, -3392, -14, 0.77)
	put("Litter", 1984, -3396, -11, 0.92, "scatter")
	-- The stranded crew used the bus and two short fence panels as a windbreak.
	put("Fence", 1966, -3393, 75, 1.05)
	put("Fence", 1966, -3401, 100, 1)
	put("StreetBarrel", 1969, -3398, 18, 0.94)
	put("NewsRack", 2001, -3398, -35, 0.9)
	put("Drum", 1997, -3395, 27, 0.8)
	put("Litter", 2009, -3397, 53, 0.76, "scatter")
	put("Gravel", 1979, -3391, -32, 0.9, "scatter")
	put("Scree", 1995, -3387, 60, 0.88, "scatter")
	put("Scree", 2023, -3393, -20, 0.94, "scatter")
	put("Branch", 1964, -3388, 61, 0.76, "scatter")
	put("Snag", 1953, -3401, 12, 1.55, "scatter")
	put("Talus", 1957, -3398, 71, 0.57, "scatter")
	put("Brush", 1960, -3419, 40, 2.4, "scatter")
	put("Brush", 1970, -3387, 12, 2.15, "scatter")
	put("Brush", 1968, -3386, 75, 1.3, "scatter")
	put("Brush", 1997, -3392, 8, 2.9, "scatter")
	put("Brush", 1999, -3390, 24, 1.55, "scatter")
	put("Brush", 2016, -3393, 11, 2.5, "scatter")
	-- Two surviving telephone lines sag between the porcelain end pins.
	local function pole(x, z, yaw, scale)
		local mast = put("Pole", x, z, yaw, scale)
		local beam = mast:FindFirstChildWhichIsA("BasePart")
		local pins = {}
		for _, endX in { -6, 6 } do
			local pin = Instance.new("Attachment")
			pin.CFrame = F(endX * scale, beam.Size.Y / 2 - 2.25 * scale, 0.73 * scale)
			pin.Parent = beam
			table.insert(pins, pin)
		end
		return pins
	end
	local west, east = pole(1960, -3445, 73, 1), pole(2025, -3433, 80, 0.91)
	for i, pin in west do
		local line = Instance.new("Beam")
		line.Name = "Last shift phone line"
		line.Attachment0, line.Attachment1 = pin, east[i]
		line.Width0, line.Width1 = 0.13, 0.13
		-- The end tangents follow the span, even on sloping terrain.
		local a, b = pin.Parent.CFrame, east[i].Parent.CFrame
		local span = (b * east[i].CFrame).Position - (a * pin.CFrame).Position
		local dip = Vector3.yAxis * (7 + i * 2)
		local down, up = span / 3 - dip, span / 3 + dip
		local function tangent(attachment, base, direction)
			local axis = base:VectorToObjectSpace(direction.Unit)
			local normal = axis:Cross(Vector3.yAxis).Unit
			attachment.CFrame = CFrame.fromMatrix(attachment.CFrame.Position, axis, normal:Cross(axis), normal)
		end
		tangent(pin, a, down)
		tangent(east[i], b, up)
		line.CurveSize0, line.CurveSize1 = down.Magnitude, up.Magnitude
		line.Segments = 22
		line.FaceCamera, line.LightInfluence, line.LightEmission = true, 1, 0
		line.Color = ColorSequence.new(Color3.fromRGB(48, 40, 34))
		line.Transparency = NumberSequence.new(0)
		line.Parent = pin
	end
	local drum, base, span = put("FireDrum", 1980, -3390, 0, 0.75)
	-- The original light and effects are stripped at import. A low fire
	-- marks this campsite from the road without a shadow-casting light.
	local rim = Instance.new("Attachment")
	local part = drum:FindFirstChildWhichIsA("BasePart")
	rim.CFrame = part.CFrame:ToObjectSpace(base * F(0, span.Y - 0.65, 0))
	rim.Parent = part
	local fire = Instance.new("Fire")
	fire.Size, fire.Heat = 4.1, 4
	fire.Parent = rim
end

-- Well 17 closed before the company housing emptied out. Leave a walkable
-- lane between the three blocks and sightlines from the road to the pump.
local function oilRow(model, ground)
	local function put(key, x, z, yaw, scale, mode)
		return ground.put(model, key, x, z, yaw, scale, mode or "solid")
	end
	put("Tenement", 3231, 811, 8, 1.27, "building")
	put("Tenement", 3279, 797, 177, 0.94, "building")
	put("Tenement", 3305, 836, -83, 1.03, "building")
	put("Masonry", 3221, 834, 13, 0.69)
	put("HeaderTank", 3256, 788, 11, 1.35, "building")
	put("Cistern", 3293, 818, 51, 0.96)
	put("Tin", 3289, 823, 22, 0.78)
	put("DryElm", 3313, 866, 82, 1.08, "scatter")
	put("OilBarrel", 3249, 826, 28, 0.7)
	put("OilBarrel", 3251, 830, 5, 0.65)
	put("Litter", 3242, 833, 45, 1.1, "scatter")
	put("Stripped", 3238, 855, -49, 1)
	put("Husk", 3286, 866, 110, 1.27)
	put("Tire", 3277, 870, 23, 0.62)
	put("Tumble", 3248, 865, 12, 0.7, "scatter")
	put("Tumble", 3283, 858, 42, 0.48, "scatter")
	put("Couch", 3272, 819, 186, 1.16)
	put("Brush", 3248, 857, 31, 3.7, "scatter")
	put("Brush", 3246, 860, 72, 2.8, "scatter")
	put("Brush", 3227, 862, 22, 3.2, "scatter")
	put("Scree", 3251, 862, 37, 0.79, "scatter")
	put("Scree", 3288, 872, 11, 0.68, "scatter")
	put("Brush", 3293, 867, 0, 3.9, "scatter")
	put("Brush", 3296, 864, 11, 2.1, "scatter")
	put("Brush", 3295, 857, 94, 3.2, "scatter")
	put("Fence", 3299, 855, 86, 1.2)
	put("Fence", 3307, 854, 109, 0.96)
	put("Gravel", 3268, 845, 15, 1.42, "scatter")
	local _, frame = put("Pole", 3216, 862, 0, 1, "upright")
	local meter, mount = put("Meter", 3216, 862, 0, 1)
	for _, part in meter:GetChildren() do
		part.CFrame = frame * F(0, 2, 0.9) * mount:ToObjectSpace(part.CFrame)
	end
	local board = Instance.new("Part")
	board.Name = "Housing notice"
	board.Anchored, board.CanTouch, board.CanCollide, board.CanQuery, board.CastShadow =
		true, false, false, false, false
	board.Material, board.Color = oxide, Color3.fromRGB(100, 48, 31)
	board.Size, board.CFrame = V(14, 6, 0.35), frame * F(0, 9, 0.8)
	board.Parent = model
	face(board, Enum.NormalId.Back, "LEASE   17", "NO BACK PAY")
end

local function lastWell(model, ground)
	local jack = ground.put(model, "Horsehead", 3145, 827, -11, 1, "building")
	for _, part in jack:GetChildren() do
		part.Material = oxide
		part.Color = if part.Color.R > 0.48 then Color3.fromRGB(146, 74, 36) else iron
		part.Reflectance = 0
		if part:IsA("UnionOperation") then
			part.UsePartColor = true
		end
	end
	ground.put(model, "Oxide", 3155, 873, 19, 1.15, "solid")
	ground.put(model, "Tire", 3167, 877, 80, 0.66, "scatter")
	ground.put(model, "Boiler", 3103, 852, -25, 0.86, "solid")
	ground.put(model, "OilBarrel", 3119, 847, 15, 0.76, "solid")
	ground.put(model, "Valve", 3120, 851, 48, 1, "scatter")
	ground.put(model, "Tumble", 3162, 879, 90, 0.6, "scatter")
	ground.put(model, "Brush", 3151, 878, 80, 3.4, "scatter")
	ground.put(model, "Brush", 3148, 877, 41, 1.8, "scatter")
	ground.put(model, "Scree", 3151, 881, 51, 1.1, "scatter")
	ground.put(model, "Gravel", 3167, 878, 68, 1.3, "scatter")
	ground.put(model, "Brush", 3169, 875, 45, 1.6, "scatter")
	ground.put(model, "Snag", 3180, 858, 132, 1.45, "scatter")
end

-- The airport coach never got out of the motor court. Keep a sightline
-- between its roof and the office so the sign reads around the blind bend.
local function skyway(model, g)
	local function put(key, x, z, yaw, scale, mode)
		g.put(model, key, x, z, yaw, scale, mode or "solid")
	end
	-- Independently supported wings around an open, sloping forecourt.
	put("Tenement", -4000, 2334, 7, 1.32, "building")
	put("Tenement", -4029, 2401, 102, 1.04, "building")
	put("Shed", -4036, 2331, 99, 1.05, "building")
	put("Masonry", -3995, 2388, 64, 0.88)
	put("Cistern", -4019, 2351, 7, 1.1)
	put("Tin", -4012, 2359, 15, 0.96)
	put("Bus", -4069, 2396, 16, 1.02)
	put("Husk", -4059, 2331, 147, 1.1)
	put("Tire", -4050, 2340, 53, 0.67)
	put("Stripped", -3990, 2416, -71, 0.94)
	put("Couch", -4023, 2378, -41, 0.94)
	put("Litter", -4020, 2372, 59, 1.2, "scatter")
	put("Cargo", -4055, 2392, 81, 0.81)
	put("Cargo", -4048, 2395, 44, 0.67)
	put("OilBarrel", -4045, 2346, 6, 0.77)
	put("DryElm", -3985, 2360, 78, 1, "scatter")
	put("Snag", -4067, 2316, 51, 1.05, "scatter")
	put("Branch", -4069, 2321, 51, 0.83, "scatter")
	put("Tumble", -4058, 2387, 46, 0.75, "scatter")
	put("Gravel", -4049, 2389, 39, 1.12, "scatter")
	put("Brush", -4052, 2397, -15, 3.1, "scatter")
	put("Brush", -4042, 2348, -49, 2.7, "scatter")
	put("Brush", -4062, 2340, 78, 3.8, "scatter")

	-- A faded airline wing on the old enamel vacancy board. The second
	-- line was repainted by the crews that still drive between both towns.
	local signboard = highBoard(model, g, "Vacancy", -4050, 2358, -19, 1.13)
	signboard.Color = Color3.fromRGB(123, 48, 35)
	face(signboard, Enum.NormalId.Front, "SKYWAY MOTEL", "WEBB FIELD  ↗")
	face(signboard, Enum.NormalId.Back, "SKYWAY MOTEL", "↖  SAN SABA")
	local origin = signboard.CFrame
	local gold = Color3.fromRGB(207, 144, 66)
	local wing = origin * F(0, 9.5, 0)
	for _, side in { -1, 1 } do
		steel(model, "Swept wing", wing * F(side * 8, 1, 0) * CFrame.Angles(0, 0, side * 0.16), V(15, 1.6, 0.8), gold)
		steel(model, "Flap", wing * F(side * 5.8, -0.95, 0), V(10, 0.85, 0.72), gold)
	end
	local medallion = steel(model, "Hub", wing * CFrame.Angles(0, math.pi / 2, 0), V(2, 6.8, 6.8), gold)
	medallion.Shape = Enum.PartType.Cylinder
end

local function scene(x, z, w, d, build, name)
	return {
		x = x,
		z = z,
		kind = "scenery",
		name = name,
		reserved = function(px, pz, r)
			return math.abs(px - x) <= w + r and math.abs(pz - z) <= d + r
		end,
		build = function(root, ground)
			local model = Instance.new("Model")
			model.Name = name
			model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
			build(model, ground)
			model.Parent = root
			return model
		end,
	}
end
return {
	scene(1084, -3817, 32, 19, sign, "Saddle Junction"),
	scene(1258, -3641, 21, 21, divide, "Saddle divide"),
	scene(1992, -3416, 48, 37, lastShift, "Last shift bus"),
	scene(1495, -2250, 40, 45, radiator, "Twin Tanks"),
	scene(-3624, 245, 9, 9, crossbuck(-3624, 245, -20.6, 9.5), "Mission crossbuck"),
	scene(-3616, 412, 9, 9, crossbuck(-3616, 412, 159.4), "Webb crossbuck"),
	scene(-4032, 2368, 61, 61, skyway, "Skyway Motel"),
	scene(1895, 315, 9, 9, crossbuck(1895, 315, -15.75), "North crossbuck"),
	scene(1953, 413, 9, 9, crossbuck(1953, 413, 164.25), "South crossbuck"),
	scene(1822, 525, 30, 13, freightSplit, "Freight junction"),
	scene(1984, 576, 32, 24, freightReturn, "Wattz freight road"),
	scene(3264, 832, 61, 59, oilRow, "Lease 17 housing"),
	scene(3136, 832, 61, 59, lastWell, "Last well"),
}
