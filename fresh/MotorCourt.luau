-- Original highway motel trim. Street is local +Z and all dimensions use the shell datum.
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb, M = Color3.fromRGB, Enum.Material
local rust, umber, ivory = rgb(130, 72, 43), rgb(57, 48, 41), rgb(239, 204, 143)
local function enamel(board, text, color, font)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.MaxDistance = 410
	gui.LightInfluence = 0.38
	gui.CanvasSize = Vector2.new(900, math.floor(900 * board.Size.Y / board.Size.X))
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(0.95, 0.86)
	label.Position = UDim2.fromScale(0.025, 0.07)
	label.Font = font
	label.Text = text
	label.TextScaled = true
	label.BackgroundTransparency = 1
	label.TextColor3 = color
	label.Parent = gui
end
return function(model, base, w, d, h, siteX, checkpoint)
	local west = siteX < 0
	local mid, front = h / 2, d / 2
	local side = if west then -1 else 1
	local paint = if west then rgb(46, 92, 87) else rgb(145, 54, 32)
	local function panel(name, cf, size, color, material, solid)
		if checkpoint then
			checkpoint()
		end
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanTouch = false
		p.CanCollide = solid == true
		p.CanQuery = p.CanCollide
		p.CastShadow = false
		p.Color = color
		p.Material = material
		p.Size = size
		p.CFrame = base * cf
		p.Parent = model
		return p
	end
	-- The existing balcony rail stops at the corners. Return it against the wall.
	for _, s in { -1, 1 } do
		local x = s * (w / 2 - 0.35)
		panel("End panel", F(x, mid + 1.9, front + 3.7), V(0.6, 2.8, 7.45), paint, M.CorrodedMetal, true)
		panel("Return cap", F(x, mid + 3.35, front + 3.7), V(0.74, 0.35, 7.6), umber, M.Metal, true)
		local lamp = panel("Check-in light", F(s * 10, mid - 0.7, front + 3), V(4, 0.42, 1.3), ivory, M.Neon)
		local glow = Instance.new("SurfaceLight")
		glow.Face = Enum.NormalId.Bottom
		glow.Color = rgb(255, 192, 125)
		glow.Range = 21
		glow.Angle = 129
		glow.Brightness = 1.8
		glow.Shadows = false
		glow.Parent = lamp
	end
	-- Weathered rooftop cabinet with two independent roof feet.
	local x = side * w * 0.177
	local span = if west then 48 else 39
	local pitch = if west then -0.04 else 0.03
	for _, s in { -1, 1 } do
		local foot = x + s * span * 0.36
		panel("Sign support", F(foot, h + 3, front - 1), V(1, 6, 1.2), rust, M.CorrodedMetal)
	end
	local sign = F(x, h + 8, front - 1) * A(0, 0, pitch)
	local face = panel("Road enamel", sign, V(span, 9, 1.55), paint, M.CorrodedMetal)
	enamel(
		face,
		if west then "TUMBLE INN" else "REEL MOTEL",
		ivory,
		if west then Enum.Font.Highway else Enum.Font.GothamBlack
	)
	panel("Sign cap", sign * F(0, 4.5, 0), V(span + 1, 0.55, 2.1), umber, M.Metal)
	if west then
		panel("Speed stripe", sign * F(0, -4.4, 0.65), V(span + 5, 0.52, 0.62), ivory, M.Metal)
		panel("Tailfin", sign * F(-span / 2, 1, 0) * A(0, 0, 0.26), V(3, 16, 2), rust, M.CorrodedMetal)
	else
		local reel = sign * F(span / 2 + 6, 0, 0) * A(0, math.pi / 2, 0)
		local disc = panel("Reel", reel, V(2.2, 13, 13), umber, M.CorrodedMetal)
		disc.Shape = Enum.PartType.Cylinder
		for i = 0, 4 do
			local hole = panel(
				"Reel inset",
				reel * A(i * math.pi * 0.4, 0, 0) * F(-1.13, 3.9, 0),
				V(0.3, 2.65, 2.65),
				ivory,
				M.Metal
			)

			hole.Shape = Enum.PartType.Cylinder
		end
	end
end
