-- Fort Phantom. Roads to Wattz and Rust-Maw fork south of the radio compound.
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local concrete, metal, oxide = Enum.Material.Concrete, Enum.Material.Metal, Enum.Material.CorrodedMetal
local chalk = Color3.fromRGB(219, 209, 179)
local sand = Color3.fromRGB(155, 141, 112)
local enamel = Color3.fromRGB(57, 83, 77)
local dark = Color3.fromRGB(49, 55, 54)
local red = Color3.fromRGB(158, 60, 37)

return function(root, g, site)
	local post = Instance.new("Model")
	post.Name = "Fort Phantom"
	local function ground(x, z)
		return g.required(site.x + x, site.z + z).Y
	end
	local function part(name, cf, size, paint, material, solid, shape)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanTouch = false
		p.CanCollide = solid == true
		p.CanQuery = p.CanCollide
		p.CastShadow = math.min(size.X, size.Y, size.Z) > 1 and size.Magnitude > 7
		if shape then
			p.Shape = shape
		end
		p.Size = size
		p.Color = paint
		p.Material = material
		p.CFrame = cf
		p.Parent = post
		return p
	end
	-- Measure the full site footprint. Raise only the building, leaving the rock untouched.
	local function footing(x, z, r)
		local lo, hi = math.huge, -math.huge
		for i = -1, 1 do
			for j = -1, 1 do
				local y = ground(x + r * i, z + r * j)
				lo, hi = math.min(lo, y), math.max(hi, y)
			end
		end
		return F(site.x + x, hi + 0.25, site.z + z), hi - lo + 1.4
	end
	local function dome(x, z, r, h, number)
		local cf, depth = footing(x, z, r)
		local function ring(name, y, height, radius, paint, mat, solid)
			return part(
				name,
				cf * F(0, y, 0) * A(0, 0, math.pi / 2),
				V(height, 2 * radius, 2 * radius),
				paint,
				mat,
				solid,
				Enum.PartType.Cylinder
			)
		end
		ring("Caisson", -depth / 2, depth, r, sand, concrete, true)
		ring("Receiver enclosure", h / 2, h, r * 0.89, sand, concrete, true)
		ring("Storm band", h * 0.62, 3, r * 0.90, enamel, metal)
		ring("Catwalk", h, 1.6, r + 2, dark, metal, true)
		ring("Equatorial seam", h + 2, 3, r + 0.3, red, oxide, true)
		part(
			"Radome " .. number,
			cf * F(0, h + 4, 0),
			V(2 * r, 2 * r, 2 * r),
			chalk,
			Enum.Material.SmoothPlastic,
			true,
			Enum.PartType.Ball
		)
		for i = 0, 7 do
			local base = cf * A(0, math.pi * i / 4, 0) * F(0, 0, r * 0.88)
			part("Rib", base * F(0, h / 2, 0), V(1.6, h, 2.3), sand, concrete, true)
		end
		local face = cf * F(0, 0, r * 0.9)
		part("Shutter", face * F(0, 5, 0), V(9, 10, 1), dark, metal, true)
		part("Rain hood", face * F(0, 10.5, 1.5), V(11, 0.75, 5), enamel, oxide, true)
		local plaque = part("Station ID", face * F(0, 13, 0), V(12, 4, 0.55), enamel, metal)
		local stamp = Instance.new("SurfaceGui")
		stamp.Face = Enum.NormalId.Back
		stamp.CanvasSize = Vector2.new(440, 144)
		stamp.MaxDistance = 230
		stamp.LightInfluence = 0.6
		stamp.Parent = plaque
		local title = Instance.new("TextLabel")
		title.Size = UDim2.fromScale(1, 1)
		title.BackgroundTransparency = 1
		title.Font = Enum.Font.Highway
		title.TextColor3 = chalk
		title.Text = "PHANTOM  " .. number
		title.TextSize = 69
		title.Parent = stamp
	end
	dome(-89, -89, 25, 32, "01")
	dome(86, -96, 19, 22, "02")

	-- Open steel observation tower. The ladder is outside the south face so the
	-- upper edge is unobstructed between the player's hands and the landing.
	local tower, depth = footing(13, -124, 9)
	part("Mast footing", tower * F(0, -depth / 2, 0), V(18, depth, 18), sand, concrete, true)
	for i = 0, 3 do
		local side = tower * A(0, i * math.pi / 2, 0)
		part("Leg", side * F(6, 24, 6), V(1.5, 48, 1.5), dark, metal, true)
		for j = 0, 3 do
			local cf = side * F(0, 6 + 12 * j, 6) * A(0, 0, if j % 2 == 0 then 0.785 else -0.785)
			part("Diagonal", cf, V(0.78, 17, 0.78), enamel, oxide)
		end
		if i ~= 0 then
			part("Guard", side * F(0, 52, 8), V(16, 0.6, 0.6), red, metal, true)
			part("Rail post", side * F(8, 50, 8), V(0.65, 4, 0.65), dark, metal, true)
		end
	end
	part("Rail post", tower * F(8, 50, 8), V(0.65, 4, 0.65), dark, metal, true)
	part("Landing", tower * F(0, 48, 0), V(17, 1, 17), dark, metal, true)
	local ladder = Instance.new("TrussPart")
	ladder.Name = "Overlook ladder"
	ladder.Size = V(2, 50, 2)
	ladder.CFrame = tower * F(0, 24, 9.6)
	ladder.Anchored = true
	ladder.CanTouch = false
	ladder.Parent = post
	local mast = tower * F(-4, 48, -3)
	for i = 0, 4 do
		part("Aerial", mast * F(0, 4 + 8 * i, 0), V(1.25, 8, 1.25), if i % 2 == 0 then red else chalk, metal, true)
	end
	for i = 0, 2 do
		part("Dipole", mast * F(0, 20 + i * 6, 0), V(15 - i * 3, 0.65, 0.65), dark, metal)
	end
	part(
		"Obstruction lamp",
		mast * F(0, 40, 0),
		V(1.85, 2, 1.85),
		Color3.fromRGB(255, 97, 54),
		Enum.Material.Neon,
		false,
		Enum.PartType.Ball
	)

	local function put(id, x, z, yaw, scale, mode)
		g.put(post, id, site.x + x, site.z + z, yaw, scale, mode)
	end
	put("Shop", -34, -84, 0, 1.5, "building")
	put("Shed", 42, -69, -14, 1.17, "building")
	put("Stop", -36, -55, 7, 1, "solid")
	put("Bench", -36, -49, 7, 1, "solid")
	put("Sentry", -20, -58, 0, 1.1, "upright")
	put("Lamp", -17, -70, -38, 0.89, "upright")
	put("Van", 71, -44, 63, 0.97, "solid")
	put("Pole", -61, -43, 82, 1, "upright")
	put("Sign", 24, -27, 155, 1.5, "upright")
	put("Crate", 30, -53, 8, 1, "solid")
	put("Crate", 34, -52, -7, 0.83, "solid")
	put("Drum", 49, -51, 0, 1)
	put("Drum", 52, -51, 0, 0.8)
	put("Drum", 48, -47, 0, 1)
	put("Fence", -34, -28, -8, 1, "solid")
	put("Fence", -42, -29, -8, 1, "solid")
	put("Fence", 32, -27, 4, 1, "solid")
	put("Fence", 40, -28, 10, 1, "solid")
	put("Snag", -105, -33, 38, 1.8)
	put("Shale", -114, -52, 25, 0.32)
	put("Rock", 117, -65, -39, 0.5)
	put("Brush", 111, -53, 7, 2.2)
	post.Parent = root
	return post
end
