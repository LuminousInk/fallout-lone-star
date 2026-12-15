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
				(math.abs(dx) <= 131 + r and dz >= -100 - r and dz <= 145 + r)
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
		elseif index == 8 and math.abs(dx) <= 225 + r and math.abs(dz) <= 156 + r then
			return true
		end
		if dx * dx + dz * dz <= (221 + r) ^ 2 then
			return false, index
		end
		return false
	end
	return false
end
local built = {}
local budget = os.clock()
local function tile(x, z)
	if x < -64 or x >= 64 or z < -64 or z >= 64 then
		return
	end
	local key = (x + 64) * 128 + z
	if built[key] then
		return
	end

	local c = table.clone(cfg)
	c.minChunkX, c.maxChunkX, c.minChunkZ, c.maxChunkZ = x, x, z, z
	terrain.BuildRegion(c)
	built[key] = true
	if (x ~= roadside.cx or z ~= roadside.cz) and (math.abs(x - marketX) > 1 or math.abs(z - marketZ) > 1) then
		ground.dress(root, x, z, mainline, cfg.roads, reserved)
	end
	if os.clock() - budget >= 0.01 then
		task.wait()
		budget = os.clock()
	end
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
local placed = {}
local function buildNear(x, z)
	for index, source in compounds do
		local site = slots[index]
		if not placed[index] and math.abs(x - site.x) < 825 and math.abs(z - site.z) < 780 then
			local east = if index == 7 then 1360 else 570
			local north = if index == 7 then 556 else 510
			for cx = math.floor((site.x - 570) / 128), math.floor((site.x + east) / 128) do
				for cz = math.floor((site.z - north) / 128), math.floor((site.z + 510) / 128) do
					tile(cx, cz)
				end
			end
			local landmark = require(source)(root, ground, site, surveys[index])
			kit(landmark, ground, site, surveys[index], task.wait)
			landmark:SetAttribute("District", site.key)
			placed[index] = true
			task.wait()
		end
	end
end
tile(roadside.cx, roadside.cz)
local home, oil = slots[1], slots[5]
for _, site in { home, oil, market } do
	for r = 0, if site == home then 3 else 1 do
		around(site.x, site.z, r)
	end
end
require(script.Parent.Flyover).build(root, ground, market)
require(script.Parent.CrackingUnit).build(root, ground, oil)
local signPlan = table.clone(cfg)
signPlan.roads = highways
require(script.Parent.Signs).install(root, ground, slots, signPlan)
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
	ticket.Parent = post
	ticket.Triggered:Connect(function(player)
		local char = player.Character
		if
			not char
			or char:FindFirstChildOfClass("Humanoid") and char:FindFirstChildOfClass("Humanoid").Sit
			or (char:GetPivot().Position - from).Magnitude > 14
		then
			return
		end
		local arrival = (if to == home then at(home, -19, 78) else at(to, 0, 12)) + V(0, 4, 0)
		player:RequestStreamAroundAsync(arrival, 5)
		if player.Character == char then
			char:PivotTo(CFrame.new(arrival))
		end
	end)
end
travel(home, oil)
travel(oil, home)
-- Send a compact survey once. Map markers never depend on streamed instances.
local survey = Instance.new("StringValue")
survey.Name = "CountySurvey"
local rails = {}
for x = -8192, 8192, 256 do
	table.insert(rails, { x, mainline(x) })
end
survey.Value = game:GetService("HttpService"):JSONEncode({
	districts = slots,
	roads = highways,
	rails = rails,
	spurs = spurs,
	exchange = { name = roadside.name, x = roadside.x, z = roadside.z },
})
survey.Parent = game:GetService("ReplicatedStorage")
local joinLoop = require(script.Parent.Loop)(root, ground, slots)
local function syncObjective()
	survey:SetAttribute("GovernorStage", root:GetAttribute("GovernorStage"))
end
root:GetAttributeChangedSignal("GovernorStage"):Connect(syncObjective)
syncObjective()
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
	player.CharacterAdded:Connect(function(char)
		char:WaitForChild("Humanoid").Died:Once(function()
			task.wait(Players.RespawnTime)
			if player.Parent then
				player:LoadCharacterAsync()
			end
		end)
	end)
	if player.Parent then
		player:LoadCharacterAsync()
	end
end
Players.PlayerAdded:Connect(join)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end
-- Generate near ground before distant scenery. Only one writer owns the tile cache.
while true do
	for r = 0, 5 do
		for _, player in Players:GetPlayers() do
			local char = player.Character
			if char then
				local p = char:GetPivot().Position
				around(p.X, p.Z, r)
				if r == 2 then
					buildNear(p.X, p.Z)
				end
			end
		end
	end
	task.wait(0.4)
end
