-- Positions are local to the inspected shells. The warehouse keeps a
-- through aisle from x=0.6 to 6.4. Walkups have collapsed upper floors.
local shops = {
	{
		{ "Shelving", -12, -13, 90 },
		{ "Shelving", -12, -2, 90 },
		{ "Table", -6, 7, 0 },
		{ "Chair", -8, 3, 26 },
		{ "Chair", -3, 4, -17 },
		{ "Cargo", -6, -18, 90 },
		{ "Crate", -9, -24, 18 },
		{ "Drum", -2, -24, -6 },
		{ "Couch", 15, 10, 90 },
		{ "Table", 14, 4, 14 },
		{ "Chair", 19, 2, -31 },
		{ "Shelving", 20, -13, -90 },
		{ "Shelving", 20, -2, -90 },
		{ "Crate", 13, -12, 5 },
		{ "Crate", 14, -18, -8 },
		{ "Crates", 9, -7, 13 },
	},
	{
		{ "Workbench", -10, -17, 90 },
		{ "Tires", -6, -14, 14 },
		{ "Tire", -6, -6, 0, 0.75 },
		{ "AirUnit", -7, -24, 0 },
		{ "Generator", -7, 4, 21 },
		{ "Drum", -12, 10, 0 },
		{ "Shelving", 16, -25, 0 },
		{ "Cargo", 14, -16, 5 },
		{ "Barrels", 18, -8, 9 },
		{ "Table", 14, 7, 0 },
		{ "Toolbox", 10, 2, -12, 1.3 },
		{ "BenchSeat", 17, 2, 20 },
		{ "Tire", 13, -4, 11, 0.7 },
		{ "Tires", 19, 10, 85 },
	},
	{
		{ "Couch", -8, 9, 90 },
		{ "Chair", -3, 1, -40 },
		{ "Table", -9, 2, 0 },
		{ "BenchSeat", -12, -6, 88 },
		{ "BenchSeat", -12, -10, 83 },
		{ "Shelving", -9, -25, 0 },
		{ "Crates", -6, -19, 11 },
		{ "Generator", 16, -21, -13 },
		{ "Locker", 20, -11, -90, 1.5 },
		{ "Table", 14, -6, 12 },
		{ "Chair", 20, -3, -108 },
		{ "Chair", 14, -1, 178 },
		{ "Shelving", 20, 9, -90 },
		{ "Crate", 11, 11, 9 },
	},
}
local flats = {
	{
		{ "Couch", -13, 4, 0, 0.78 },
		{ "Table", -6, 4, 90, 0.78 },
		{ "Chair", -3, 7, -117, 0.7 },
	},
	{
		{ "Shelving", -15, 3, 90, 0.8 },
		{ "Crate", -10, 1, -17, 0.9 },
		{ "Table", -6, 6, -5, 0.78 },
		{ "Chair", -5, 2, 26, 0.74 },
	},
	{
		{ "BenchSeat", -14, 6, 95, 0.9 },
		{ "BenchSeat", -14, 2, 92, 0.9 },
		{ "Table", -8, 4, -12, 0.8 },
		{ "Chair", -5, 6, 84, 0.7 },
	},
}
-- The collapsed stair lifts players above floor-level loot. Keep the
-- handles at waist height off the west edge of the entrance instead.
for _, layout in flats do
	table.insert(layout, { "Crate", 0, 7, 0, 0.49 })
	table.insert(layout, { "Toolbox", 0, 7, 0, 1.15, 2.19745 })
end
local function pendant(pieces, base)
	local V, F = Vector3.new, CFrame.new
	local function piece(name, size, y, material, color)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.CFrame = base * F(2, y, -12)
		part.Color = color
		part.Material = material
		part.Anchored = true
		part.CanTouch = false
		part.CanCollide = false
		part.CanQuery = false
		part.CastShadow = false
		part.Parent = pieces
		return part
	end
	local steel = Color3.fromRGB(66, 65, 61)
	piece("Drop", V(0.12, 13, 0.12), 21.5, Enum.Material.Metal, steel)
	piece("Reflector", V(4, 0.28, 1.6), 15, Enum.Material.Metal, steel)
	local lens = piece("Strip", V(3.55, 0.18, 1.16), 14.8, Enum.Material.Neon, Color3.fromRGB(219, 232, 206))
	local light = Instance.new("PointLight")
	light.Color = lens.Color
	light.Range = 32
	light.Brightness = 2.3
	light.Parent = lens
end
local rooms = {}
rooms.stock = { Radio = true, Terminal = true, Cot = true, Footlocker = true, Nightstand = true }
local function desk(layout, x, z, yaw, gear, scale)
	local tableHeight = 2.2 * scale
	table.insert(layout, {
		gear,
		x,
		z,
		yaw + (if gear == "Terminal" then 45 else 0),
		if gear == "Terminal" then 0.85 * scale else 0.48 * scale,
		tableHeight,
	})
end
desk(shops[1], -6, 7, 0, "Terminal", 1)
desk(shops[1], 14, 4, 14, "Radio", 1)
desk(shops[2], 14, 7, 0, "Terminal", 1)
desk(shops[3], -9, 2, 0, "Radio", 1)
desk(shops[3], 14, -6, 12, "Terminal", 1)
desk(flats[1], -6, 4, 90, "Radio", 0.78)
desk(flats[2], -6, 6, -5, "Terminal", 0.78)
desk(flats[3], -8, 4, -12, "Radio", 0.8)
for _, item in { { "Cot", -9, -7, 0, 0.76 }, { "Footlocker", -8, -12, 90 }, { "Nightstand", -5, -5, 0, 0.6 } } do
	table.insert(shops[1], item)
end
for _, item in { { "Cot", -7, -10, 0, 0.85 }, { "Footlocker", -6, -15, 90 }, { "Nightstand", -3, -11, 0, 0.65 } } do
	table.insert(shops[3], item)
end
table.insert(shops[2], { "Footlocker", -7, 11, 90 })
local function device(prop)
	local terminal = prop.Name == "Terminal"
	local biggest = nil
	for _, part in prop:GetChildren() do
		if not biggest or part.Size.Magnitude > biggest.Size.Magnitude then
			biggest = part
		end
		part.Material = Enum.Material.Metal
		part.Color = if terminal then Color3.fromRGB(72, 88, 70) else Color3.fromRGB(60, 57, 51)
	end
	if not biggest then
		return
	end
	if terminal then
		local screen = Instance.new("Part")
		screen.Name = "Phosphor"
		screen.Anchored = true
		screen.CanCollide = false
		screen.CanTouch = false
		screen.CanQuery = false
		screen.CastShadow = false
		screen.Material = Enum.Material.Neon

		local s = prop:GetScale()
		screen.Size = Vector3.new(1.65, 0.96, 0.04) * s
		screen.CFrame = CFrame.new(0, 1.32 * s, 0) * CFrame.Angles(0, -math.pi / 4, 0) * CFrame.new(0, 0, -0.05 * s)
		screen.Parent = prop
		screen.Color = Color3.fromRGB(15, 35, 26)
		local panel = Instance.new("SurfaceGui")
		panel.Face = Enum.NormalId.Front
		panel.CanvasSize = Vector2.new(264, 152)
		panel.LightInfluence = 0
		panel.Parent = screen
		local lines = Instance.new("TextLabel")
		lines.Size = UDim2.fromScale(1, 1)
		lines.BackgroundTransparency = 1
		lines.Font = Enum.Font.RobotoMono
		lines.TextSize = 26
		lines.TextColor3 = Color3.fromRGB(152, 245, 180)
		lines.Text = "FREIGHT   /   06\n\nREADY   _"
		lines.Parent = panel
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "CountyScan"
	prompt.ObjectText = if terminal then "Freight terminal" else "Recovery radio"
	prompt.ActionText = "Mark nearby salvage"
	prompt.MaxActivationDistance = 7
	prompt.HoldDuration = 0.45
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	prompt.Parent = biggest
end
rooms.device = device
function rooms.layout(name, x, z)
	local variants = if name == "Warehouse" then shops else flats
	return variants[1 + math.floor(math.abs(x * 7 + z * 13)) % #variants]
end
-- The store shells face local +Z. Mount the plate above the canopy
-- or across the broken first-floor lintel, clear of the walkable gap.
local function stationPlate(parent, large, radio, terminal, basis, grocer)
	local plate = Instance.new("Part")
	plate.Name = "Dispatch sign"
	plate.Size = Vector3.new(if large then 25 else 15, if large then 5 else 3, 0.34)
	plate.CFrame = (if large then CFrame.new(3.5, 21.9, 19.15) else CFrame.new(-5, 12.1, 10.67))
		* CFrame.Angles(0, math.pi, math.rad(if large then 0 else -2))
	plate.Anchored = true
	plate.CanTouch, plate.CanCollide, plate.CanQuery = false, false, false
	plate.CastShadow = false
	plate.Material = Enum.Material.CorrodedMetal
	plate.Color = if radio then Color3.fromRGB(47, 82, 78) else Color3.fromRGB(130, 53, 32)
	plate.Parent = parent
	local face = Instance.new("SurfaceGui")
	face.Face = Enum.NormalId.Front
	face.CanvasSize = Vector2.new(800, 160)
	face.MaxDistance = 240
	face.LightInfluence = 0.88
	face.Parent = plate
	local function paint(text, x, y, w, h, color)
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromOffset(x, y)
		label.Size = UDim2.fromOffset(w, h)
		label.Font = Enum.Font.Oswald
		label.TextScaled = true
		label.TextColor3 = color
		label.Text = text
		label.Parent = face
	end
	local cream = Color3.fromRGB(236, 218, 174)
	local ochre = Color3.fromRGB(230, 167, 88)
	local number = math.floor(math.abs(basis.X + 7 * basis.Z)) % 90 + 10
	paint(string.format("%02d", number), 12, 7, 140, 140, ochre)
	paint(
		if grocer then "SUPER DUPER MART" elseif large then "COUNTY FREIGHT" else "RELAY OFFICE",
		162,
		3,
		620,
		98,
		cream
	)
	paint(
		if radio and terminal then "RADIO   /   TERMINAL" elseif radio then "RADIO" else "TERMINAL",
		162,
		101,
		620,
		50,
		ochre
	)
end

local martLayout = {
	{ "MartSign", 0, 36, 0, 1.95, 28 },
	{ "MartWarning", 12, 32, 22 },
	{ "MartRack", -21, 38, 180 },
	{ "Table", 65, 32, 0 },
	{ "Chair", 69, 32, 90 },
	{ "Footlocker", -69, -34, 90 },
	{ "Toolbox", -50, -34, 0 },
	{ "Crates", 67, -34, 13 },
	{ "Crates", -30, -34, -8 },
}
desk(martLayout, 65, 32, 0, "Terminal", 1)
for _, side in { -1, 1 } do
	for i = 1, 5 do
		local x = side * (i * 14 - 2)
		for j = 1, 4 do
			if i == 4 and j == 3 then
				continue
			end
			table.insert(martLayout, { "MartShelf", x, -34 + j * 10.2, if side == 1 then 180 else 0 })
		end
		table.insert(martLayout, { "MartCrate", x + 4, if i % 2 == 0 then -20 else 6, i * 31 })
	end
	for i = 1, 3 do
		local x = side * (i * 16 + 3)
		table.insert(martLayout, { "MartCounter", x, 24, 0 })
		table.insert(martLayout, { "MartBasket", x + 5, 20, 25 * i })
	end
end
function rooms.furnish(model, basis, lookup, cache)
	local large = model.Name == "Warehouse"
	local V, F = Vector3.new, CFrame
	local y = if model.Name == "MartHall" then 1 else if large then 2 else 2.2
	if large then
		-- The asset's fixed door is a single rectangular plank. Hinge it
		-- inwards against the right edge without changing the brick jamb.
		for _, part in model:GetChildren() do
			if
				part:IsA("BasePart")
				and part.Material == Enum.Material.Wood
				and (part.Position - V(3.5, 7, 18)).Magnitude < 0.35
				and part.Size.Y > 9
			then
				part.CFrame = F.new(6.25, 7, 14.9) * F.Angles(0, math.rad(90), 0)
				part.Name = "Open door"
				break
			end
		end
	end
	local pieces = Instance.new("Folder")
	pieces.Name = "Interior"
	pieces.Parent = model
	local radio, terminal = false, false
	local isMart = model:GetAttribute("FrontageId") == "grocer" and lookup("MartSign") ~= nil
	local layout = if isMart then martLayout else rooms.layout(model.Name, basis.X, basis.Z)
	for _, p in layout do
		local source = lookup(p[1])
		if not source then
			continue
		end
		local prop = source:Clone()
		prop.Name = p[1]
		prop.WorldPivot = F.new()
		prop:ScaleTo(p[5] or 1)
		for _, part in prop:GetChildren() do
			part.CanTouch = false
			if isMart and p[1]:match("^Mart") then
				continue
			end
			part.CanCollide = part.Size.Magnitude >= 4 and p[1] ~= "Chair"
			part.CanQuery = part.CanCollide
			part.CastShadow = false
			part.Color = part.Color:Lerp(Color3.fromRGB(93, 75, 55), 0.3)
			if p[1] == "Cot" then
				part.Material = Enum.Material.Fabric
			elseif p[1] == "Footlocker" then
				part.Material = Enum.Material.CorrodedMetal
			elseif p[1] == "Nightstand" then
				part.Material = Enum.Material.Wood
			end
		end
		if p[1] == "Radio" or p[1] == "Terminal" then
			device(prop)
			radio = radio or p[1] == "Radio"
			terminal = terminal or p[1] == "Terminal"
		end
		prop:PivotTo(F.new(p[2], y + (p[6] or 0), p[3]) * F.Angles(0, math.rad(p[4]), 0))
		prop.Parent = pieces
		if p[1] == "Toolbox" or p[1] == "Crates" then
			prop:SetAttribute("Indoor", true)
			cache(prop)
		end
	end
	if isMart then
		stationPlate(pieces, true, radio, terminal, basis, true)
		pieces["Dispatch sign"].CFrame = CFrame.new(0, 22, 42.4) * F.Angles(0, math.pi, 0)
		pieces["Dispatch sign"].Size = V(54, 10, 0.4)
	elseif radio or terminal then
		stationPlate(pieces, large, radio, terminal, basis, model:GetAttribute("FrontageId") == "grocer")
	end
	if large then
		pendant(pieces, F.new())
	end
	local bulb = Instance.new("Part")
	bulb.Name = "Work light"
	bulb.Size = V(0.45, 0.42, 0.45)
	bulb.Anchored = true
	bulb.CanTouch = false
	bulb.CanQuery = false
	bulb.CanCollide = false
	bulb.CastShadow = false
	bulb.Material = Enum.Material.Neon
	bulb.Color = Color3.fromRGB(250, 208, 153)
	bulb.CFrame = if large then F.new(3.5, 12.6, 16.8) else F.new(-9, 9.8, 8.8)
	bulb.Parent = pieces
	local light = Instance.new("PointLight")
	light.Color = bulb.Color
	light.Brightness = if large then 2.2 else 1.25
	light.Range = if large then 28 else 14
	light.Parent = bulb
	if isMart then
		bulb.CFrame = F.new(0, 15, 44)
		for _, x in { -46, 0, 46 } do
			for _, z in { -14, 22 } do
				local lamp = bulb:Clone()
				lamp.CFrame = F.new(x, 22.8, z)
				lamp.PointLight.Range = 39
				lamp.PointLight.Brightness = 1.8
				lamp.Parent = pieces
			end
		end
	end
end
return rooms
