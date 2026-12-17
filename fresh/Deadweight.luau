-- The old west-road breaker yard. The press is visible from either lane,
-- with the controls on the apron and a gap in the junk wall for a pickup.
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb, mat = Color3.fromRGB, Enum.Material
local rust, iron, red = rgb(130, 74, 42), rgb(60, 54, 47), rgb(135, 49, 33)
local yellow, grey = rgb(193, 130, 45), rgb(137, 121, 105)
local site = { name = "Deadweight", kind = "scenery", x = -1216.45, z = -551.36, bounds = { -115, 115, -102, 102 } }
local yaw = math.atan2(1800, -2903)
local frame = F(site.x, 0, site.z) * A(0, yaw, 0)
function site.reserved(x, z, r)
	if math.abs(x - site.x) > 117 + r or math.abs(z - site.z) > 105 + r then
		return false
	end
	local q = frame:PointToObjectSpace(V(x, 0, z))
	return math.abs(q.X) < 92 + r and math.abs(q.Z) < 64 + r
end

-- One accepted crew claim starts one stroke. Only the visual pieces move.
-- All positions are absolute so cycling never shifts the guides or stock.
local function press(model, platen, rod, shell, lamp)
	local open, raised, loaded, size = platen.CFrame, rod.CFrame, shell.CFrame, shell.Size
	local travel = open.Y - platen.Size.Y / 2 - loaded.Y - size.Y / 2
	local crush = size.Y * 0.74
	local function move(part, duration, props)
		game:GetService("TweenService"):Create(part, TweenInfo.new(duration, Enum.EasingStyle.Linear), props):Play()
	end
	local function stroke(depth, duration)
		local delta = V(0, depth, 0)
		move(platen, duration, { CFrame = open - delta })
		move(rod, duration, { CFrame = raised - delta })
	end
	local function later(t, fn)
		task.delay(t, function()
			if model:IsDescendantOf(workspace) then
				fn()
			end
		end)
	end
	return function(cooling)
		if not cooling then
			platen.CFrame, rod.CFrame = open, raised
			shell.CFrame, shell.Size, shell.Transparency = loaded, size, 0
			lamp.Color = yellow
			return
		end
		lamp.Color = red
		stroke(travel, 0.8)
		later(0.8, function()
			stroke(travel + crush, 1.3)
			move(shell, 1.3, { CFrame = loaded - V(0, crush / 2, 0), Size = size - V(0, crush, 0) })
		end)
		later(2.5, function()
			stroke(0, 1.4)
		end)
		-- Send the compacted bale into the side receiver, out of the next load's path.
		later(4, function()
			move(shell, 1.25, { CFrame = loaded - V(0, crush / 2, 0) + frame.RightVector * 24 })
		end)
		later(5.4, function()
			shell.Transparency = 1
		end)
	end
end

function site.build(parent, g, salvage)
	local root = Instance.new("Model")
	root.Name = site.name
	root.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local function height(x, z)
		local q = frame * V(x, 0, z)
		return g.required(q.X, q.Z).Y
	end
	local function panel(name, cf, size, color, solid, material)
		local p = Instance.new("Part")
		p.Name, p.CFrame, p.Size = name, frame * cf, size
		p.Anchored, p.CanTouch = true, false
		p.CanCollide, p.CanQuery = solid == true, solid == true
		p.Color, p.Material = color, material or mat.CorrodedMetal
		p.CastShadow = math.min(size.X, size.Y, size.Z) > 0.65
		p.Parent = root
		return p
	end
	local function kit(key, x, z, angle, scale, mode, y)
		local p = frame * V(x, 0, z)
		local m = g.put(root, key, p.X, p.Z, math.deg(yaw) + angle, scale, mode or "solid")
		if y then
			m:PivotTo(frame * F(x, y, z) * A(0, math.rad(angle), 0))
		end
		return m
	end
	local low, high = math.huge, -math.huge
	for x = -16, 36, 4 do
		for z = -10, 10, 5 do
			local y = height(x, z)
			low, high = math.min(low, y), math.max(high, y)
		end
	end
	local y = high + 6
	panel("Bed", F(10, (low - 1 + y) / 2, 0), V(52, y - low + 1, 20), grey, true, mat.Concrete)
	panel("Anvil", F(10, y + 0.5, 0), V(52, 1, 20), iron, true, mat.DiamondPlate)
	y += 1
	for _, s in { -1, 1 } do
		for _, x in { -13, 13 } do
			panel("Guide", F(x, y + 12, 8 * s), V(2.8, 24, 3), rust, true)
			panel("Gusset", F(x * 0.78, y + 18, 8 * s) * A(0, 0, math.sign(x) * 0.75), V(2, 9, 2), iron, true)
		end
		panel("Sill", F(0, y + 1.1, 9.4 * s), V(30, 2.2, 1.1), yellow, true)
		panel("Receiver", F(25, y + 4, 8 * s), V(22, 8, 1.2), red, true)
	end
	panel("Receiver lid", F(25, y + 8, 0), V(22, 1, 17), rust, true)
	panel("End plate", F(35.5, y + 4, 0), V(1, 8, 16), iron, true)
	local head = panel("Head", F(0, y + 24, 0), V(31, 5, 20), red, true)
	local sign = panel("Works enamel", F(0, y + 24, -10.1), V(26, 8, 0.45), iron)
	local face = require(script.Parent.Signs).face
	face(sign, Enum.NormalId.Front, "DEADWEIGHT", "PRESS / 4 SCRAP")
	-- The head runs parallel to the road. Its end plates face approaching traffic.
	face(head, Enum.NormalId.Left, "4 SCRAP", "WEST RELAY NW")
	face(head, Enum.NormalId.Right, "4 SCRAP", "STRAWN SE")
	local function cylinder(name, mid, h, r, color, solid)
		local p = panel(name, F(0, y + mid, 0) * A(0, 0, math.pi / 2), V(h, r * 2, r * 2), color, solid)
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	cylinder("Hydraulic barrel", 32, 14, 5, rust, true)
	cylinder("Gland", 39, 2, 5.5, iron, true)
	local rod = cylinder("Ram", 25, 26, 3, grey, false)
	local platen = panel("Moving jaw", F(0, y + 11, 0), V(22, 2.5, 13), yellow)
	local stock = kit("Husk", 0, 0, 90, 1.35, "scatter", y)
	stock.Name = "Press stock"
	local shell = stock:FindFirstChildWhichIsA("MeshPart")
	shell.CastShadow = true
	local control = height(-10, -16)
	panel("Controls", F(-10, control + 1.9, -16), V(3, 5, 2), iron, true)
	local valve = kit("Valve", -10, -17.25, 0, 1.2, "solid", control + 2.4)
	local lamp = panel("Status", F(-10, control + 4.8, -16), V(1.3, 1, 1.3), yellow, false, mat.Glass)
	salvage(valve, site.name, "Run crusher / 4 scrap", press(root, platen, rod, shell, lamp))

	-- The last three shells are already strapped to the outgoing skid.
	local bottom, top = math.huge, -math.huge
	for _, x in { 13, 31 } do
		for _, z in { -25, -15 } do
			local h = height(x, z)
			bottom, top = math.min(bottom, h - 0.65), math.max(top, h + 0.55)
		end
	end
	panel("Skid", F(22, (top + bottom) / 2, -20), V(18, top - bottom, 10), iron, true)
	local pile = top
	for i, angle in { 89, -5, 94 } do
		local car =
			kit(if i == 2 then "Oxide" else "Husk", 22, -20, angle, if i == 2 then 0.96 else 1.13, "solid", pile)
		car.Name = "Bale"
		local p = car:FindFirstChildWhichIsA("MeshPart")
		local compressed = p.Size.Y * 0.41
		p.Size = V(p.Size.X, compressed, p.Size.Z)
		p.CFrame = p.CFrame.Rotation + frame * V(22, pile + compressed / 2, -20)
		pile += compressed
	end
	for _, x in { 17, 27 } do
		panel("Band", F(x, pile, -20), V(0.43, 0.15, 8.6), iron)
		for _, z in { -24.25, -15.75 } do
			panel("Band", F(x, (pile + top) / 2, z), V(0.43, pile - top, 0.15), iron)
		end
	end

	-- Sheet-metal break room at the old intake. A row of hollow donors
	-- and the side of the wrecked bus close the yard against the wind.
	kit("Shed", -52, 9, -11, 1.17, "building")
	kit("AirUnit", -35, 12, -5, 0.78)
	kit("Lamp", -58, -11, 65, 0.95, "upright")
	kit("Stripped", -65, -24, -53, 1.08)
	kit("Tire", -55, -31, 31, 0.79)
	kit("Fence", -43, -17, -12, 1.38)
	kit("Fence", -33, -14, -18, 1.26)
	kit("Husk", -36, -5, -61, 1.1)
	kit("OilBarrel", -22, -3, 46, 0.96)
	kit("Litter", -21, -11, -14, 1.3, "scatter")
	kit("Bus", 18, 36, 82, 1)
	kit("Oxide", -19, 37, -30, 1.09)
	kit("Wreck", -34, 32, -15, 0.94)
	kit("Bin", 50, 5, -21, 0.86, "building")
	kit("Hulk", 66, -9, 16, 1.13)
	kit("Stripped", 53, -25, 38, 1.04)
	kit("OilBarrel", 40, -16, 55, 0.88)
	kit("Tire", 63, -27, 15, 0.86)
	kit("Fence", 42, -35, 23, 1.5)
	kit("Fence", 33, -41, 49, 1.17)
	kit("Gravel", 22, -33, 31, 1.5, "scatter")
	root.Parent = parent
	return root
end
return site
