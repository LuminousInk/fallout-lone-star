-- The county road threads the missing center span of the old east-west expressway.
local highway = { name = "Split Crown", x = 1620 - (3904 - 1440) * 900 / 4140, z = 3904 }
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local origin = F(highway.x, 0, highway.z) * A(0, -math.atan(900 / 4140), 0)
local paint = Color3.fromRGB
local chalk, tar, rust = paint(144, 134, 115), paint(68, 64, 58), paint(129, 69, 43)
local concrete, oxide = Enum.Material.Concrete, Enum.Material.CorrodedMetal

function highway.reserved(x, z, radius)
	local p = origin:PointToObjectSpace(V(x, 0, z))
	return math.abs(p.X) < 54 + radius and math.abs(p.Z) < 38 + radius
end

function highway.build(root, g, sign)
	local ruin = Instance.new("Model")
	ruin.Name = highway.name
	local function height(x, z)
		local point = origin * V(x, 0, z)
		return g.required(point.X, point.Z).Y
	end
	local function block(label, cf, size, color, material, solid)
		local p = Instance.new("Part")
		p.Name = label
		p.Size = size
		p.CFrame = origin * cf
		p.Anchored = true
		p.CanCollide = solid
		p.CanTouch = false
		p.CanQuery = solid
		p.CastShadow = solid
		p.Color = color
		p.Material = material
		p.Parent = ruin
		return p
	end

	-- Both abutments use independent column lengths. The west deck has lost its outer bearing.
	local function span(x1, y1, x2, y2, supports, side)
		local tilt = math.atan2(y2 - y1, x2 - x1)
		local length = (x2 - x1) / math.cos(tilt)
		local deck = F((x1 + x2) / 2, (y1 + y2) / 2, 0) * A(0, 0, tilt)
		for _, x in supports do
			local cap = y1 + (x - x1) * math.tan(tilt) - 2.3 / math.cos(tilt)
			for _, z in { -6, 6 } do
				local base = height(x, z) - 1.5
				block("Battered pier", F(x, (base + cap) / 2, z), V(3.2, cap - base, 3.8), chalk, concrete, true)
				block("Scour line", F(x, base + 2, z), V(3.5, 3, 4.1), tar, concrete, true)
			end
			block("Bent cap", F(x, cap, 0) * A(0, 0, tilt), V(5, 2, 22), chalk, concrete, true)
		end
		block("Deck", deck, V(length, 1.7, 20), chalk, concrete, true)
		block("Bitumen", deck * F(0, 0.96, 0), V(length, 0.24, 19), tar, Enum.Material.Asphalt, true)
		block(
			"Faded yellow",
			deck * F(side * 2, 1.10, 0),
			V(length - 6, 0.06, 0.34),
			paint(187, 146, 76),
			concrete,
			false
		)
		for _, edge in { -1, 1 } do
			block("Girder", deck * F(0, -1.1, edge * 6), V(length, 0.8, 1.1), rust, oxide, true)
			local loss = if edge == side then 4 else 12
			block(
				"Parapet",
				deck * F(side * loss / 2, 1.94, edge * 9.5),
				V(length - loss, 2.2, 1),
				chalk,
				concrete,
				true
			)
			block(
				"Rail remnant",
				deck * F(side * (loss - 3) / 2, 3.08, edge * 9.5),
				V(length - loss + 4, 0.28, 0.48),
				rust,
				oxide,
				false
			)
		end
		for i, z in { -8, -6.6, -2, 4.5, 5.8 } do
			local reach = 2 + i % 3
			block(
				"Torn steel",
				deck * F(-side * (length / 2 + reach / 2 - 0.6), -0.3, z) * A(0, 0, side * i * 0.075),
				V(reach, 0.18, 0.18),
				rust,
				oxide,
				false
			)
		end
	end
	local crest = height(0, 0) + 23
	span(-51, height(-51, 0) - 0.6, -22, crest - 7, { -29 }, -1)
	span(21, crest - 1, 50, crest, { 27, 46 }, 1)

	-- Overturned barrier and fragments beyond the travel shoulders.
	for i, site in { { -27, 15, 10 }, { -21, 18, 4 }, { -37, 17, 3 }, { 22, -13, 6 }, { 27, -17, 3 }, { 34, -14, 8 } } do
		local x, z, w = site[1], site[2], site[3]
		block(
			"Spalled concrete",
			F(x, height(x, z), z) * A(i * 0.11, i * 1.8, 0.23),
			V(w, 2.2, 3.2),
			chalk,
			concrete,
			true
		)
	end
	local y = math.max(height(22, 29), height(30, 29)) + 9
	for _, x in { 22, 30 } do
		local start = height(x, 29) - 1
		block("Post", F(x, (y + start) / 2, 29), V(0.6, y - start, 0.6), rust, oxide, true)
	end
	local board = block("Guide", F(26, y, 29), V(16, 7, 0.75), paint(42, 78, 66), Enum.Material.Metal, true)
	if sign then
		sign(board, Enum.NormalId.Front, "SINKHOLE  ↑", "SPLIT CROWN")
		sign(board, Enum.NormalId.Back, "I-20 LOOP  ↑", "SPLIT CROWN")
	end
	ruin.Parent = root
	return ruin
end
return highway
