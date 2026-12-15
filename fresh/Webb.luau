-- Webb 3. The open flight line faces north, with the old foam depot south of the county road.
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local pi = math.pi
local iron = Color3.fromRGB(50, 52, 50)
local olive = Color3.fromRGB(95, 97, 77)
local ash = Color3.fromRGB(141, 137, 118)
local rust = Color3.fromRGB(140, 70, 42)
local rescue = Color3.fromRGB(178, 65, 38)
local stripe = Color3.fromRGB(230, 164, 49)
local chalk = Color3.fromRGB(220, 211, 177)
local concrete = Enum.Material.Concrete
local steel = Enum.Material.Metal
local ribbed = Enum.Material.DiamondPlate

return function(root, g, site)
	local model = Instance.new("Model")
	model.Name = "Webb • Hangar 3"
	local function h(x, z)
		return g.required(site.x + x, site.z + z).Y
	end
	local function box(name, cf, w, t, d, color, solid, material, round)
		local p = if name == "Gable infill" then Instance.new("WedgePart") else Instance.new("Part")
		p.Name = name
		if round then
			p.Shape = Enum.PartType.Cylinder
		end
		p.Size = V(w, t, d)
		p.Color = color
		p.Material = material or steel
		p.Anchored = true
		p.CanTouch = false
		p.CanCollide = solid == true
		p.CanQuery = solid == true
		p.CastShadow = solid == true and math.min(w, t, d) > 0.6
		p.CFrame = cf
		p.Parent = model
		return p
	end
	local function slab(name, x, z, w, d)
		local low, high = math.huge, -math.huge
		for i = -3, 3 do
			for j = -2, 2 do
				local y = h(x + i * w / 6, z + j * d / 4)
				low, high = math.min(low, y), math.max(high, y)
			end
		end
		local floor = F(site.x + x, high + 0.25, site.z + z)
		local depth = high - low + 1.5
		box(name, floor * F(0, -depth / 2, 0), w, depth, d, ash, true, concrete)
		return floor
	end
	local base = slab("Alert floor", -82, 61, 112, 78)
	-- Eight barrel roof panels meet at chords of the same arch as the exposed front truss.
	local function arch(i)
		local a = pi * (i - 4) / 16
		return V(78 * math.sin(a), 24 + 78 * (math.cos(a) - math.cos(pi / 4)), 0)
	end
	local function span(name, a, b, width, depth, color, solid)
		local v = b - a
		box(
			name,
			base * F((a + b) * 0.5) * A(0, 0, math.atan2(v.Y, v.X)),
			v.Magnitude + 0.25,
			width,
			depth,
			color,
			solid
		)
	end
	for i = 0, 7 do
		local a, b = arch(i), arch(i + 1)
		local panel = if i == 1 or i == 6 then rust elseif i == 2 then iron else olive
		if i == 5 then
			-- Torn sheet in the rear quarter leaves daylight over the work bay.
			span("Split roof", a + V(0, 0, -13), b + V(0, 0, -13), 1.25, 56, panel, true)
			span("Patch", a + V(0, 0, 34), b + V(0, 0, 34), 1, 12, ash, true)
		else
			span("Barrel roof", a, b, 1.25, 82, panel, true)
		end
		local rear = math.min(a.Y, b.Y)
		box("Gable", base * F((a.X + b.X) / 2, rear / 2, 38), b.X - a.X + 0.2, rear, 1.4, olive, true)
		-- Close the triangular gaps above the rear wall along each roof chord.
		local rise = math.abs(b.Y - a.Y)
		box(
			"Gable infill",
			base * F((a.X + b.X) / 2, rear + rise / 2, 38) * A(0, if b.Y > a.Y then math.pi / 2 else -math.pi / 2, 0),
			1.4,
			rise,
			b.X - a.X,
			olive,
			true
		)
		span("Arch rib", a + V(0, 0, -41), b + V(0, 0, -41), 2.1, 2, iron, true)
		local chord = V(a.X, 25, -40)
		span("Web", chord, b + V(0, 0, -40), 0.8, 1, iron, false)
		if i > 0 then
			span("Strut", chord, a + V(0, 0, -40), 0.8, 1, iron, false)
		end
	end
	box("Door rail", base * F(0, 24, -40), 112, 2.5, 3, iron, true)
	box("Warning band", base * F(0, 24, -41.6), 112, 0.85, 0.25, stripe, false)
	for _, s in { -1, 1 } do
		box("Wall", base * F(s * 55, 12, 0), 2, 24, 78, olive, true, ribbed)
		box("Curtain", base * F(s * 55, 3, 0), 2.7, 6, 78, iron, true, concrete)
		for j = -2, 2 do
			box("Post", base * F(s * 55, 12, 19 * j), 3, 24, 2.25, iron, true)
		end
		local w = if s < 0 then 27 else 14
		local x = s * (55 - w / 2)
		box("Sliding door", base * F(x, 11.5, -39), w, 23, 1.5, if s < 0 then rust else olive, true, ribbed)
		box("Sill", base * F(x, 3, -39.9), w, 5, 0.45, iron, false)
		box("Door edge", base * F(s * (55 - w), 11, -40), 1.25, 22, 1, stripe, true)
		for j = -1, 1 do
			box("Window", base * F(x + j * w * 0.29, 19, -39.9), w * 0.25, 3, 0.4, iron, false)
		end
		box("Guide", base * F(19 * s, 0.035, 0), 0.55, 0.07, 73, stripe, false)
		for _, z in { -22, 22 } do
			span("Knee", V(54 * s, 16, z), V(42 * s, 33, z), 1.3, 1.7, iron, true)
		end
	end
	-- Stencilled hangar number remains visible at long range without a GUI.
	for _, y in { 6.5, 11, 15.5 } do
		box("Three", base * F(-42, y, -39.95), 7, 1.6, 0.25, chalk, false)
	end
	box("Three", base * F(-44.7, 11, -39.95), 1.6, 9, 0.25, chalk, false)
	-- A weathered row of concrete apron panels bridges the short rise to the threshold.
	for i = 1, 5 do
		local x = -82 + (i - 3) * 16
		local front = h(x, -32) + 0.18
		local rise = base.Y - front
		local a = math.atan2(rise, 54)
		local length = math.sqrt(rise ^ 2 + 54 ^ 2)
		local cf = F(site.x + x, (base.Y + front) / 2, site.z - 5) * A(-a, 0, 0)
		box("Apron", cf * F(0, -0.7, 0), 15.96, 1.4, length, if i == 2 then olive else ash, true, concrete)
		box("Threshold", cf * F(0, 0.05, 16), 2, 0.1, 11, chalk, false)
		if i == 3 then
			for _, z in { -18, -6, 6 } do
				box("Centerline", cf * F(0, 0.05, z), 0.65, 0.1, 7, stripe, false)
			end
		end
	end
	-- Crash-rescue station. A covered service lane beside two foam vessels.
	local depot = slab("Rescue pad", 74, 111, 57, 37)
	for _, dx in { -19, -7 } do
		box("Foam", depot * F(dx, 7, 0) * A(0, pi / 2, 0), 28, 10, 10, chalk, true, steel, true)
		for _, dz in { -9, 9 } do
			box("Saddle", depot * F(dx, 1.5, dz), 9, 3, 3, iron, true)
			box("Rescue band", depot * F(dx, 7, dz) * A(0, pi / 2, 0), 2, 10.3, 10.3, rescue, false, steel, true)
		end
		box("Filler", depot * F(dx, 12, 0) * A(0, 0, pi / 2), 2, 3, 3, iron, true, steel, true)
	end
	for _, dx in { 1, 27 } do
		for _, dz in { -16, 16 } do
			box("Awning post", depot * F(dx, 8, dz), 1.4, 16, 1.4, iron, true)
			box("Post band", depot * F(dx, 4, dz), 1.5, 3, 1.5, stripe, false)
		end
	end
	box("Rescue awning", depot * F(14, 16, 0), 31, 1.5, 39, rescue, true)
	box("Rescue fascia", depot * F(14, 15, -19), 30, 4, 1, iron, true)
	box("Cross", depot * F(14, 15, -19.6), 3.3, 1, 0.2, chalk, false)
	box("Cross", depot * F(14, 15, -19.6), 1, 3.3, 0.2, chalk, false)
	model.Parent = root
	local function place(key, dx, dz, yaw, scale, mode)
		return g.put(model, key, site.x + dx, site.z + dz, yaw, scale, mode)
	end
	local van = place("Van", 84, 78, 14, 1.05, "solid")
	place("Pump", 50, 88, -4, 2.7, "upright")
	place("Drum", 56, 89, 0, 1)
	place("Drum", 60, 88, 0, 1)
	place("Lamp", 103, 89, 45, 0.8, "upright")
	place("Shed", -42, -62, 178, 1.18, "building")
	place("Pole", -57, -51, 10, 1, "upright")
	place("Crate", -43, -43, 8, 1, "solid")
	place("Crate", -49, -42, 25, 0.8, "solid")
	place("Sedan", -117, -61, -32, 0.9, "solid")
	place("Snag", -134, -33, 19, 1.12)
	place("Lamp", -127, 9, 45, 0.92, "upright")
	place("Fence", -37, 9, 14, 1)
	place("Fence", -30, 6, 28, 1)
	-- Freight still staged on the raised flight floor, outside the central drive lane.
	for _, v in
		{
			{ "Van", -32, 14, 159, 1.12 },
			{ "Crate", -29, 28, 6, 1.2 },
			{ "Crate", -38, 27, -15, 1 },
			{ "Drum", -22, 29, 0, 1 },
			{ "Drum", -25, 25, 0, 1 },
			{ "Bench", 43, -8, -89, 1.2 },
			{ "Pump", 42, 23, 90, 3 },
			{ "Crate", 41, 11, 7, 1.35 },
		}
	do
		local prop = place(v[1], v[2] - 82, v[3] + 61, v[4], v[5], "solid")
		prop:PivotTo(base * F(v[2], 0, v[3]) * A(0, math.rad(v[4]), 0))
	end
	return model, van
end
