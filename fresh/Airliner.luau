-- West of the Loop–Sinkhole road. Both halves settle independently in tile (6, 32).
local X, Z = 832, 4160
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local ivory, teal, gold = rgb(205, 190, 157), rgb(38, 102, 99), rgb(224, 145, 48)
local glass, ash, oxide = rgb(37, 43, 44), rgb(124, 118, 104), rgb(136, 71, 45)
local tube, sphere = Enum.PartType.Cylinder, Enum.PartType.Ball
local airliner = {}

function airliner.reserved(x, z, radius)
	return (x - X) ^ 2 + (z - Z) ^ 2 < (122 + (radius or 0)) ^ 2
end

local function build(root, ground, registerCache)
	local kit = game and game:GetService("ServerStorage"):FindFirstChild("SkylineStock")
	if kit and kit:FindFirstChild("Airliner") then
		local wreck = kit.Airliner:Clone()
		wreck.Name = "Sunline / Flight 27"
		wreck:SetAttribute("PackId", "8581118227")
		wreck.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		local center = ground.required(X, Z)
		local east = ground.required(X + 54, Z)
		local west = ground.required(X - 54, Z)
		local north = ground.required(X, Z - 54)
		local south = ground.required(X, Z + 54)
		local frame = F(center - V(0, 1.2, 0))
			* A(math.atan2(north.Y - south.Y, 108), 0, math.atan2(east.Y - west.Y, 108))
		-- SkylineStock exports all descendants relative to the ground origin.
		wreck.WorldPivot = F()
		wreck:PivotTo(frame)
		wreck.Parent = root
		-- The torn cargo hold leaves a short trail on the approach side.
		for i, spot in { { 40, 18 }, { 45, 24 }, { 47, 32 }, { 52, 43 }, { 32, 15 }, { -30, 17 } } do
			local x, z = X + spot[1], Z + spot[2]
			ground.put(wreck, "Gravel", x, z, i * 61, 1.72, "scatter")
			ground.put(wreck, "Brush", x - 3, z + 2, i * 32, 1.3, "scatter")
			if i == 2 or i == 6 then
				local box = ground.put(wreck, "Crate", x, z, i * 48, 1.1, "solid")
				box.Name = "Flight 27 cargo"
				if registerCache then
					registerCache(box)
				end
			else
				ground.put(wreck, "Drum", x, z, i * 38, 0.83, "solid")
			end
		end
		return
	end
	local wreck = Instance.new("Model")
	wreck.Name = "Sunline / Flight 27"
	local function part(label, cf, size, color, solid, shape)
		local p = Instance.new("Part")
		p.Name, p.Size, p.CFrame = label, size, cf
		p.Color = color
		p.Material = if color == oxide or color == ash then Enum.Material.CorrodedMetal else Enum.Material.Metal
		if shape then
			p.Shape = shape
		end
		p.Anchored, p.CanTouch, p.CanCollide, p.CanQuery = true, false, solid, solid
		p.CastShadow = solid
		p.Parent = wreck
	end
	local function seat(dx, dz, lift, yaw)
		return F(ground.required(X + dx, Z + dz) + V(0, lift, 0)) * A(0, yaw, 0)
	end
	-- Local +Z faces passing traffic. A missing section leaves a path to the far wing.
	local body = seat(0, 10, 5.6, math.pi / 2) * A(-0.09, 0, 0)
	local tail = seat(-5, -34, 5, 1.25) * A(0.18, 0, 0.08)
	part("Passenger cabin", body, V(58, 15, 15), ivory, true, tube)
	part("Nose", body * F(-29, 0, 0), V(19, 15, 15), ivory, true, sphere)
	part("Cockpit glass", body * F(-33, 3, 0), V(10, 5, 12.6), glass, false, sphere)
	part("Aft cabin", tail, V(15, 14, 14), ivory, true, tube)
	part("Tail cone", tail * F(7, 0, 0), V(22, 13.8, 13.8), ash, true, sphere)
	part("Swept fin", tail * F(9, 12, 0) * A(0, 0, -0.4), V(10, 22, 1.3), teal, true)
	part("Fin cap", tail * F(13, 21.5, 0) * A(0, 0, -0.4), V(10.1, 2, 1.4), gold, false)
	part("Stabilizer", tail * F(10, 3, 0), V(7, 1, 34), ash, true)

	for _, side in { -1, 1 } do
		part("Sun disc", tail * F(10, 15, side * 0.68) * A(0, math.pi / 2, 0), V(0.16, 6, 6), gold, false, tube)
		part("Window band", body * F(0, 1, side * 7.29), V(58, 2.6, 0.56), teal, false)
		part("Pinstripe", body * F(0, -0.65, side * 7.49), V(58, 0.35, 0.12), gold, false)
		for x = -21, 23, 4 do
			part("Cabin window", body * F(x, 1, side * 7.6), V(1.5, 1.85, 0.16), glass, false)
		end
		part("Boarding door", body * F(-25, 0, side * 7.3), V(3.5, 7, 0.7), ash, false)
		local wing = body * F(0, -1, side * 6) * A(0, side * 0.32, 0)
		part("Wing", wing * F(0, 0, side * 11), V(17, 1.7, 23), ash, true)
		if side < 0 then
			part("Outer wing", wing * F(2, 0, -33), V(11, 1.2, 22), ivory, true)
			part("Winglet", wing * F(2, 2, -44) * A(-0.4, 0, 0), V(8, 5, 1), teal, true)
		end
	end

	-- A torn section and its engine landed separately on the highway side.
	part("Lost wing", seat(39, -8, 0.3, 1.16) * A(0.06, 0, -0.04), V(11, 1.4, 21), ivory, true)
	for _, cf in { seat(29, 15, 3, 0.94), seat(-18, 11, 3.1, math.pi / 2) } do
		part("Jet casing", cf, V(14, 8, 8), teal, true, tube)
		part("Inlet lip", cf * F(-7, 0, 0), V(1, 8.2, 8.2), ash, false, tube)
		part("Intake", cf * F(-7.52, 0, 0), V(0.1, 6.8, 6.8), glass, false, tube)
		part("Hub", cf * F(-7.7, 0, 0), V(2, 2, 2), oxide, false, sphere)
	end
	for _, cf in { body * F(29, 0, 0), tail * F(-7.5, 0, 0) * A(0, math.pi, 0) } do
		part("Rupture", cf, V(0.4, 14, 14), oxide, false, tube)
		part("Scorched lining", cf * F(0.25, 0, 0), V(0.2, 12, 12), glass, false, tube)
		for i = -2, 2 do
			part(
				"Torn skin",
				cf * A(i * 0.65, 0, 0) * F(1, 6.6, 0) * A(0, 0, i * 0.18),
				V(3 + i, 0.28, 1.8),
				ash,
				false
			)
		end
	end
	wreck.Parent = root
end

local function connect(_, root, ground, registerCache)
	local built = false
	return function(cx, cz)
		if not built and cx == 6 and cz == 32 then
			built = true
			build(root, ground, registerCache)
		end
	end
end

return setmetatable(airliner, { __call = connect })
