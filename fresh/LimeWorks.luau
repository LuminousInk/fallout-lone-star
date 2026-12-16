-- An abandoned shaft kiln on the salt flats between Bell Ranch and Shaft 92.
-- The intake belt points back toward the ranch. Keep the truck apron open.
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb, mat = Color3.fromRGB, Enum.Material
local lime, soot, rust, red = rgb(177, 157, 129), rgb(54, 48, 43), rgb(117, 69, 43), rgb(144, 51, 28)
local site = { name = "Red Dog Lime", kind = "scenery", x = -1357, z = 4823, bounds = { -123, 123, -100, 100 } }
local angle = -math.atan2(2020, 4910)
local frame = F(site.x, 0, site.z) * A(0, angle, 0)
function site.reserved(x, z, r)
	local p = frame:PointToObjectSpace(V(x, 0, z))
	return math.abs(p.X) < 97 + r and math.abs(p.Z) < 61 + r
end

function site.build(parent, g, salvage)
	local root = Instance.new("Model")
	root.Name = site.name
	root.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local function floor(x, z)
		local p = frame * V(x, 0, z)
		return g.required(p.X, p.Z).Y
	end
	local function part(name, cf, size, color, solid, material)
		local p = Instance.new("Part")
		p.Name, p.Size, p.CFrame = name, size, frame * cf
		p.Anchored, p.CanTouch = true, false
		p.CanCollide, p.CanQuery = solid == true, solid == true
		p.Color, p.Material = color, material or mat.CorrodedMetal
		p.CastShadow = math.min(size.X, size.Y, size.Z) > 0.7
		p.Parent = root
		return p
	end
	local function kiln(x, z, h)
		local lo = floor(x, z)
		for i = 0, 7 do
			local t = i * math.pi / 4
			lo = math.min(lo, floor(x + 13 * math.cos(t), z + 13 * math.sin(t)))
		end
		local function drum(name, bottom, top, r, color, solid, material)
			local p = part(
				name,
				F(x, (bottom + top) / 2, z) * A(0, 0, math.pi / 2),
				V(top - bottom, 2 * r, 2 * r),
				color,
				solid,
				material
			)
			p.Shape = Enum.PartType.Cylinder
		end
		drum("Lime kiln", lo - 1, h, 13, lime, true, mat.Concrete)
		for y = lo + 13, h - 2, 17 do
			drum("Tension ring", y, y + 1.3, 13.4, rust)
		end
		drum("Crown", h - 1, h + 2, 13.6, soot, true)
		drum("Throat", h + 2, h + 2.2, 11, soot, false, mat.Slate)
		for _, i in { -1, 0, 1 } do
			local door = F(x, lo + 6, z) * A(0, i * 0.77, 0) * F(0, 0, -12.8)
			part("Draw arch", door, V(6, 9, 1.3), rust, true)
			part("Firebox", door * F(0, -0.7, -0.75), V(4.8, 7.4, 0.24), soot, false, mat.Slate)
		end
	end
	local top = floor(9, 6) + 73
	kiln(9, 6, top)
	kiln(40, 17, floor(40, 17) + 36)
	local plate = part("Enamel", F(9, top - 18, -7.65), V(22, 10, 0.65), red)
	require(script.Parent.Signs).face(plate, Enum.NormalId.Front, "RED DOG", "LIME WORKS")
	-- Only the taller shaft still has its feed conveyor.
	part("Head house", F(9, top + 9, 6), V(15, 14, 15), rust, true)
	part("Monitor", F(9, top + 17, 6) * A(0, 0, 0.12), V(20, 1.3, 19), soot, true)
	for _, i in { -1, 1 } do
		part("Vent", F(9 + 4 * i, top + 10, -1.6), V(5, 4, 0.4), soot)
	end
	local a, b = V(-74, floor(-74, 6) + 9, 6), V(3, top + 9, 6)
	local belt = CFrame.lookAt((a + b) / 2, b)
	local length = (b - a).Magnitude
	part("Belt", belt, V(8, 1.3, length), soot, true, mat.DiamondPlate)
	for _, side in { -1, 1 } do
		part("Channel", belt * F(side * 4, 0.7, 0), V(0.7, 2.2, length), rust, true)
		local last
		for _, t in { 0.26, 0.61 } do
			local p = a:Lerp(b, t) + V(0, 0, side * 3.3)
			local foot = V(p.X, floor(p.X, p.Z) - 1, p.Z)
			part("Bent", F((foot + p) / 2), V(1.7, p.Y - foot.Y, 1.7), rust, true)
			if last then
				part("Raker", CFrame.lookAt((last + foot) / 2, last), V(1.3, 1.3, (foot - last).Magnitude), soot)
			end
			last = p
		end
	end
	local function put(key, x, z, yaw, scale, mode)
		local q = frame * V(x, 0, z)
		return g.put(root, key, q.X, q.Z, math.deg(angle) + yaw, scale, mode or "solid")
	end
	put("Bin", -76, 6, 0, 0.83, "building")
	put("Masonry", 65, 16, -23, 1.15)
	put("Boiler", 37, 42, 86, 0.87)
	put("Stripped", 72, -22, 52, 1)
	put("Tire", 62, -30, 10, 0.76)
	put("Shed", -47, -27, 5, 1.13, "building")
	put("Lamp", -60, -40, 73, 0.77, "upright")
	put("OilBarrel", -34, -19, -18, 0.84)
	put("Litter", -30, -29, 18, 1, "scatter")
	put("Gravel", -19, 6, 62, 1.4, "scatter")
	put("Fence", 42, -13, -16, 1.4)
	put("Snag", 86, 32, -42, 0.82, "scatter")
	local case = put("Cargo", -27, -22, 8, 0.92)
	salvage(case, site.name, "Recover belt rollers / 4 scrap")
	root.Parent = parent
	return root
end
return site
