-- Weathered check-in desks on the sampled plinth, below the upper gallery.
local F, V, rgb = CFrame.new, Vector3.new, Color3.fromRGB
local mat = Enum.Material

return function(model, g, base, w, d, h, siteX)
	local west = siteX < 0
	local x = -w * 0.26
	local tint = if west then rgb(54, 90, 86) else rgb(139, 66, 39)
	local function piece(name, u, y, z, size, color, surface, solid)
		if g.checkpoint then
			g.checkpoint()
		end
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanTouch = false
		p.CanCollide = solid == true
		p.CanQuery = p.CanCollide
		p.CastShadow = p.CanCollide
		p.Size = size
		p.CFrame = base * F(x + u, y, z)
		p.Color = color
		p.Material = surface
		p.Parent = model
		return p
	end
	piece("Check-in", 0, 1.9, 6, V(17, 3.8, 3.6), tint, mat.WoodPlanks, true)
	piece("Kick plate", 0, 0.4, 7.85, V(17, 0.8, 0.18), rgb(114, 81, 53), mat.CorrodedMetal)
	piece("Counter", 0, 4, 6, V(18, 0.4, 4.3), rgb(185, 151, 108), mat.Marble, true)
	local nameplate = piece("Enamel", 0, 2.4, 7.9, V(12, 1.75, 0.2), rgb(55, 46, 37), mat.CorrodedMetal)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.CanvasSize = Vector2.new(480, 70)
	gui.MaxDistance = 110
	gui.Parent = nameplate
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.Font = Enum.Font.Highway
	text.TextScaled = true
	text.TextColor3 = rgb(246, 218, 167)
	text.Text = if west then "NIGHT CLERK" else "KEY RETURN"
	text.Parent = gui
	local lamp = piece("Amber strip", 0, h / 2 - 0.78, 7, V(9, 0.56, 1.7), rgb(250, 207, 133), mat.Neon)
	local light = Instance.new("SurfaceLight")
	light.Face = Enum.NormalId.Bottom
	light.Color = rgb(255, 206, 147)
	light.Brightness = 2
	light.Range = 20
	light.Angle = 132
	light.Parent = lamp
	-- Warm wall sconces follow the ramp run. Recess the shoe into the rear wall.
	local rise = h / 2 + 0.5
	local finish = w / 2 - 15
	local run = rise / math.tan(math.rad(26))
	for i, t in { 0, 0.48, 0.92 } do
		local u = finish - run * (1 - t) - x
		local high = rise * t + 7.6
		local z = 1.4 - d / 2
		piece("Sconce back", u, high, z + 0.11, V(2.9, 2.2, 0.28), tint, mat.CorrodedMetal)
		local glass = piece("Milk glass", u, high, z + 0.35, V(2.25, 1.25, 0.55), rgb(255, 216, 147), mat.Neon)
		piece("Shade", u, high + 0.79, z + 0.53, V(3, 0.25, 1.22), rgb(66, 59, 51), mat.Metal)
		local glow = Instance.new("PointLight")
		glow.Color = if west then rgb(255, 191, 118) else rgb(255, 214, 164)
		glow.Brightness = if i == 2 then 1.55 else 1.9
		glow.Range = 19
		glow.Parent = glass
	end
	-- Lost keys and abandoned registration cards on a wall behind the clerk.
	local oak = rgb(89, 60, 43)
	piece("Key wall", 0, 5, -3.85, V(18, 10, 1), tint, mat.WoodPlanks, true)
	piece("Key board", 0, 6.4, -3.26, V(12, 4, 0.3), oak, mat.WoodPlanks)
	for i = 1, 3 do
		piece("Card shelf", 0, 4.4 + i, -2.98, V(12, 0.17, 0.6), rgb(158, 120, 80), mat.WoodPlanks)
		for j = 1, 2 do
			piece(
				"Room slip",
				((i * 11 + j * 7 + (if west then 5 else 0)) % 13 - 6) * 0.8,
				4.8 + i,
				-3.05,
				V(0.64, 0.7, 0.1),
				rgb(211, 184, 136),
				mat.Sandstone
			)
		end
	end
	local function furnish(key, u, z, yaw, scale)
		-- The kit uses a sole pivot. Seat the entire model on the slab, above the voxel bed.
		local pose = base * F(u, 0, z) * CFrame.Angles(0, math.rad(yaw), 0)
		local prop = g.put(model, key, pose.X, pose.Z, 0, scale, "solid")
		prop:PivotTo(pose)
	end
	furnish("Bench", -w / 2 + 6, d / 2 - 10, if west then -87 else -99, 0.91)
	furnish("Crate", x - 6, 1, if west then 8 else -14, 0.77)
	if west then
		furnish("Meter", x + 6, 1, 176, 0.8)
	else
		furnish("Crate", x - 10, 2, 18, 0.67)
	end
end
