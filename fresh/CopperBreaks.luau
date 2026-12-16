-- A neutral discovery, outside the legacy save-slot list.
local Copper = {}
local X, Z = -1430, 760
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
local ready = false
-- The trail is marked in both directions. Keep the inside of each turn open.
local stops = {
	{
		535,
		-522,
		-0.74,
		"COPPER BREAKS",
		"ORE ROAD",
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
	{ 368, -107, -0.93, "COPPER BREAKS", "MILL ROAD", { "Snag", -14, -6, 46, 1.6 }, { "Rock", -21, -17, 53, 0.48 } },
	{ 262, -44, -1.48, "MINE CAMP", "WEST RIM", { "Pole", 9, -6, 89, 1 }, { "Bin", 15, -14, 77, 0.92 } },
}
local marked = {}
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
function Copper.visit(root, g, tile, x, z, reward)
	for i, stop in stops do
		local sx, sz = X + stop[1], Z + stop[2]
		if not marked[i] and (x - sx) ^ 2 + (z - sz) ^ 2 < 440 ^ 2 then
			for a = math.floor((sx - 40) / 128), math.floor((sx + 40) / 128) do
				for b = math.floor((sz - 40) / 128), math.floor((sz + 40) / 128) do
					tile(a, b)
				end
			end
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
			marked[i] = true
		end
	end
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
	require(script.Parent.OreTram)(camp, g, X, Z, require(script.Parent.Signs).face)
	local box = g.put(camp, "Crate", X - 135, Z, 16, 0.93, "solid")
	reward(box)
	marker(camp, g, X + 98, Z - 14, -math.pi / 2, "COPPER BREAKS", "FOOT TRAFFIC")
	g.put(camp, "Van", X + 129, Z + 30, 71, 1, "scatter")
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
	ready = true
end
return Copper
