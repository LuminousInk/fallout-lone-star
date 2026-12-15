-- Two timber bents hold up a patchwork belt of salvaged decking.
local V, up = Vector3.new, Vector3.yAxis
local rgb, mat = Color3.fromRGB, Enum.Material
local oak, tar, iron, oxide = rgb(115, 82, 59), rgb(75, 55, 46), rgb(55, 53, 49), rgb(144, 81, 49)
local plates = { rgb(104, 99, 84), rgb(82, 80, 72), rgb(123, 94, 71), rgb(92, 86, 78) }

return function(parent, g, x1, z1, x2, z2)
	local model = Instance.new("Model")
	model.Name = "Ore Crossing"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local function part(name, frame, width, height, length, color, material, solid)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanTouch = false
		p.CanCollide = solid == true
		p.CanQuery = p.CanCollide
		p.CastShadow = height >= 0.5 and width >= 0.5
		p.Size = V(width, height, length)
		p.CFrame = frame
		p.Color = color
		p.Material = material
		p.Parent = model
	end

	local a, b = g.required(x1, z1) + up * 0.65, g.required(x2, z2) + up * 0.65
	local axis = V(x2 - x1, 0, z2 - z1)
	local right = axis.Unit:Cross(up)
	local function beam(name, start, finish, size, color, material, solid)
		local delta = finish - start
		local reference = if math.abs(delta.Unit.Y) > 0.99 then right else up
		part(
			name,
			CFrame.lookAt((start + finish) / 2, finish, reference),
			size,
			size,
			delta.Magnitude + 0.04,
			color,
			material,
			solid
		)
	end

	for i, endPoint in { a, b } do
		local top = endPoint + up * 14
		beam("Lintel", top - right * 7.5, top + right * 7.5, 1.55, tar, mat.Wood, true)
		for _, side in { -1, 1 } do
			local toe = endPoint + right * 5.62 * side
			local foot = g.required(toe.X, toe.Z) - up
			local tip = toe + up * 15.4
			beam("Bent", foot, tip, 1.38, oak, mat.Wood, true)
			beam("Knee", toe + up * 9.8, top + right * side * 1.8, 0.74, tar, mat.Wood)
			beam("Cap band", tip - up * 2.7, tip - up * 2, 1.5, oxide, mat.CorrodedMetal)
			local back = toe + axis.Unit * (if i == 1 then -10 else 10)
			local anchor = g.required(back.X, back.Z)
			beam("Deadman", anchor - up, anchor + up * 1.35, 1.3, iron, mat.CorrodedMetal, true)
			beam("Stay", tip - up * 0.8, anchor + up, 0.24, iron, mat.Metal)
		end
	end

	local n = math.clamp(math.ceil(axis.Magnitude / 12) * 2, 12, 36)
	local sag = math.min(axis.Magnitude * 0.055, 13)
	local path = {}
	local function cable(t, side)
		return a:Lerp(b, t) + right * side * 5.24 + up * (14 - (sag + 9.6) * 4 * t * (1 - t))
	end
	for i = 0, n do
		local t = i / n
		local here = a:Lerp(b, t) - up * (4 * sag * t * (1 - t))
		table.insert(path, here)
		if i == 0 then
			continue
		end
		local prev = path[i]
		local length = (here - prev).Magnitude
		local cf = CFrame.lookAt((here + prev) / 2, here)
		local timber = i % 5 == 2 or i % 7 == 0
		part(
			"Deck",
			cf * CFrame.new(0, -0.38, 0),
			10,
			0.76,
			length + 0.08,
			if timber then oak else plates[i % 4 + 1],
			if timber then mat.WoodPlanks else mat.CorrodedMetal,
			true
		)
		if i % 3 ~= 0 then
			local sign = if i % 2 == 0 then -1 else 1
			part(
				"Splice",
				cf * CFrame.new(sign * 1.68, 0.036, 0) * CFrame.Angles(0, sign * 0.068, 0),
				5.7,
				0.08,
				length * 0.78,
				if timber then oxide else plates[(i + 1) % 4 + 1],
				mat.DiamondPlate
			)
		end
		if i % 2 ~= 0 then
			continue
		end
		for _, side in { -1, 1 } do
			local edge = right * side * 4.84
			local last = path[i - 1] + edge
			local post = here + edge
			beam("Handline", last + up * 3.35, post + up * 3.35, 0.18, iron, mat.Metal, true)
			beam("Suspension", cable((i - 2) / n, side), cable(t, side), 0.25, tar, mat.Metal)
			if i < n then
				beam("Hanger", post - up * 0.5, cable(t, side), 0.14, iron, mat.Metal)
				beam("Stanchion", post - up * 0.6, post + up * 3.58, 0.28, oxide, mat.CorrodedMetal)
			end
		end
	end
	model.Parent = parent
	return path
end
