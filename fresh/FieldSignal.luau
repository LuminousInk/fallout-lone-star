-- The west side of the county-road junction, clear of Hangar 3's apron.
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb, mat = Color3.fromRGB, Enum.Material
local cream, orange, iron = rgb(216, 201, 166), rgb(183, 75, 34), rgb(77, 64, 53)

return function(model, g, site)
	local x, z = site.x - 24, site.z - 25
	local point, normal, surface = g.required(x, z)
	if normal.Y < 0.95 or surface == mat.Asphalt or surface == mat.Water then
		return
	end
	local function piece(name, cf, size, color, material, round)
		if g.checkpoint then
			g.checkpoint()
		end
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanTouch, p.CanCollide = false, false
		p.CanQuery, p.CastShadow = false, false
		if round then
			p.Shape = Enum.PartType.Cylinder
		end
		p.CFrame, p.Size = cf, size
		p.Color, p.Material = color, material
		p.Parent = model
		return p
	end
	local mast = F(point)
	local upright = A(0, 0, math.pi / 2)
	piece("Signal footing", mast * F(0, 0.28, 0), V(3, 1.8, 3), rgb(134, 124, 104), mat.Concrete)
	piece("Wind mast", mast * F(0, 12, 0) * upright, V(24, 0.49, 0.49), iron, mat.CorrodedMetal, true)
	piece("Socket", mast * F(0, 2, 0) * upright, V(2, 0.95, 0.95), orange, mat.Metal, true)

	-- A sagging sleeve with overlapping hems and a dark mouth on the upwind end.
	local swivel = mast * F(0, 24, 0) * A(0, 0.33, 0)
	local mouth = swivel * F(0.9, 0, 0)
	piece("Bearing", swivel, V(2, 0.76, 0.76), iron, mat.Metal, true)
	piece("Mouth hoop", mouth, V(0.33, 4.56, 4.56), iron, mat.Metal, true)
	local prev = mouth.Position
	for i = 1, 7 do
		local tip = mouth * V(i * 2.45, -0.105 * i * i, 0.95 * math.sin(i * 0.68))
		local axis = (tip - prev).Unit
		local side = axis:Cross(Vector3.yAxis).Unit
		local pose = CFrame.fromMatrix((tip + prev) * 0.5, axis, side:Cross(axis), side)
		local d = 4.4 - (i - 1) * 0.46
		piece(
			"Canvas",
			pose,
			V((tip - prev).Magnitude + 0.36, d, d),
			if i % 2 == 1 then orange else cream,
			mat.Fabric,
			true
		)
		prev = tip
	end

	local sign = mast * F(0, 6, 0) * A(0, 1.18, 0) * F(0, 0, -0.45)
	local board = piece("Runway sign", sign, V(14, 4.3, 0.55), rgb(119, 54, 38), mat.CorrodedMetal)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.CanvasSize = Vector2.new(560, 172)
	gui.LightInfluence = 0.7
	gui.MaxDistance = 230
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.Highway
	label.TextColor3 = cream
	label.TextSize = 92
	label.Text = "← 09 / 27"
	label.Parent = gui
	for i, v in { { -2, 1, 2.1 }, { 2, 2, 1.3 }, { 3, -2, 0.85 } } do
		local u, w = x + v[1], z + v[2]
		local _, n, m = g.required(u, w)
		if n.Y > 0.94 and m ~= mat.Asphalt and m ~= mat.Water then
			g.put(model, if i == 3 then "Scree" else "Brush", u, w, 47 * i, v[3], "scatter")
		end
	end
end
