-- The highway moved to the wash when the center of the old viaduct fell.
-- Local +Z crosses the wash. The lower road and both shelves are untouched.
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb, mat = Color3.fromRGB, Enum.Material
local chalk, iron, ash = rgb(150, 132, 110), rgb(93, 63, 47), rgb(66, 61, 57)
local straw, red, tar = rgb(203, 155, 66), rgb(142, 51, 35), rgb(54, 49, 44)
local site = { name = "Buzzard Cut", kind = "scenery", x = 1671.5, z = -3566.63, bounds = { -114, 98, -194, 240 } }
local yaw = -math.atan2(452, 1598)
local frame = F(site.x, 0, site.z) * A(0, yaw, 0)
function site.reserved(x, z, r)
	if math.abs(x - site.x) > 125 + r or math.abs(z - site.z) > 254 + r then
		return false
	end
	local p = frame:PointToObjectSpace(V(x, 0, z))
	return math.abs(p.X) < 52 + r and p.Z > -188 - r and p.Z < 243 + r
end

function site.build(parent, g, salvage)
	local root = Instance.new("Model")
	root.Name = site.name
	root.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local function height(x, z)
		local p = frame * V(x, 0, z)
		return g.required(p.X, p.Z).Y
	end
	local function part(name, cf, size, color, solid, material, ladder)
		local p = Instance.new(if ladder then "TrussPart" else "Part")
		p.Name, p.Size, p.CFrame = name, size, frame * cf
		p.Anchored, p.CanTouch = true, false
		p.CanQuery, p.CanCollide = solid == true, solid == true
		p.CastShadow = math.min(size.X, size.Y, size.Z) > 0.65 or ladder == true
		p.Color, p.Material = color, material or mat.CorrodedMetal
		p.Parent = root
		return p
	end
	local function beam(name, a, b, w, d, color, solid, material)
		return part(name, CFrame.lookAt((a + b) * 0.5, b), V(w, d, (b - a).Magnitude), color, solid, material)
	end
	local function stock(key, x, z, angle, scale, y)
		local q = frame * V(x, 0, z)
		local model = g.put(root, key, q.X, q.Z, math.deg(yaw) + angle, scale, "solid")
		if y then
			model:PivotTo(frame * F(x, y, z) * A(0, math.rad(angle), 0))
		end
		return model
	end
	local north, south = height(0, -176), height(0, 232)
	-- The caps carry two weathered plate girders. Fit all four bottom
	-- corners separately, including the pair high on the south escarpment.
	local function support(z, y)
		part("Cap", F(0, y - 8, z), V(30, 4, 8), chalk, true, mat.Concrete)
		for _, x in { -9, 9 } do
			local foot = math.huge
			for _, dx in { -2.5, 2.5 } do
				for _, dz in { -3, 3 } do
					foot = math.min(foot, height(x + dx, z + dz) - 1)
				end
			end
			part("Pier", F(x, (y - 10 + foot) / 2, z), V(5, y - 10 - foot, 6), chalk, true, mat.Concrete)
			part("Bearing", F(x, y - 11, z), V(7, 2.5, 7), iron, true)
		end
	end
	local function road(name, a, b, y)
		local middle, length = (a + b) / 2, b - a
		part(name, F(0, y - 1.35, middle), V(30, 2.7, length), ash, true, mat.Asphalt)
		for _, i in { -1, 1 } do
			part("Girder", F(i * 10, y - 4.35, middle), V(2, 3.3, length), iron, true)
			part("Fog line", F(i * 12.7, y + 0.026, middle), V(0.43, 0.06, length - 4), chalk)
			-- Leave an eight-stud opening above the yellow service ladder.
			local function parapet(lo, hi)
				part("Parapet", F(i * 14.4, y + 1.3, (lo + hi) / 2), V(1.2, 2.6, hi - lo), chalk, true, mat.Concrete)
			end
			if i == 1 and a < 0 then
				parapet(a, -68)
				parapet(-60, b - 4)
			else
				parapet(a + 2, b - 3)
			end
		end
		for z = a + 10, b - 6, 22 do
			part("Old paint", F(0, y + 0.03, z), V(0.58, 0.07, 10), straw)
		end
	end
	road("North deck", -177, -28, north)
	road("South deck", 89, 234, south)
	support(-141, north)
	support(-49, north)
	support(103, south)
	support(181, south)
	-- One span broke on the bearing. Its other end is buried in the wash.
	local heel = V(0, height(0, 33) - 1, 33)
	local crest = V(0, south, 89)
	local slide = CFrame.lookAt((crest + heel) / 2, crest)
	local len = (crest - heel).Magnitude
	part("Fallen span", slide * F(0, -1.3, 0), V(29, 2.6, len), ash, true, mat.Asphalt)
	for _, i in { -1, 1 } do
		part("Torn web", slide * F(i * 10, -4, 0), V(1.9, 3, len), iron, true)
		part("Split stripe", slide * F(i * 12.7, 0.04, 0), V(0.46, 0.1, len - 6), chalk)
		local edge = V(i * 10, north - 3.6, -28)
		local bend = edge + V(i * 2, -3, 12)
		beam("Buckled flange", edge, bend, 1.8, 2, iron)
		beam("Buckled flange", bend, bend + V(-i, -9, 5), 1.7, 1.4, iron)
	end
	for i = -3, 3 do
		local endBar = V(i * 4, north - 1.8, -28)
		beam("Rebar", endBar, endBar + V(math.sin(i), -2 - (i % 3), 5 + 2 * math.cos(i)), 0.22, 0.22, iron)
	end
	-- High camp. The van is parked against the west barrier. The east edge
	-- stays open from the ladder all the way to the relay case.
	local base = height(16.15, -64)
	local rise = 2 * math.ceil((north - base + 0.6) / 2)
	part("Service ladder", F(16.15, north - rise / 2, -64), V(2, rise, 2), straw, true, mat.Metal, true)
	-- A loose shackle dropped the ladder end of the old enamel panel.
	local sign = F(14, north - 14, -45) * A(0, -math.pi / 2, 0) * A(0, 0, 0.12)
	for _, x in { -9, 9 } do
		local hook = sign * V(x, 4.8, 0)
		part("Shackle", F(hook.X, (hook.Y + north - 2) / 2, hook.Z), V(0.36, north - 2 - hook.Y, 0.36), tar)
	end
	local panel = part("Service panel", sign, V(23, 10, 0.55), rgb(49, 79, 71), false, mat.Metal)
	require(script.Parent.Signs).face(panel, Enum.NormalId.Front, "BUZZARD CUT", "RELAY ACCESS  \u{2192}")
	stock("Van", -7.7, -56, -7, 1, north)
	stock("Drum", -11, -39, 14, 1, north)
	stock("Tire", -8, -42, 48, 0.78, north)
	-- The crew stretched a canvas lean-to between the case and the rail.
	for _, x in { 0, 10 } do
		part("Stay", F(x, north + 4, -31), V(0.48, 8, 0.48), iron, true)
		part("Stay", F(x, north + 5, -41), V(0.48, 10, 0.48), iron, true)
	end
	part("Canvas", F(5, north + 9, -36) * A(0.197, 0, 0), V(11, 0.2, 12), rgb(123, 85, 51), false, mat.Fabric).CastShadow =
		true
	local box = stock("Cargo", 4, -36, 8, 0.84, north)
	salvage(box, site.name, "Strip relay case / 4 scrap")
	for _, x in { -12, 12 } do
		part("Radio mast", F(x, north + 10, -91), V(0.7, 20, 0.7), iron, true)
		part("Beacon hood", F(x, north + 20, -91), V(2.5, 1.4, 2.5), red)
	end
	local a, b = V(-12, north + 19, -91), V(12, north + 19, -91)
	local loop = (a + b) / 2 - V(0, 4, 0)
	beam("Aerial", a, loop, 0.19, 0.19, tar)
	beam("Aerial", loop, b, 0.19, 0.19, tar)
	part("Pennant", F(-9, north + 16, -91) * A(0, 0, -0.28), V(6, 2.7, 0.19), red, false, mat.Fabric)
	stock("Stripped", 6, 111, 16, 1, south)
	stock("Husk", -8, 143, -14, 1.15, south)
	stock("Masonry", -23, 58, -61, 0.98)
	stock("Oxide", 24, 43, 64, 1.1)
	stock("Fence", 28, -78, -27, 1.45)
	stock("Wreck", -26, -47, -26, 1.07)
	stock("OilBarrel", -19, -59, -8, 0.9)
	root.Parent = parent
	return root
end
return site
