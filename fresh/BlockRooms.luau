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
function rooms.layout(name, x, z)
	local variants = if name == "Warehouse" then shops else flats
	return variants[1 + math.floor(math.abs(x * 7 + z * 13)) % #variants]
end
function rooms.furnish(model, basis, lookup, cache)
	local large = model.Name == "Warehouse"
	local V, F = Vector3.new, CFrame
	local y = if large then 2 else 2.2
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
	for _, p in rooms.layout(model.Name, basis.X, basis.Z) do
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
			part.CanCollide = part.Size.Magnitude >= 4 and p[1] ~= "Chair"
			part.CanQuery = part.CanCollide
			part.CastShadow = false
			part.Color = part.Color:Lerp(Color3.fromRGB(93, 75, 55), 0.3)
		end
		prop:PivotTo(F.new(p[2], y + (p[6] or 0), p[3]) * F.Angles(0, math.rad(p[4]), 0))
		prop.Parent = pieces
		if p[1] == "Toolbox" or p[1] == "Crates" then
			prop:SetAttribute("Indoor", true)
			cache(prop)
		end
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
end
return rooms
