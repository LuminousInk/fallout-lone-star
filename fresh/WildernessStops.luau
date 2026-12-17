-- Standalone survey stops. Every terrain probe and prop fits the pin's 128-stud tile.
local face = require(script.Parent.Signs).face
local ranchHouse = require(script.Parent.RanchHouse)

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rust, steel, concrete, wood =
	Enum.Material.CorrodedMetal, Enum.Material.Metal, Enum.Material.Concrete, Enum.Material.WoodPlanks
local rgb = Color3.fromRGB
local oxide, dark, ash, cream = rgb(126, 68, 43), rgb(59, 53, 46), rgb(132, 119, 98), rgb(189, 169, 129)
local cedar, enamel = rgb(100, 72, 50), rgb(73, 111, 100)

local function part(model, name, cf, w, h, d, material, color, solid)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = V(w, h, d)
	p.CFrame = cf
	p.Material = material
	p.Color = color
	p.Anchored = true
	p.CanCollide = solid
	p.CanQuery = solid
	p.CanTouch = false
	p.CastShadow = solid
	p.Parent = model
	return p
end

local function grade(g, point)
	return g.required(point.X, point.Z).Y
end

local function post(model, g, name, top, width, material, color)
	local foot = grade(g, top.Position) - 0.65
	local height = top.Y - foot
	return part(model, name, top * F(0, -height / 2, 0), width, height, width, material, color, true)
end

local function plinth(model, g, basis, w, d)
	local low, high = math.huge, -math.huge
	local nx, nz = math.ceil(w / 4), math.ceil(d / 4)
	for i = 0, nx do
		for j = 0, nz do
			local y = grade(g, basis * V(w * (i / nx - 0.5), 0, d * (j / nz - 0.5)))
			low, high = math.min(low, y), math.max(high, y)
		end
	end
	local base = basis + V(0, high + 0.35, 0)
	local depth = base.Y - low + 0.9
	part(model, "Plinth", base * F(0, -depth / 2, 0), w, depth, d, concrete, ash, true)
	return base
end

local function sign(model, cf, width, title, detail, paint)
	local board = part(model, "Enamel sign", cf, width, 5, 0.55, rust, paint, false)
	face(board, Enum.NormalId.Back, title, detail)
end

local function copperAdit(model, g, put, x, z)
	-- The mouth faces the ore camp. The boarded end meets the uphill rock face.
	local frame = F(x + 1, 0, z + 1) * A(0, math.pi / 2, 0)
	local high, backLow = -math.huge, math.huge
	for _, side in { -5.5, 0, 5.5 } do
		local back = grade(g, frame * V(side, 0, -5))
		backLow = math.min(backLow, back)
		high = math.max(high, back, grade(g, frame * V(side, 0, 4)))
	end
	local head = frame + V(0, high + 7.5, 0)
	for _, dz in { -5, 4 } do
		for _, dx in { -5.5, 5.5 } do
			post(model, g, "Adit timber", head * F(dx, 0, dz), 1.2, wood, cedar)
		end
		part(model, "Lintel", head * F(0, -0.35, dz), 12.5, 1.35, 1.5, wood, cedar, true)
	end
	local drop = head.Y - backLow + 0.75
	part(model, "Boarded face", head * F(0, -drop / 2, -5), 10.2, drop, 0.7, wood, dark, true)
	part(model, "Adit roof", head * F(0, 0.3, -0.5), 13.5, 0.42, 11.8, rust, oxide, true)
	sign(model, head * F(0, -2, 5), 11, "COPPER ADIT", "SHAFT SEALED", dark)
	put("Talus", -9, -10, 33, 0.42, "scatter")
	put("Scree", 6, -10, 21, 1, "scatter")
	put("Drum", 13, 3, -15, 0.85)
	return put("Crate", 19, 10, 16, 0.95)
end

local function paloPinto(model, g, put, x, z)
	-- Keep the porch and open stock gate on the high side of the San Saba road.
	ranchHouse(model, g, x + 48, z - 33, 0)
	for _, dx in { 76, 84, 92 } do
		put("Fence", dx, -46, 0, 1)
	end
	for _, dz in { -42, -34, -26 } do
		put("Fence", 96, dz, 90, 1)
	end
	for _, dz in { -42, -34 } do
		put("Fence", 72, dz, 90, 1)
	end
	for _, dx in { 76, 92 } do
		put("Fence", dx, -22, 0, 1)
	end
	local trough = plinth(model, g, F(x + 87, 0, z - 40), 8, 3.5)
	for _, side in { -1, 1 } do
		part(model, "Trough rim", trough * F(0, 0.65, side * 1.46), 8, 1.3, 0.45, rust, oxide, true)
		part(model, "Trough end", trough * F(side * 3.78, 0.65, 0), 0.45, 1.3, 3.5, rust, oxide, true)
	end
	local marker = F((g.required(x + 29, z - 24))) * F(0, 8, 0)
	for _, dx in { -5, 5 } do
		post(model, g, "Ranch sign post", marker * F(dx, 0, 0), 0.65, wood, cedar)
	end
	sign(model, marker * F(0, -1, 0.58), 13, "PALO PINTO", "STOCK RANCH", dark)
	put("Drum", 74, -39, 8, 0.83)
	put("Stump", 100, -17, 15, 1)
	put("Brush", 99, -14, 42, 1.7, "scatter")
	return put("Crate", 65, -24, -12, 0.9)
end

local function diner(model, g, put, x, z)
	local base = plinth(model, g, F(x + 32, 0, z - 7), 34, 18)
	local function piece(name, dx, y, dz, w, h, d, material, color)
		return part(model, name, base * F(dx, y, dz), w, h, d, material, color, true)
	end
	piece("Kitchen wall", 0, 4.7, -8.5, 34, 9.4, 1, concrete, cream)
	piece("West wall", -16.5, 4.7, 0, 1, 9.4, 17, concrete, cream)
	piece("East remnant", 16.5, 4.7, -5, 1, 9.4, 7, concrete, cream)
	piece("East corner", 16.5, 4.7, 7.5, 1, 9.4, 3, concrete, cream)
	for _, side in { -1, 1 } do
		piece("Window sill", side * 10, 1.45, 8.5, 13, 2.9, 1, concrete, enamel)
		piece("Door jamb", side * 3.8, 4.7, 8.5, 0.6, 9.4, 1, steel, oxide)
		piece("Window mullion", side * 10.5, 5.8, 8.5, 0.36, 5.8, 0.55, steel, dark)
	end
	piece("Fascia", 0, 9.0, 8.5, 34, 0.8, 1.2, rust, oxide)
	piece("Diner roof", -1.5, 9.66, -1.2, 33, 0.55, 17.4, rust, ash)
	piece("Canopy", -3, 9.47, 9.45, 29, 0.38, 4.5, rust, enamel)
	piece("Counter base", -2, 1.65, -3.7, 21, 3.3, 2.75, concrete, enamel)
	piece("Counter trim", -2, 3.45, -3.7, 21.5, 0.3, 3.15, steel, cream)
	piece("Marquee bracket", -6, 10.68, 8.6, 0.52, 2.6, 0.7, steel, dark)
	piece("Marquee bracket", 6, 10.68, 8.6, 0.52, 2.6, 0.7, steel, dark)
	sign(model, base * F(0, 13.3, 9), 19, "STARLIGHT", "DINER", oxide)

	local lip = base * V(0, -0.2, 8.85)
	local toe = g.required(lip.X, lip.Z + 10) - V(0, 0.2, 0)
	part(model, "Entry ramp", CFrame.lookAt((lip + toe) / 2, lip), 7, 0.4, (lip - toe).Magnitude, concrete, ash, true)
	put("Bench", 12, 8, -12, 0.82)
	put("NewsRack", 40, 7, 9, 0.9)
	put("Husk", 62, 13, -8, 1.1)
	put("Drum", 53, -15, 12, 0.92)
	put("Brush", 56, -14, 89, 2, "scatter")
	return put("Crate", 44, 10, 17, 0.9)
end

local function phantomWash(model, g, put, x, z)
	-- The paired spillway remnants leave the middle open to the bypass track.
	for _, dx in { 39, 68 } do
		local base = plinth(model, g, F(x + dx, 0, z + 47), 10, 16)
		part(model, "Spillway wall", base * F(0, 2.25, 0), 10, 4.5, 16, concrete, ash, true)
		part(model, "Broken coping", base * F(0.9, 4.8, -1.8), 7.5, 0.6, 11, concrete, cream, true)
		part(model, "Flood stain", base * F(0, 1.75, 8.01), 9.8, 0.48, 0.15, concrete, dark, false)
	end
	local marker = F((g.required(x + 69, z + 63))) * F(0, 10, 0)
	for _, dx in { -5, 5 } do
		post(model, g, "Flood sign post", marker * F(dx, 0, 0), 0.55, rust, dark)
	end
	sign(model, marker * F(0, -1, 0.5), 16, "PHANTOM WASH", "BYPASS", oxide)
	put("Warning", 36, 57, 30, 1.5, "upright")
	put("Drum", 37, 63, 16, 1)
	put("Scree", 34, 42, 49, 1.15, "scatter")
	put("Talus", 76, 52, -23, 0.58, "scatter")
	put("Gravel", 78, 46, 13, 1, "scatter")
	return put("Crate", 75, 66, 32, 0.92)
end

local function calicheYard(model, g, put, x, z)
	-- The bay is wide enough for a pickup. The dead hoist hangs off-center.
	local frame = F(x + 64, 0, z + 11)
	local high = math.max(grade(g, frame * V(-15, 0, 0)), grade(g, frame * V(15, 0, 0)))
	local beam = frame + V(0, high + 17, 0)
	for _, side in { -1, 1 } do
		post(model, g, "Wrecker upright", beam * F(15 * side, 0, 0), 1.5, rust, dark)
		part(model, "Knee brace", beam * F(13 * side, -2.2, 0) * A(0, 0, side * 0.7), 0.75, 6, 0.75, rust, oxide, true)
	end
	part(model, "Gantry beam", beam, 32, 1.8, 1.5, rust, oxide, true)
	part(model, "Hoist trolley", beam * F(9, -1, 0), 2.5, 1, 2, steel, dark, true)
	part(model, "Hoist chain", beam * F(9, -3.85, 0), 0.23, 4.8, 0.23, rust, dark, false)
	part(model, "Hook block", beam * F(9, -6.4, 0), 0.95, 0.8, 0.75, rust, oxide, false)
	sign(model, beam * F(0, 0.6, 0.98), 18, "CALICHE", "WRECKER YARD", dark)
	put("Shed", 77, -34, 0, 0.85, "building")
	put("Oxide", 52, -17, 72, 1)
	put("Fence", 50, -30, 8, 1.3)
	put("Fence", 60, -32, 10, 1.24)
	put("Pole", 51, -36, 17, 0.88)
	put("StreetBarrel", 47, -23, -4, 1)
	put("Drum", 50, -26, 63, 0.86)
	put("Litter", 51, -3, 9, 0.8, "scatter")
	put("Litter", 75, 16, 42, 0.92, "scatter")
	put("Gravel", 73, 22, -27, 1.28, "scatter")
	put("Brush", 81, 23, 11, 2.25, "scatter")
	put("Brush", 81, 26, -22, 1.65, "scatter")
	put("Snag", 86, 36, 15, 1.28, "scatter")
	put("Stripped", 76, 33, -7, 0.9)
	put("Bin", 83, -13, 12, 0.62)
	put("Fence", 84, 20, 88, 1.12)
	put("Drum", 83, 13, 18, 0.9)
	put("Scree", 45, -6, 42, 1.26, "scatter")
	return put("Crate", 82, 3, -24, 1)
end

local function stop(id, name, x, z, minX, maxX, minZ, maxZ, action, alternative, landmark)
	local site = { id = id, name = name, x = x, z = z, kind = "wilderness", find = "4 scrap or " .. alternative }
	function site.reserved(px, pz, r)
		-- Reserve the occupied apron, which may sit to one side of the map pin.
		return px >= x + minX - r and px <= x + maxX + r and pz >= z + minZ - r and pz <= z + maxZ + r
	end
	function site.build(root, ground, rewardOre, survey)
		local model = Instance.new("Model")
		model.Name = site.name
		local function put(key, dx, dz, yaw, scale, mode)
			return ground.put(model, key, x + dx, z + dz, yaw, scale, mode or "solid")
		end
		local crate = landmark(model, ground, put, x, z)
		local mesh = crate:FindFirstChildWhichIsA("BasePart")
		local finish = mesh and mesh:FindFirstChildOfClass("SurfaceAppearance")
		if finish then
			finish.Color = rgb(166, 138, 98)
		end
		-- Use the same part that hosts the prompt. The landmark pin can be
		-- across the road from the actual salvage.
		local function onCycle(spent, deadline)
			crate:SetAttribute("Spent", spent)
			survey:SetAttribute("Restock_" .. id, if spent then deadline else nil)
			survey:SetAttribute("Spent_" .. id, spent)
		end
		if mesh then
			survey:SetAttribute("Loot_" .. id, mesh.CFrame.Position)
			onCycle(false)
			crate:AddTag("WildernessCache")
		end
		model.Parent = root
		rewardOre(crate, site.name, action .. " / 4 scrap", onCycle, id, alternative)
		return model
	end
	return site
end

return {
	stop("copper_adit", "Copper Breaks Adit", -1628, 744, -21, 24, -18, 19, "Recover drill teeth", "1 ore", copperAdit),
	-- West Relay is across the tile edge at z = -896. Leave its shoulder open.
	stop("palo_pinto_ranch", "Palo Pinto Ranch", -2048, -960, 20, 107, -53, -10, "Recover fence wire", "6 reserve scrap", paloPinto),
	stop("brazos_diner", "Starlight Diner", -4352, 960, 6, 73, -20, 27, "Recover counter fittings", "up to 30s care", diner),
	stop("phantom_diversion", "Phantom Wash Bypass", 640, -4224, 25, 85, 33, 74, "Recover gauge fittings", "6 ammo", phantomWash),
	stop("caliche_salvage", "Caliche Wrecker Yard", 1184, 3392, 33, 93, -48, 47, "Recover tow shackles", "7 scrap (hauler)", calicheYard),
}
