local roadside = require(script.Parent.Roadside)
local mainline = require(script.Parent.Mainline)
local services = script.Parent.Parent
local Players = game:GetService("Players")
Players.CharacterAutoLoads = false
local terrain = require(services.world.TerrainBuilder)
local ground = require(script.Parent.Ground)
local scenes = require(script.Parent.Scenes)
local cab = require(script.Parent.Cab)
local slots = require(script.Parent.Slots)(require(services.Bible))
local cfg = require(script.Parent.Plan)(slots)
local root = Instance.new("Folder")
root.Name = "Strawn"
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
local breaker = require(script.Parent.Breaker)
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
local occupied = {}
for index, name in layouts do
	local site = slots[index]
	local entries = plan(require(script.Parent[name .. "Blocks"]), site, cfg.roads)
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
local function reserved(x, z, radius)
	for _, stop in pullouts do
		if stop.reserved(x, z, radius) then
			return true
		end
	end
	if
		starlite.reserved(x, z, radius)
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
local seatRail = require(script.Parent.RailBed)(workspace.Boneyard["Rail network"], ground)
local oilPatch = require(script.Parent.OilPatch)(root, ground, cfg, slots, reserved)
local wrecks = require(script.Parent.Wrecks)(root, ground, cfg, slots, reserved)
local built = {}
local budget = os.clock()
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
		local c = table.clone(cfg)
		c.minChunkX, c.maxChunkX, c.minChunkZ, c.maxChunkZ = x, x, z, z
		terrain.BuildRegion(c)
		-- WriteVoxels may return before the collision surface can be queried.
		-- Wait only on fresh tiles where the first probe misses.
		local px, pz = x * 128 + 64, z * 128 + 64
		if not ground.sample(px, pz) then
			task.wait()
		end
		seatRail(x, z)
		built[key] = 1
	end
	if distant then
		if os.clock() - budget >= 0.01 then
			task.wait()
			budget = os.clock()
		end
		return true
	end
	built[key] = 2
	if (x ~= roadside.cx or z ~= roadside.cz) and (math.abs(x - marketX) > 1 or math.abs(z - marketZ) > 1) then
		wrecks(x, z)
		ground.dress(root, x, z, mainline, cfg.roads, oilPatch(x, z))
	end
	if os.clock() - budget >= 0.01 then
		task.wait()
		budget = os.clock()
	end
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
-- Fill the skyline a few chunks per pass. Interleave all four edges so one
-- side never waits on a complete perimeter. Near terrain always runs first.
local function skyline(x, z, limit)
	local a, b = math.floor(x / 128), math.floor(z / 128)
	for r = 6, 8 do
		for j = -r, r - 1 do
			if tile(a + j, b - r, true) then
				limit -= 1
			end
			if tile(a + r, b + j, true) then
				limit -= 1
			end
			if tile(a - j, b + r, true) then
				limit -= 1
			end
			if tile(a - r, b - j, true) then
				limit -= 1
			end
			if limit <= 0 then
				return true
			end
		end
	end
	return false
end
local function driveable(model)
	for _, p in model:GetChildren() do
		if p.Name == "Asphalt" and p:IsA("BasePart") then
			p:AddTag("CountyDeck")
		end
	end
end
local function finishMotel(model, g, base, w, d, h, offset)
	require(script.Parent.MotorCourt)(model, base, w, d, h, offset)
	require(script.Parent.Lodging)(model, g, base, w, d, h, offset)
end
local starliteBuilt = false
local rescueBuilt = false
local visited = {}
local breakerBuilt = false
local highwayBuilt = false
local ranchBuilt = false
local dryBuilt = false
local stopBuilt = false
local function buildNear(x, z)
	for _, stop in pullouts do
		if not visited[stop] and math.abs(x - stop.x) < 700 and math.abs(z - stop.z) < 700 then
			visited[stop] = true
			tile(math.floor(stop.x / 128), math.floor(stop.z / 128))
			stop.build(root, ground, rewardOre)
		end
	end
	if not stopBuilt and math.abs(x - mile.x) < 700 and math.abs(z - mile.z) < 700 then
		stopBuilt = true
		tile(math.floor(mile.x / 128), math.floor(mile.z / 128))
		mile.build(root, ground, rewardOre)
		for cx = 25, 27 do
			tile(cx, 1)
		end
		require(script.Parent.RelayTalus)(root, ground)
	end
	if not dryBuilt and math.abs(x - dryJack.x) < 700 and math.abs(z - dryJack.z) < 700 then
		dryBuilt = true
		tile(math.floor(dryJack.x / 128), math.floor(dryJack.z / 128))
		dryJack.build(root, ground, rewardOre)
	end
	if not starliteBuilt and math.abs(x - starlite.x) < 700 and math.abs(z - starlite.z) < 700 then
		starliteBuilt = true
		tile(math.floor(starlite.x / 128), math.floor(starlite.z / 128))
		starlite.build(root, ground, require(script.Parent.Signs).face)
	end
	if not rescueBuilt and math.abs(x - rescue.x) < 700 and math.abs(z - rescue.z) < 700 then
		rescueBuilt = true
		tile(math.floor(rescue.x / 128), math.floor(rescue.z / 128))
		rescue.build(root, ground, require(script.Parent.Signs).face)
	end
	if not breakerBuilt and math.abs(x - breaker.x) < 700 and math.abs(z - breaker.z) < 700 then
		breakerBuilt = true
		tile(math.floor(breaker.x / 128), math.floor(breaker.z / 128))
		breaker.build(root, ground, rewardOre, require(script.Parent.Signs).face)
	end
	if not highwayBuilt and math.abs(x - highway.x) < 700 and math.abs(z - highway.z) < 700 then
		highwayBuilt = true
		tile(math.floor(highway.x / 128), math.floor(highway.z / 128))
		highway.build(root, ground, require(script.Parent.Signs).face)
	end
	if not ranchBuilt and math.abs(x - ranch.x) < 700 and math.abs(z - ranch.z) < 700 then
		ranchBuilt = true
		tile(math.floor(ranch.x / 128), math.floor(ranch.z / 128))
		ranch.build(
			root,
			ground,
			rewardOre,
			require(script.Parent.RanchHouse),
			require(script.Parent.WindPump),
			require(script.Parent.Signs).face
		)
	end
	copper.visit(root, ground, tile, x, z, rewardOre)
end
local function assemble(index)
	local source, site = compounds[index], slots[index]
	local landmark = require(source)(root, ground, site, surveys[index])
	kit(landmark, ground, site, surveys[index], task.wait, finishMotel)
	if index == 4 then
		require(script.Parent.FieldSignal)(landmark, ground, site)
	elseif index == 5 then
		require(script.Parent.ReceivingWalls)(landmark, ground, site)
	elseif index == 7 then
		require(script.Parent.Valet)(landmark, ground, site)
	end
	if index == 8 then
		driveable(root.TrackDeck)
	end
	if index == 5 then
		require(script.Parent.OrdoSentries)(landmark, ground, site)
	end
	installJob(landmark, site, survey)
	landmark:SetAttribute("District", site.key)
end
local districts = require(script.Parent.MovingCrew)(slots, tile, task.defer, assemble)
tile(roadside.cx, roadside.cz)
local home, oil = slots[1], slots[5]
for _, site in { home, oil, market } do
	for r = 0, if site == home then 3 else 1 do
		around(site.x, site.z, r)
	end
end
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
	for _, item in items do
		local prop = ground.put(zone, item[1], site.x + item[2], site.z + item[3], item[4], item[5], item[6])
		if item[1] == "Buggy" or item[1] == "Pickup" then
			cab(prop, ground, item[5], item[4])
		end
	end
end
require(script.Parent.FieldEdges)(root, ground)
require(script.Parent.TripoActors)(root, ground, slots)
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
	if stop ~= crownApproach then
		table.insert(roadsidePins, { name = stop.name, x = stop.x, z = stop.z })
	end
end
survey.Value = game:GetService("HttpService"):JSONEncode({
	pullouts = roadsidePins,
	districts = slots,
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
local joinLoop, ore, job = require(script.Parent.Loop)(root, ground, slots)
rewardOre, installJob = ore, job
local function syncObjective()
	survey:SetAttribute("GovernorStage", root:GetAttribute("GovernorStage"))
end
root:GetAttributeChangedSignal("GovernorStage"):Connect(syncObjective)
syncObjective()
root:SetAttribute("Ready", true)
local crewSpawn = require(script.Parent.CrewSpawn)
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
	if player.Parent == Players then
		crewSpawn(player, Players)
	end
end
Players.PlayerAdded:Connect(join)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end
-- Generate near ground before distant scenery. Only one writer owns the tile cache.
while true do
	-- Hold ring centers fixed across yields. A moving driver could otherwise
	-- change tiles mid-pass and leave an unbuilt strip between adjacent rings.
	local centers = {}
	for _, player in Players:GetPlayers() do
		local char = player.Character
		if char then
			table.insert(centers, char:GetPivot().Position)
		end
	end
	for r = 0, 5 do
		for _, p in centers do
			around(p.X, p.Z, r)
		end
	end
	-- Finish near coverage for every crew member before constructing a district.
	for _, p in centers do
		buildNear(p.X, p.Z)
	end
	if districts(centers) then
		-- Re-sample every driver before the next batch, skipping skyline work.
		task.wait()
		continue
	end
	local crew = Players:GetPlayers()
	local pending = false
	for _, player in crew do
		if player.Character then
			local pos = player.Character:GetPivot().Position
			pending = skyline(pos.X, pos.Z, math.ceil(12 / #crew)) or pending
		end
	end
	task.wait(if pending then 0.08 else 0.4)
end
