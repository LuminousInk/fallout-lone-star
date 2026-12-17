-- Shuttered baggage claim under the existing west-bank canopies.
local F, V, rgb = CFrame.new, Vector3.new, Color3.fromRGB
local oxide, ash, ivory = rgb(127, 66, 43), rgb(67, 62, 59), rgb(209, 176, 126)
local function trim(parent, name, frame, size, color)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = frame
	p.Material = Enum.Material.CorrodedMetal
	p.Color = color
	p.Parent = parent
	return p
end

return function(club, g, site)
	-- Anchor the boarded panes to the glass rather than duplicating its ground survey.
	for _, pane in club:GetChildren() do
		if pane.Name ~= "Glass" or not pane:IsA("BasePart") then
			continue
		end
		if g.checkpoint then
			g.checkpoint(9)
		end
		local width = pane.Size.X
		local face = pane.CFrame * F(0, 0, pane.Size.Z / 2)
		local claim = pane.Position.X < site.x
		trim(club, "Counter lip", face * F(0, -2.6, 0.8), V(width + 0.7, 0.46, 2.5), oxide)
		for _, side in { -1, 1 } do
			trim(club, "Steel sash", face * F(side * width * 0.2, 0, 0.1), V(0.45, 5.1, 0.4), ash)
		end
		local offset = if claim then width * 0.33 else -width * 0.31
		for i, tilt in { -0.22, 0.14 } do
			local cf = face * F(offset, i * 1.36 - 2.1, i * 0.31) * CFrame.Angles(0, 0, tilt)
			trim(club, "Boarded window", cf, V(width * 0.37, 1.18, 0.35), if i == 1 then oxide else ivory)
		end
		local sign = trim(club, "Claim board", face * F(0, -5.1, 0.12), V(math.min(width - 1, 16), 3.4, 0.4), ash)
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Back
		gui.CanvasSize = Vector2.new(680, 148)
		gui.MaxDistance = 130
		gui.LightInfluence = 0.6
		gui.Parent = sign
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextColor3 = ivory
		label.Text = if claim then "LOST  &  FOUND" else "LAST  FERRY"
		label.Font = Enum.Font.Highway
		label.TextSize = 78
		label.Parent = gui
	end
	-- Stay within the two canopy reservations. Keep the drive-through and ramp open.
	local function prop(name, x, z, angle, scale)
		local pos, normal, mat = g.required(site.x + x, site.z + z)
		if normal.Y < 0.89 or mat == Enum.Material.Water or mat == Enum.Material.Asphalt then
			return
		end
		g.put(club, name, pos.X, pos.Z, angle, scale, "scatter")
	end
	prop("Sedan", -120, 76, -12, 0.93)
	prop("Gravel", -117, 84, 19, 0.72)
	prop("Brush", -124, 81, 63, 1.65)
	prop("Bench", -66, 69, 71, 0.91)
	prop("Meter", -63, 78, 21, 1)
	prop("Crate", -70, 65, 15, 0.86)
	prop("Drum", -74, 64, -8, 0.92)
	prop("Scree", -72, 69, 18, 0.75)
	prop("Brush", -54, 64, 16, 2.1)
	prop("Bench", 81, -63, 93, 0.93)
	prop("Meter", 81, -55, -14, 0.96)
	prop("Scree", 81, -59, 47, 0.67)
	prop("Brush", 85, -53, 90, 1.2)
end
