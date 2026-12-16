-- The weigh crew cut the walls out of a third freight box to watch the road.
local gate = { name = "Rust-Maw Gate", kind = "scenery", x = -5100, z = -4725, bounds = { -60, 60, -60, 60 } }
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local teal, oxide, iron = rgb(49, 127, 125), rgb(156, 75, 44), rgb(66, 58, 50)

local face = require(script.Parent.Signs).face
local yaw = math.atan2(60, 45)
local basis = F(gate.x, 0, gate.z) * A(0, yaw, 0)

function gate.reserved(x, z, r)
	return math.abs(x - gate.x) <= 60 + r and math.abs(z - gate.z) <= 60 + r
end

function gate.build(root, g)
	local sheet = game:GetService("ServerStorage"):WaitForChild("Salvage").Tin.ScrapSheet
	local model = Instance.new("Model")
	model.Name = gate.name
	local function height(x, z)
		local p = basis * V(x, 0, z)
		return g.required(p.X, p.Z).Y
	end
	local function panel(name, cf, size, color, solid, tin)
		local p = if tin then sheet:Clone() else Instance.new("Part")
		p.Name, p.Size, p.CFrame = name, size, basis * cf
		p.Color, p.Material = color, Enum.Material.CorrodedMetal
		p.Anchored, p.CanTouch = true, false
		p.CanQuery, p.CanCollide = solid, solid
		p.CastShadow = size.Magnitude > 6 and math.max(size.X, size.Z) > 1
		p.Parent = model
		return p
	end
	local function rib(x, y, z, w, h, color)
		panel("Corrugation", F(x, y, z) * A(0, math.pi / 2, 0), V(0.43, h, w), color, false, true)
	end

	-- Level both stacks on the same steel sleepers. Sample the lane as well
	-- as both ends of each stack in case the ramp crests beneath the span.
	local bed = -math.huge
	for x = -46, 46, 4 do
		for z = -6, 6, 3 do
			bed = math.max(bed, height(x, z))
		end
	end
	for _, side in { -1, 1 } do
		local x = 31 * side
		for _, dx in { -14, 0, 14 } do
			for _, z in { -4.5, 4.5 } do
				local low = height(x + dx, z) - 1.2
				panel("Trestle foot", F(x + dx, (bed + low) / 2, z), V(2, bed - low, 2), iron, true)
			end
		end
		for tier = 0, 1 do
			local y = bed + 5 + 10 * tier
			local paint = if side == 1 - 2 * tier then teal else oxide
			panel("Freight box", F(x, y, 0), V(30, 10, 11), paint:Lerp(iron, 0.55), true)
			for _, s in { -1, 1 } do
				panel("Edge rail", F(x, y + s * 4.65, 0), V(30.4, 0.7, 11.7), iron, false)
				rib(x, y, 5.56 * s, 29.5, 8.75, paint)
				panel("End wall", F(x + 15.05 * s, y, 0), V(0.45, 8.75, 10.9), paint, false, true)
				panel("Lock bar", F(x - 15.36 * side, y, s * 1.4), V(0.26, 8.8, 0.27), rgb(169, 144, 105), false)
			end
		end
	end
	local deck = bed + 20
	panel("Bridge deck", F(0, deck + 0.5, 0), V(46, 1, 11.6), iron, true)
	for _, s in { -1, 1 } do
		for _, x in { -22, -10, 10, 22 } do
			panel("Roof post", F(x, deck + 6, s * 5), V(0.62, 10, 0.62), oxide, true)
		end
		if s == -1 then
			rib(-5, deck + 2.8, -5.25, 34, 3.6, teal)
		else
			rib(0, deck + 2.8, 5.25, 44, 3.6, teal)
		end
		rib(16 * s, deck + 7.8, s * 5.25, 12, 6.4, oxide)
		panel("Header", F(0, deck + 10.6, s * 5), V(46, 0.8, 1), iron, true)
	end
	panel("Tin canopy", F(0, deck + 11.25, 0) * A(0, 0, math.pi / 2), V(0.55, 48, 14), oxide, true, true)
	local board = panel("Gate sign", F(0, deck + 2, 5.7), V(19, 6.5, 0.5), iron, false)
	face(board, Enum.NormalId.Back, "RUST-MAW", "SALVAGE")

	-- Bent loading lights flank the clear span. Each mast is bolted to the
	-- outer corner of its box and carries a short goose-neck over the road.
	local mustard = rgb(192, 137, 56)
	for _, side in { -1, 1 } do
		local x = side * 17.6
		local h = deck + (if side < 0 then 14 else 11)
		local low = height(x, 7) - 0.6
		panel("Lamp shoe", F(x, low + 2.2, 7), V(1.7, 4.4, 1.7), iron, true)
		panel("Lamp riser", F(x, (low + h) / 2, 7), V(0.61, h - low, 0.61), mustard, true)
		local arm = F(x, h, 7) * A(0, 0, -side * 0.28)
		panel("Lamp arm", arm * F(-side * 3, 0, 0), V(6.4, 0.6, 0.6), mustard, false)
		local tip = arm * F(-side * 6, 0, 0) * A(0, 0, side * 0.28)
		panel("Lamp hood", tip * F(0, -0.62, 0), V(2.7, 1.2, 2.7), iron, false)
		local lens = panel("Work light", tip * F(0, -1.3, 0), V(2.1, 0.25, 2.1), rgb(249, 190, 95), false)
		lens.Material = Enum.Material.Neon
		local lamp = Instance.new("SpotLight")
		lamp.Face = Enum.NormalId.Bottom
		lamp.Color = lens.Color
		lamp.Brightness, lamp.Range, lamp.Angle = 2.4, 47, 66
		lamp.Shadows = false
		lamp.Parent = lens
		-- Mismatched guards with a gap where the outer catwalk broke.
		local center = side * 33.6
		for _, dx in { -10, 0, 10 } do
			panel("Parapet", F(center + dx, deck + 1.7, 5.32), V(0.32, 3.6, 0.32), iron, false)
		end
		for _, dy in { 1.55, 3.38 } do
			panel("Handrail", F(center, deck + dy, 5.32), V(20.45, 0.3, 0.3), if dy < 2 then iron else oxide, false)
		end
	end

	-- A single walking surface follows the underside of the old loading
	-- ramp. The upper lip meets the cutout in the back of the watch box.
	local top = deck + 1
	local foot = math.min(height(53, -10), height(53, -16)) - 0.45
	local incline = math.atan2(top - foot, 33)
	local length = math.sqrt(33 ^ 2 + (top - foot) ^ 2)
	local run = F(36.5, (top + foot) / 2, -13) * A(0, 0, -incline)
	panel("Watch ramp", run * F(0, -0.32, 0), V(length, 0.64, 6), iron, true).Material = Enum.Material.DiamondPlate
	panel("Watch landing", F(16, top - 0.4, -10.8), V(8, 0.8, 10.4), iron, true).Material = Enum.Material.DiamondPlate
	for _, x in { 14.5, 19 } do
		local low = height(x, -15) - 1
		panel("Landing support", F(x, (top + low) / 2, -15), V(0.7, top - low, 0.7), oxide, true)
	end
	for _, side in { -1, 1 } do
		local rail = run * F(0, 0, side * 2.97)
		for i = -2, 2 do
			panel("Stanchion", rail * F(i * length / 4, 1.48, 0), V(0.26, 3.3, 0.26), oxide, false)
		end
		panel("Rail", rail * F(0, 3.1, 0), V(length + 0.4, 0.35, 0.35), rgb(178, 122, 52), true)
	end
	panel("End guard", F(12.2, top + 1.5, -10.8), V(0.4, 3, 10.4), oxide, true)
	panel("Landing guard", F(16, top + 1.5, -15.8), V(8, 3, 0.4), teal, true)

	local rack = F(-12, deck + 14, 0) * A(math.rad(28), 0, 0)
	for _, x in { -17, -7 } do
		panel("Rack leg", F(x, deck + 12.6, 0), V(0.45, 3, 0.45), iron, false)
	end
	panel("Panel frame", rack, V(16, 0.5, 9), rgb(156, 147, 126), false)
	for i = -1, 1 do
		for _, s in { -1, 1 } do
			local cell =
				panel("Solar cell", rack * F(i * 5.2, 0.28, s * 2.16), V(5, 0.12, 4.12), rgb(34, 54, 76), false)
			cell.Material = Enum.Material.Glass
		end
	end
	local function put(key, x, z, angle, scale)
		local p = basis * V(x, 0, z)
		return g.put(model, key, p.X, p.Z, math.deg(yaw) + angle, scale, "solid")
	end
	for _, s in { -1, 1 } do
		put("Fence", s * 51, -2, s * 21, 1.6)
		local patch = put("Tin", s * 59, -6, 90 + s * 30, 1.14)
		patch.ScrapSheet.Color = if s < 0 then oxide else teal
	end
	put("Stripped", -33, 16, 78, 1.1)
	put("Tire", -20, 12, 12, 0.8)
	put("Oxide", 37, 14, -23, 1.15)
	put("OilBarrel", 24, 9, 12, 0.87)
	put("Drum", 21, 13, -31, 1)
	put("Litter", -27, 9, 12, 1.18)
	put("Tire", 27, 17, -19, 0.7)
	put("Brush", 34, 9, 35, 2.1)
	put("Crate", -40, -11, -18, 1.12)
	model.Parent = root
	return model
end

return gate
