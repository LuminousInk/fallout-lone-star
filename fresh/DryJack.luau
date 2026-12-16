-- Dry Jack Fuel & Ice, on the north side of the Phantom–Wattz highway.
-- The forecourt faces the road. Only this tile is needed to seat the stop.
local stop = { x = 448, z = -4440, name = "Dry Jack" }
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local oxide, steel = Enum.Material.CorrodedMetal, Enum.Material.Metal
local red, teal, cream = rgb(155, 60, 35), rgb(44, 79, 74), rgb(237, 204, 142)
local yaw = -math.deg(math.atan(0.48))
local base = F(stop.x, 0, stop.z) * A(0, math.rad(yaw), 0)
function stop.reserved(x, z, r)
	return math.abs(x - stop.x) < 58 + r and math.abs(z - stop.z) < 39 + r
end
function stop.build(root, g, reward)
	local station = Instance.new("Model")
	station.Name = stop.name
	local function point(x, z)
		local v = base * V(x, 0, z)
		return g.required(v.X, v.Z)
	end
	local function put(key, x, z, angle, scale, mode)
		local p = point(x, z)
		return g.put(station, key, p.X, p.Z, yaw + angle, scale, mode)
	end
	local function steelwork(name, x, y, z, w, h, d, color, material, solid, turn)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = V(w, h, d)
		p.CFrame = base * F(x, y, z) * A(0, turn or 0, 0)
		p.Anchored = true
		p.CanTouch = false
		p.CanCollide = solid == true
		p.CanQuery = p.CanCollide
		p.CastShadow = p.CanCollide or w > 20
		p.Material = material
		p.Color = color
		p.Parent = station
		return p
	end
	local function legend(board, side, words)
		local gui = Instance.new("SurfaceGui")
		gui.Face = side
		gui.CanvasSize = Vector2.new(96 * board.Size.X / board.Size.Y, 96)
		gui.MaxDistance = 330
		gui.LightInfluence = 0.48
		gui.Parent = board
		local text = Instance.new("TextLabel")
		text.Size = UDim2.fromScale(0.94, 0.86)
		text.Position = UDim2.fromScale(0.03, 0.07)
		text.Text = words
		text.TextScaled = true
		text.TextColor3 = cream
		text.Font = Enum.Font.Highway
		text.BackgroundTransparency = 1
		text.Parent = gui
	end
	put("Shop", -13, -12, 0, 1.2, "building")
	put("Shed", 16, -12, 0, 0.92, "building")
	put("Bin", -31, -10, -22, 0.54, "solid")
	put("Drum", 5, -6, 11, 1, "solid")
	put("Drum", 2, -8, -8, 0.9, "solid")
	put("Bench", -15, 3, 3, 0.77, "solid")
	put("Pickup", 30, 10, -29, 0.78, "solid")
	put("Fence", -34, 5, 77, 0.94, "solid")
	put("Fence", -32, 14, 80, 1, "solid")
	put("Lamp", 37, -9, 90, 0.84, "solid")
	-- Open drive-through on either side of a pair of service islands.
	local roof = math.max(point(-12, 20).Y, point(10, 20).Y) + 15
	for _, x in { -12, 10 } do
		local floor = point(x, 20).Y
		steelwork("Island", x, floor, 20, 8, 1.4, 4, rgb(120, 106, 85), Enum.Material.Concrete, true)
		steelwork("Canopy post", x, (roof + floor) / 2, 20, 1.1, roof - floor, 1.1, teal, oxide, true)
		local px = x - 2.3
		steelwork("Meter", px, floor + 3, 20, 2.6, 4.6, 2, red, oxide, true)
		steelwork("Dial", px, floor + 4.1, 21.04, 2.1, 1.2, 0.12, cream, steel)
		local pump, pivot = put("Pump", x + 2.3, 20, 90, 1.1, "upright")
		pump:PivotTo(pivot + V(0, floor + 0.7 - pivot.Y, 0))
	end
	steelwork("Pump canopy", -1, roof, 20, 40, 1, 14, teal, oxide, true)
	local rim = steelwork("Fascia", -1, roof + 0.4, 27, 40, 2.6, 0.55, red, oxide)
	legend(rim, Enum.NormalId.Back, "D R Y   J A C K     /     FUEL   &   ICE")
	-- Two-sided pylon readable from either direction of travel.
	local low = point(-37, 26).Y
	steelwork("Sign standard", -37, low + 11, 26, 1.3, 24, 1.3, red, oxide, true)
	local blade = steelwork("Highway sign", -37, low + 21, 26, 15, 7, 1, teal, steel, false, math.pi / 2)
	legend(blade, Enum.NormalId.Front, "DRY JACK")
	legend(blade, Enum.NormalId.Back, "DRY JACK")
	local box = put("Crate", 0, 4, 14, 1.1, "solid")
	reward(box, stop.name, "Salvage spares · 4 scrap")
	for _, a in
		{ { -34, 7 }, { -36, 12 }, { -25, -1 }, { -24, 1 }, { 20, 3 }, { 23, 4 }, { 39, 11 }, { 36, 16 }, { -40, 23 } }
	do
		put("Brush", a[1], a[2], a[1] * 17, 1.7, "scatter")
	end
	put("Gravel", 23, 19, 71, 0.91, "scatter")
	put("Branch", -30, 19, 35, 1.1, "scatter")
	station.Parent = root
	return station
end
return stop
