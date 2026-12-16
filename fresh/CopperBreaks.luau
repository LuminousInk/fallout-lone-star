-- A neutral discovery, outside the legacy save-slot list.
local Copper = {}
local X, Z = -1430, 760
Copper.approach = { x = X + 98, z = Z - 14 }
local trail = {
	{ 550, -530 },
	{ 550, -474 },
	{ 478, -391 },
	{ 447, -268 },
	{ 420, -159 },
	{ 352, -71 },
	{ 311, -23 },
	{ 246, -27 },
	{ 208, -6 },
	{ 177, 6 },
	{ 101, 0 },
	{ 70, 0 },
}
Copper.trail = trail
-- The trail is marked in both directions. Keep the inside of each turn open.
local stops = {
	{
		535,
		-522,
		-0.74,
		"COPPER BREAKS",
		"ORE RD / 4 SCRAP",
		{ "Pole", -7, 8, 11, 1 },
		{ "Van", -13, 23, 31, 0.93 },
		{
			"Drum",
			-9,
			16,
			8,
			1,
		},
	},
	{ 454, -360, -0.37, "SHAFT 04", "KEEP LEFT", { "Pole", -9, 4, 26, 0.85 }, { "Talus", -6, 10, 33, 0.84 } },
	{ 368, -107, -0.93, "MILL ROAD", "ORE + 4 SCRAP", { "Snag", -14, -6, 46, 1.6 }, { "Rock", -21, -17, 53, 0.48 } },
	{ 262, -44, -1.48, "MINE CAMP", "ADIT WEST ON FOOT", { "Pole", 9, -6, 89, 1 }, { "Bin", 15, -14, 77, 0.92 } },
}
function Copper.paint(roads)
	for i = 2, #trail do
		local a, b = trail[i - 1], trail[i]
		table.insert(roads, {
			ax = X + a[1],
			az = Z + a[2],
			bx = X + b[1],
			bz = Z + b[2],
			halfWidth = 7,
			shoulder = 4,
			elevationA = 0,
			elevationB = 0,
			isDirt = true,
		})
	end
end
function Copper.reserved(x, z, r)
	for _, stop in stops do
		if math.abs(x - X - stop[1]) < r + 36 and math.abs(z - Z - stop[2]) < r + 36 then
			return true
		end
	end
	if math.abs(z - Z - 92) < 24 + r and (math.abs(x - X + 92) < 20 + r or math.abs(x - X - 104) < 20 + r) then
		return true
	end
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
	local signs = require(script.Parent.Signs)
	signs.face(board, Enum.NormalId.Front, title, detail)
	signs.face(board, Enum.NormalId.Back, "BONEYARD", "VIA RAIL LINE")
end
local function buildCamp(root, g, reward)
	local camp = Instance.new("Folder")
	camp.Name = "CopperBreaks"
	camp.Parent = root
	require(script.Parent.OreBridge)(camp, g, X - 70, Z, X + 70, Z)
	task.wait()
	require(script.Parent.OreCamp)(camp, g, X - 135, Z)
	task.wait()
	require(script.Parent.OreTram)(camp, g, X, Z, require(script.Parent.Signs).face)
	local box = g.put(camp, "Crate", X - 135, Z, 16, 0.93, "solid")
	reward(box)
	marker(camp, g, Copper.approach.x, Copper.approach.z, -math.pi / 2, "COPPER BREAKS", "FOOT TRAFFIC")
	g.put(camp, "Van", X + 129, Z + 30, 71, 1, "scatter")
	task.wait()
	local rng = Random.new(3817)
	for i = 1, 22 do
		local dx = ({ -1, 1 })[i % 2 + 1] * rng:NextNumber(51, 87)
		local dz = (if i % 4 < 2 then -1 else 1) * rng:NextNumber(47, 160)
		if (dx < 0 and math.abs(dz) < 95) or (dz > 58 and dz < 127 and math.abs(dx) > 60) then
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
end

-- Registration is inert until the single writer finishes this stop's footprint.
function Copper.register(queue, root, g, reward)
	for i, stop in stops do
		local sx, sz = X + stop[1], Z + stop[2]
		table.insert(queue, {
			name = "OreRoad" .. i,
			x = sx,
			z = sz,
			radius = 440,
			bounds = { -40, 40, -40, 40 },
			run = function()
				local zone = Instance.new("Folder")
				zone.Name = "OreRoad" .. i
				zone.Parent = root
				marker(zone, g, sx, sz, stop[3], stop[4], stop[5])
				for j = 6, #stop do
					local p = stop[j]
					g.put(zone, p[1], sx + p[2], sz + p[3], p[4], p[5], "scatter")
				end
				for j, key in { "Brush", "Scree", "Brush", "Gravel", "Brush", "Scree" } do
					g.put(
						zone,
						key,
						sx + math.cos(j * 3.5) * j,
						sz + math.sin(j * 3.5) * j,
						j * 53,
						1 + j * 0.22,
						"scatter"
					)
				end
			end,
		})
	end
	table.insert(queue, {
		name = "CopperBreaks",
		x = X,
		z = Z,
		rangeX = 755,
		rangeZ = 688,
		bounds = { -260, 240, -196, 205 },
		run = function()
			buildCamp(root, g, reward)
		end,
	})
end
return Copper
