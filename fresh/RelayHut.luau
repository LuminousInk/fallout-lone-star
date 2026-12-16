-- Small line office facing the track (+Z). All dimensions are local to the sill.
local F, A, V = CFrame.new, CFrame.Angles, Vector3.new
local rgb = Color3.fromRGB
local timber, oxide = Enum.Material.WoodPlanks, Enum.Material.CorrodedMetal
local oak, pitch, rust = rgb(89, 67, 50), rgb(49, 42, 36), rgb(128, 68, 44)

return function(parent, ground, x, z)
	local office = Instance.new("Model")
	office.Name = "Line office"
	local function height(dx, dz)
		return ground.required(x + dx, z + dz).Y
	end
	local high, low = -math.huge, math.huge
	for dx = -11, 11, 5.5 do
		for dz = -9, 7, 4 do
			local y = height(dx, dz)
			high, low = math.max(high, y), math.min(low, y)
		end
	end
	local sill = high + 0.45
	local function part(name, cf, size, color, material, solid)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanTouch = false
		p.CanCollide = solid == true
		p.CanQuery = p.CanCollide
		p.CastShadow = p.CanCollide and size.Magnitude > 5
		p.Size = size
		p.CFrame = F(x, sill, z) * cf
		p.Color = color
		p.Material = material
		p.Parent = office
		return p
	end
	local depth = sill - low + 0.8
	part(
		"Ballast footing",
		F(0, -depth / 2 - 0.2, -1),
		V(21.8, depth, 15.8),
		rgb(92, 81, 68),
		Enum.Material.Concrete,
		true
	)
	part("Platform", F(0, -0.2, -0.5), V(22, 0.4, 17), oak, timber, true)
	local drop = sill - height(-5, 11.7) + 0.35
	local run = 4.4
	part(
		"Loading ramp",
		F(-5, -drop / 2 - 0.15, 9.5) * A(math.atan2(drop, run), 0, 0),
		V(6, 0.4, math.sqrt(drop ^ 2 + run ^ 2)),
		oak,
		timber,
		true
	)
	part("Rear wall", F(0, 5, -8.7), V(22, 10, 0.6), oak, timber, true)
	for _, s in { -1, 1 } do
		part("Gable", F(s * 10.7, 5, -2.7), V(0.6, 10, 11.4), oak, timber, true)
		part("Eave beam", F(s * 10.7, 11, -2.7) * A(-math.atan(0.24), 0, 0), V(0.7, 0.6, 12), pitch, timber, true)
		local postBase = height(s * 10.2, 7.6) - sill - 0.7
		part("Porch column", F(s * 10.2, (9.2 + postBase) / 2, 7.6), V(0.55, 9.2 - postBase, 0.55), pitch, timber, true)
		part("Knee brace", F(s * 9.1, 7.9, 7.6) * A(0, 0, s * 0.78), V(0.38, 3.2, 0.38), oak, timber)
	end
	-- Open west door and shattered ticket window.
	for _, jamb in { { -9.5, 3 }, { -1, 2 }, { 10, 2 } } do
		part("Siding", F(jamb[1], 4.5, 3), V(jamb[2], 9, 0.6), oak, timber, true)
	end
	part("Ticket wall", F(4.5, 2, 3), V(9, 4, 0.6), oak, timber, true)
	part("Counter", F(4.5, 4, 3), V(10, 0.35, 2.4), pitch, timber, true)
	part("Window sash", F(3, 6.5, 3), V(0.24, 5, 0.26), pitch, timber)
	part("Boarded pane", F(6, 6.1, 3.45) * A(0, 0, -0.48), V(7.5, 0.85, 0.2), rgb(126, 98, 67), timber)
	part("Fascia", F(0, 10.8, 3), V(22, 3.6, 0.65), pitch, timber, true)
	local roof = F(0, 11.4, -3) * A(-math.atan(0.24), 0, 0)
	part("Tin", roof, V(24, 0.38, 14.5), rgb(96, 88, 78), oxide, true).CastShadow = true
	for i = -5, 5 do
		part("Raised seam", roof * F(i * 2.2, 0.21, 0), V(0.15, 0.17, 14.5), rust, oxide)
	end
	part("Porch lintel", F(0, 8.92, 7.6), V(22, 0.45, 0.52), pitch, timber, true)
	part("Awning", F(0, 9.55, 6) * A(0.24, 0, 0), V(23, 0.32, 6), rust, oxide, true).CastShadow = true
	local sign = part("Line number", F(0, 11.55, 3.53), V(13, 2.6, 0.3), rgb(37, 73, 67), oxide)
	local face = Instance.new("SurfaceGui")
	face.Face = Enum.NormalId.Back
	face.CanvasSize = Vector2.new(480, 96)
	face.MaxDistance = 175
	face.LightInfluence = 0.42
	face.Parent = sign
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Highway
	label.TextColor3 = rgb(246, 214, 157)
	label.TextScaled = true
	label.Text = "MILE 47"
	label.Parent = face

	local board = part("Last orders", F(1.4, 5.6, -8.2), V(13, 5.5, 0.22), rgb(31, 42, 38), Enum.Material.Wood)
	local slate = face:Clone()
	slate.CanvasSize = Vector2.new(520, 220)
	slate.TextLabel.Text = "WEST    STRAWN    06:40\nEAST    PERDIDO    09:15\nALL SERVICE SUSPENDED"
	slate.TextLabel.Font = Enum.Font.Code
	slate.Parent = board
	part("Dispatch desk", F(5, 3, -4), V(8, 0.42, 3), oak, timber, true)
	for _, dx in { 1.6, 8.4 } do
		part("Pedestal", F(dx, 1.4, -4), V(1, 2.8, 2.5), pitch, timber, true)
	end
	part("Line receiver", F(6, 3.94, -4), V(3, 1.45, 1.6), rgb(49, 62, 58), oxide)
	part("Dial", F(6, 4, -3.18), V(2, 0.45, 0.1), rgb(213, 173, 113), Enum.Material.Metal)
	part("Shade", F(-0.65, 8, 4.3), V(2.3, 0.28, 2.6), rust, oxide)
	local bulb = part("Work light", F(-0.65, 7.54, 4.3), V(0.74, 0.76, 0.74), rgb(255, 206, 135), Enum.Material.Neon)
	bulb.Shape = Enum.PartType.Ball
	local function light(on, range, brightness)
		local lamp = Instance.new("PointLight")
		lamp.Range = range
		lamp.Color = bulb.Color
		lamp.Brightness = brightness
		lamp.Parent = on
	end
	light(bulb, 16, 2.4)
	light(board, 13, 1.4)
	local wires = {}
	for _, side in { -1, 1 } do
		local px = side * 14
		local base = height(px, 5) - sill - 1
		local h = 18 + side
		part("Telegraph", F(px, (base + h) / 2, 5), V(0.7, h - base, 0.7), pitch, timber, true)
		part("Crossarm", F(px, h, 5), V(0.6, 0.48, 6), oak, timber)
		for _, d in { 3, 7 } do
			local pin =
				part("Insulator", F(px, h + 0.48, d), V(0.55, 0.7, 0.55), rgb(83, 123, 112), Enum.Material.Glass)
			local a = Instance.new("Attachment")
			a.CFrame = A(0, 0, math.pi / 2)
			a.Parent = pin
			if wires[d] then
				local wire = Instance.new("Beam")
				wire.Attachment0 = wires[d]
				wire.Attachment1 = a
				wire.CurveSize0 = -3
				wire.CurveSize1 = 3
				wire.FaceCamera = true
				wire.Width0 = 0.1
				wire.Width1 = 0.1
				wire.Color = ColorSequence.new(pitch)
				wire.Transparency = NumberSequence.new(0)
				wire.Parent = pin
			end
			wires[d] = a
		end
	end
	office.Parent = parent
	return office
end
