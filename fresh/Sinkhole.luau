-- The Syndicate's bar hangs between the two limestone lips of Shaft 92.
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local metal, steel, light = Enum.Material.CorrodedMetal, Enum.Material.Metal, Enum.Material.Neon
local ink = Color3.fromRGB(45, 48, 46)
local rust = Color3.fromRGB(144, 75, 44)
local sand = Color3.fromRGB(175, 147, 106)
local jade = Color3.fromRGB(41, 102, 85)
local aqua = Color3.fromRGB(84, 248, 210)
local pink = Color3.fromRGB(255, 83, 114)

return function(root, g, site)
	local club = Instance.new("Model")
	club.Name = "Shaft 92"
	local function y(x, z)
		return g.required(site.x + x, site.z + z).Y
	end
	local function part(name, cf, size, color, material, solid)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanTouch = false
		p.CanCollide = solid == true
		p.CanQuery = p.CanCollide
		p.CastShadow = math.min(size.X, size.Y, size.Z) > 0.8 and size.Magnitude > 6
		p.Color = color
		p.Material = material
		p.Size = size
		p.CFrame = F(site.x, 0, site.z) * cf
		p.Parent = club
		return p
	end
	local function cable(a, b, w, color)
		part("Cable", CFrame.lookAt((a + b) / 2, b), V(w, w, (a - b).Magnitude + 0.2), color, steel)
	end
	local function stock(id, x, z, yaw, scale, mode)
		return g.put(club, id, site.x + x, site.z + z, yaw, scale, mode)
	end
	-- Suspension elevation follows the rocky shoulders, never an excavated pad.
	local top = -math.huge
	for _, x in { 35, 50, 64, 72, 80 } do
		for _, z in { -6, 0, 6 } do
			top = math.max(top, y(x, z) + 0.65)
		end
	end
	local deck = top - 10
	for x = 142, 210, 17 do
		for z = -28, 28, 14 do
			deck = math.max(deck, y(x, z) + 4)
		end
	end
	local function at(x, h, z)
		return F(x, deck + h, z)
	end
	part("Casino floor", at(176, -0.6, 0), V(68, 1.2, 56), sand, Enum.Material.WoodPlanks, true)
	local crest = math.max(top + 44, deck + 48)
	for _, x in { 146, 206 } do
		for _, side in { -1, 1 } do
			-- Even the inside edge of each foundation clears the 106-stud radius.
			local z = side * 121
			local lo, hi = math.huge, -math.huge
			for i = -6, 6, 6 do
				for j = -6, 6, 6 do
					local level = y(x + i, z + j)
					hi, lo = math.max(hi, level), math.min(lo, level)
				end
			end
			local base = hi + 1
			part(
				"Anchor block",
				F(x, (base + lo - 2) / 2, z),
				V(13, base - lo + 2, 13),
				sand,
				Enum.Material.Concrete,
				true
			)
			part("Suspension pier", F(x, (base + crest) / 2, z), V(5, crest - base, 5), rust, metal, true)
			part("Sheave", F(x, crest, z), V(7, 4, 6), ink, steel, true)
			local endZ = side * 149
			local anchor = y(x, endZ)
			part("Deadman", F(x, anchor, endZ), V(8, 6, 9), ink, Enum.Material.Concrete, true)
			cable(V(x, crest, z), V(x, anchor + 2, endZ), 1, ink)
		end
		local function main(z)
			local sag = deck + 29
			return V(x, sag + (crest - sag) * (z / 121) ^ 2, z)
		end
		local knots = { -121, -90, -58, -26, 0, 26, 58, 90, 121 }
		for i = 2, #knots do
			cable(main(knots[i - 1]), main(knots[i]), 0.86, ink)
		end
		for _, z in { -26, 26 } do
			cable(main(z), V(x, deck - 2, z), 0.7, rust)
			part("Hanger shoe", at(x, 1, z), V(2.1, 6, 2.1), ink, steel, true)
		end
		part("Stringer", at(x, -2, 0), V(2, 2, 57), ink, metal, true)
	end
	for _, side in { -1, 1 } do
		part("Tower header", F(176, crest - 3, side * 121), V(60, 3, 3), ink, steel, true)
		part("Deck girder", at(176, -1.6, side * 26), V(68, 2, 2), rust, metal, true)
		part("Guard", at(176, 3.6, side * 27), V(68, 1, 1), ink, steel, true)
		for x = 144, 208, 16 do
			part("Guard post", at(x, 1.8, side * 27), V(0.6, 3.6, 0.6), ink, steel)
		end
		part("West guard", at(143, 3.6, side * 17), V(1, 1, 20), ink, steel, true)
		part("Gate post", at(143, 1.8, side * 7), V(1, 4, 1), ink, steel, true)
	end
	-- The toe feathers into the west rim. No bridge supports in the throat.
	local function crossing(x1, h1, x2, h2)
		local delta = V(x2 - x1, h2 - h1, 0)
		local cf = F((x1 + x2) / 2, (h1 + h2) / 2, 0) * A(0, 0, math.atan2(delta.Y, delta.X))
		part(
			"Boardwalk",
			cf * F(0, -0.55, 0),
			V(delta.Magnitude + 0.25, 1.1, 13),
			ink,
			Enum.Material.DiamondPlate,
			true
		)
		for _, side in { -1, 1 } do
			part("Handrail", cf * F(0, 3.6, 6.2 * side), V(delta.Magnitude + 0.4, 0.7, 0.7), rust, metal, true)
			part("Edge plate", cf * F(0, 0.06, 5.7 * side), V(delta.Magnitude, 0.15, 0.42), sand, metal)
			local n = math.ceil(delta.Magnitude / 16)
			for i = 0, n - 1 do
				part("Post", cf * F((i / n - 0.5) * delta.Magnitude, 1.7, 6.2 * side), V(0.55, 3.8, 0.55), rust, metal)
			end
		end
	end
	crossing(35, y(35, 0) - 0.25, 78, top)
	crossing(78, top, 142, deck)
	local function aboard(id, x, z, yaw, scale, mode)
		local prop = stock(id, x, z, yaw, scale, mode)
		prop:PivotTo(F(site.x + x, deck, site.z + z) * A(0, math.rad(yaw), 0))
	end
	-- A pair of salvaged bus shelters face the table. A slab seals the east rail.
	aboard("Stop", 163, -20, 0, 1, "solid")
	aboard("Stop", 163, 20, 180, 1, "solid")
	aboard("Bench", 163, -15, 0, 1, "solid")
	aboard("Bench", 163, 15, 180, 1, "solid")
	aboard("Scrapper", 200, 1, 90, 1, "upright")
	aboard("Crate", 200, -13, 9, 1, "solid")
	aboard("Drum", 199, 13, 0, 0.95, "solid")
	aboard("Drum", 202, 15, 0, 0.9, "solid")
	part("Saloon back", at(208, 7, 0), V(2, 14, 54), jade, metal, true)
	part("Awning", at(198, 14, 0), V(23, 1, 42), rust, metal, true)
	part("Counter", at(194, 2, 0), V(3, 4, 26), ink, Enum.Material.WoodPlanks, true)
	part("Brass lip", at(194, 4.1, 0), V(4, 0.4, 27), sand, steel, true)
	local footlight = part("Bar strip", at(192.4, 3, 0), V(0.18, 0.35, 26), aqua, light)
	local board = part("Marquee", at(187, 12.4, 0), V(1, 5.5, 37), ink, steel, true)
	local face = Instance.new("SurfaceGui")
	face.Face = Enum.NormalId.Left
	face.CanvasSize = Vector2.new(950, 140)
	face.MaxDistance = 320
	face.LightInfluence = 0.12
	face.Parent = board
	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(1, 1)
	title.BackgroundTransparency = 1
	title.TextColor3 = pink
	title.Font = Enum.Font.Highway
	title.TextSize = 105
	title.Text = "SHAFT  92   /   CLUB"
	title.Parent = face
	for _, side in { -1, 1 } do
		local strip = part("Tube", at(186.4, 12.4 + side * 2.5, 0), V(0.35, 0.36, 37), pink, light)
		local glow = Instance.new("PointLight")
		glow.Color = if side == 1 then pink else aqua
		glow.Range = 20
		glow.Brightness = 1.5
		glow.Parent = if side == 1 then strip else footlight
	end
	local function disc(name, h, r, t, color, mat)
		local p = part(name, at(171, h, 0) * A(0, 0, math.pi / 2), V(t, 2 * r, 2 * r), color, mat, true)
		p.Shape = Enum.PartType.Cylinder
	end
	disc("Hatch 92", 0.16, 6, 0.32, ink, metal)
	disc("Pedestal", 1.7, 1.7, 3, sand, steel)
	disc("Table rim", 3.25, 5.6, 0.65, rust, metal)
	disc("Poker felt", 3.63, 5.2, 0.15, jade, Enum.Material.Fabric)
	for i = 0, 4 do
		local cf = at(171, 0, 0) * A(0, i * math.pi * 0.4, 0)
		part("Stool", cf * F(0, 1.25, 7.6), V(2, 2.5, 2), ink, steel, true)
		part("Hand", cf * F(0, 3.74, 3.75), V(1.5, 0.06, 1), sand, Enum.Material.SmoothPlastic)
	end
	stock("Van", 48, 26, 53, 1, "solid")
	stock("Shed", 51, -34, -16, 1, "building")
	stock("Lamp", 54, -14, 55, 0.84, "upright")
	stock("Sign", 30, 11, 88, 1.35, "upright")
	-- Exposed limestone shelves and broken scree around the two steep lips.
	-- Avoid the bridge approach, the pier footings and the east footpath out.
	for _, v in
		{
			{ "Talus", 111, -44, 23, 0.93 },
			{ "Outcrop", 118, -68, 71, 0.82 },
			{ "Talus", 139, -75, 36, 0.92 },
			{ "Talus", 168, -87, 64, 1.08 },
			{ "Shale", 218, -76, 18, 0.31 },
			{ "Talus", 234, -65, 43, 0.96 },
			{ "Talus", 241, 53, -61, 0.88 },
			{ "Outcrop", 218, 79, 42, 0.78 },
			{ "Shale", 193, 89, 66, 0.37 },
			{ "Talus", 163, 81, 81, 0.98 },
			{ "Talus", 146, 73, 34, 0.84 },
			{ "Outcrop", 116, 58, -33, 0.77 },
			{ "Shale", 101, 36, 91, 0.37 },
		}
	do
		local _, normal, material = g.required(site.x + v[2], site.z + v[3])
		if normal and material ~= Enum.Material.Water and normal.Y > 0.714 and normal.Y < 0.912 then
			local rock = stock(v[1], v[2], v[3], v[4], v[5])
			-- Bury the underside of broad irregular meshes on the steep bank.
			rock:PivotTo(rock:GetPivot() - V(0, if v[1] == "Outcrop" then 3.4 else 1.3, 0))
			local direction = math.atan2(v[3], v[2] - 180)
			for j = -1, 1 do
				local a = direction + j * 0.087
				local x, z = 180 + math.cos(a) * (98 + 3 * j), math.sin(a) * (98 + 3 * j)
				stock(if j == 0 then "Gravel" else "Scree", x, z, v[4] + j * 33, 1.1 + j * 0.23)
			end
		end
	end
	stock("Snag", 71, 60, 13, 1.6)
	stock("Crate", 44, -17, 14, 1, "solid")
	stock("Fence", 61, 15, 89, 1, "solid")
	for j, v in { { 65, 16 }, { 79, -15 }, { 102, -63 }, { 243, 84 }, { 155, 109 }, { 225, -102 }, { 71, 48 } } do
		stock("Gravel", v[1], v[2], 17 * j, 1.5)
		for k = 1, 4 do
			local a = 2 * j + k * 1.7
			stock("Brush", v[1] + math.sin(a) * 5, v[2] + math.cos(a) * 6, 17 * j, 1 + 0.33 * k)
		end
	end
	stock("Brush", 31, 15, 7, 2)
	club.Parent = root
	return club
end
