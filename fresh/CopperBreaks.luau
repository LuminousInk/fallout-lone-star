-- A neutral discovery, outside the legacy save-slot list.
local Copper = {}
local X, Z = -1430, 760
local trail =
	{ { 550, -474 }, { 478, -391 }, { 447, -268 }, { 420, -159 }, { 352, -71 }, { 311, -23 }, { 231, 9 }, { 162, 15 }, {
		101,
		0,
	}, {
		70,
		0,
	} }
local ready = false
function Copper.paint(roads)
	for i = 2, #trail do
		local a, b = trail[i - 1], trail[i]
		table.insert(
			roads,
			{ ax = X + a[1], az = Z + a[2], bx = X + b[1], bz = Z + b[2], halfWidth = 7, shoulder = 4, elevationA = 0, elevationB = 0, isDirt = true }
		)
	end
end
function Copper.reserved(x, z, r)
	return x > X - 212 - r and x < X + 119 + r and math.abs(z - Z) < 89 + r
end
local function marker(parent, g, x, z, angle, title, detail)
	local foot = CFrame.new((g.required(x, z))) * CFrame.Angles(0, angle, 0)
	local function panel(cf, size)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Size = size
		p.Material = Enum.Material.CorrodedMetal
		p.Color = Color3.fromRGB(87, 56, 39)
		p.CFrame = foot * cf
		p.Parent = parent
		return p
	end
	panel(CFrame.new(0, 4, 0), Vector3.new(0.64, 11, 0.64))
	local board = panel(CFrame.new(0, 8, -0.5), Vector3.new(16, 7, 0.4))
	require(script.Parent.Signs).face(board, Enum.NormalId.Front, title, detail)
end
function Copper.visit(root, g, tile, x, z, reward)
	if ready or math.abs(x - X) > 755 or math.abs(z - Z) > 688 then
		return
	end
	for i = math.floor((X - 260) / 128), math.floor((X + 240) / 128) do
		for j = math.floor((Z - 196) / 128), math.floor((Z + 205) / 128) do
			tile(i, j)
		end
	end
	local camp = Instance.new("Folder")
	camp.Name = "CopperBreaks"
	camp.Parent = root
	require(script.Parent.OreBridge)(camp, g, X - 70, Z, X + 70, Z)
	require(script.Parent.OreCamp)(camp, g, X - 135, Z)
	reward(g.put(camp, "Crate", X - 135, Z, 16, 0.93, "solid"))
	marker(camp, g, X + 98, Z - 14, -math.pi / 2, "COPPER BREAKS", "FOOT TRAFFIC")
	g.put(camp, "Van", X + 129, Z + 30, 71, 1, "scatter")
	local rng = Random.new(3817)
	for i = 1, 22 do
		local dx = ({ -1, 1 })[i % 2 + 1] * rng:NextNumber(51, 87)
		local dz = (if i % 4 < 2 then -1 else 1) * rng:NextNumber(47, 160)
		if dx < 0 and math.abs(dz) < 95 then
			continue
		end
		local pos, normal = g.required(X + dx, Z + dz)
		if normal.Y < 0.73 then
			continue
		end
		g.put(
			camp,
			if i % 3 == 0 then "Outcrop" else "Talus",
			pos.X,
			pos.Z,
			i * 73,
			rng:NextNumber(0.48, 1.08),
			"scatter"
		)
		for j, key in { "Brush", "Scree", "Brush" } do
			g.put(
				camp,
				key,
				pos.X + rng:NextNumber(-9, 9),
				pos.Z + rng:NextNumber(-9, 9),
				j * 37 + i * 9,
				rng:NextNumber(0.75, 2.36),
				"scatter"
			)
		end
	end
	camp:SetAttribute("Ready", true)
	ready = true
end
return Copper
