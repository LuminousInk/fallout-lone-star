-- A dry stock well. Each leg seats separately on the shoulder of the cut.
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local iron, zinc = Enum.Material.CorrodedMetal, Enum.Material.Metal
local red, rust, steel = rgb(144, 58, 34), rgb(107, 70, 45), rgb(68, 66, 57)

return function(parent, ground, x, z)
	local tower = Instance.new("Model")
	tower.Name = "Dry stock well"
	local function piece(name, cf, size, color, material, solid, round)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = material
		p.CanCollide = solid == true
		p.CanQuery = p.CanCollide
		p.CanTouch = false
		p.CastShadow = p.CanCollide or size.Magnitude > 5
		if round then
			p.Shape = Enum.PartType.Cylinder
		end
		p.Parent = tower
	end
	local function strut(a, b, width, solid)
		local cf = CFrame.lookAt(a:Lerp(b, 0.5), b)
		piece("Angle iron", cf, V(width, width, (b - a).Magnitude), if solid then rust else steel, iron, solid)
	end

	local well = ground.required(x, z)
	local deck = well + V(0, 34, 0)
	local feet, tops = {}, {}
	for i, dir in { V(-1, 0, -1), V(1, 0, -1), V(1, 0, 1), V(-1, 0, 1) } do
		feet[i] = ground.required(x + dir.X * 5, z + dir.Z * 5) - V(0, 1.1, 0)
		tops[i] = deck + dir * 1.15
		strut(feet[i], tops[i], 0.53, true)
	end
	for i = 1, 4 do
		local j = i % 4 + 1
		local knee = feet[i]:Lerp(tops[i], 0.45)
		strut(feet[j]:Lerp(tops[j], 0.09), knee, 0.24)
		strut(knee, tops[j], 0.24)
		strut(knee, feet[j]:Lerp(tops[j], 0.45), 0.29)
	end
	piece("Pump rod", F(well + V(0, 17, 0)), V(0.32, 36, 0.32), steel, zinc)
	piece("Service deck", F(deck), V(5.7, 0.55, 5.7), rust, Enum.Material.WoodPlanks, true)
	local head = F(deck) * A(0, math.rad(-19), 0)
	piece("Bearing", head * F(0, 1.8, 0), V(1.4, 4, 1.4), steel, iron)
	local shaft = head * F(0, 4, 0)
	piece("Tail boom", shaft * F(0, 0, -5), V(0.45, 0.45, 11), rust, iron)
	piece("Faded vane", shaft * F(0, 0, -9.7) * A(0.13, 0, 0), V(0.2, 4, 5), red, iron)
	piece("Drive", shaft * F(0, 0, 2) * A(0, math.pi / 2, 0), V(4.6, 1.9, 1.9), red, iron, false, true)

	-- Through-spokes stay behind the blades where two panels tore away.
	local wheel = shaft * F(0, 0, 3.8)
	for i = 0, 13 do
		local axis = wheel * A(0, 0, (i + 0.26) * math.pi / 7)
		if i < 7 then
			piece("Spoke", axis, V(0.23, 14, 0.23), steel, zinc)
		end
		if i ~= 3 and i ~= 9 then
			local pitch = if i == 4 then -0.7 else 0.32
			local blade = axis * F(0, 6.45, 0.23) * A(0, pitch, 0)
			local color = if i % 4 == 0 then rust else rgb(171, 159, 138)
			piece("Galvanized sail", blade, V(2.15, 5.8, 0.15), color, if i % 3 == 0 then iron else zinc)
		end
	end

	local bed, normal = ground.required(x + 3, z + 9)
	local right = normal:Cross(V(0, 0, 1)).Unit
	local tank = CFrame.fromMatrix(bed, right, normal)
	piece("Stock trough", tank * F(0, 0.85, 0), V(10, 2.55, 3.9), rust, iron, true)
	piece("Dry basin", tank * F(0, 2.13, 0), V(9.52, 0.05, 3.45), rgb(49, 39, 29), iron)
	tower.Parent = parent
	return tower
end
