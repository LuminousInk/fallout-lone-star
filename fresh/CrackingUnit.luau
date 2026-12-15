-- The fractionator stands on the dry shoulder between the workshops and the tar.
local CrackingUnit = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local pi = math.pi
local iron = Color3.fromRGB(57, 62, 64)
local red = Color3.fromRGB(158, 68, 42)
local dust = Color3.fromRGB(196, 176, 136)
local seam = Color3.fromRGB(107, 102, 87)
local yellow = Color3.fromRGB(222, 154, 49)
local stone = Color3.fromRGB(132, 123, 108)

function CrackingUnit.build(root, g, oil)
	local unit = Instance.new("Model")
	unit.Name = "Perdido Cracking Unit"
	local x, z = oil.x + 72, oil.z - 29
	local function ground(dx, dz)
		return g.required(x + dx, z + dz).Y
	end
	local top, low = -math.huge, math.huge
	for dx = -8, 8, 4 do
		for dz = -8, 8, 4 do
			local y = ground(dx, dz)
			top = math.max(top, y)
			low = math.min(low, y)
		end
	end
	local datum = top + 0.55
	local base = F(x, datum, z)
	local function part(name, cf, size, color, solid, kind)
		local p = Instance.new(if kind == "ladder" then "TrussPart" else "Part")
		p.Name = name
		if kind == "round" then
			p.Shape = Enum.PartType.Cylinder
		end
		p.Size = size
		p.CFrame = base * cf
		p.Color = color
		p.Material = if color == stone then Enum.Material.Concrete else Enum.Material.Metal
		p.Anchored = true
		p.CanTouch = false
		p.CanCollide = solid == true
		p.CanQuery = solid == true
		p.CastShadow = solid == true and size.Magnitude > 7
		p.Parent = unit
	end
	local function drum(name, dx, dz, bottom, height, d, color, solid)
		part(name, F(dx, bottom + height / 2, dz) * A(0, 0, pi / 2), V(height, d, d), color, solid, "round")
	end
	local depth = datum - low + 0.8
	part("Bund", F(0, -depth / 2, 0), V(16, depth, 16), stone, true)
	drum("Skirt", 0, 0, 0, 9, 14, iron, true)
	drum("Fractionator", 0, 0, 9, 55, 11.5, dust, true)
	drum("Head", 0, 0, 64, 5, 9.8, red, true)
	drum("Vent", 0, 0, 69, 11, 4, iron, true)
	drum("Cap", 0, 0, 79, 2, 5, yellow, true)
	for h = 10, 60, 5 do
		drum("Seam", 0, 0, h, 0.45, 11.95, seam, false)
	end
	for _, h in { 15, 48, 53 } do
		drum("Identification stripe", 0, 0, h, 3, 11.85, red, false)
	end
	-- Two smaller vessels share a return header with the central column.
	for _, v in { { 12, -12, 48, 7, red }, { -6, -15, 33, 5, iron } } do
		local a, b, h, d, color = unpack(v)
		local foot = ground(a, b) - datum - 1.3
		drum("Plinth", a, b, foot, 2 - foot, d + 2, stone, true)
		drum("Receiver", a, b, 2, h - 2, d, color, true)
		drum("Outlet", a, b, h, 6, d * 0.48, seam, true)
		for _, y in { 6, h - 8, h - 3 } do
			drum("Band", a, b, y, 0.9, d + 0.7, dust, false)
		end
	end
	for i = 0, 2 do
		local dx = 9 + 2.5 * i
		local y = 65 - 6 * i
		local foot = ground(dx, 1) - datum - 0.6
		drum("Riser", dx, 1, foot, y - foot, 1.75, if i == 1 then red else seam, true)
		part("Feed", F(dx / 2, y, 1), V(dx + 1.6, 1.75, 1.75), seam, true, "round")
		drum("Valve", dx, 1, 6 + i * 2, 1.25, 2.6, yellow, false)
	end
	part("Header", F(3, 27, -12), V(18, 2, 2), seam, true, "round")
	part("Header", F(-5, 27, -8) * A(0, pi / 2, 0), V(14, 2, 2), seam, true, "round")
	-- A single clear climb from the yard. Keep the south guard split at the landing.
	local deck = 36
	part("Inspection deck", F(0, deck - 0.5, 0), V(20, 1, 23), iron, true)
	local ladderFloor = ground(0, 12.5) - datum
	local height = 2 * math.ceil((deck - ladderFloor + 1) / 2)
	part("Access truss", F(0, deck - height / 2, 12.5), V(2, height, 2), yellow, true, "ladder")
	for _, sign in { -1, 1 } do
		part("South rail", F(6 * sign, deck + 3.5, 11.25), V(8, 0.5, 0.5), yellow, true)
		part("Side rail", F(9.75 * sign, deck + 3.5, 0), V(0.5, 0.5, 23), yellow, true)
		for _, dz in { -11.25, 0, 11.25 } do
			part("Stanchion", F(9.75 * sign, deck + 1.75, dz), V(0.45, 3.5, 0.45), yellow, false)
		end
		part("Gate", F(2.25 * sign, deck + 1.75, 11.25), V(0.45, 3.5, 0.45), yellow, true)
		for i = 0, 3 do
			part(
				"Chevron",
				F(sign * (3.2 + 1.9 * i), deck - 0.52, 11.56) * A(0, 0, -sign * 0.48),
				V(0.89, 1, 0.1),
				yellow,
				false
			)
		end
		local foot = ground(sign * 8, 9) - datum - 0.8
		part("Pier", F(sign * 8, (deck + foot) / 2, 9), V(1.5, deck - foot, 1.5), iron, true)
		part("Pier paint", F(sign * 8, 4, 9), V(1.58, 3, 1.58), yellow, false)
	end
	part("Back rail", F(0, deck + 3.5, -11.25), V(20, 0.5, 0.5), yellow, true)
	drum("Service ring", 0, 0, 62, 1, 16, iron, true)
	drum("Safety lip", 0, 0, 63, 0.6, 16, yellow, false)
	unit.Parent = root
	return unit
end
return CrackingUnit
