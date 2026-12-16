-- The front steps and center door face local +Z. The east roof has peeled back.
local F, A, V = CFrame.new, CFrame.Angles, Vector3.new
local rgb = Color3.fromRGB
local board, timber, tin = Enum.Material.WoodPlanks, Enum.Material.Wood, Enum.Material.CorrodedMetal
local whitewash, cedar, pitch = rgb(163, 143, 113), rgb(103, 73, 48), rgb(60, 47, 39)
local red, zinc = rgb(139, 63, 41), rgb(113, 111, 101)

return function(parent, g, x, z, yaw)
	local house = Instance.new("Model")
	house.Name = "Ranch house"
	local frame = F(x, 0, z) * A(0, math.rad(yaw), 0)
	local function grade(dx, dz)
		local q = frame * V(dx, 0, dz)
		return g.required(q.X, q.Z).Y
	end
	local high = -math.huge
	for dx = -12, 12, 4 do
		for dz = -11, 7, 3 do
			high = math.max(high, grade(dx, dz))
		end
	end
	local sill = high + 0.6
	local function piece(name, cf, w, h, d, col, mat, solid)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = solid == true
		p.CanQuery = p.CanCollide
		p.CanTouch = false
		p.CastShadow = p.CanCollide and math.max(w, h, d) > 5
		p.Size = V(w, h, d)
		p.CFrame = frame * F(0, sill, 0) * cf
		p.Color = col
		p.Material = mat
		p.Parent = house
	end
	-- Individual stone piers follow the hillside. The sill remains level.
	for _, dx in { -11, 0, 11 } do
		for _, dz in { -10, 1, 6 } do
			local depth = sill - grade(dx, dz) + 0.55
			piece(
				"Stone pier",
				F(dx, -depth / 2, dz),
				1.65,
				depth,
				1.65,
				rgb(102, 89, 73),
				Enum.Material.Cobblestone,
				true
			)
		end
	end
	piece("Sill", F(0, -0.24, -4), 24, 0.48, 14, cedar, board, true)
	piece("Porch", F(0, -0.24, 5), 24, 0.48, 4, pitch, board, true)
	local drop = sill - grade(0, 12.65) + 0.3
	local run = 5.9
	piece(
		"Porch ramp",
		F(0, -0.16 - drop / 2, 9.7) * A(math.atan2(drop, run), 0, 0),
		6,
		0.32,
		math.sqrt(run * run + drop * drop),
		cedar,
		board,
		true
	)
	piece("Back", F(0, 5, -10.7), 24, 10, 0.6, whitewash, board, true)
	piece("West wall", F(-11.7, 5, -4), 0.6, 10, 14, whitewash, board, true)
	piece("East break", F(11.7, 3, -7.5), 0.6, 6, 7, cedar, board, true)
	piece("East jamb", F(11.7, 5, 1), 0.6, 10, 4, whitewash, board, true)
	for _, side in { -1, 1 } do
		piece("Siding", F(7.5 * side, 1.85, 2.7), 9, 3.7, 0.6, whitewash, board, true)
		piece("Corner", F(11 * side, 5.85, 2.7), 2, 4.3, 0.6, whitewash, board, true)
		piece("Door jamb", F(3.75 * side, 5.85, 2.7), 1.5, 4.3, 0.6, whitewash, board, true)
		piece("Porch post", F(11 * side, 4, 6.35), 0.6, 8, 0.6, pitch, timber, true)
		piece("Knee brace", F(9.8 * side, 6.6, 6.35) * A(0, 0, side * 0.78), 0.38, 3.6, 0.38, cedar, timber)
	end
	piece("Header", F(0, 9, 2.7), 24, 2, 0.6, whitewash, board, true)
	piece("Shutter", F(-8.7, 5.65, 3.18) * A(0, 0, -0.19), 2.4, 4.45, 0.3, rgb(70, 93, 84), board)
	piece("Window patch", F(7, 5.5, 3.15) * A(0, 0, 0.39), 7.6, 1.1, 0.28, cedar, timber)
	piece("Awning beam", F(0, 7.92, 6.35), 23, 0.55, 0.56, pitch, timber, true)
	piece("Awning", F(0, 8.66, 5) * A(0.29, 0, 0), 25, 0.32, 5.3, red, tin, true)
	piece("Ridge", F(0, 12.85, -4), 25, 0.68, 0.67, pitch, timber, true)
	local angle = math.atan(0.45)
	piece("Back roof", F(0, 11.51, -7.95) * A(-angle, 0, 0), 26, 0.38, 8.85, zinc, tin, true)
	piece("Front roof", F(-5, 11.51, -0.05) * A(angle, 0, 0), 16, 0.38, 8.85, red, tin, true)
	for _, dx in { 2.6, 6.8, 11.5 } do
		piece("Exposed rafter", F(dx, 11.17, -0.05) * A(angle, 0, 0), 0.54, 0.61, 8.91, cedar, timber)
	end
	piece("Bent sheet", F(9.15, 10.63, 1.96) * A(angle, 0, 0.03), 5.5, 0.25, 4.4, zinc, tin, true)
	piece("Brick flue", F(-10, 8, -7), 2.6, 16, 3, rgb(111, 67, 51), Enum.Material.Brick, true)
	piece("Chimney cap", F(-10, 16, -7), 3.1, 0.56, 3.5, pitch, Enum.Material.Concrete, true)
	house.Parent = parent
	return house
end
