-- The open south pen once fed a small cattle drive between Webb and the gorge.
local ranch = { x = -2880, z = 4032, name = "Bell Ranch" }
local yaw = -math.deg(math.atan(2020 / 4910))
local origin = CFrame.new(ranch.x, 0, ranch.z) * CFrame.Angles(0, math.rad(yaw), 0)
function ranch.reserved(x, z, r)
	return math.abs(x - ranch.x) < 58 + r and math.abs(z - ranch.z) < 55 + r
end
function ranch.build(root, g, reward, house, well, sign)
	local model = Instance.new("Model")
	model.Name = ranch.name
	local function at(x, z)
		local point = origin * Vector3.new(x, 0, z)
		return g.required(point.X, point.Z)
	end
	local function place(key, x, z, angle, scale, mode)
		local p = at(x, z)
		return g.put(model, key, p.X, p.Z, yaw + angle, scale, mode or "solid")
	end
	local porch = at(-22, -10)
	house(model, g, porch.X, porch.Z, yaw)
	local pump = at(26, -12)
	well(model, g, pump.X, pump.Z)
	-- Keep the front gate and center lane open. A loose panel stands outside the pen.
	for _, x in { 12, 20, 28, 36 } do
		place("Fence", x, -22, 0, 1)
	end
	for _, z in { -18, -10, -2, 6 } do
		place("Fence", 40, z, 90, 1)
		if z ~= -2 then
			place("Fence", 8, z, 90, 1)
		end
	end
	place("Fence", 12, 10, 0, 1)
	place("Fence", 36, 10, -6, 1)
	place("Fence", 35, 17, 26, 0.86, "scatter")
	place("Meter", -6, 25, 16, 1)
	place("Bench", -32, 7, -14, 0.83)
	place("Snag", -39, 15, 9, 1.22, "scatter")
	place("Log", -27, 24, 64, 0.81, "scatter")
	place("Drum", 15, -14, 24, 1)
	place("Drum", 12, -12, -38, 0.91)
	place("Stump", 39, 25, 32, 0.95, "scatter")
	place("Branch", 34, 21, 51, 1.3, "scatter")
	place("Gravel", 17, 5, 0, 0.9, "scatter")
	for _, p in
		{ { -38, 11 }, { -35, 14 }, { -32, 18 }, { -28, 26 }, { -11, 6 }, { -8, 3 }, { 13, -18 }, { 10, -16 }, { 38, 4 }, {
			41,
			6,
		}, {
			36,
			14,
		}, {
			32,
			19,
		} }
	do
		place("Brush", p[1], p[2], p[1] * 13, 1.6, "scatter")
	end
	local crate = place("Crate", 14, -5, 17, 1.04)
	reward(crate, ranch.name, "Recover fence wire · 4 scrap")
	local post = at(-11, 23)
	local function plank(name, h, size)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = CFrame.new(post + Vector3.yAxis * h) * origin.Rotation
		p.Material = Enum.Material.WoodPlanks
		p.Color = Color3.fromRGB(73, 53, 38)
		p.Anchored = true
		p.CanTouch = false
		p.CanCollide = false
		p.CanQuery = false
		p.CastShadow = false
		p.Parent = model
		return p
	end
	plank("Gatepost", 3, Vector3.new(0.65, 9, 0.65))
	sign(plank("Cattle brand", 7, Vector3.new(13, 5, 0.7)), Enum.NormalId.Back, "BELL RANCH", "LAST HERD  /  07")
	model.Parent = root
	return model
end
return ranch
