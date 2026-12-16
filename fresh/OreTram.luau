-- A dead aerial tramway south of the pedestrian bridge. The skip hangs on
-- a parabolic cable. End tangents below produce the same curve as the Beam.
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local timber, iron, rust = Enum.Material.WoodPlanks, Enum.Material.Metal, Enum.Material.CorrodedMetal
local oak, tar, red = rgb(105, 77, 56), rgb(48, 45, 39), rgb(150, 68, 36)
local up = Vector3.yAxis
return function(parent, g, x, z, sign)
	local tram = Instance.new("Model")
	tram.Name = "Last shift"
	tram.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local function part(name, frame, w, h, d, color, material, solid)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanTouch = false
		p.CanCollide = solid == true
		p.CanQuery = p.CanCollide
		p.CastShadow = math.min(w, h, d) > 0.45
		p.Size = V(w, h, d)
		p.Color = color
		p.Material = material
		p.CFrame = frame
		p.Parent = tram
		return p
	end
	local function brace(a, b, r, color, mat, solid)
		return part("Brace", CFrame.lookAt((a + b) / 2, b, Vector3.xAxis), r, r, (a - b).Magnitude, color, mat, solid)
	end
	local function station(offset, rise)
		local px, pz = x + offset, z + (if offset < 0 then 92 else 84)
		local floor = -math.huge
		for dx = -8, 8, 4 do
			for dz = -8, 8, 4 do
				floor = math.max(floor, g.required(px + dx, pz + dz).Y + 0.55)
			end
		end
		local crown = V(px, floor + rise, pz)
		local deck = part("Loading stage", F(px, floor - 0.35, pz), 15, 0.7, 16, oak, timber, true)
		for _, side in { -1, 1 } do
			local top = crown + V(0, 0, side * 3.5)
			for _, foot in { -1, 1 } do
				local toe = g.required(px + foot * 6, pz + side * 6) - up * 0.8
				brace(toe, top, 1.05, oak, timber, true)
				local h = floor - toe.Y
				if h > 0.4 then
					part("Pier", F(toe + up * h / 2), 1.65, h, 1.65, tar, timber, true)
				end
			end
			brace(top, V(px, floor + 4, pz - side * 5.5), 0.52, tar, iron)
		end
		local head = part("Bullwheel frame", F(crown), 3, 1.6, 12, red, rust, true)
		local entrance = g.required(px, pz - 19)
		local lip = deck.CFrame.Position + V(0, 0.12, -7.9)
		local start = entrance - up * 0.35
		part("Apron", CFrame.lookAt((start + lip) / 2, lip), 7, 0.5, (start - lip).Magnitude + 0.35, oak, timber, true)
		g.put(tram, "Drum", px + 10, pz + 4, 7, 0.94, "solid")
		g.put(tram, "Gravel", px + 8, pz - 6, 33, 1.12, "scatter")
		return head
	end
	local west, east = station(-92, 29), station(104, 24)
	local delta = east.CFrame.Position - west.CFrame.Position
	for _, side in { -1, 1 } do
		local sag = if side == -1 then 13 else 9
		local function anchor(p, direction)
			local a = Instance.new("Attachment")
			a.Position = V(0, 0.9, side * 3)
			local tangent = delta + up * (direction * 4 * sag)
			a.Axis = tangent.Unit
			a.Parent = p
			return a, tangent.Magnitude / 3
		end
		local cable = Instance.new("Beam")
		cable.Name = "Haul rope"
		cable.Attachment0, cable.CurveSize0 = anchor(west, -1)
		cable.Attachment1, cable.CurveSize1 = anchor(east, 1)
		cable.Width0 = 0.24
		cable.Width1 = 0.24
		cable.Segments = 24
		cable.FaceCamera = true
		cable.Color = ColorSequence.new(tar)
		cable.Transparency = NumberSequence.new(0)
		cable.Parent = tram
		local t = if side == -1 then 0.42 else 0.69
		local axle = west.CFrame.Position + delta * t + V(0, 0.9 - 4 * sag * t * (1 - t), side * 3)
		part("Carriage", F(axle), 3, 0.85, 1, tar, iron)
		for _, s in { -1, 1 } do
			brace(axle, axle + V(s * 3, -5, 0), 0.32, tar, iron)
		end
		part("Ore skip", F(axle - up * 6.8) * A(0, 0, side * 0.06), 7, 4, 4.5, red, rust)
		part("Rim", F(axle - up * 4.9) * A(0, 0, side * 0.06), 7.4, 0.46, 4.9, tar, iron)
	end
	local board = part("Shift board", F(west.CFrame.Position + V(0, -16, -5.05)), 11, 4, 0.32, tar, iron)
	sign(board, Enum.NormalId.Front, "LAST SHIFT", "2 CARS OUT")
	tram.Parent = parent
	return tram
end
