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

-- At the divide the two returning roads share a view of the old west
-- sign, but need different turns. Hang a blade between recovered poles,
-- edge-on to arrivals from Dry Jack. Keep both faces clear of the uprights.
local function divide(model, ground)
	local cf = F(1258, 0, -3641) * CFrame.Angles(0, math.rad(-45), 0)
	local top = math.huge
	for _, side in { -1, 1 } do
		local p = cf * V(20.5 * side, 0, 0)
		local _, base, size = ground.put(model, "Pole", p.X, p.Z, -45, 1, "upright")
		top = math.min(top, base.Y + size.Y)
	end
	local center = cf * F(0, top - 15, 0)
	local plate = steel(model, "Return fork", center, V(30, 13, 0.82), Color3.fromRGB(37, 69, 64))
	plate.Material = Enum.Material.Metal
	for _, dy in { -6.52, 6.52 } do
		steel(model, "Clamp", center * F(0, dy, 0), V(42.5, 0.65, 1.2), iron)
	end
	face(plate, Enum.NormalId.Front, "DRY JACK  ↗", "←  WATTZ")
	face(plate, Enum.NormalId.Back, "↖  DRY JACK", "STARLITE  →")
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
	scene(3264, 832, 61, 59, oilRow, "Lease 17 housing"),
	scene(3136, 832, 61, 59, lastWell, "Last well"),
}
