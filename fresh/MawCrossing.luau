-- The pit crew's walking shortcut. Only the two rock landings need
-- foundations. The road below is never raised to meet the crossing.
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb, mat = Color3.fromRGB, Enum.Material
local face = require(script.Parent.Signs).face
local tar, red, rust = rgb(48, 44, 38), rgb(143, 54, 31), rgb(121, 81, 54)
local yellow, teal = rgb(200, 138, 49), rgb(44, 88, 85)
local function part(root, name, cf, size, color, solid, material)
	local p = Instance.new("Part")
	p.Name, p.CFrame, p.Size = name, cf, size
	p.Anchored, p.CanTouch = true, false
	p.CanCollide, p.CanQuery = solid == true, solid == true
	p.CastShadow = size.Magnitude > 6 and math.min(size.X, size.Y) > 0.62
	p.Material, p.Color = material or mat.CorrodedMetal, color
	p.Parent = root
	return p
end
local function bar(root, name, a, b, width, depth, color, solid, material)
	local up = if math.abs((b - a).Unit.Y) > 0.99 then V(1, 0, 0) else V(0, 1, 0)
	return part(
		root,
		name,
		CFrame.lookAt((a + b) * 0.5, b, up),
		V(width, depth, (a - b).Magnitude + 0.12),
		color,
		solid,
		material
	)
end
local function post(root, g, p, top, w)
	local y = g.required(p.X, p.Z).Y - 1.5
	part(root, "Pier", F(p.X, (y + top) / 2, p.Z), V(w, top - y, w), rust, true)
end
local turn = { name = "Maw junction", kind = "scenery", x = -5250, z = -4878, bounds = { -77, 77, -27, 27 } }
function turn.reserved(x, z, r)
	return (x + 5298) ^ 2 + (z + 4875) ^ 2 < (20 + r) ^ 2 or (x + 5204) ^ 2 + (z + 4881) ^ 2 < (16 + r) ^ 2
end
function turn.build(parent, g)
	local root = Instance.new("Model")
	root.Name = turn.name
	root.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local function board(x, z, heading, scale, w, y, title, detail)
		local _, base = g.put(root, "Pole", x, z, heading, scale, "upright")
		local panel = part(root, "Direction board", base * F(0, y, -1.3), V(w, w * 0.47, 0.55), teal, false, mat.Metal)
		face(panel, Enum.NormalId.Front, title, detail)
		for _, side in { -1, 1 } do
			part(root, "Rim bolt", panel.CFrame * F(side * w * 0.43, 0, -0.32), V(0.44, 0.44, 0.27), yellow)
		end
		return panel
	end
	board(-5298, -4875, -127, 1.03, 31, 27, "HAUL ROAD   ↱", "←   FOOTBRIDGE")
	board(-5204, -4881, -5, 0.62, 21, 13, "←   EXIT", "WEIGH GATE")
	g.put(root, "Drum", -5210, -4878, 19, 1, "solid")
	g.put(root, "Tire", -5213, -4878, 18, 0.74, "solid")
	root.Parent = parent
	return root
end

local site = { name = "Chainwalk", kind = "scenery", x = -5440, z = -5192, bounds = { -57, 57, -460, 470 } }
function site.reserved(x, z, r)
	if math.abs(x - site.x) > 58 + r then
		return false
	end
	if z > -4860 - r and z < -4710 + r then
		return true
	end
	if z < -5545 + r and z > -5658 - r then
		return true
	end
	return math.abs(x - site.x) < 9 + r and z > -5609 - r and z < -4775 + r
end

local function cage(root, mid)
	-- Seized trolley hanging off the east side, clear of the west view.
	local tip = mid + V(18, 10, 0)
	local base = tip - V(0, 39, 0)
	bar(root, "Davit", mid + V(5, 0, 0), mid + V(5, 11, 0), 1.6, 1.6, red)
	bar(root, "Lift arm", mid + V(4, 10, 0), tip + V(3, 0, 0), 2, 1.4, yellow)
	bar(root, "Knee", mid + V(5, 1, 0), tip, 1, 1, rust)
	part(root, "Sheave", F(tip) * A(0, math.pi / 2, 0), V(2, 4, 4), tar).Shape = Enum.PartType.Cylinder
	for _, s in { -1, 1 } do
		local rope = V(0, 0, 1.2 * s)
		bar(root, "Haul rope", tip + rope, base + V(0, 16, 0) + rope, 0.24, 0.24, tar)
		for _, j in { -1, 1 } do
			local foot = base + V(j * 5, 0, s * 4)
			bar(root, "Bridle", base + V(0, 16, 0) + rope, foot + V(0, 11, 0), 0.24, 0.24, tar)
			part(root, "Cage post", F(foot + V(0, 5.5, 0)), V(0.6, 11, 0.6), yellow)
			part(root, "Cage grille", F(base + V(j * 2.6, 5.5, s * 4)), V(0.24, 11, 0.24), tar)
		end
		part(root, "Cage sill", F(base + V(0, 2, s * 4)), V(10, 3, 0.45), red)
		part(root, "End bar", F(base + V(s * 5, 5, 0)), V(0.4, 0.6, 8), tar)
	end
	for _, dy in { 0, 11 } do
		part(root, "Cage plate", F(base + V(0, dy, 0)), V(11, 0.75, 9), rust, true, mat.DiamondPlate)
	end
end

function site.build(parent, g, salvage)
	local root = Instance.new("Model")
	root.Name = site.name
	root.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local x = site.x
	local function ground(z)
		return g.required(x, z).Y
	end
	local south = V(x, ground(-4753) + 5.5, -4775)
	local north = V(x, ground(-5636) + 9.6, -5609)
	local function tower(p, outer)
		local toe = V(x, ground(outer) - 0.28, outer)
		bar(root, "Apron", toe - V(0, 0.4, 0), p - V(0, 0.4, 0), 10, 0.8, rust, true, mat.DiamondPlate)
		for _, s in { -1, 1 } do
			local foot = p + V(6 * s, 0, 0)
			post(root, g, foot, p.Y + 66, 2.2)
			bar(root, "Apron rail", foot + V(0, 3, 0), toe + V(5 * s, 3, 0), 0.54, 0.78, yellow, true)
			local back = toe + V(10 * s, -0.6, 0)
			post(root, g, back, toe.Y + 2, 2)
			bar(root, "Stay", back + V(0, 2, 0), foot + V(0, 63, 0), 0.56, 0.56, tar)
		end
		for _, dy in { 12, 62 } do
			part(root, "Header", F(p + V(0, dy, 0)), V(15, 2, 2.4), yellow)
		end
		for _, s in { -1, 1 } do
			bar(root, "Cross brace", p + V(6 * s, 12, 0), p + V(-6 * s, 62, 0), 0.95, 0.88, red)
		end
	end
	tower(south, -4753)
	tower(north, -5636)
	-- Chord endpoints share a common station. A shallow deck sag and
	-- a deeper main cable leave the skyline open between the towers.
	local function station(t, sag)
		return south:Lerp(north, t) - V(0, 4 * t * (1 - t) * sag, 0)
	end
	local n = 20
	for i = 1, n do
		local a, b = (i - 1) / n, i / n
		local u, v = station(a, 16), station(b, 16)
		bar(
			root,
			"Deck",
			u - V(0, 0.5, 0),
			v - V(0, 0.5, 0),
			10,
			1,
			if i % 3 == 1 then rust else tar,
			true,
			mat.DiamondPlate
		)
		for _, s in { -1, 1 } do
			local rail = V(s * 4.85, 3, 0)
			local cable = V(s * 5, 63, 0)
			bar(root, "Guard", u + rail, v + rail, 0.54, 1.15, if i % 5 == 0 then yellow else red, true)
			bar(root, "Cable", station(a, 63) + cable, station(b, 63) + cable, 0.62, 0.62, tar)
			if i < n then
				bar(root, "Hanger", v + V(s * 4.85, -0.5, 0), station(b, 63) + cable, 0.36, 0.36, rust)
			end
		end
	end
	cage(root, station(0.5, 16))

	local _, mast = g.put(root, "Pole", x + 18, -4755, 31, 0.52, "upright")
	local exit = part(root, "Weigh station", mast * F(0, 12, -0.94), V(16, 7, 0.46), red, false, mat.Metal)
	face(exit, Enum.NormalId.Front, "←  WEIGH GATE", "SAN SABA")
	local function put(name, dx, z, yaw, scale, mode)
		return g.put(root, name, x + dx, z, yaw, scale, mode or "solid")
	end
	put("Shed", -29, -4747, 82, 1.1, "building")
	put("Stripped", 20, -4740, -112, 0.98)
	put("Tire", 26, -4749, 17, 0.68)
	put("Fence", -41, -4765, 11, 1.4)
	put("OilBarrel", -21, -4762, 51, 0.72)
	put("Litter", -15, -4759, 46, 1.15, "scatter")
	put("Snag", 42, -4737, 26, 1.1, "scatter")
	put("Brush", 25, -4748, 33, 3.2, "scatter")
	put("Lamp", -18, -5635, 130, 1, "upright")
	put("Bin", -42, -5633, -9, 0.85, "building")
	put("Drum", -26, -5624, 18, 0.94)
	local box = put("Cargo", -23, -5631, -27, 0.84)
	salvage(box, "Chainwalk", "Strip the winch / 4 scrap")
	root.Parent = parent
	return root
end
return { turn, site }
