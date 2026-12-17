-- One authored survey per server. Only visit a cell after its smooth terrain exists.
local recoveryBays = require(script.Parent.RecoveryBays)
local rooms = require(script.Parent.BlockRooms)
local blocks = require(script.Parent.CountyBlocks)
local routes = require(script.Parent.SalvageRoutes)
local districts = require(script.Parent.SalvageDistricts)
local streets = require(script.Parent.SalvageStreets)
local industry = require(script.Parent.SalvageIndustry)
local homes = require(script.Parent.SalvageHomes)
local tradeCamp = require(script.Parent.TradeCamp)
local grocer = require(script.Parent.WattzMarket)
local heap = require(script.Parent.ScrapHeap)
local corridors = require(script.Parent.SalvageCorridors)
local V, F = Vector3.new, CFrame
local rgb = Color3.fromRGB

-- These static street meshes share one texture per object. Retain the
-- lettering and glass. Apply a dry iron finish only to the roadside stock.
local streetFinish = {
	Husk = rgb(151, 99, 66),
	Sedan = rgb(123, 100, 81),
	Van = rgb(144, 123, 96),
	Meter = rgb(131, 112, 92),
	Bin = rgb(117, 96, 74),
	Wreck = rgb(120, 95, 73),
}
local campTypes = { PatchHut = true, Cookfire = true, ViceBench = true }
local lamps = { Lamp = true, ShortLamp = true, BannerLamp = true, TornLamp = true }
local scale = {
	ShortLamp = 0.82,
	BannerLamp = 0.89,
	TornLamp = 0.86,
	PatchHut = 1.12,
	ViceBench = 0.81,
	Cookfire = 0.85,
	Buggy = 0.87,
	Pickup = 0.82,
	Flatbed = 0.86,
	Trailer = 0.68,
	Jeep = 0.94,
	Billboard = 0.625,
	Passenger = 0.94,
	Steam = 0.95,
	Lamp = 0.74,
	Rock = 0.19,
	Shale = 0.22,
	Barrels = 0.72,
	Locker = 1.4,
	Tires = 0.92,
	Crates = 1.12,
	Toolbox = 1.25,
}
local legacy = {
	Buggy = "Buggy",
	Pickup = "Pickup",
	Fence = "Fence",
	Lamp = "Lamp",
	Barrels = "OilBarrel",
	Locker = "Meter",
}
for _, name in
	{
		"Stop",
		"Meter",
		"NewsRack",
		"Bin",
		"Hydrant",
		"StreetSignal",
		"Shale",
		"Rock",
		"Van",
		"Sedan",
		"AirUnit",
		"Bench",
		"Litter",
		"Couch",
		"Masonry",
		"Tin",
		"Boiler",
		"Valve",
		"HeaderTank",
		"Cargo",
		"Crate",
		"Bus",
		"Husk",
		"Tire",
		"Stripped",
		"Hulk",
		"Wreck",
		"StreetBarrel",
		"Cistern",
		"Drum",
		"Shed",
		"Oxide",
	}
do
	legacy[name] = name
end
local uprightProps = {
	Lamp = true,
	Billboard = true,
	HeaderTank = true,
	StreetSignal = true,
	Stop = true,
	Shed = true,
	Meter = true,
	Hydrant = true,
}
local solid = { Flatbed = true, Trailer = true, Jeep = true, Steam = true, Passenger = true }
for _, name in { "Bus", "Wreck", "Husk", "Hulk", "Sedan", "Van", "Oxide", "Stripped", "Boiler", "Shed", "Masonry" } do
	solid[name] = true
end
local signs = {
	{ "LAST EXIT", "FUEL  /  SERVICE", rgb(131, 48, 30) },
	{ "WATTZ", "FACTORY OUTLET", rgb(32, 76, 80) },
	{ "PERDIDO", "ENERGY WORKS", rgb(64, 64, 42) },
	{ "STRAWN", "RAIL & FREIGHT", rgb(95, 56, 38) },
}

local function sign(model, x, z, slots)
	local index, best = 1, math.huge
	for i, id in { 8, 3, 5, 1 } do
		local distance = (slots[id].x - x) ^ 2 + (slots[id].z - z) ^ 2
		if distance < best then
			best, index = distance, i
		end
	end
	local text = signs[index]
	local board
	for _, item in model:GetChildren() do
		if not board or item.Size.Magnitude > board.Size.Magnitude then
			board = item
		end
	end
	if not board then
		return
	end
	-- The sign has two parallel panels separated by an open frame.
	local panels = {}
	local middle = V(0, 0, 0)
	for _, panel in model:GetChildren() do
		if panel.Size.X > 16 and panel.Size.Y > 8 then
			table.insert(panels, panel)
			middle += panel.Position
		end
	end
	if #panels == 0 then
		return
	end
	middle /= #panels
	for _, panel in panels do
		panel.Color = text[3]
		local face = if (panel.Position - middle):Dot(panel.CFrame.LookVector) > 0
			then Enum.NormalId.Front
			else Enum.NormalId.Back
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.CanvasSize = Vector2.new(600, 300)
		gui.LightInfluence = 0.94
		gui.MaxDistance = 500
		gui.Parent = panel
		for i, word in { text[1], text[2] } do
			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(0.92, if i == 1 then 0.58 else 0.24)
			label.Position = UDim2.fromScale(0.04, if i == 1 then 0.05 else 0.67)
			label.Font = Enum.Font.Antique
			label.TextScaled = true
			label.Text = word
			label.TextColor3 = if i == 1 then rgb(228, 202, 151) else text[3]
			label.BackgroundColor3 = rgb(206, 173, 112)
			label.BackgroundTransparency = if i == 1 then 1 else 0.06
			label.BorderSizePixel = 0
			label.Parent = gui
		end
	end
end

-- A single shallow footing under the actual floor, never the loose boards
-- outside it. A steep lot is skipped instead of reshaping the terrain.
local floors = {
	MartHall = { 0, 0, 164, 84 },
	Walkup = { -4, -5, 28, 30 },
	Warehouse = { 4, -6, 38, 46 },
	LeanTo = { 0, 0, 13, 20 },
}
local function lot(ground, entry)
	local f = floors[entry.name]
	local axis = F.new(entry.x, 0, entry.z) * F.Angles(0, math.rad(entry.yaw), 0)
	local lo, hi = math.huge, -math.huge
	for i = -1, 1 do
		for j = -1, 1 do
			local pt = axis * V(f[1] + i * f[3] * 0.5, 0, f[2] + j * f[4] * 0.5)
			local hit, normal, material = ground.sample(pt.X, pt.Z)
			if not hit or normal.Y < 0.78 or material == Enum.Material.Water then
				return nil
			end
			lo, hi = math.min(lo, hit.Y), math.max(hi, hit.Y)
		end
	end
	if hi - lo > (if entry.name == "MartHall" then 14 else 3.6) then
		return nil
	end
	local y = hi - 0.32
	return axis + V(0, y, 0), math.max(0.4, y - lo + 0.55)
end
local function fit(ground, entry)
	if floors[entry.name] then
		return lot(ground, entry)
	end
	local x, z = entry.x, entry.z
	local s = entry.size
	local center, normal, material = ground.sample(x, z)
	if not center or normal.Y < 0.79 or material == Enum.Material.Water then
		return nil
	end
	local axis = F.Angles(0, math.rad(entry.yaw), 0)
	local upright = uprightProps[entry.name] or lamps[entry.name]
	local low, high = center.Y, center.Y
	local dx, dz = 0, 0
	local offsets = {}
	for _, i in { -1, 1 } do
		for _, j in { -1, 1 } do
			local shift = axis * V(s.X * 0.39 * i, 0, s.Z * 0.4 * j)
			local p, _, mat = ground.sample(x + shift.X, z + shift.Z)
			if not p or mat == Enum.Material.Water then
				return nil
			end
			low, high = math.min(low, p.Y), math.max(high, p.Y)
			dx += i * p.Y
			dz += j * p.Y
			table.insert(offsets, p)
		end
	end
	if upright and high - low > 3 then
		return nil
	end
	local up = if upright then Vector3.yAxis else (axis * V(-dx / (1.56 * s.X), 1, -dz / (1.6 * s.Z))).Unit
	if up.Y < (if campTypes[entry.name] then 0.975 else 0.85) then
		return nil
	end
	local right = axis.LookVector:Cross(up).Unit
	local cf = F.fromMatrix(center, right, up)
	local sink = math.min(0.26, s.Y * 0.05)
	if not upright then
		local deepest, crest = 0, 0
		for _, pt in offsets do
			local y = cf:PointToObjectSpace(pt).Y
			deepest, crest = math.min(y, deepest), math.max(crest, y)
		end
		if crest - deepest > (if campTypes[entry.name] then 1.25 else math.clamp(s.Y * 0.35, 0.65, 4)) then
			return nil
		end
		sink -= deepest * 0.77
	elseif lamps[entry.name] then
		local foot = cf * V(0, 0, -s.Z * 0.408)
		local pt = ground.sample(foot.X, foot.Z)
		if not pt then
			return nil
		end
		sink = center.Y - pt.Y + 0.15
	end
	return cf - V(0, sink, 0)
end

return function(root, ground, slots, cfg, rail, blocked, cab)
	local storage = game:GetService("ServerStorage")
	local bank = storage:FindFirstChild("RoadStock")
	local transit = storage:FindFirstChild("TransitStock")
	local furniture = storage:FindFirstChild("RoomStock")
	local buildings = storage:FindFirstChild("BlockStock")
	local fleet = storage:FindFirstChild("JeepStock")
	local mart = storage:FindFirstChild("MartStock")
	local bricks = storage:FindFirstChild("BrickStock")
	local interstate = storage:FindFirstChild("InterstateStock")
	if bricks then
		for _, shop in bricks:GetChildren() do
			local span = shop:GetAttribute("Span")
			floors[shop.Name] = { 0, 0, span.X * 0.96, span.Z * 0.96 }
		end
	end
	local trade = storage:FindFirstChild("TradeStock")
	local camps = storage:FindFirstChild("CampStock")
	if not bank then
		return function() end, function(_, _, prior)
			return prior
		end, function() end
	end
	local folder = Instance.new("Folder")
	folder.Name = "County salvage"
	folder.Parent = root
	local cells, footprints, roadside = {}, {}, {}
	local accepted = 0
	local marketLot
	local scraps = {}
	local debris = { "Tire", "Drum", "Crate", "Litter", "StreetBarrel", "Litter", "Valve" }
	local function scatter(name, x, z, yaw, size)
		local n = math.floor(math.abs(x * 37 + z * 127))
		local cf = F.new(x, 0, z) * F.Angles(0, math.rad(yaw), 0)
		local side = if n % 2 == 0 then 1 else -1
		local function stash(kind, u, v, angle)
			local p = cf * V(u * side, 0, v)
			table.insert(scraps, { kind, p.X, p.Z, yaw + angle })
		end
		stash(debris[n % #debris + 1], size.X / 2 + 5, -size.Z * 0.27, n % 163)
		stash(debris[(n + 3) % #debris + 1], size.X / 2 + 9, size.Z * 0.32, 27 - n % 109)
		if name == "Passenger" or name == "Bus" or name == "Trailer" or name == "Steam" then
			stash("Litter", -size.X / 2 - 6, 5, n % 61)
			stash("Crate", -size.X / 2 - 4, -7, 18)
			stash("Drum", -size.X / 2 - 9, -10, -25)
		end
	end
	-- Reserve just the oriented footprint. Neighbouring cells can place scrub
	-- over a cell boundary, so register every candidate in the adjacent cells.
	local function occupied(x, z, r)
		local near = footprints[math.floor(x / 128) * 128 + math.floor(z / 128)]
		if near then
			for _, b in near do
				local u, v = x - b.x, z - b.z
				if math.abs(u * b.c - v * b.s) < b.w + r and math.abs(u * b.s + v * b.c) < b.d + r then
					return true
				end
			end
		end
		return false
	end
	local function lookup(name)
		if transit and (lamps[name] or name == "Stop" or name == "Drift") then
			return transit:FindFirstChild(name)
		end
		return if name:match("^BrickShop")
			then bricks and bricks:FindFirstChild(name)
			elseif name:match("^Interstate") then interstate and interstate:FindFirstChild(name)
			elseif name:match("^Mart") then mart and mart:FindFirstChild(name)
			elseif rooms.stock[name] then furniture and furniture:FindFirstChild(name)
			elseif name == "TradeCamp" then trade and trade:FindFirstChild(name)
			elseif blocks.types[name] then buildings and buildings:FindFirstChild(name)
			elseif campTypes[name] then camps and camps:FindFirstChild(name)
			elseif legacy[name] then storage.Salvage:FindFirstChild(legacy[name])
			else bank:FindFirstChild(name)
	end
	local function clearLot(x, z, radius, extra)
		if extra and occupied(x, z, radius + 0.4) then
			return false
		end
		if math.abs(z - rail(x)) < 14 + radius or blocked(x, z, radius) then
			return false
		end
		for _, road in cfg.roads do
			local a, b = road.bx - road.ax, road.bz - road.az
			local u, v = x - road.ax, z - road.az
			local t = math.clamp((u * a + v * b) / math.max(1, a * a + b * b), 0, 1)
			if (u - t * a) ^ 2 + (v - t * b) ^ 2 < (road.halfWidth + radius + 1) ^ 2 then
				return false
			end
		end
		return true
	end
	local function add(name, x, z, yaw, extra, bay)
		local source = lookup(name)
		if not source then
			return false
		end
		local size = source:GetAttribute("Span") * (scale[name] or 1)
		local radius = 0.5 * math.sqrt(size.X ^ 2 + size.Z ^ 2)
		if name == "MartHall" then
			-- Cover the long frontage with overlapping discs between the rail and highway.
			for offset = -72, 72, 24 do
				if not clearLot(x + offset, z, 44, true) then
					return false
				end
			end
		elseif not clearLot(x, z, radius, extra) then
			return false
		end
		local key = math.floor(x / 128) * 128 + math.floor(z / 128)
		cells[key] = cells[key] or {}
		table.insert(cells[key], { bay = bay, source = source, name = name, x = x, z = z, yaw = yaw, size = size })
		local angle = math.rad(yaw)
		local bounds = { x = x, z = z, w = size.X * 0.5, d = size.Z * 0.5, c = math.cos(angle), s = math.sin(angle) }
		if name == "MartHall" then
			marketLot = bounds
		end
		for i = -1, 1 do
			for j = -1, 1 do
				local cell = key + i * 128 + j
				footprints[cell] = footprints[cell] or {}
				table.insert(footprints[cell], bounds)
			end
		end
		if solid[name] then
			scatter(name, x, z, yaw, size)
		end
		accepted += 1
		return true
	end
	local pending = {}
	local function queue(name, x, z, yaw)
		table.insert(pending, { name, x, z, yaw })
	end
	if mart and mart:FindFirstChild("MartHall") then
		grocer(function(name, x, z, yaw, id)
			return add(name, x, z, yaw, true, id)
		end, slots)
	end
	routes(function(name, x, z, yaw)
		local ok = add(name, x, z, yaw)
		if ok and (solid[name] or name == "Billboard") then
			table.insert(roadside, { name = name, x = x, z = z, yaw = yaw })
		end
		return ok
	end, slots, queue)
	districts(add, slots, queue)
	-- Small clusters at the load doors, axle and service aisle. Leave
	-- crew camps and road clearance alone. Never displace a main prop.
	for _, v in roadside do
		local n = math.floor(math.abs(v.x * 13 + v.z * 19))
		local side = if n % 2 == 0 then 1 else -1
		local cf = F.new(v.x, 0, v.z) * F.Angles(0, math.rad(v.yaw), 0)
		local function loose(name, x, z, angle)
			local pt = cf * V(side * x, 0, z)
			add(name, pt.X, pt.Z, v.yaw + side * angle, true)
		end
		if v.name == "Steam" or v.name == "Passenger" then
			loose("BenchSeat", 12, -12, 26)
			loose("Crates", 12, 15, 17)
			loose("Toolbox", 10, 8, 61)
			loose("Barrels", 14, 19, 13)
			loose("Fence", -13, -5, 82)
		elseif v.name == "Trailer" then
			loose("Crates", 1, 17, 11)
			loose("Crates", 5, 19, 43)
			if n % 3 ~= 0 then
				loose("Tires", 7, 11, 32)
			end
		elseif v.name == "Flatbed" then
			loose("Toolbox", 6, 3, 18)
			if n % 3 == 0 then
				loose("Generator", 10, 7, 85)
			else
				loose("Tires", 8, 8, -11)
			end
		elseif v.name == "Billboard" then
			loose("Fence", 5, 7, -5)
			loose("Barrels", 8, 11, 19)
		elseif n % 3 ~= 1 then
			loose("Toolbox", 6, -2, 36)
		end
	end
	if trade then
		tradeCamp(function(name, x, z, yaw, id)
			return add(name, x, z, yaw, true, id)
		end, slots)
	end
	heap(queue, slots)
	streets(queue, slots)
	industry(queue, slots)
	homes(queue, slots)
	corridors(queue, cfg.roads, rail)
	local opposite = {}
	if buildings then
		blocks.survey(cfg.roads, function(name, x, z, yaw, id)
			return add(name, x, z, yaw, true, id)
		end, function(name, x, z, yaw)
			table.insert(opposite, { name, x, z, yaw })
		end)
	end
	if interstate then
		folder:SetAttribute("InterstateLots", require(script.Parent.Interstate)(add, cfg.roads))
	end
	if bricks then
		folder:SetAttribute("BrickLots", require(script.Parent.BrickFronts)(add, cfg.roads))
	end
	for _, p in pending do
		add(p[1], p[2], p[3], p[4], true)
	end
	if cab then
		recoveryBays(slots, function(name, x, z, yaw, bay)
			return add(name, x, z, yaw, true, bay)
		end, function(name, x, z, yaw, siteKey)
			return add(name, x, z, yaw, true, siteKey)
		end)
	end
	for _, p in scraps do
		add(p[1], p[2], p[3], p[4], true)
	end
	for _, p in opposite do
		add(p[1], p[2], p[3], p[4], true)
	end
	folder:SetAttribute("Surveyed", accepted)
	local params = OverlapParams.new()
	params.RespectCanCollide = true
	params.MaxParts = 1
	-- Spawn tiles can finish before the crew economy starts. Drain those
	-- caches once, then attach new ones as exploration streams more tiles.
	local ready, kitchen, barter, waiting = nil, nil, nil, {}
	local function bindCache(model)
		if model.Name == "Table" then
			if barter then
				barter(model)
			end
			return
		end
		if model.Name == "Cookfire" or model.Name == "Stimpak" then
			if kitchen then
				kitchen(model)
			end
			return
		end
		model:SetAttribute("SurveyCache", true)
		local label = if model.Name == "Toolbox" then "Mechanic's tools" else "Freight salvage"
		ready(model, label, "Strip parts / 4 scrap", function(empty)
			model:SetAttribute("Stripped", empty)
		end)
	end
	local function connect(grant, meal, tradeCounter)
		if ready then
			return
		end
		ready, kitchen, barter = grant, meal, tradeCounter
		for _, model in waiting do
			if model.Parent then
				bindCache(model)
			end
		end
		table.clear(waiting)
	end
	local function register(model)
		if ready then
			bindCache(model)
		else
			table.insert(waiting, model)
		end
	end
	local deployed = {}
	local function build(e)
		if e.bay and deployed[e.bay] then
			return
		end
		local basis, depth = fit(ground, e)
		if not basis then
			return
		end
		local size = e.size
		local box = basis * F.new(0, size.Y * 0.53, 0)
		if #workspace:GetPartBoundsInBox(box, size * 0.84, params) > 0 then
			return
		end
		local jeep = e.name == "Jeep" and fleet and fleet:FindFirstChild("Jeep") and cab and basis.UpVector.Y > 0.97
		if jeep or e.name == "Buggy" or e.name == "Pickup" then
			if cab and basis.UpVector.Y > 0.97 then
				if e.bay then
					deployed[e.bay] = true
				end
				local body
				if jeep then
					body = fleet.Jeep:Clone()
					body.WorldPivot = F.new()
					body.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
					body:ScaleTo(scale.Jeep)
					-- Source front points along +Z. Its imported chassis faces -Z.
					e.yaw += 180
					body:PivotTo(basis * F.Angles(0, math.pi, 0))
					body.Parent = folder
				else
					body = ground.put(folder, e.name, e.x, e.z, e.yaw, scale[e.name], "solid")
				end
				if e.bay then
					body:SetAttribute("RecoveryDistrict", e.bay)
				end
				body:SetAttribute("FleetUpgrade", folder:GetAttribute("FleetUpgrade"))
				body:SetAttribute("RaceCircuit", folder:GetAttribute("RaceCircuit"))
				cab(body, ground, scale[e.name], e.yaw)
			end
			return
		end
		if e.bay then
			deployed[e.bay] = true
		end
		local model = e.source:Clone()
		model.Name = e.name
		model.WorldPivot = F.new()
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		model:ScaleTo(scale[e.name] or 1)
		local finish = streetFinish[e.name]
		if finish then
			local dust = math.floor(math.abs(e.x * 7 + e.z * 13)) % 17
			for _, panel in model:GetChildren() do
				if panel:IsA("MeshPart") then
					panel.Material = Enum.Material.CorrodedMetal
					panel.Reflectance = 0
					panel.Color = finish:Lerp(rgb(85, 62, 44), dust / 48)
				end
			end
		elseif solid[e.name] and e.name ~= "Steam" and e.name ~= "Passenger" and e.name ~= "Masonry" then
			local paint = { rgb(118, 76, 48), rgb(77, 84, 68), rgb(112, 95, 80), rgb(96, 65, 46) }
			local tint = paint[1 + math.floor(math.abs(e.x + e.z)) % #paint]
			for _, panel in model:GetChildren() do
				if panel.Size.Magnitude > 3 and panel.Transparency < 0.3 then
					panel.Color = panel.Color:Lerp(tint, if e.name == "Trailer" then 0.48 else 0.22)
				end
			end
		end
		if e.name == "Drum" or e.name == "Tin" or e.name == "Workbench" then
			local tint = if e.name == "Tin"
				then rgb(102, 103, 86)
				elseif e.name == "Workbench" then rgb(113, 53, 37)
				else rgb(144, 98, 45)
			for _, part in model:GetChildren() do
				part.Color = part.Color:Lerp(tint, 0.73)
				part.Reflectance = 0
				if part.Size.Magnitude > 2 then
					part.Material = Enum.Material.CorrodedMetal
				end
			end
		end
		if e.name == "Fence" then
			for i, plank in model:GetChildren() do
				plank.Material = Enum.Material.WoodPlanks
				plank.Color = if i % 2 == 0 then rgb(96, 69, 49) else rgb(123, 94, 67)
			end
		end
		if blocks.types[e.name] then
			local tint = if e.x % 5 < 2 then rgb(117, 86, 65) else rgb(102, 96, 82)
			for _, part in model:GetChildren() do
				part.CanCollide = part.Size.Magnitude >= 3 and e.name ~= "Shelving"
				part.CanQuery = part.CanCollide
				part.Reflectance = 0
				part.Color = part.Color:Lerp(tint, 0.23)
			end
		end
		if depth and not e.name:match("^BrickShop") then
			local f = floors[e.name]
			local foot = Instance.new("Part")
			foot.Name = "Footing"
			foot.Anchored = true
			foot.CanTouch = false
			foot.Material = Enum.Material.Concrete
			foot.Color = rgb(93, 83, 76)
			foot.Size = V(f[3], depth, f[4])
			foot.CFrame = F.new(f[1], -depth / 2 + 0.1, f[2])
			foot.Parent = model
		end
		if e.name == "PatchHut" or e.name == "TradeCamp" then
			-- Preserve the missing front wall. A solid hull would block entry.
			for _, part in model:GetChildren() do
				part.CanCollide = true
				part.CanQuery = true
				if part.Material == Enum.Material.CorrodedMetal then
					local p = part.Position
					part.Color = part.Color:Lerp(if p.X + p.Z > 0 then rgb(82, 95, 91) else rgb(143, 78, 50), 0.48)
				end
			end
		end
		if e.name == "Billboard" then
			sign(model, e.x, e.z, slots)
		end
		if solid[e.name] then
			local hull = Instance.new("Part")
			hull.Name = "Body"
			hull.Size = size * V(0.76, 0.54, 0.85)
			hull.CFrame = F.new(0, size.Y * 0.38, 0)
			hull.Transparency = 1
			hull.CastShadow = false
			hull.Anchored = true
			hull.CanTouch = false
			hull.Parent = model
		end
		if e.name == "Walkup" or e.name == "Warehouse" or e.name == "MartHall" then
			if e.bay then
				model:SetAttribute("FrontageId", e.bay)
			end
			if e.name == "MartHall" then
				local toe = basis * V(0, 0, 62)
				local hit = ground.sample(toe.X, toe.Z)
				if hit then
					local rise = basis.Y + 1.2 - hit.Y
					local ramp = Instance.new("Part")
					ramp.Name = "Market entrance"
					ramp.Anchored = true
					ramp.CanTouch = false
					ramp.Size = V(20, 0.6, math.sqrt(400 + rise * rise) + 0.3)
					ramp.Material = Enum.Material.Concrete
					ramp.CFrame = F.new(0, 1 - rise / 2, 52) * F.Angles(math.atan2(rise, 20), 0, 0) * F.new(0, -0.3, 0)
					ramp.Parent = model
				end
			end
			rooms.furnish(model, basis, lookup, register)
		end
		model:PivotTo(basis)
		model.Parent = folder
		if
			e.name == "Stop"
			and transit
			and e.source == transit:FindFirstChild("Stop")
			and transit:FindFirstChild("Stimpak")
		then
			-- Local seat surface rises from 1.86 to 2 studs toward the backrest.
			local kit = transit.Stimpak:Clone()
			kit.WorldPivot = F.new()
			kit:ScaleTo(0.073)
			local side = if math.floor(e.x + e.z) % 2 == 0 then 1 else -1
			local span = kit:GetAttribute("Span") * kit:GetScale()
			kit:PivotTo(
				basis
					* F.new(2.68 * side, 1.94, 2.56)
					* F.Angles(-0.12, side * 0.1, 0)
					* F.Angles(math.pi / 2, 0, 0)
					* F.new(0, -span.Y / 2, -span.Z / 2)
			)
			kit.Parent = model
			register(kit)
		end
		if e.bay == "barter" then
			register(model)
		end
		if e.name == "Cookfire" then
			local anchor = model:FindFirstChildWhichIsA("BasePart")
			local point = Instance.new("Attachment")
			point.Position = anchor.CFrame:PointToObjectSpace(basis * V(0, 1.6, 0))
			point.Parent = anchor
			local glow = Instance.new("PointLight")
			glow.Name = "Embers"
			glow.Color = rgb(255, 141, 56)
			glow.Range = 12
			glow.Brightness = 2
			glow.Parent = point
		end
		if
			(e.name == "Cookfire" or e.name == "Crates" or e.name == "Toolbox" or e.name == "Cargo")
			and e.x * e.x + e.z * e.z > 300 * 300
		then
			register(model)
		end
	end
	-- A floor can straddle four tiles. Defer its probes until the last
	-- tile arrives, without polling or rescheduling the rest of the batch.
	local visited = {}
	local function pendingTile(e)
		local f = floors[e.name]
		if not f then
			return nil
		end
		local axis = F.new(e.x, 0, e.z) * F.Angles(0, math.rad(e.yaw), 0)
		for i = -1, 1, 2 do
			for j = -1, 1, 2 do
				local p = axis * V(f[1] + i * f[3] * 0.5, 0, f[2] + j * f[4] * 0.5)
				local k = math.floor(p.X / 128) * 128 + math.floor(p.Z / 128)
				if not visited[k] then
					return k
				end
			end
		end
	end
	local function visit(cx, cz)
		local key = cx * 128 + cz
		visited[key] = true
		local entries = cells[key]
		if not entries then
			return
		end
		cells[key] = nil
		task.defer(function()
			for _, entry in entries do
				local waitFor = pendingTile(entry)
				if waitFor then
					cells[waitFor] = cells[waitFor] or {}
					table.insert(cells[waitFor], entry)
					continue
				end
				build(entry)
				if entry.size.Magnitude > 14 then
					task.wait()
				end
			end
		end)
	end
	local function protect(cx, cz, prior)
		if not footprints[cx * 128 + cz] then
			return prior
		end
		return function(x, z, r)
			if occupied(x, z, r) then
				return true
			end
			if prior then
				return prior(x, z, r)
			end
			return false
		end
	end
	return visit, protect, connect, marketLot, register
end
