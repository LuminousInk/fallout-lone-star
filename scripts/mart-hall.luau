-- A single store with a continuous shop floor. Local +Z faces the county road.
local rb = require("@lune/roblox")
local V, F, M, C = rb.Vector3.new, rb.CFrame.new, rb.Enum.Material, rb.Color3.fromRGB
return function(folder)
	local m = rb.Instance.new("Model")
	m.Name = "MartHall"
	m:SetAttribute("Span", V(164, 32, 84))
	m.Parent = folder
	local brick, red, cream, blue, steel, stone =
		C(109, 71, 52), C(161, 54, 39), C(213, 187, 145), C(48, 105, 105), C(69, 61, 54), C(137, 127, 108)
	local function slab(name, x, y, z, w, h, d, color, mat, decor)
		local p = rb.Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanTouch = false
		p.CanCollide = not decor
		p.CanQuery = not decor
		p.CastShadow = not decor
		p.Material = mat or M.Concrete
		p.Color = color
		p.Size = V(w, h, d)
		p.CFrame = F(x, y, z)
		p.Parent = m
		return p
	end
	slab("Terrazzo", 0, 0.5, 0, 164, 1, 84, stone, M.Marble)
	slab("Receiving wall", 0, 14, -41, 164, 28, 2, brick, M.Brick)
	for _, s in { -1, 1 } do
		slab("Side wall", 81 * s, 14, 0, 2, 28, 82, brick, M.Brick)
		slab("Corner pier", 72 * s, 15, 41, 20, 30, 2, brick, M.Brick)
		slab("Sill", 36 * s, 2.3, 41, 52, 3, 2, blue)
		for i = 0, 4 do
			local x = s * (15 + 10.4 * i)
			slab("Mullion", x - s * 5, 10, 41, 0.72, 15, 1, steel, M.Metal)
			if (i + s) % 4 ~= 0 then
				local pane = slab("Dusty storefront", x, 10, 41, 9.75, 12, 0.24, blue, M.Glass)
				pane.Transparency = 0.52
			else
				for j = 1, 3 do
					local board = slab("Boarded pane", x, 4 + j * 2.7, 41.2, 10.9, 1.65, 0.4, brick, M.Wood)
					board.CFrame *= rb.CFrame.Angles(0, 0, 0.15 * (j - 2) * s)
				end
			end
		end
		slab("Entry jamb", s * 10, 9, 41, 1.2, 17, 2, red, M.Metal)
		slab("Entrance column", s * 15, 8.5, 49, 1.3, 17, 1.3, blue, M.Metal)
		for i = 1, 3 do
			slab("Parapet bands", s * 54, 18 + i * 2.4, 42.2, 53, 1.1, 0.6, cream, M.Metal, true)
		end
		for _, z in { -26, 9 } do
			slab("Roof post", s * 31, 13, z, 1, 25, 1, blue, M.Metal)
		end
		slab("Rooftop cooler", s * 53, 30, -16, 17, 6, 12, steel, M.CorrodedMetal)
		for j = 1, 4 do
			slab("Louver", s * 53, 27 + j, -9.8, 15, 0.42, 0.6, stone, M.Metal, true)
		end
	end
	slab("Roof", 0, 26, 0, 164, 1.6, 84, steel, M.CorrodedMetal)
	slab("Fascia", 0, 22, 41, 164, 13, 2, red, M.Metal)
	slab("Crown", 0, 29, 41, 165, 1.4, 3, cream)
	slab("Marquee", 0, 16, 46, 126, 1.2, 12, cream, M.Metal)
	slab("Enamel lip", 0, 16, 52, 126, 2.4, 0.7, blue, M.Metal)
	for _, z in { -31, -10, 11, 32 } do
		slab("Roof beam", 0, 24, z, 161, 2, 1, steel, M.Metal)
		for _, x in { -56, -18, 18, 56 } do
			slab(
				"Fluorescent",
				x,
				22.9,
				z,
				16,
				0.3,
				1.3,
				if (x + z) % 3 == 0 then cream else stone,
				if (x + z) % 3 == 0 then M.Neon else M.Metal,
				true
			)
		end
	end
end
