-- Wattz freight junction. The rail platform is southeast of this marker.
local F, V, rgb = CFrame.new, Vector3.new, Color3.fromRGB

return function(site, parent, ground)
	local x, z = 18, 110
	local west, east = ground(x - 6, z), ground(x + 6, z)
	local top = math.max(west, east) + 13
	local function steel(name, pose, size, tint)
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.CanTouch, part.CanCollide = false, false
		part.CanQuery, part.CastShadow = false, false
		part.Material = Enum.Material.CorrodedMetal
		part.Color, part.Size, part.CFrame = tint, size, pose
		part.Parent = parent
		return part
	end

	for dx, base in { [-6] = west, [6] = east } do
		local foot = base - 1.5
		local post = F(site.x + x + dx, (top + foot) / 2, site.z + z)
		steel("Freight post", post, V(0.55, top - foot, 0.6), rgb(104, 69, 48))
	end
	local mount = F(site.x + x, top - 4, site.z + z + 0.48) * CFrame.Angles(0, 0, -0.037)
	for i, text in { "DOCK  01   ↗", "RAIL SPUR   ↘" } do
		local pose = mount * F(0, if i == 1 then 2 else -2, 0)
		local tint = if i == 1 then rgb(39, 84, 91) else rgb(119, 58, 39)
		local board = steel("Freight direction", pose, V(18, 3.9, 0.44), tint)
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Back
		gui.CanvasSize = Vector2.new(720, 156)
		gui.LightInfluence = 0.52
		gui.MaxDistance = 300
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.Highway
		label.TextSize = 95
		label.TextColor3 = rgb(234, 217, 171)
		label.Text = text
		label.Parent = gui
		gui.Parent = board
	end
end
