local roadside = require(script.Parent.Roadside)
local mainline = require(script.Parent.Mainline)
local services = script.Parent.Parent
local Players = game:GetService("Players")
Players.CharacterAutoLoads = false
require(script.Parent.SkyRigs)(Players)
require(script.Parent.AdminFlight).install()
local terrain = require(services.world.TerrainBuilder)
local geology = require(services.world.WastelandNoise)
local ground = require(script.Parent.Ground)
local scenes = require(script.Parent.Scenes)
local cab = require(script.Parent.Cab)
local slots = require(script.Parent.Slots)(require(services.Bible))
local cfg = require(script.Parent.Plan)(slots)
local root = Instance.new("Folder")
root.Name = "Strawn"
root:SetAttribute("StormEye", Vector3.new(cfg.shaft.x, -28, cfg.shaft.z))
root:SetAttribute("Arrival", "Surveying the Boneyard")
root.Parent = workspace
terrain.ConfigureAtmosphereAndPalette()
local market = slots[8]
local marketX, marketZ = math.floor(market.x / 128), math.floor(market.z / 128)
-- Keep the player tile cache as the sole terrain writer. Build each compound
-- on first approach, after its entire footprint and apron have ground.
local compounds = {
	[2] = script.Parent.SanSaba,
	[3] = script.Parent.Wattz,
	[4] = script.Parent.Webb,
	[5] = script.Parent.Ordo,
	[6] = script.Parent.Phantom,
	[7] = script.Parent.Sinkhole,
	[8] = script.Parent.Comanches,
}
local plan = require(script.Parent.DistrictPlan)
local kit = require(script.Parent.DistrictKit)
local layouts =
	{ [2] = "Mission", [3] = "Wattz", [4] = "Webb", [5] = "Ordo", [6] = "Phantom", [7] = "Sinkhole", [8] = "Comanches" }
local surveys = {}
local highways = table.clone(cfg.roads)
local copper = require(script.Parent.CopperBreaks)
copper.paint(cfg.roads)
local mile = require(script.Parent.Mile47)
local starlite = require(script.Parent.PhantomBend)
local rescue = require(script.Parent.Rescue)
local crownApproach = require(script.Parent.CrownApproach)
local pullouts = { require(script.Parent.WestMail), require(script.Parent.BrineWorks), crownApproach }
-- Slot nine is the original road junction. Stream its landmarks
-- separately so an arrival never queues an entire mine at once.
table.insert(pullouts, require(script.Parent.MawGate))
table.insert(pullouts, require(script.Parent.MawMill))
table.insert(pullouts, require(script.Parent.LimeWorks))
table.insert(pullouts, require(script.Parent.BuzzardCut))
local deadweight = require(script.Parent.Deadweight)
table.insert(pullouts, deadweight)
for _, scene in require(script.Parent.MawCrossing) do
	table.insert(pullouts, scene)
end
for _, scene in require(script.Parent.Saddle) do
	table.insert(pullouts, scene)
end
for _, scene in require(script.Parent.Signs).routeFive(highways) do
	table.insert(pullouts, scene)
end
local wilderness = require(script.Parent.WildernessStops)
local fieldPins = {}
for _, stop in wilderness do
	table.insert(pullouts, stop)
	table.insert(fieldPins, { id = stop.id, name = stop.name, kind = stop.kind, x = stop.x, z = stop.z, find = stop.find })
end
local breaker = require(script.Parent.Breaker)
-- These are already streamed by their own builders. Publish destinations only.
local function salvagePin(id, name, point)
	table.insert(fieldPins, { id = id, name = name, kind = "wilderness", x = point.x, z = point.z })
end
salvagePin("last_pull", breaker.name, breaker)
salvagePin("deadweight", deadweight.name, deadweight)
salvagePin("mill_road", "Copper Breaks Mill", copper.approach)
local highway = require(script.Parent.Highway)
local ranch = require(script.Parent.Ranch)
local dryJack = require(script.Parent.DryJack)
local rewardOre, installJob
local survey = Instance.new("StringValue")
local runway = slots[4]
table.insert(cfg.roads, {
	ax = runway.x - 1345,
	az = runway.z - 130,
	bx = runway.x + 23,
	bz = runway.z - 130,
	halfWidth = 32,
	shoulder = 3,
	elevationA = 0,
	elevationB = 0,
})
local streets = require(script.Parent.CityBlocks)(game:GetService("ServerStorage").Salvage)
local occupied = {}
for index, name in layouts do
	local site = slots[index]
	local entries = plan(require(script.Parent[name .. "Blocks"]), site, cfg.roads)
	entries = streets.split(site, entries)
	surveys[index] = entries
	local areas = {}
	for _, e in entries do
		if e[1] == "hall" or e[1] == "tower" then
			local a = math.rad(e[1] == "hall" and (e[8] or 0) or 0)
			local w, d = e[5] / 2, (if e[1] == "hall" then e[6] else e[5]) / 2
			table.insert(areas, {
				site.x + e[3],
				site.z + e[4],
				math.abs(w * math.cos(a)) + math.abs(d * math.sin(a)) + 6,
				math.abs(w * math.sin(a)) + math.abs(d * math.cos(a)) + 6,
			})
		end
	end
	occupied[index] = areas
end
local spurs = require(script.Parent.Spurs)(slots, mainline)
local airliner = require(script.Parent.Airliner)
local outpost = require(script.Parent.Outpost)
local function reserved(x, z, radius)
	if outpost.reserved(x, z, radius) then return true end
	if
		math.abs(x + 5650) < 800 + radius
		and math.abs(z + 5140) < 730 + radius
		and geology.HaulClearance(x, z, radius)
	then
		return true
	end
	if streets.reserved(x, z, radius) then
		return true
	end
	for _, stop in pullouts do
		if stop.reserved(x, z, radius) then
			return true
		end
	end
	if
		airliner.reserved(x, z, radius)
		or starlite.reserved(x, z, radius)
		or rescue.reserved(x, z, radius)
		or breaker.reserved(x, z, radius)
		or highway.reserved(x, z, radius)
		or ranch.reserved(x, z, radius)
		or dryJack.reserved(x, z, radius)
		or mile.reserved(x, z, radius)
		or copper.reserved(x, z, radius)
	then
		return true
	end
	for _, branch in spurs do
		local pts = branch.points
		local offset = (x - pts[1][1]) / 16
		local i = math.clamp(math.floor(offset) + 1, 1, #pts - 1)
		local t = math.clamp(offset - i + 1, 0, 1)
		local px, pz = pts[i][1] + t * 16, pts[i][2] + t * (pts[i + 1][2] - pts[i][2])
		if (px - x) ^ 2 + (pz - z) ^ 2 < (14 + radius * 1.2) ^ 2 then
			return true
		end
	end
	-- Keep the arrival pad and actual stage footprints clear. A second result
	-- identifies the shoulder where only low, non-colliding clusters can grow.
	local field = slots[4]
	if x >= field.x - 1440 - radius and x <= field.x - 480 + radius and math.abs(z - field.z + 130) < 165 + radius then
		return true
	end
	for index, areas in occupied do
		local site = slots[index]
		local dx, dz = x - site.x, z - site.z
		if dx <= -580 - radius or dx >= (if index == 7 then 1330 else 580) + radius or math.abs(dz) >= 525 + radius then
			continue
		end
		for _, a in areas do
			if math.abs(x - a[1]) < a[3] + radius and math.abs(z - a[2]) < a[4] + radius then
				return true
			end
		end
		local r = radius + 6
		if dx * dx + dz * dz < (57 + r) ^ 2 then
			return true
		end
		-- Bounds include access aprons, overhead structures and all quest stops.
		if index == 2 then -- Mission courtyard and nave on the west bank
			if dx >= 136 - r and dx <= 540 + r and dz >= -477 - r and dz <= -108 + r then
				return true
			end
			if dx >= -154 - r and dx <= -23 + r and dz >= -42 - r and dz <= 147 + r then
				return true
			end
		elseif index == 3 then -- North conveyors and east dock
			if
				(dx >= -145 - r and dx <= 155 + r and dz >= -154 - r and dz <= -66 + r)
				or (dx >= 14 - r and dx <= 155 + r and dz >= -75 - r and dz <= 128 + r)
			then
				return true
			end
		elseif index == 4 then -- Hangar and rescue apron
			if math.abs(dx) <= 151 + r and dz >= -86 - r and dz <= 143 + r then
				return true
			end
		elseif index == 5 then -- Refinery pipe bridge, tanks and tar basin
			if
				(dx >= -200 - r and dx <= 153 + r and dz >= -216 - r and dz <= 145 + r)
				or (dx >= -122 - r and dx <= -54 + r and dz >= -262 - r and dz <= -216 + r)
				or (dx - 170) ^ 2 + (dz + 46) ^ 2 <= (94 + r) ^ 2
			then
				return true
			end
		elseif index == 6 then -- Ridge station north of the fork
			if math.abs(dx) <= 140 + r and dz >= -148 - r and dz <= 4 + r then
				return true
			end
		elseif index == 7 then -- Suspended club, stay anchors and west landing
			if
				(dx > 50 - r and dx < 1140 + r and math.abs(dz) < 177 + r)
				or (dx >= 130 - r and dx <= 222 + r and math.abs(dz) < 156 + r)
				or (dx >= 12 - r and dx <= 100 + r and math.abs(dz) <= 84 + r)
			then
				return true
			end
		elseif index == 8 and math.abs(dx) <= 240 + r and math.abs(dz) <= 215 + r then
			return true
		end
		if dx * dx + dz * dz <= (221 + r) ^ 2 then
			return false, index
		end
		return false
	end
	return false
end
task.defer(require(script.Parent.YardFinish), workspace.Boneyard)
local seatRail = require(script.Parent.RailBed)(workspace.Boneyard["Rail network"], ground, highways)
local transmission, powerReserved = require(script.Parent.Transmission)(root, ground, cfg, slots, reserved)
local wrecks, freightReserved = require(script.Parent.Wrecks)(root, ground, cfg, slots, powerReserved)
local dressSalvage, protectSalvage, connectSalvage, marketLot, registerCache = require(script.Parent.SalvageWorld)(root, ground, slots, cfg, mainline, freightReserved, cab)
local dressOutpost = outpost.connect(root, ground, registerCache)
local dressAirliner = airliner(root, ground, registerCache)
local function oilReserved(x, z, r)
	if marketLot and math.abs(x - marketLot.x) < marketLot.w + r and math.abs(z - marketLot.z) < marketLot.d + r then
		return true
	end
	return freightReserved(x, z, r)
end
local oilPatch = require(script.Parent.OilPatch)(root, ground, cfg, slots, oilReserved)
local built = {}
local writeChunk = terrain.NewChunkWriter(cfg)
local budget = os.clock()
local writes = 0
local function yieldIfNeeded()
	if writes >= 4 or os.clock() - budget >= 0.008 then
		task.wait()
		budget, writes = os.clock(), 0
	end
end
local function tile(x, z, distant)
	if x < -64 or x >= 64 or z < -64 or z >= 64 then
		return false
	end
	local key = (x + 64) * 128 + z
	-- A far tile holds only terrain. Dress it once when a crew approaches.
	if built[key] == 2 or (distant and built[key]) then
		return false
	end
	if not built[key] then
		writeChunk(x, z)
		writes += 1
		-- WriteVoxels may return before the collision surface can be queried.
		-- Wait only on fresh tiles where the first probe misses.
		local px, pz = x * 128 + 64, z * 128 + 64
		if not ground.sample(px, pz) then
			task.wait()
			budget, writes = os.clock(), 0
		end
		seatRail(x, z)
		built[key] = 1
	end
	if distant then
		yieldIfNeeded()
		return true
	end
	built[key] = 2
	dressAirliner(x, z)
	dressOutpost(x, z)
	dressSalvage(x, z)
	transmission(x, z)
	if (x ~= roadside.cx or z ~= roadside.cz) and (math.abs(x - marketX) > 1 or math.abs(z - marketZ) > 1) then
		wrecks(x, z)
		ground.dress(root, x, z, mainline, cfg.roads, protectSalvage(x, z, oilPatch(x, z)))
	end
	yieldIfNeeded()
	return true
end
local function around(x, z, r)
	local a, b = math.floor(x / 128), math.floor(z / 128)
	for i = -r, r do
		for j = -r, r do
			if math.max(math.abs(i), math.abs(j)) == r then
				tile(a + i, b + j)
			end
		end
	end
end
local function driveable(model)
	for _, p in model:GetChildren() do
		if p.Name == "Asphalt" and p:IsA("BasePart") then
			p:AddTag("CountyDeck")
		end
	end
end
local function finishMotel(model, g, base, w, d, h, offset)
	require(script.Parent.MotorCourt)(model, base, w, d, h, offset, g.checkpoint)
	require(script.Parent.Lodging)(model, g, base, w, d, h, offset)
end
-- Build each stop once, after all its ground exists. The queue is kept
-- separate from the county map and the nine compatibility keys.
local stream = require(script.Parent.StreamPass)
local stops = {}
local function stopAt(site, run, bounds)
	stream.stopAt(stops, site, run, bounds)
end
local function salvage(...)
	return rewardOre(...)
end
for _, stop in pullouts do
	stopAt(stop, function()
		stop.build(root, ground, salvage, survey)
	end, stop.bounds)
end
stopAt(mile, function()
	mile.build(root, ground, salvage)
	require(script.Parent.RelayTalus)(root, ground)
end, { -192, 168, -119, 0 })
stopAt(dryJack, function()
	dryJack.build(root, ground, salvage)
end)
local face = require(script.Parent.Signs).face
for _, site in { starlite, rescue, highway } do
	stopAt(site, function()
		site.build(root, ground, face)
	end)
end
stopAt(breaker, function()
	breaker.build(root, ground, salvage, face)
end)
stopAt(ranch, function()
	ranch.build(root, ground, salvage, require(script.Parent.RanchHouse), require(script.Parent.WindPump), face)
end)
copper.register(stops, root, ground, salvage)
streets.register(stops, root, ground)
-- Freight can arrive before any of the nearby homes stream in.
ground.streetReserved = streets.reserved
local dispatchers = require(script.Parent.DistrictTalk)
local pacts = require(script.Parent.Pacts)
local replicated = game:GetService("ReplicatedStorage")
local districtNames = {}
for _, faction in pacts.list do
	districtNames[faction.key] = faction.district
end
local function standing(key)
	local ledger = replicated:FindFirstChild("CampLedger")
	return pacts.standing(ledger and ledger:GetAttribute("allies") or 0, key), ledger and ledger:GetAttribute("districtOutcome")
end
local buildSlice = require(script.Parent.BuildSlice)
local function assemble(index)
	local source, site = compounds[index], slots[index]
	-- Add geometry incrementally. Only the completed district gets its jobs,
	-- map marker and ready attribute. TrackDeck also stays private until complete.
	local g, finish = buildSlice(ground, task.wait)
	local landmark = require(source)(root, g, site, surveys[index])
	kit(landmark, g, site, surveys[index], nil, finishMotel)
	if index == 3 then require(script.Parent.ServiceCounter).dock(landmark, site) end
	if index == 2 then outpost.sisters(landmark, g, site) end
	if index == 4 then
		require(script.Parent.FieldSignal)(landmark, g, site)
	elseif index == 5 then
		require(script.Parent.ReceivingWalls)(landmark, g, site)
	elseif index == 7 then
		require(script.Parent.Valet)(landmark, g, site)
	end
	if index == 8 then
		driveable(root.TrackDeck)
	end
	if index == 5 then
		require(script.Parent.OrdoSentries)(landmark, g, site)
	end
	finish()
	local body = require(script.Parent.BodyRig)
	for _, resident in landmark:GetDescendants() do
		if resident:IsA("Model") and resident:HasTag("DistrictStaff") then
			body.standing(resident, resident:GetPivot())
		end
	end
	require(script.Parent.Frontier).contact(landmark, site, ground, require(script.Parent.Talk))
	installJob(landmark, site, survey)
	dispatchers(root, landmark, site.key, standing)
	landmark:SetAttribute("District", site.key)
end
local districts = require(script.Parent.MovingCrew)(slots, tile, task.defer, assemble, stops)
local home, oil = slots[1], slots[5]
-- The pad straddles the tile west of the origin. Finish its apron first.
around(home.x, home.z, 0)
around(home.x, home.z, 1)
local V = Vector3.new
local function at(site, x, z)
	return (ground.required(site.x + x, site.z + z))
end
local spawnPoint = Instance.new("SpawnLocation")
spawnPoint.Anchored = true
spawnPoint.Neutral = true
spawnPoint.Size = Vector3.new(8, 1, 8)
spawnPoint.Position = at(home, -19, 78) + V(0, 0.3, 0)
spawnPoint.Transparency = 1
spawnPoint.Duration = 0
spawnPoint.Parent = root
local crewSpawn = require(script.Parent.CrewSpawn)
local rescueEvent = Instance.new("RemoteEvent")
rescueEvent.Name = "CrewRescue"
local crewRescue = require(script.Parent.CrewRescue)(Players, root, rescueEvent, require(script.Parent.RescueSite))
rescueEvent.Parent = replicated
local spawning = {}
local function startCharacter(player)
	if spawning[player] or player.Parent ~= Players then return end
	spawning[player] = true
	crewSpawn(player, Players, crewRescue)
end
Players.PlayerRemoving:Connect(function(player) spawning[player] = nil end)
Players.PlayerAdded:Connect(startCharacter)
for _, player in Players:GetPlayers() do
	task.spawn(startCharacter, player)
end
-- One terrain writer, with players free to walk during the remaining rings.
local completed = 9
local function progress()
	root:SetAttribute("Arrival", string.format("Preparing yards  /  %d of 99 tiles", completed))
end
progress()
for r = 2, 4 do
	around(home.x, home.z, r)
	completed += 8 * r
	progress()
end
for _, site in { oil, market } do
	around(site.x, site.z, 0)
	around(site.x, site.z, 1)
	completed += 9
	progress()
end
tile(roadside.cx, roadside.cz)
root:SetAttribute("Arrival", "Opening the county roads")
driveable(require(script.Parent.Flyover).build(root, ground, market))
require(script.Parent.CrackingUnit).build(root, ground, oil)
local signPlan = table.clone(cfg)
signPlan.roads = highways
require(script.Parent.Signs).install(root, ground, slots, signPlan, tile)
for _, entry in { { home, scenes.home }, { oil, scenes.oil } } do
	local site, items = entry[1], entry[2]
	local zone = Instance.new("Folder")
	zone.Name = site.key
	zone.Parent = root
	if site == home then
		local stock = game.ServerStorage:FindFirstChild("MonacoStock")
		if stock then
			local car = stock["Apocalyptic Monaco"]:Clone()
			local pos, normal = ground.required(site.x - 41, site.z + 123)
			local yaw = 171
			local forward = CFrame.Angles(0, math.rad(yaw), 0).LookVector
			car.WorldPivot = CFrame.new()
			car.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
			car:PivotTo(CFrame.fromMatrix(pos, forward:Cross(normal).Unit, normal))
			car.Parent = zone
			cab(car, ground, 1, yaw)
		end
	end
	for _, item in items do
		local prop = ground.put(zone, item[1], site.x + item[2], site.z + item[3], item[4], item[5], item[6])
		if item[1] == "Buggy" or item[1] == "Pickup" then
			cab(prop, ground, item[5], item[4])
		end
	end
end
require(script.Parent.FieldEdges)(root, ground)
root:SetAttribute("Arrival", "Calling the yard crew")
require(script.Parent.GarageMap)(workspace.Boneyard.Maintenance, slots, cfg.roads)
require(script.Parent.TripoActors)(root, ground, slots)
require(script.Parent.RoadCrew)(root, ground, home)
local dispatch = require(script.Parent.RailDispatch)
local function travel(site, to)
	local terminal = ground.put(
		root,
		"Pump",
		site.x + (if site == home then -26 else 6),
		site.z + (if site == home then 73 else 9),
		0,
		2.5,
		"upright"
	)
	local post = terminal:FindFirstChildWhichIsA("BasePart")
	local from = post.Position
	local ticket = Instance.new("ProximityPrompt")
	ticket.ObjectText = "Rail dispatch"
	ticket.ActionText = "Ride to " .. to.name
	ticket.HoldDuration = 0.45
	ticket.MaxActivationDistance = 6
	ticket.Parent = post
	ticket.Triggered:Connect(function(player)
		local arrival = (if to == home then at(home, -19, 78) else at(to, 0, 12)) + V(0, 4, 0)
		dispatch(player, from, arrival)
	end)
end
travel(home, oil)
travel(oil, home)
-- Send a compact survey once. Map markers never depend on streamed instances.
survey.Name = "CountySurvey"
local rails = {}
for x = -8192, 8192, 256 do
	table.insert(rails, { x, mainline(x) })
end
local roadsidePins = {}
for _, stop in pullouts do
	if stop ~= crownApproach and stop.kind ~= "wilderness" and stop.kind ~= "scenery" then
		table.insert(roadsidePins, { name = stop.name, x = stop.x, z = stop.z })
	end
end
survey.Value = game:GetService("HttpService"):JSONEncode({
	pullouts = roadsidePins,
	wilderness = fieldPins,
	districts = slots,
	districtNames = districtNames,
	roads = highways,
	rails = rails,
	spurs = spurs,
	starlite = { name = "Starlite", x = starlite.x, z = starlite.z },
	highway = { name = highway.name, x = highway.x, z = highway.z },
	ranch = { name = ranch.name, x = ranch.x, z = ranch.z },
	dryJack = { name = dryJack.name, x = dryJack.x, z = dryJack.z },
	exchange = { name = roadside.name, x = roadside.x, z = roadside.z },
})
survey.Parent = game:GetService("ReplicatedStorage")
local joinLoop, ore, job, kitchen, barter = require(script.Parent.Loop)(root, ground, slots, require(script.Parent.Commerce), highways, survey, require(script.Parent.Founders), require(script.Parent.ServiceCounter), require(script.Parent.YardGates))
rewardOre, installJob = ore, job
connectSalvage(ore, kitchen, barter)
local function syncObjective()
	survey:SetAttribute("GovernorStage", root:GetAttribute("GovernorStage"))
end
root:GetAttributeChangedSignal("GovernorStage"):Connect(syncObjective)
syncObjective()
root:SetAttribute("Arrival", "Boarding at Strawn")
root:SetAttribute("Ready", true)
local joined = {}
Players.PlayerRemoving:Connect(function(player)
	joined[player] = nil
end)
local function join(player)
	if joined[player] or not player.Parent then
		return
	end
	joined[player] = true
	joinLoop(player)
end
task.spawn(require(script.Parent.Workshop), root, ground, home)
Players.PlayerAdded:Connect(join)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end
while true do
	local centers = stream.focus(Players:GetPlayers())
	local pending = stream.step(centers, tile, districts)
	task.wait(if pending then 0.03 else 0.2)
end
