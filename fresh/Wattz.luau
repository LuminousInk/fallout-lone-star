-- Wattz Region 6. Keep the I-20 road west of the loading apron and
-- the Phantom road south of the high conveyor. Local +Z faces the trucks.
local F, A, V = CFrame.new, CFrame.Angles, Vector3.new
local rgb = Color3.fromRGB
local plaster, blue, trim = rgb(188, 173, 139), rgb(39, 84, 91), rgb(230, 215, 177)
local iron, rust, yellow = rgb(50, 57, 57), rgb(128, 71, 45), rgb(230, 157, 46)
local metal, steel, stone = Enum.Material.Metal, Enum.Material.CorrodedMetal, Enum.Material.Concrete
local function letter(part, text, color, side)
	local face = Instance.new("SurfaceGui")
	face.Name = if side then "Reverse" else "Enamel"
	face.Face = side or Enum.NormalId.Back
	face.CanvasSize = Vector2.new(960, 180)
	face.LightInfluence = 0.48
	face.MaxDistance = 560
	face.Parent = part
	local label = Instance.new("TextLabel")
	label.Text = text
	label.Font = Enum.Font.Highway
	label.TextColor3 = color
	label.TextScaled = true
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(0.93, 0.84)
	label.Position = UDim2.fromScale(0.035, 0.08)
	label.Parent = face
	return label
end
return function(root, g, site)
	local zone = Instance.new("Model")
	zone.Name = "Wattz Sales Center"
	zone.Parent = root
	local function ground(x, z)
		return g.required(site.x + x, site.z + z).Y
	end
	local function put(key, x, z, yaw, scale, mode)
		return g.put(zone, key, site.x + x, site.z + z, yaw, scale, mode)
	end
	local function block(name, cf, w, h, d, paint, solid, mat, cylinder)
		if g.checkpoint then
			g.checkpoint()
		end
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanTouch = false
		p.CanCollide = solid
		p.CanQuery = solid
		p.CastShadow = math.min(w, h, d) > 0.7
		p.Material = mat or metal
		p.Size = V(w, h, d)
		p.CFrame = F(site.x, 0, site.z) * cf
		p.Color = paint
		if cylinder then
			p.Shape = Enum.PartType.Cylinder
		end
		p.Parent = zone
		return p
	end
	local function pier(x, z, top, size)
		local y = ground(x, z)
		block("Pier", F(x, (y + top - 1) / 2, z), size, top - y + 1, size, rust, true, steel)
		block("Boot", F(x, y + 0.5, z), size + 1.5, 3, size + 1.5, iron, true, stone)
	end
	local function slab(x, z, w, d, h, drivable)
		local low, high = math.huge, -math.huge
		for i = -2, 2 do
			for j = -2, 2 do
				local y = ground(x + i * w / 4, z + j * d / 4)
				low, high = math.min(low, y - 0.8), math.max(high, y + h)
			end
		end
		local floor = block("Foundation", F(x, (high + low) / 2, z), w, high - low, d, plaster, true, stone)
		if drivable then
			floor:AddTag("CountyDeck")
		end
		return high
	end
	local deck = slab(87, -67, 114, 102, 3.6, true)
	zone:SetAttribute("DeckY", deck)
	local function at(x, y, z)
		return F(x, deck + y, z)
	end
	-- One shared order number follows the crew from the outlet to the depot.
	local boards = {}
	local messages = { "061   /   INVOICE AT DOCK 01", "061   /   PICK UP AT DOCK 03", "061   /   DISPATCHED" }
	local function orderBoard(frame, width, height)
		local panel = block("Order board", frame, width, height, 0.45, iron, false)
		local label = letter(panel, messages[1], yellow)
		label.Name = "OrderStatus"
		table.insert(boards, label)
	end
	-- Windowless panel construction with a cast concrete kick wall.
	block("Back wall", at(87, 15, -116), 114, 30, 3, plaster, true, stone)
	for _, x in { 31, 143 } do
		block("Side cladding", at(x, 15, -73), 2, 30, 86, plaster, true, metal)
		block("Wainscot", at(x, 3, -73), 2.4, 6, 86, blue, true, stone)
		for z = -114, -30, 14 do
			block("Panel seam", at(x, 15, z), 2.75, 30, 0.72, iron, false)
		end
	end
	block("Roof", at(87, 30, -73), 118, 1.5, 90, iron, true)
	block("Fascia", at(87, 26, -30), 114, 9, 3, blue, true)
	block("Gold band", at(87, 22.5, -28.3), 114, 0.9, 0.6, yellow, false)
	for _, x in { 36, 70, 104, 138 } do
		block("Bay divider", at(x, 11, -31), 12, 22, 3, plaster, true, stone)
		block("Strike plate", at(x, 3, -29), 11.5, 6, 0.9, blue, false)
	end
	for i, x in { 53, 87, 121 } do
		local drop = ({ 8, 21.5, 4 })[i]
		block("Roller shutter", at(x, 21.5 - drop / 2, -31), 22, drop, 1.4, if i == 2 then rust else iron, true, steel)
		block("Shutter lip", at(x, 21.5 - drop, -31), 22, 0.6, 1.9, yellow, false)
		letter(block("Dock number", at(x, 26, -28.25), 18, 4, 0.55, iron, false), "DOCK   0" .. i, trim)
		for _, side in { -1, 1 } do
			block("Bumper", at(x + side * 8, -1.4, -15.6), 2, 2.8, 1.3, iron, true)
		end
	end
	block("Awning", at(87, 18, -20) * A(0.07, 0, 0), 118, 1, 24, blue, true)
	block("Edge strip", at(87, 17.25, -8), 118, 1.5, 0.6, trim, false)
	for _, x in { 36, 70, 104, 138 } do
		block("Brace", at(x, 14, -23) * A(-0.47, 0, 0), 1.3, 1.3, 15, rust, false, steel)
	end
	-- Both working bays meet the truck apron. Sample each toe independently.
	for _, bayX in { 53, 121 } do
		local run = 26
		local h = ground(bayX, run - 16) + (if bayX == 121 then 0.23 else -0.3)
		local rise = deck - h
		local length = math.sqrt(run ^ 2 + rise ^ 2)
		local ramp = F(bayX, h + rise / 2, run / 2 - 16) * A(math.atan2(rise, run), 0, 0)
		block("Dock ramp", ramp * F(0, -0.6, 0), 15, 1.2, length + 0.25, iron, true, Enum.Material.DiamondPlate):AddTag(
			"CountyDeck"
		)
		for _, dx in { -7, 7 } do
			block("Safety line", ramp * F(dx, 0.04, 0), 0.6, 0.05, length, yellow, false)
			block("Curb", ramp * F(dx * 1.05, 0.23, 0), 0.32, 0.5, length, rust, true, steel)
		end
	end
	-- The faded amber pickup route continues through the half-open west shutter.
	local function strip(x, y, z, angle, range)
		local frame = at(x, y, z) * A(angle, 0, 0)
		block("Fluorescent trough", frame, 11, 0.65, 2.4, iron, false, steel)
		local diffuser = block(
			"Prismatic glass",
			frame * F(0, -0.42, 0),
			9.8,
			0.32,
			1.6,
			rgb(255, 214, 148),
			false,
			Enum.Material.Neon
		)
		local lamp = Instance.new("SurfaceLight")
		lamp.Face = Enum.NormalId.Bottom
		lamp.Color = rgb(255, 207, 142)
		lamp.Angle = 128
		lamp.Range = range
		lamp.Brightness = 2.4
		lamp.Parent = diffuser
	end
	strip(53, 17, -16, 0.07, 30)
	-- Wash the crate and cross aisle instead of the empty edge of the apron.
	strip(128, 17.5, -23, 0.07, 28)
	for _, x in { 45, 74, 101 } do
		for _, dx in { -4, 4 } do
			block("Rod", at(x + dx, 24.6, -71), 0.22, 9.8, 0.22, iron, false)
		end
		strip(x, 19.8, -71, 0, 34)
	end
	for i, x in { 53, 87, 121 } do
		local enamel =
			block("Bay legend", at(x, 15.9, -7.6), 21, 4.1, 0.45, if i == 2 then rust else iron, false, steel)
		letter(
			enamel,
			({ "01   /   INVOICES", "02   /   CLOSED", "03   /   PICKUP" })[i],
			if i == 2 then trim else yellow
		)
	end
	for _, x in { 41, 64 } do
		block("Sill paint", at(x, 0.035, -34), 0.56, 0.06, 35, yellow, false)
	end
	-- Angle the live order sign across the open bay. The east jamb hides
	-- the scale itself until the player has passed the last picking rack.
	local function suspended(name, frame, text, color)
		local panel = block(name, frame, 14, 3.5, 0.45, blue, false)
		for _, side in { -1, 1 } do
			block("Hanger", frame * F(side * 5, 4, 0), 0.23, 4.8, 0.23, iron, false, steel)
		end
		return letter(panel, text, color)
	end
	suspended("Counter sign", at(69, 11.6, -17), "INVOICES", trim)
	local aisle = suspended("Pickup repeater", at(126, 11.6, -24) * A(0, math.rad(-135), 0), "061   /   HOLD", yellow)
	aisle.Parent.LightInfluence = 0
	-- The central shutter is jammed shut. Its counter still runs.
	orderBoard(at(87, 9, -29.85), 19, 3.6)
	-- Use the sampled dock datum for the abandoned returns station.
	for _, item in
		{
			{ "Bench", 36, -21, 3, 0.84 },
			{ "Meter", 69, -20, 10, 1 },
			{ "Crate", 77, -20, -7, 1.1 },
			{ "Drum", 100, -20, 14, 0.96 },
			{ "Drum", 104, -20, -6, 0.92 },
		}
	do
		local key, x, z, yaw, scale = table.unpack(item)
		local prop = put(key, x, z, yaw, scale, "solid")
		prop:PivotTo(F(site.x + x, deck, site.z + z) * A(0, math.rad(yaw), 0))
	end
	-- Dock 03. The optical scale faces the cross aisle, opposite the truck signs.
	-- Only the bed and guides are solid. The clamp never traps a climbing player.
	local scaleFrame = at(135, 0, -20) * A(0, math.pi, 0)
	block("Freight scale", scaleFrame * F(0, 0.4, 0), 8, 0.8, 6.5, iron, true, Enum.Material.DiamondPlate)
	for _, side in { -1, 1 } do
		block("Scale guide", scaleFrame * F(side * 3.6, 5.8, 0), 0.8, 10, 1.2, blue, true, steel)
		block("Scale curb", scaleFrame * F(side * 3.6, 1, 0), 0.78, 0.4, 6.5, yellow, false)
	end
	local reader = block("Freight reader", scaleFrame * F(0, 12, 0), 10, 2.5, 1.6, iron, false)
	local readout = letter(reader, aisle.Text, yellow)
	local apron = letter(reader, aisle.Text, yellow, Enum.NormalId.Front)
	readout.Parent.LightInfluence = 0
	apron.Parent.LightInfluence = 0
	local scan = block("Scan strip", scaleFrame * F(0, 10.65, 0), 6, 0.2, 1, yellow, false, Enum.Material.Neon)
	local clamp = block("Freight clamp", scaleFrame * F(0, 6.35, 0), 6.5, 0.65, 1.6, yellow, false)
	local shipment = put("Crate", 135, -20, -3, 1.17, "solid")
	shipment:PivotTo(F(site.x, 0, site.z) * at(135, 0.8, -20) * A(0, math.rad(-3), 0))
	-- Reuse stock freight above the slab. Keep the two end aisles clear.
	for _, x in { 60, 87, 114 } do
		local tag = block("Shelf index", at(x, 10, -54.2), 10, 2.35, 0.55, yellow, false)
		letter(tag, if x == 60 then "A   /   01" elseif x == 87 then "B   /   02" else "C   /   03", iron)
		for _, y in { 1, 10 } do
			block("Picking rack", at(x, y, -79), 10, 1, 49, blue, true)
		end
		for _, z in { -102, -56 } do
			for _, side in { -1, 1 } do
				block("Rack upright", at(x + 4.6 * side, 8, z), 0.8, 16, 0.8, rust, true, steel)
			end
		end
		for i, z in { -97, -83, -61 } do
			local crate = put("Crate", x, z, 0, 1.65, "solid")
			crate:PivotTo(F(site.x + x, deck + (if i == 2 then 10.5 else 1.5), site.z + z))
		end
	end
	for _, x in { 63, 111 } do
		block("Sign legs", at(x, 36, -39), 1.6, 12, 1.6, rust, false, steel)
		-- The packaged rooftop unit sits on the actual deck roof, not terrain.
		local plant = put("AirUnit", x, -87, 0, 1.28, "solid")
		plant:PivotTo(F(site.x, 0, site.z) * at(x, 30.75, -87))
	end
	local board = block("Roof sign", at(87, 40, -39), 70, 13, 2, blue, true)
	letter(board, "W A T T Z", trim)
	letter(block("Returns", at(87, 32.5, -38), 49, 4, 0.8, yellow, false), "REGION 6    /    RETURNS", iron)

	-- The sorting annex feeds the hall on an inclined enclosed belt.
	local annex = slab(-100, -121, 62, 46, 0.8)
	block("Sorting annex", F(-100, annex + 12, -121), 60, 24, 44, blue, true)
	block("Annex roof", F(-100, annex + 24, -121), 64, 1.3, 48, iron, true)
	block("Roller door", F(-103, annex + 7, -98.6), 28, 14, 1, plaster, true, steel)
	letter(block("Dispatch", F(-103, annex + 19, -98), 30, 5, 1, yellow, false), "DISPATCH", iron)
	local a, b = V(-71, annex + 13, -119), V(31, deck + 21, -94)
	local belt = CFrame.lookAt((a + b) / 2, b)
	local len = (a - b).Magnitude
	block("Sorter", belt, 12, 2, len + 5, iron, true)
	block("Covered belt", belt * F(0, 8, 0), 14, 0.9, len + 4, rust, true, steel)
	for _, s in { -1, 1 } do
		block("Skirt", belt * F(s * 5.5, 2.2, 0), 1, 3, len + 4, yellow, false)
		for i = 0, 6 do
			block(
				"Truss",
				belt * F(s * 5.5, 5, (i - 3) * len / 7) * A(if i % 2 == 0 then 0.37 else -0.37, 0, 0),
				1,
				1,
				len / 6,
				blue,
				false
			)
		end
	end
	for _, t in { 0.28, 0.73 } do
		local pos = a:Lerp(b, t)
		pier(pos.X, pos.Z, pos.Y, 4)
	end
	put("Hydrant", 27, -10, -48, 1, "solid")
	put("Van", 87, -4, 0, 1, "solid")
	put("Sedan", 78, 97, -21, 1, "solid")
	put("Lamp", 151, 21, -90, 0.84, "upright")
	put("Shed", 117, 85, 177, 1.32, "building")
	put("Crate", 137, 68, 5, 1.24, "solid")
	put("Drum", 132, 65, 0, 1.12)
	put("Bin", 141, -7, 12, 0.63)
	put("Fence", 112, 113, 5, 1.4, "solid")
	put("Fence", 126, 112, 5, 1.4, "solid")
	put("Brush", 119, 117, 20, 2.4)
	put("Sign", 30, 9, 86, 1.5, "upright")
	put("Sentry", 74, 10, 152, 1.1)
	-- The abandoned car at the impound shed still holds the check-in queue.
	put("Brush", 83, 101, 17, 1.6)
	put("Brush", 86, 104, -12, 2.1)
	put("Fence", 96, 110, 22, 1.31, "solid")
	local top = math.max(ground(102, 69), ground(113, 69)) + 11
	for _, x in { 102, 113 } do
		local y = ground(x, 69) - 0.4
		block("Impound post", F(x, (top + y) / 2, 69), 0.75, top - y, 0.75, rust, true, steel)
	end
	letter(block("Impound gate", F(107.5, top, 69) * A(0, math.pi, 0), 16, 4, 1, blue, true), "LOSS PREVENTION", trim)
	put("Husk", -62, -85, 58, 1, "solid")
	put("Crate", -124, -91, 21, 1.24, "solid")
	put("Drum", -116, -90, 0, 1)
	-- Closed-loop sorting gantries link the dispatch hall to both scan floors.
	-- Their clear spans cross the Phantom road and interstate approach.
	local datum = deck + 24
	local function conveyorPier(x, z, footX, footZ)
		footX, footZ = footX or x, footZ or z
		pier(footX, footZ, datum - 2, 5)
		-- The crosshead reaches back to the belt from the shoulder or side of a bay.
		local shoe = F((x + footX) / 2, datum - 2, (z + footZ) / 2)
		local width, depth = 14 + math.abs(x - footX), 14 + math.abs(z - footZ)
		block("Bridge shoe", shoe, width, 2, depth, blue, true)
	end
	local function link(x1, z1, x2, z2)
		local start, finish = V(x1, datum, z1), V(x2, datum, z2)
		local frame = CFrame.lookAt((start + finish) / 2, finish)
		local length = (start - finish).Magnitude
		block("Overhead sorter", frame, 14, 3.5, length + 0.5, iron, true)
		block("Transfer belt", frame * F(0, 1.85, 0), 11, 0.3, length, blue, true)
		for _, side in { -1, 1 } do
			block("Skirt", frame * F(side * 6.3, 2.7, 0), 1.3, 3.2, length, yellow, true)
			block("Chord", frame * F(side * 6.3, -4, 0), 1.45, 1.5, length, rust, false, steel)
		end
		for i = 17, length - 8, 36 do
			block("Cross bracket", frame * F(0, -2.95, i - length / 2), 14, 2.6, 1.4, blue, false)
		end
	end
	link(-333, -363, -108, -370)
	link(-108, -370, -108, -121)
	link(-108, -370, 170, -370)
	link(-333, -363, -322, 25)
	link(-322, 25, -322, 266)
	link(-322, 266, 444, 266)
	-- The sorter roof hides the outlet until the gatehouse turn. Use the
	-- north face of the crossing belt for the return from the loading bays.
	local exit = block("Gatehouse directions", F(53, datum, 258.75), 36, 6, 0.5, blue, false)
	letter(exit, "OUTLET ↑      HIGHWAY >>", trim, Enum.NormalId.Front)
	-- From receiving the belt hides the other face. Turn west before
	-- crossing under it, or continue north for the pickup bays.
	local outbound = block("Receiving directions", F(53, datum, 273.25), 36, 6, 0.5, blue, false)
	letter(outbound, "<< HIGHWAY      DOCK 01 ↑", trim)
	link(170, 266, 170, -370)
	link(170, -202, 94, -202)
	link(170, -86, 140, -86)
	link(-315, 266, -315, 403)
	link(220, 266, 220, 403)
	local function junction(x, z)
		block("Transfer gate", F(x, datum + 5, z), 18, 11, 18, blue, true)
		block("Hood", F(x, datum + 11, z), 20, 1.4, 20, iron, true)
		block("Sort beacon", F(x, datum + 7, z), 18.4, 1.7, 18.4, yellow, false)
	end
	-- Southern sorting galleries. Side aisles pass below the transfer lines.
	local function scanner(x, z, label)
		local level = slab(x, z, 226, 112, 0.22)
		local roof = datum - 3
		for _, side in { -1, 1 } do
			for _, dx in { -108, -54, 0, 54, 108 } do
				local cx, cz = x + dx, z + side * 49
				block("Frame", F(cx, (roof + level) / 2, cz), 3, roof - level, 3, blue, true)
				block("Impact guard", F(cx, level + 3, cz), 4, 6, 4, yellow, true)
			end
			block("Roof truss", F(x, roof - 1, z + side * 49), 224, 3, 4, blue, true)
			block("Dock face", F(x, roof + 1, z + side * 55), 230, 4, 2, rust, true, steel)
		end
		block("Long span roof", F(x, roof + 1, z), 228, 1.5, 112, plaster, true)
		letter(block("Sorting code", F(x, roof - 2, z + 56), 47, 7, 1, blue, true), label, trim)
		for i = -1, 1 do
			local lane = x + i * 54
			local raised = F(lane, level + 3, z)
			block("Sort bench", raised, 13, 2, 85, iron, true)
			for _, s in { -1, 1 } do
				block("Roller edge", raised * F(s * 6, 1, 0), 1, 1, 85, yellow, false)
				block("Optical gate", raised * F(s * 8, 4, 0), 2, 14, 8, blue, true)
				for _, dz in { -37, 37 } do
					block("Belt pedestal", raised * F(s * 4, -2, dz), 2, 2.2, 4, rust, true, steel)
				end
			end
			block("Reader", raised * F(0, 11, 0), 18, 3, 8, iron, true)
			block("Eye", raised * F(0, 9.4, 0), 13, 0.25, 1, rgb(112, 204, 190), false, Enum.Material.Neon)
			for _, dz in { -30, 21 } do
				local parcel = put("Crate", lane, z + dz, 0, 1.4, "solid")
				parcel:PivotTo(F(site.x + lane, level + 4, site.z + z + dz))
			end
		end
		for _, s in { -1, 1 } do
			for _, dx in { -81, 81 } do
				local run = if x < 0 and s < 0 then 21 elseif x < 0 then 14 else 8
				local drop = level - ground(x + dx, z + s * (56 + run)) + 0.25
				block(
					"Apron",
					F(x + dx, level - drop / 2 - 0.25, z + s * (56 + run / 2)) * A(s * math.atan2(drop, run), 0, 0),
					23,
					0.55,
					math.sqrt(run * run + drop * drop) + 0.4,
					plaster,
					true,
					stone
				)
			end
		end
	end
	scanner(-315, 286, "01    INBOUND")
	scanner(229, 272, "06    RETURNS")
	-- The scanner roofs bear the belts over both sorting floors.
	-- Keep the free spans between the roofs, buildings and piers under 160 studs.
	for _, position in
		{
			{ -333, -363, -343 },
			{ -225, -366.36 },
			{ -108, -370, -120 },
			{ -108, -231 },
			{ 27, -370 },
			{ 170, -370 },
			{ -329, -251 },
			{ -327.25, -160 },
			{ -326, -62 },
			{ -322, 25, -332 },
			{ -322, 148 },
			{ -142, 266 },
			{ -42, 266 },
			{ 68, 266 },
			{ 400, 266 },
			{ 444, 266, 444, 278 },
			{ 170, 132 },
			{ 170, 50 },
			{ 170, -33 },
			{ 170, -86 },
			{ 170, -202, 161 },
			{ 170, -262, 161 },
			{ -315, 403, -304 },
		}
	do
		conveyorPier(table.unpack(position))
	end
	junction(170, -370)
	block("Annex transfer", F(-108, datum - 6, -121), 11, 14, 11, blue, true)
	junction(-108, -121)
	junction(170, -204)
	junction(170, -86)
	junction(-322, 266)
	junction(170, 266)
	junction(220, 266)
	-- Passenger-facing factory shop below the final sorting belt. The
	-- timber-edged loading walk stops short of the buffer on the spur.
	local floor = slab(185, 411.5, 144, 45, 2.2)
	local function shop(x, y, z)
		return F(x, floor + y, z)
	end
	-- Recess the receiving ramp into the slab so its foot clears the service road.
	for _, side in { -1, 1 } do
		local x = 185 + side * 41
		local bottom = math.min(ground(x - 31, 372), ground(x, 380.5), ground(x + 31, 372)) - 1
		block("Stock footing", F(x, (bottom + floor) / 2, 380.5), 62, floor - bottom, 17, plaster, true, stone)
		block("Stock wall", shop(x, 10, 374), 62, 20, 2, plaster, true, stone)
		block("Door jamb", shop(185 + side * 10, 6.5, 373), 1, 13, 2, rust, true, steel)
	end
	local toe = math.min(ground(176, 363), ground(185, 363), ground(194, 363)) - 0.2
	local riseIn = floor - toe
	local slope = shop(185, -riseIn / 2, 376) * A(-math.atan2(riseIn, 26), 0, 0)
	local receivingLength = math.sqrt(26 ^ 2 + riseIn ^ 2)
	block(
		"Receiving ramp",
		slope * F(0, -0.45, 0),
		20,
		0.9,
		receivingLength + 0.4,
		iron,
		true,
		Enum.Material.DiamondPlate
	)
	for _, side in { -1, 1 } do
		block("Worn stripe", slope * F(side * 8.5, 0.04, 0), 0.55, 0.06, receivingLength, yellow, false)
	end
	local gate = block("Rolling gate", shop(185, 16.5, 374), 20, 7, 1, rust, true, steel)
	-- Northbound shoppers see the inside face before the apron branches.
	local direction = letter(gate, "<<   DOCK 01", trim)
	letter(
		block("Receiving sign", shop(185, 16.5, 372.7) * A(0, math.pi, 0), 32, 5, 0.5, blue, false),
		"OUTLET   /   RAIL",
		trim
	)
	for _, x in { 114, 256 } do
		block("End cap", shop(x, 10, 403), 2, 20, 60, plaster, true, stone)
	end
	local outletRoof = shop(185, 20, 403)
	block("Outlet roof", outletRoof, 147, 1, 64, iron, true)
	-- Suspend the east spur's terminal from the outlet roof above the shop aisle.
	local saddleY, roofSeat = datum - 2.1, outletRoof.Y - 0.4
	block("Outlet belt saddle", F(220, saddleY, 402), 16, 0.9, 1.5, blue, false, steel)
	for _, side in { -1, 1 } do
		local hanger = F(220 + side * 7.55, (saddleY + roofSeat) / 2, 402)
		block("Outlet belt hanger", hanger, 0.7, roofSeat - saddleY, 0.7, rust, false, steel)
	end
	block("Porch shade", shop(185, 14, 442) * A(0.08, 0, 0), 148, 1, 22, blue, true)
	block("Faded trim", shop(185, 13.25, 453), 148, 1.7, 0.6, yellow, false)
	for _, x in { 115, 162, 209, 255 } do
		block("Cast column", shop(x, 10, 432), 3, 20, 3, blue, true)
		block("Porch post", shop(x, 6.8, 451), 1.3, 13.6, 1.3, rust, true, steel)
	end
	for i, x in { 138, 185, 232 } do
		local name = ({ "RADIOS", "FACTORY SECONDS", "REPAIRS" })[i]
		local panel = block("Shopfront", shop(x, 17, 433), 44, 6, 1, blue, false)
		letter(panel, name, trim)
		if i == 2 then
			-- Coming back through receiving, east is on the shopper's left.
			letter(panel, "<<   REPAIRS       RADIOS   >>", yellow, Enum.NormalId.Front)
		else
			block("Display plinth", shop(x, 1.7, 431), 42, 3.4, 4, plaster, true, stone)
			for _, dx in { -13, 0, 13 } do
				block("Window mullion", shop(x + dx, 8.5, 432), 0.7, 10.5, 0.7, iron, false)
			end
			local pane = block("Dusty glazing", shop(x - 6.5, 8.5, 432), 12, 10, 0.24, blue, false, Enum.Material.Glass)
			pane.Transparency = 0.61
			block("Service desk", shop(x, 2, 404), 26, 4, 6, blue, true)
			block("Laminate top", shop(x, 4.1, 404), 27, 0.5, 7, trim, true)
		end
	end
	-- Both desks are staffed. The original shop floor is above the sampled
	-- terrain, so every kit piece uses the finished slab or counter as datum.
	local function stock(key, x, y, z, yaw, scale)
		local prop = put(key, x, z, yaw, scale, "solid")
		prop:PivotTo(F(site.x, 0, site.z) * shop(x, y, z) * A(0, math.rad(yaw), 0))
	end
	-- Meet customers at the inside ends, within Talk range even before
	-- the shutter opens. Keep the entrance and the cross aisle clear.
	stock("Scrapper", 154, 0, 407.5, 199, 1.02)
	stock("Scrapper", 216, 0, 407.5, 161, 1.08)
	stock("Crate", 132, 4.35, 404, 0, 0.81)
	stock("Meter", 147, 4.35, 404, -9, 0.59)
	stock("Pump", 238, 4.35, 404, 92, 1.6)
	stock("Bench", 121, 0, 415, 90, 1.25)
	stock("Bench", 121, 0, 426, 90, 1.13)
	stock("Bin", 246, 0, 383, -7, 0.7)
	stock("Crate", 232, 0, 381, 11, 1.42)
	stock("Drum", 228, 0, 385, -15, 0.9)
	-- The region manager is still chasing the prewar quarterly quota.
	local quota = block("Quota ledger", shop(143, 11.8, 375.45), 46, 12, 0.8, blue, false)
	letter(quota, "REGION 6    /    Q4\n$14,000,000 SHORT\nDALE   /   DISTRICT MANAGER", trim)
	letter(block("Parts cage", shop(226, 11, 375.5), 43, 6, 0.8, rust, false, steel), "TRADE IN   /   REBUILD", trim)
	local repairLight
	for _, x in { 143, 232 } do
		for _, side in { -1, 1 } do
			block("Counter rail", shop(x + side * 10, 16.75, 403), 0.27, 6, 0.27, rust, false)
		end
		local fixture = block("Counter hood", shop(x, 13.5, 403), 23, 0.8, 4, blue, true)
		local light = Instance.new("SurfaceLight")
		light.Face, light.Range, light.Brightness = Enum.NormalId.Bottom, 20, 1.65
		light.Color = rgb(255, 213, 149)
		light.Angle = 125
		light.Enabled = x == 143
		if x == 232 then
			light.Name = "Repair light"
			repairLight = light
		end
		light.Parent = fixture
	end
	orderBoard(shop(143, 12.1, 405), 23, 3.4)
	-- Dispatch of order 061 restarts the repair counter. The shutter rolls
	-- into its header without moving the desk or blocking the cross aisle.
	local header = block("Repair header", shop(232, 12.1, 406.15), 23, 3.4, 2.3, iron, true)
	local terms = letter(header, "WAITING FOR PARTS", yellow)
	terms.Parent.LightInfluence = 0.12
	local shutter = block("Repair shutter", shop(232, 7.4, 407), 23, 6.2, 0.55, rust, true, steel)
	-- Freight stops on the market side of the tracks, before the passenger walk.
	local function tradeSign(name, x, z, yaw, text, overhang)
		local frame = F(x, 0, z) * A(0, math.rad(yaw), 0)
		local base = ground(x, z)
		block("Trade upright", frame * F(0, base + 7, 0), 1.4, 17, 1.4, rust, false, steel)
		local arm = frame * F(overhang, base + 13, 0)
		block("Trade beam", arm, 21, 1.2, 1.4, iron, false, steel)
		local face = arm * F(0, 0, 0.92)
		local label = letter(block(name, face, 22, 5, 0.5, blue, false), text, trim)
		local stripe = block("Trade stripe", face * F(0, -2.3, 0.25), 22, 0.4, 0.1, yellow, false)
		return function(openText)
			label.Text = openText
			label.Parent.LightInfluence = 0
			stripe.Color = rgb(122, 216, 167)
			stripe.Material = Enum.Material.Neon
		end
	end
	local turn = tradeSign("Market turn", -132, 582, -16, "WATTZ OUTLET  >>", 0)
	local delivery = tradeSign("Market delivery", 199, 523, -90, "BUYER CLOSED", 9)
	-- The original shipment stays on the repair counter. Only the new
	-- consignments advance from the closed bay onto the Dock 03 scale.
	local shift, plan
	local queue = {}
	local function dock()
		local choice = zone:GetAttribute("WattzPlan")
		if choice ~= 1 and choice ~= 2 then
			choice = 0
		end
		local count = if choice == 2 then math.clamp(math.floor(zone:GetAttribute("WattzOrders") or 0), 0, 3) else 0
		if choice == plan and #queue == count then
			return
		end
		local function place(key, name, x, yaw, size)
			local m = g.put(shift, key, site.x + x, site.z - 20, yaw, size, "upright")
			m.Name = name
			m:PivotTo(F(site.x + x, deck, site.z - 20) * A(0, math.rad(yaw), 0))
			if key == "Scrapper" then
				m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
				m:SetAttribute("DistrictRole", m.Name)
				m:SetAttribute("DistrictFaction", 4)
				m:AddTag("DistrictStaff")
			end
			return m
		end
		if choice ~= plan then
			if shift then
				shift:Destroy()
			end
			table.clear(queue)
			plan, shift = choice, nil
			if plan ~= 0 then
				shift = Instance.new("Folder")
				shift.Name = "Dock shift"
				local hand = place("Scrapper", "Dock operator", 95, -84, 0.95)
				hand.UpperTorso.Color = yellow
				if plan == 1 then
					place("Meter", "Line controls", 92, 20, 1.4)
					place("Cargo", "Line output", 85, 90, 0.86)
				end
				shift.Parent = zone
			end
		end
		if choice == 2 then
			shift["Dock operator"]:SetAttribute("PriorityOrders", count)
		end
		for i = 3, count + 1, -1 do
			if queue[i] then
				queue[i]:Destroy()
				queue[i] = nil
			end
		end
		for i = 1, count do
			local x = 77 + 5 * i
			if not queue[i] then
				queue[i] = place("Crate", "Priority " .. i, x, 0, 1)
			end
			local destination = if i == count then scaleFrame * F(0, 0.8, 0) else at(x, 0, -20)
			queue[i]:PivotTo(F(site.x, 0, site.z) * destination)
		end
		local bonus = count > 0
		local status = messages[3]
		if plan == 1 then
			status = "LINE REPAIRED   /   SHIFTS -2s"
		elseif plan == 2 then
			status = if bonus then "GOODS   /   +8 CAPS   /   " .. count .. " LEFT" else "PRIORITY ORDERS FILLED"
		end
		for _, label in boards do
			label.Text = status
		end
		delivery(if bonus then "PARK   /   GOODS +8 CAPS" else "PARK TO SELL")
		local ready = bonus or plan == 1
		scan.Material = if ready then Enum.Material.Neon else metal
		scan.Color = if ready then rgb(122, 216, 167) else iron
		for _, label in { readout, aisle, apron } do
			label.Text = if plan == 1
				then "LINE ONLINE"
				elseif bonus then "PRIORITY   /   " .. count
				else "061   /   AT REPAIRS"
			label.TextColor3 = if ready then scan.Color else trim
		end
	end
	local orderChanged
	orderChanged = zone:GetAttributeChangedSignal("FieldStep"):Connect(function()
		local step = zone:GetAttribute("FieldStep")
		if not messages[step] then
			return
		end
		for _, label in boards do
			label.Text = messages[step]
		end
		if step == 2 then
			-- Late arrivals can walk directly up the pickup ramp.
			direction.Text = "<<   DOCK 03"
			clamp.CFrame = F(site.x, 0, site.z) * scaleFrame * F(0, 10.2, 0)
			scan.Color = rgb(122, 216, 167)
			readout.TextColor3 = scan.Color
			readout.Text = "061   /   RELEASED"
		elseif step == 3 then
			orderChanged:Disconnect()
			direction.Text = "REPAIRS   >>\n<<   HIGHWAY"
			-- FieldJobs disables the prompt before dispatch. Move the actual
			-- consignment onto the empty end of the outlet counter.
			shipment:PivotTo(F(site.x, 0, site.z) * shop(226, 4.35, 404))
			readout.TextColor3 = trim
			readout.Text = "061   /   AT REPAIRS"
			scan.Material = metal
			scan.Color = iron
			shutter.Size = V(23, 0.7, 0.55)
			shutter.CFrame = F(site.x, 0, site.z) * shop(232, 10.1, 407)
			terms.Text = "REPAIRS   /   OPEN"
			repairLight.Enabled = true
			turn("WATTZ BUYER  >>")
			zone:GetAttributeChangedSignal("WattzPlan"):Connect(dock)
			zone:GetAttributeChangedSignal("WattzOrders"):Connect(dock)
			dock()
		end
		for _, label in { aisle, apron } do
			label.Text = readout.Text
			label.TextColor3 = readout.TextColor3
		end
	end)
	-- The technicians sleep behind reclamation. Half a shipment props up
	-- their shelter while the prewar showroom still advertises new stock.
	stock("Bench", 124, 0, 381, -6, 1.1)
	stock("Crate", 132, 0, 384, 3, 0.9)
	stock("Drum", 118, 0, 386, -32, 0.88)
	local awning = shop(125, 7.4, 381) * A(0.13, 0, 0)
	block("Patch canopy", awning, 18, 0.35, 13, rgb(111, 105, 70), false, Enum.Material.Fabric)
	block("Patch stay", shop(132, 5.55, 384), 0.42, 3.1, 0.42, rust, false, steel)
	for _, x in { 147, 225 } do
		block("Marquee post", shop(x, 26, 426), 2, 13, 2, rust, true, steel)
	end
	letter(block("Marquee", shop(186, 32, 426), 108, 14, 2, blue, true), "WATTZ   FACTORY OUTLET", trim)
	block("Lower pinstripe", shop(186, 25.5, 427), 108, 0.8, 0.4, yellow, false)
	for _, x in { 137, 233 } do
		block("Rail platform", shop(x, -0.65, 446), 48, 1.3, 24, plaster, true, stone)
		for _, dx in { -19, 19 } do
			pier(x + dx, 455, floor, 2)
		end
	end
	-- The surviving vending glass faces the passenger ramp from the platform.
	stock("NewsRack", 152, 0, 443, 86, 1)
	local drop = floor - ground(185, 458) + 0.35
	block(
		"Sales entrance",
		shop(185, -drop / 2, 446) * A(math.atan2(drop, 24), 0, 0) * F(0, -0.5, 0),
		48,
		1,
		math.sqrt(576 + drop * drop) + 0.25,
		iron,
		true,
		Enum.Material.DiamondPlate
	)
	put("Lamp", 98, 448, 90, 0.85, "upright")
	put("Sentry", 270, 436, 153, 0.96)
	put("Bin", 264, 408, 13, 0.9, "solid")
	-- Two collapsed assembly sheds. Standing bays carry one end of
	-- the broken roof. The other rests on the exposed floor as a ramp.
	local function shell(x, z, n, depth, height, hand)
		local base = slab(x, z, 32 * n, depth, 0.25)
		local function bay(u, y, v)
			return F(x + u * hand, base + y, z + v)
		end
		local edge = depth / 2 - 2
		for i = 0, n do
			local u = 32 * i - n * 16
			local postHeight = if i <= 1 then height else (if i == n then height * 0.66 else 4 + 3 * (i % 3))
			for _, side in { -1, 1 } do
				block("Stripped pillar", bay(u, postHeight / 2, edge * side), 3, postHeight, 3, rust, true, steel)
			end
			if i < 2 then
				block("Roof bearer", bay(u, height - 1, 0), 3, 3, depth, rust, true, steel)
			end
			if i < n then
				local panelHeight = if i == 0 then height else if i == n - 1 then height * 0.55 else 4 + ((i * 11) % 9)
				block("Spalled panel", bay(u + 16, panelHeight / 2, -edge), 32, panelHeight, 2, plaster, true, stone)
			end
		end
		local hinge = 32 - n * 16
		block("Roof remnant", bay(hinge - 16, height, 0), 34, 1.6, depth, iron, true, steel)
		local run = 32 * (n - 1) - 8
		local fall = math.sqrt(run * run + height * height)
		local frame = bay(hinge + run / 2, height / 2, 0) * A(0, 0, -hand * math.atan2(height, run))
		block("Pancaked roof", frame, fall, 1.4, depth * 0.52, rust, true, steel)
		for _, side in { -1, 1 } do
			block("Bent purlin", frame * F(0, 1, side * depth * 0.245), fall, 1.5, 1.3, iron, false)
		end
		letter(
			block("Production code", bay(hinge - 16, height - 3, edge + 1), 32, 6, 1, blue, true),
			if hand == 1 then "COIL MILL" else "TUBE WORKS",
			trim
		)
		for i = 1, 4 do
			local u = hinge + run * i / 5
			local v = depth * 0.38
			local item =
				put(if i == 2 then "Drum" else "Talus", x + hand * u, z + v, 0, if i == 2 then 1.1 else 0.44, "solid")
			item:PivotTo(F(site.x + x + hand * u, base, site.z + z + v) * A(0, i * 1.9, 0))
		end
	end
	shell(356, 52, 6, 128, 38, 1)
	shell(360, -262, 4, 96, 34, -1)
	require(script.Parent.FreightSign)(site, zone, ground)
	return zone
end
