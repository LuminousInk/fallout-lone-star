-- Follow the two hall returns in OrdoBlocks, including the warehouse's skew.
local F, A, V = CFrame.new, CFrame.Angles, Vector3.new
local rgb = Color3.fromRGB
local iron, oxide = Enum.Material.Metal, Enum.Material.CorrodedMetal
local tar, rust, enamel = rgb(49, 48, 43), rgb(134, 66, 39), rgb(76, 101, 93)

return function(parent, ground, site)
	local services = Instance.new("Model")
	services.Name = "Receiving steam and power"
	services.Parent = parent
	local function trim(name, frame, size, color, material, round)
		if ground.checkpoint then
			ground.checkpoint()
		end
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		if round then
			part.Shape = Enum.PartType.Cylinder
		end
		part.Size = size
		part.CFrame = frame
		part.Color = color
		part.Material = material
		part.Parent = services
		return part
	end

	local function wall(x, z, yaw, side, startZ, endZ, rise)
		local origin = F(site.x + x, 0, site.z + z) * A(0, math.rad(yaw), 0)
		local function level(at)
			local p = (origin * F(0, 0, at)).Position
			return ground.required(p.X, p.Z).Y
		end
		local mid = (startZ + endZ) / 2
		local y = math.max(level(startZ), level(mid), level(endZ)) + rise
		local function at(out, h, d)
			return origin * F(side * out, y + h, d)
		end
		local function tube(d, h, length, width, color)
			trim("Steam line", at(1.6, h, d) * A(0, math.pi / 2, 0), V(length, width, width), color, oxide, true)
		end
		tube(mid, 0, endZ - startZ, 1.26, if side == 1 then rust else enamel)
		tube(mid, 1.45, endZ - startZ, 0.55, tar)
		for _, d in { startZ, mid, endZ } do
			trim("Saddle", at(0.51, 0.55, d), V(1.36, 2.8, 0.8), tar, iron)
			tube(d, 0, 0.42, 1.68, tar)
			if d ~= mid then
				for _, h in { 0, 1.45 } do
					local width = if h == 0 then 1.24 else 0.54
					trim("Wall return", at(0.75, h, d), V(1.9, width, width), rust, oxide, true)
				end
			end
		end

		local function terminal(d, h)
			local box = trim("Junction", at(0.54, h, d), V(1.4, 2.1, 1.6), enamel, oxide)
			local pin = Instance.new("Attachment")
			pin.CFrame = F(side * 0.7, 0, 0) * A(0, 0, -math.pi / 2)
			pin.Parent = box
			return pin
		end
		local cable = Instance.new("Beam")
		cable.Name = "Slack feeder"
		cable.Attachment0 = terminal(startZ + 3, -2.7)
		cable.Attachment1 = terminal(endZ - 3, -4)
		cable.CurveSize0 = 4
		cable.CurveSize1 = -4
		cable.Width0 = 0.16
		cable.Width1 = 0.16
		cable.Color = ColorSequence.new(tar)
		cable.Transparency = NumberSequence.new(0)
		cable.FaceCamera = true
		cable.Parent = services
		if side == -1 then
			trim("Rain hood", at(1.08, -5.2, endZ - 3), V(2.4, 0.45, 3.4), rust, oxide)
			local glass = trim(
				"Amber work light",
				at(1.55, -5.7, endZ - 3),
				V(0.86, 0.66, 2.62),
				rgb(255, 195, 115),
				Enum.Material.Neon
			)
			local light = Instance.new("SurfaceLight")
			light.Face = Enum.NormalId.Bottom
			light.Angle = 132
			light.Range = 21
			light.Brightness = 1.6
			light.Color = glass.Color
			light.Parent = glass
		end
	end
	wall(56, -336, 0, 1, -17, 25, 17)
	wall(80, -352, 1, -1, -2, 26, 14)
	local ivory = rgb(250, 226, 169)
	local function legend(board, face, text)
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		local width = if board.Size.Y > 8 then 136 else 520
		gui.CanvasSize = Vector2.new(width, width * board.Size.Y / board.Size.X)
		gui.MaxDistance = 190
		gui.LightInfluence = 0.55
		gui.Parent = board
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(0.96, 0.9)
		label.Position = UDim2.fromScale(0.02, 0.05)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.Highway
		label.TextColor3 = ivory
		label.TextScaled = true
		label.Text = text
		label.Parent = gui
	end
	local function guide(x, z, width, h, heading, reverse)
		local offset = width * 0.43
		local left = ground.required(site.x + x - offset, site.z + z)
		local right = ground.required(site.x + x + offset, site.z + z)
		local y = math.max(left.Y, right.Y) + h
		local base = F(site.x + x, y, site.z + z)
		for _, foot in { left, right } do
			local length = y - foot.Y + 2
			trim("Channel iron", F(foot + V(0, length / 2 - 1, 0)), V(0.48, length, 0.48), rust, oxide)
		end
		local board = trim("Poseidon transfer", base, V(width, width / 5, 0.6), rgb(31, 65, 64), iron)
		for _, sign in { -1, 1 } do
			trim("Pressed lip", base * F(0, sign * width / 10, 0), V(width + 0.2, 0.17, 0.85), ivory, oxide)
		end
		legend(board, Enum.NormalId.Front, heading)
		legend(board, Enum.NormalId.Back, reverse)
	end
	guide(68, -317, 23, 14, "↑   GOVERNOR   /   UNIT  6", "↑   RECEIVING   /   04")
	guide(78, -200, 12, 6, "↑   UNIT  6", "↑   DOCK  04")
	guide(41, -87, 12, 6, "↑   GOVERNOR", "↑   DOCK  04")
	-- Tall dock number stays legible over the pickup from the south.
	local foot = ground.required(site.x + 85, site.z - 287)
	local mast = F(foot) * A(0, math.rad(-9), 0)
	trim("Bent column", mast * F(0, 12, 0), V(1.6, 27, 1.6), rust, oxide)
	trim("Footing", mast * F(0, 1, 0), V(4, 5, 4), rgb(104, 91, 73), Enum.Material.Concrete)
	local badge = trim("Receiving number", mast * F(0, 21, 1.25), V(12, 10, 1), rgb(146, 53, 27), oxide)
	legend(badge, Enum.NormalId.Back, "04")
	local dock = trim("Freight enamel", mast * F(0, 14.5, 1.25), V(12, 3, 1), tar, iron)
	legend(dock, Enum.NormalId.Back, "DOCK")
	trim("Rain cap", mast * F(0, 26.25, 1.25), V(12.6, 0.5, 3.4), tar, oxide)
	local tube = trim("Downlight", mast * F(0, 25.95, 2.58), V(7, 0.2, 0.4), ivory, Enum.Material.Neon)
	local light = Instance.new("SurfaceLight")
	light.Face = Enum.NormalId.Bottom
	light.Angle = 100
	light.Range = 15
	light.Brightness = 2
	light.Color = ivory
	light.Parent = tube
end
