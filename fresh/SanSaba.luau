-- The Dusk Bell, west of the Webb crossing. Keep all three county roads open.
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local stone, trim, base = rgb(196, 164, 114), rgb(226, 202, 159), rgb(128, 107, 84)
local tile, iron, oak, brass = rgb(143, 70, 44), rgb(77, 72, 64), rgb(87, 57, 41), rgb(175, 117, 55)
local lime, steel, wood = Enum.Material.Limestone, Enum.Material.CorrodedMetal, Enum.Material.WoodPlanks
local half = math.pi / 2
return function(root, g, site)
	local zone = Instance.new("Model")
	zone.Name = "Mission San Saba"
	local function ground(x, z)
		return g.required(site.x + x, site.z + z).Y
	end
	local function put(key, x, z, yaw, scale, mode)
		return g.put(zone, key, site.x + x, site.z + z, yaw, scale, mode)
	end
	local function block(name, cf, w, h, d, c, solid, mat, shape)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = V(w, h, d)
		p.CFrame = F(site.x, 0, site.z) * cf
		p.Color = c
		p.Material = mat or lime
		if shape then
			p.Shape = shape
		end
		p.Anchored = true
		p.CanCollide = solid
		p.CanTouch = false
		p.CanQuery = solid
		p.CastShadow = math.min(w, h, d) >= 0.7
		p.Parent = zone
		return p
	end
	local function disk(name, cf, r, h, c, solid, mat)
		return block(name, cf * A(0, 0, half), h, r * 2, r * 2, c, solid, mat, Enum.PartType.Cylinder)
	end
	local function support(name, x, z, w, d, h, c)
		local bottom = math.huge
		local top = -math.huge
		for i = -1, 1 do
			for j = -1, 1 do
				local y = ground(x + i * w / 2, z + j * d / 2)
				bottom = math.min(bottom, y - 1)
				top = math.max(top, y + h)
			end
		end
		block(name, F(x, (top + bottom) / 2, z), w, top - bottom, d, c, true)
		return F(x, top, z)
	end
	local function cross(cf, s)
		block("Cedar cross", cf, 1.3 * s, 11 * s, 1.2 * s, oak, false, wood)
		block("Crossarm", cf * F(0, 1.7 * s, 0), 6.6 * s, 1.25 * s, 1.3 * s, oak, false, wood)
	end
	-- Open nave with a raised altar, recessed rose window and shuttered side lights.
	local n = support("Nave footing", -98, 8, 44, 68, 0.3, base)
	block("Sanctuary", n * F(0, 13, -32), 42, 26, 3, stone, true)
	block("Chancel", n * F(0, 0.65, -23), 29, 1.3, 14, trim, true)
	block("Altar", n * F(0, 3, -22), 11, 3.4, 4, base, true)
	cross(n * F(0, 13, -30), 1.35)
	for _, s in { -1, 1 } do
		block("Limewash", n * F(20 * s, 12, 0), 2.5, 24, 66, stone, true)
		block("Roof", n * F(11 * s, 26.3, 0) * A(0, 0, -s * 0.265), 24, 1.8, 70, tile, true, Enum.Material.Brick)
		for _, z in { -23, 0, 23 } do
			block("Buttress", n * F(s * 21, 8, z), 5, 19, 4, base, true)
			block("Pew", n * F(10 * s, 1.3, z * 0.52 + 6), 11, 2.6, 2.8, oak, true, wood)
		end
		for _, z in { -12, 12 } do
			block("Window reveal", n * F(s * 21.3, 14, z), 0.6, 11, 8, trim, false)
			block("Rolled shutter", n * F(s * 21.7, 14, z), 0.5, 9, 6, iron, false, steel)
		end
		block("Facade", n * F(s * 14, 13, 32), 15, 26, 3.2, stone, true)
		block("Portal", n * F(s * 7, 6, 34), 2.1, 12, 2.2, trim, true)
		block("Steel doors", n * F(s * 13, 6, 34), 9.8, 12, 0.65, iron, false, steel)
	end
	block("Ridge cap", n * F(0, 29.5, 0), 2, 1.3, 70, tile, true, Enum.Material.Brick)
	block("Transom", n * F(0, 21, 32), 14, 10, 3, stone, true)
	block("Gable", n * F(0, 27, 32), 30, 5, 3.4, stone, true)
	block("Coping", n * F(0, 29.8, 32), 32, 1, 4, trim, true)
	for i = -4, 4 do
		block("Voussoir", n * F(0, 11, 33) * A(0, 0, i * math.pi / 9) * F(0, 7, 0), 2.95, 2.45, 4.2, trim, true)
	end
	for i, shade in { trim, iron } do
		disk("Oculus", n * F(0, 24, 33.9 + i * 0.25) * A(half, 0, 0), if i == 1 then 4 else 3, 0.48, shade, false)
	end
	cross(n * F(0, 34, 32), 0.86)
	local porch = ground(-98, 50)
	for i = 0, 4 do
		local h = n.Position.Y + (porch - n.Position.Y) * i / 5
		local foot = ground(-98, 43 + i * 2) - 1
		block("Threshold", F(-98, (foot + h) / 2, 43 + i * 2), 16, math.max(0.2, h - foot), 2.04, trim, true)
	end
	-- Four open piers frame the bell above a square limestone tower.
	local b = support("Bell tower", -66, 29, 20, 22, 34, stone)
	block("Cornice", b, 22, 2, 24, trim, true)
	for _, s in { -1, 1 } do
		for _, d in { -1, 1 } do
			block("Belfry pier", b * F(8 * s, 8, 8 * d), 3.4, 16, 3.4, stone, true)
		end
		block("Slit", b * F(4 * s, -11, 11.1), 2, 7, 0.35, iron, false, steel)
	end
	block("Lintel", b * F(0, 15, 0), 21, 3, 21, trim, true)
	block("Bell yoke", b * F(0, 12, 0), 17, 2, 2, oak, false, wood)
	disk("Dusk bell", b * F(0, 8, 0), 3.6, 7, brass, false, Enum.Material.Metal)
	disk("Lip", b * F(0, 5, 0), 4.7, 1.3, brass, false, Enum.Material.Metal)
	disk("Clapper", b * F(0, 3.7, 0), 0.85, 2, iron, false, steel)
	block("Cupola", b * F(0, 16, 0), 19, 17, 19, tile, true, Enum.Material.Brick, Enum.PartType.Ball)
	cross(b * F(0, 28, 0), 1)
	-- The Webb road gate opens directly into the clinic courtyard.
	for _, v in
		{
			{ -139, 64, 3, 109 },
			{ -118, 118, 45, 3 },
			{ -54, 118, 41, 3 },
			{ -35, 103, 3, 31 },
			{ -35, 58, 3, 30 },
			{
				-45,
				43,
				22,
				3,
			},
		}
	do
		local cap = support("Court wall", v[1], v[2], v[3], v[4], 6, stone)
		block("Wall cap", cap, v[3] + 0.7, 0.75, v[4] + 0.7, tile, true, Enum.Material.Brick)
	end
	for _, z in { 72, 89 } do
		support("Gate pier", -35, z, 5, 5, 10, base)
	end
	local w = support("Well plinth", -71, 83, 12, 12, 0.2, base)
	disk("Court well", w * F(0, 1.8, 0), 4.8, 3.6, trim, true)
	disk("Cistern", w * F(0, 3.61, 0), 3.8, 0.1, rgb(44, 72, 65), false, Enum.Material.Glass)
	for _, s in { -1, 1 } do
		block("Windlass", w * F(5 * s, 5, 0), 0.9, 10, 0.9, oak, true, wood)
		block("Well roof", w * F(0, 11, 3 * s) * A(0.38 * s, 0, 0), 14, 1, 7, tile, true, Enum.Material.Brick)
	end
	block("Spindle", w * F(0, 7, 0), 12, 0.85, 0.85, oak, false, wood, Enum.PartType.Cylinder)
	block("Rope", w * F(0, 5.4, 0), 0.25, 3.3, 0.25, oak, false, wood)
	put("Shed", -121, 83, 90, 1.1, "building")
	put("Bench", -84, 60, -8, 1, "solid")
	put("Bench", -107, 63, 9, 1, "solid")
	put("Crate", -116, 66, 9, 1, "solid")
	put("Crate", -121, 65, -11, 0.9, "solid")
	put("Drum", -128, 100, 0, 0.96)
	put("Oak", -48, 104, 18, 1.5, "upright")
	put("Brush", -55, 101, 48, 2)
	put("Van", -57, 132, 82, 0.92, "solid")
	put("Fence", -114, 128, 21, 1.25, "solid")
	put("Stump", -112, 135, -15, 1.4)
	put("Shale", -140, 3, 14, 0.22)
	put("Snag", -132, 25, 42, 1.4)
	-- The high irrigation channel follows the southern edge of the old orchard.
	-- Alternating spans drain into a surviving catch cistern at the eastern end.
	local waterZ = 318
	local startX = -462
	local crown = -math.huge
	for k = 0, 9 do
		crown = math.max(crown, ground(startX + 32 * k, waterZ) + 22)
	end
	for k = 0, 9 do
		local x = startX + k * 32
		local low = ground(x, waterZ) - 2
		local hi = crown - 0.34 * k
		block("Aqueduct pier", F(x, (low + hi) / 2, waterZ), 5, hi - low, 8, stone, true)
		block("Spring course", F(x, hi - 10, waterZ), 6, 2, 9, base, true)
		if k < 9 then
			local span = F(x + 16, hi - 0.17, waterZ) * A(0, 0, -0.0106)
			block("Water course", span, 32.4, 3, 8, stone, true)
			for _, side in { -1, 1 } do
				block("Channel lip", span * F(0, 2, side * 3.5), 32.4, 2, 1.25, tile, true, Enum.Material.Brick)
				block("Haunch", span * F(10 * side, -5, 0) * A(0, 0, -side * 0.82), 13, 4, 7, stone, true)
			end
			block("Crown block", span * F(0, -2, 0), 15, 3, 7, trim, true)
		end
	end
	local tank = support("Orchard cistern", -163, 318, 22, 22, 11, stone)
	disk("Catch basin", tank, 10, 1, trim, true)
	disk("Standing water", tank * F(0, 0.52, 0), 8.6, 0.18, rgb(56, 94, 85), false, Enum.Material.Glass)
	-- Dead trees outnumber survivors. Gaps mark the mule track and blight.
	for row, z in { 252, 270, 302 } do
		for i, x in { -430, -391, -356, -266, -218, -182 } do
			if (row * 5 + i) % 7 == 0 then
				continue
			end
			local kind = if i == row or i == 6 then "Oak" elseif (i + row) % 3 == 0 then "Stump" else "Snag"
			put(
				kind,
				x + 3 * math.sin(i * row),
				z + 2 * math.cos(i),
				i * 49 + row * 17,
				1.1 + 0.1 * ((row + i) % 4),
				"upright"
			)
		end
	end
	-- Spaced family plots straddle an unobstructed processional path.
	for _, side in { -1, 1 } do
		support("Cemetery wall", 283 + side * 53, 39, 2, 94, 4, stone)
		support("Gatepost", 271 + side * 10, -7, 4, 4, 8, trim)
		support("Gatepost", 271 + side * 10, 86, 4, 4, 8, trim)
	end
	for _, z in { -7, 86 } do
		support("Low wall", 245, z, 29, 2, 4, stone)
		support("Low wall", 309, z, 53, 2, 4, stone)
	end
	for row = 1, 4 do
		for col, x in { 243, 255, 290, 305, 320 } do
			if col == row and row % 2 == 0 then
				continue
			end
			local z = row * 19 - 9 + math.sin(col * row)
			local head = F(x, ground(x, z), z) * A(0, 0, 0.13 * math.cos(row * col))
			if (row + col) % 3 == 0 then
				cross(head * F(0, 1.8, 0), 0.51)
			else
				block("Headstone", head * F(0, 1.45, 0), 3.3, 4, 1.3, if row == 1 then trim else base, true)
			end
		end
	end
	-- Two raised cloister walks rise toward the belfry. Leave the center open
	-- to the hospice and north gallery. Every threshold has its own short stair.
	for _, z in { -319, -251 } do
		local walk = support("Cloister terrace", 315, z, 134, 14, 1, stone)
		local side = if z == -319 then 1 else -1
		for i = 0, 6 do
			local localX = (i - 3) * 21
			block("Cloister column", walk * F(localX, 5.75, 0), 2.45, 11.5, 2.45, trim, true)
			block("Abacus", walk * F(localX, 11, 0), 4.5, 1.6, 4.5, stone, true)
			if i < 6 then
				local y = ground(315 + localX + 10.5, z + 18 * side)
				local drop = walk.Y - y + 0.3
				block(
					"Terrace approach",
					walk * F(localX + 10.5, -drop / 2 - 0.3, 12.5 * side) * A(side * math.atan2(drop, 11), 0, 0),
					13,
					0.65,
					math.sqrt(121 + drop * drop) + 0.4,
					stone,
					true
				)
			end
		end
		block("Arcade beam", walk * F(0, 12, 0), 134, 2, 3.6, base, true)
		for _, k in { -1, 1 } do
			block(
				"Clay tiles",
				walk * F(0, 13, k * 4) * A(0.29 * k, 0, 0),
				136,
				1.3,
				9.4,
				tile,
				true,
				Enum.Material.Brick
			)
		end
	end
	local basin = support("Font", 348, -284, 17, 17, 0.35, base)
	disk("Pilgrim basin", basin * F(0, 1, 0), 8, 2, stone, true)
	disk("Water", basin * F(0, 2, 0), 6.8, 0.15, rgb(75, 104, 88), false, Enum.Material.Glass)
	disk("Stem", basin * F(0, 4, 0), 1.6, 5, base, true)
	disk("Upper font", basin * F(0, 6.5, 0), 4, 1.2, trim, true)
	zone.Parent = root
	return zone
end
