-- An old dry concentrating plant. The haul road runs east-west at z = 0.
local V, F, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local wood, metal, iron = Enum.Material.WoodPlanks, Enum.Material.CorrodedMetal, Enum.Material.Metal
local oak, ash, tin, rust, tar, cream =
	rgb(88, 62, 45), rgb(139, 107, 77), rgb(151, 144, 127), rgb(148, 65, 37), rgb(53, 48, 42), rgb(213, 187, 133)
return function(parent, g, x, z)
	local function at(u, v)
		return (g.required(x + u, z + v))
	end
	local function part(name, cf, w, h, d, color, mat, solid, round)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanTouch = false
		p.CanCollide = solid == true
		p.CanQuery = p.CanCollide
		p.CastShadow = math.max(w, h, d) > 5 and math.min(w * h, w * d, h * d) > 0.36
		p.Size = V(w, h, d)
		if round then
			p.Shape = Enum.PartType.Cylinder
		end
		p.Material = mat
		p.Color = color
		p.CFrame = cf
		p.Parent = parent
		return p
	end
	local function beam(a, b, r, c, m, solid)
		local delta = b - a
		local up = if math.abs(delta.Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
		part("Strut", CFrame.lookAt((a + b) * 0.5, b, up), r, r, delta.Magnitude + 0.06, c, m, solid)
	end
	local function foot(p)
		return g.required(p.X, p.Z) - V(0, 0.65, 0)
	end
	local function sign(cf, width, text)
		local board = part("Enamel", cf, width, 4, 0.44, rust, metal)
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.CanvasSize = Vector2.new(width * 32, 128)
		gui.Parent = board
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(0.95, 0.82)
		label.Position = UDim2.fromScale(0.025, 0.09)
		label.BackgroundTransparency = 1
		label.TextScaled = true
		label.Text = text
		label.Font = Enum.Font.GothamBlack
		label.TextColor3 = cream
		label.Parent = gui
	end
	-- Tapered gallows, with the back legs raked out to take cable tension.
	local rig = F(at(-39, -28)) * A(0, -0.11, 0)
	local function shaft(u, h, v)
		return rig * V(u, h, v)
	end
	for _, s in { -1, 1 } do
		local front, back = shaft(5 * s, 54, 5), shaft(5 * s, 54, -3)
		local toe, heel = foot(shaft(8 * s, 0, 7)), foot(shaft(11 * s, 0, -20))
		beam(toe, front, 1.45, oak, wood, true)
		beam(heel, back, 1.45, oak, wood, true)
		for i = 0, 2 do
			local t = 0.16 + i * 0.26
			local a, b = toe:Lerp(front, t), heel:Lerp(back, t)
			beam(a, b, 0.85, ash, wood)
			beam(a, heel:Lerp(back, t + 0.26), 0.72, oak, wood)
			beam(b, toe:Lerp(front, t + 0.26), 0.6, oak, wood)
		end
		beam(shaft(5 * s, 54, 0), shaft(5 * s, 62, 0), 0.8, tar, iron)
	end
	for _, h in { 23, 42, 54 } do
		part("Landing", rig * F(0, h, 1), if h == 23 then 18 else 15, 1, if h == 23 then 24 else 15, oak, wood, true)
	end
	part("Sheave", rig * F(0, 59, 0), 4, 10, 10, rust, metal, false, true)
	part("Axle", rig * F(0, 59, 0), 12, 2, 2, tar, iron, false, true)
	part("Hood", rig * F(0, 65, 0) * A(0.16, 0, 0), 15, 0.6, 14, tin, metal, true).CastShadow = true
	for _, s in { -1, 1 } do
		beam(shaft(5 * s, 61, 0), shaft(5 * s, 65, 0), 0.7, oak, wood)
		beam(shaft(s, 59, 5), shaft(s, 9, 5), 0.17, tar, iron)
		beam(shaft(s, 61, -4), foot(shaft(s, 0, -36)), 0.18, tar, iron)
	end
	part("Skip", rig * F(0, 7, 5), 6, 5, 5, rust, metal, true)
	sign(rig * F(0, 24, 13) * A(0, math.pi, 0), 17, "SHAFT   04")
	-- Riveted header tank with a gravity feed pipe to the pump house.
	local tank = F(at(37, 31))
	for _, s in { -1, 1 } do
		for _, t in { -1, 1 } do
			local top = tank * V(6 * s, 26, 6 * t)
			beam(foot(top), top, 1.2, oak, wood, true)
			beam(top, tank * V(-6 * s, 9, 6 * t), 0.65, ash, wood)
			beam(top, tank * V(6 * s, 9, -6 * t), 0.65, ash, wood)
		end
	end
	part("Platform", tank * F(0, 26, 0), 17, 1, 17, oak, wood, true)
	for _, h in { 27, 33, 39 } do
		part("Hoop", tank * F(0, h, 0) * A(0, 0, math.pi * 0.5), 0.68, 15.6, 15.6, tar, iron, false, true)
	end
	part("Tank", tank * F(0, 33, 0) * A(0, 0, math.pi * 0.5), 13, 15, 15, rust, metal, true, true)
	part("Cap", tank * F(0, 39.8, 0) * A(0, 0, math.pi * 0.5), 0.8, 16, 16, tin, metal, true, true)
	local down = tank * V(-8, 29, 0)
	beam(down, tank * V(-6, 29, 0), 1, tar, metal)
	beam(down, foot(down), 1, tar, metal)
	-- Roofs share a datum but each footing follows the stone. Open floors keep
	-- thresholds walkable on the slope, including both sides of the assay bay.
	local function shop(u, v, yaw, w, d, h, text, mill)
		local base = F(at(u, v)) * A(0, math.rad(yaw), 0)
		local high = base.Y
		for _, dx in { -w, 0, w } do
			for _, dz in { -d, 0, d } do
				high = math.max(high, foot(base * V(dx, 0, dz)).Y + 0.65)
			end
		end
		local roof = base + V(0, high - base.Y + h, 0)
		for _, s in { -1, 1 } do
			for _, t in { -1, 1 } do
				local p = roof * V(w * s, 0, d * t)
				beam(foot(p), p, 1, oak, wood, true)
			end
			part("Lintel", roof * F(0, -0.3, d * s), 2 * w + 1, 1.4, 1, ash, wood, true)
			local pitch = 0.31
			local run = w + 2
			local plane = roof * F(s * run / 2, math.tan(pitch) * (w - run / 2), 0) * A(0, 0, -s * pitch)
			part("Tin", plane, run / math.cos(pitch), 0.48, 2 * d + 4, tin, metal, true).CastShadow = true
			part("Patch", plane * F(1, 0.3, s * d * 0.3), run * 0.69, 0.19, d * 0.94, rust, metal)
			for _, k in { -1, 0, 1 } do
				part("Batten", plane * F(0, 0.42, k * d * 0.73), run, 0.22, 0.31, tar, iron)
			end
			local post = roof * V(s * (w - 2), -2, -d - 7)
			beam(foot(post), post, 0.65, oak, wood, true)
			beam(post, roof * V(s * (w - 2), -0.4, -d), 0.64, oak, wood)
		end
		local porch = part("Porch", roof * F(0, -1.2, -d - 3.6) * A(-0.22, 0, 0), w * 2, 0.5, 8.6, rust, metal, true)
		porch.CastShadow = true
		for _, s in { -1, 1 } do
			local upper = roof * V(w * s, 0, d)
			local low = math.min(foot(upper).Y, foot(roof * V(0, 0, d)).Y, foot(roof.Position).Y)
			local height = upper.Y - low
			-- A high strip of missing boards lets light fall across the old sorting line.
			local gap = if mill and s > 0 then 5.4 else 0
			part(
				"Siding",
				roof * F(s * w / 2, -(height + gap) / 2, d),
				w,
				height - gap,
				0.72,
				if s < 0 then oak else ash,
				wood,
				true
			)
			if gap > 0 then
				for _, dx in { 0, w * 0.65 } do
					beam(roof * V(dx, -gap, d), roof * V(dx, 0, d), 0.46, tar, wood)
				end
				part(
					"Bent shutter",
					roof * F(w * 0.26, -3, d - 0.56) * A(0.13, 0, -0.12),
					w * 0.4,
					5.6,
					0.29,
					rust,
					metal
				)
			end
		end
		local drop = roof.Y - math.min(
			foot(roof * V(-w, 0, -d)).Y,
			foot(roof * V(-w, 0, d)).Y,
			foot(roof * V(-w, 0, 0)).Y
		)
		part("Windbreak", roof * F(-w, -drop / 2, 0), 0.55, drop, 2 * d, oak, wood, true)
		beam(roof * V(-w + 0.4, -1, -d), roof * V(-w + 0.4, -h + 0.8, d), 0.53, ash, wood)
		part(
			"Galvanized repair",
			roof * F(-w + 0.42, -h + 0.95, -d * 0.45) * A(0.05, 0, 0),
			0.19,
			5.6,
			d * 0.87,
			tin,
			metal
		)
		local function salvage(key, dx, dz, angle, scale, mode)
			local p = base * V(dx, 0, dz)
			g.put(parent, key, p.X, p.Z, yaw + angle, scale, mode or "solid")
		end
		if mill then
			-- Bins and spillage stay along the left wall, leaving the open side clear.
			salvage("Bin", -8, 4, 1, 0.62)
			salvage("Drum", -10, -3, -9, 0.97)
			salvage("Scree", -6, -1, 27, 0.9, "scatter")
			salvage("Gravel", -9, -6, 17, 0.86, "scatter")
			salvage("Crate", 10, 7, -11, 0.88)
			local peak = math.tan(0.31) * w
			for _, s in { -1, 1 } do
				part("Vent cheek", roof * F(s * 2, peak + 0.53, 1), 0.48, 2.9, 10, tar, wood)
			end
			local monitor = part("Monitor roof", roof * F(0, peak + 1.95, 1) * A(0, 0, 0.08), 6, 0.3, 11.5, rust, metal)
			monitor.CastShadow = true
			part("Hoist rail", roof * F(-8, -0.68, 0), 0.58, 0.86, d * 2 + 1, tar, iron)
			beam(roof * V(-8, -1, 4), roof * V(-8, -4, 4), 0.13, tar, iron)
		else
			salvage("Bench", -8, 8, 1, 1)
			salvage("Crate", -14, 6, 14, 0.75)
			salvage("Meter", 14, 8, -10, 0.95)
		end
		sign(roof * F(0, 1, -d - 0.7), w * 1.54, text)
	end
	shop(-18, 36, 7, 18, 12, 13, "ASSAY  OFFICE", false)
	shop(9, -36, 173, 14, 11, 11, "MILL   No. 2", true)
	local function prop(key, u, v, angle, scale, mode)
		g.put(parent, key, x + u, z + v, angle, scale, mode)
	end
	prop("Shed", -48, 54, 85, 0.91, "building")
	prop("Shop", 39, -49, -157, 1.25, "building")
	prop("Van", 41, -19, 64, 1, "scatter")
	prop("Bin", -19, -23, -25, 0.81, "solid")
	prop("Bench", -14, 21, -7, 1, "solid")
	prop("Pole", 49, 12, 14, 1.04, "scatter")
	prop("Pole", -53, 16, -12, 0.9, "scatter")
	prop("Fence", 48, -12, -8, 1, "solid")
	prop("Fence", 40, -11, 14, 0.94, "solid")
	prop("Crate", 11, -23, 2, 1, "solid")
	prop("Crate", 16, -22, 21, 0.79, "solid")
	prop("Drum", -24, 19, 8, 1, "solid")
	prop("Drum", -28, 20, 2, 0.93, "solid")
	for i, p in { { -44, -55 }, { -51, 25 }, { 22, 40 }, { 50, -32 }, { 27, -61 } } do
		local a, b = p[1], p[2]
		prop("Talus", a, b, i * 51, 0.52 + 0.06 * i, "scatter")
		prop("Brush", a + 4, b - 4, 52 * i, 2.7, "scatter")
		prop("Scree", a - 4, b - 3, 32 * i, 1.5, "scatter")
		prop("Brush", a + 5, b - 2, 19 * i, 1.6, "scatter")
	end
end
