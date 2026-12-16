-- Trace the assembled I-20 race and the terrain return lane.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local env = table.clone(rb)
env.task = require("@lune/task")
local function load(path)
	return luau.load(fs.readFile(path), { environment = env })()
end
local slots = require("../fresh/Slots")(load("src/shared/WorldBibleCatalog.luau"))
local cfg = require("../fresh/Plan")(slots)
local site = slots[8]
local noise = require("../strawn-world/WastelandNoise")
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local V, F = rb.Vector3.new, rb.CFrame.new
local function sample(x, z)
	return V(x, noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height, z)
end
local street, crew = {}, {}
local walls = {}
local crewGround = require("./helpers/job-ground")(bank, sample)
local function put(parent, key, x, z, yaw, scale, mode)
	if parent and parent.Name == "Loop crew" then
		return crewGround.put(parent, key, x, z, yaw, scale, mode)
	end
	local item = { name = key, size = bank[key]:GetAttribute("Span") * scale }
	function item:PivotTo(cf)
		self.cf = cf * F(0, self.size.Y / 2, 0)
	end
	item:PivotTo(F(sample(x, z)) * rb.CFrame.Angles(0, math.rad(yaw), 0))
	if key == "Scrapper" then
		table.insert(crew, item)
	elseif key == "StreetSignal" or key == "StreetBarrel" then
		item.mesh = bank[key]:FindFirstChildWhichIsA("BasePart"):Clone()
		function item:FindFirstChildWhichIsA()
			return self.mesh
		end
		table.insert(street, item)
	end
	if mode == "solid" or mode == "building" then
		table.insert(walls, item)
	end
	return item
end
local g = { required = sample, put = put }
local root = rb.Instance.new("Folder")
local entries = require("../fresh/DistrictPlan")(load("fresh/ComanchesBlocks.luau"), site, cfg.roads)
local update, removed, marketUpdate, planUpdate
rb.implementMethod("Folder", "GetAttributeChangedSignal", function(folder, key)
	if folder.Name == "Last Exit Market" and (key == "Stage" or key == "LoopPlan") then
		return {
			Connect = function(_, fn)
				if key == "Stage" then
					marketUpdate = fn
				else
					planUpdate = fn
				end
				return {
					Disconnect = function()
						if key == "Stage" then
							marketUpdate = nil
						else
							planUpdate = nil
						end
					end,
				}
			end,
		}
	end
	assert(key == "LastExitBest", "clock watches wrong attribute")
	return {
		Connect = function(_, fn)
			update = fn
			return {
				Disconnect = function()
					update = nil
				end,
			}
		end,
	}
end)
rb.implementMethod("Model", "GetPropertyChangedSignal", function(_, key)
	assert(key == "Parent", "bad cleanup")
	return {
		Once = function(_, fn)
			removed = fn
		end,
	}
end)
-- Include the independently streamed housing in both road and foot checks.
local city = load("fresh/CityBlocks.luau")(bank)
local core = city.split(site, entries)
local cells = {}
city.register(cells, root, g)
for _, cell in cells do
	cell.run()
end
local homes = 0
for _, item in walls do
	if item.name == "Tenement" then
		homes += 1
	end
end
assert(homes == 60, "missing Comanche housing")
local marketPrompts = {}
-- Include the market stalls, rusted wreck and fencing when parking.
local market = load("fresh/Market.luau")
market.install(
	root,
	{
		put = function(parent, id, ...)
			if id == "Sign" then
				return bank.Sign:Clone()
			end
			if id ~= "Scrapper" then
				return put(parent, id, ...)
			end
		end,
	},
	site,
	function(_, name, _, fire)
		marketPrompts[name] = fire
		return {}
	end,
	function(amount)
		assert(amount == 2, "wrong relay reward")
	end
)
local model = load("fresh/Comanches.luau")(root, g, site, core)
local roof = model["Shop roof"]
local mounted = 0
for _, item in walls do
	local foot = item.cf * V(0, -item.size.Y / 2, 0)
	local q = roof.CFrame:PointToObjectSpace(foot)
	if math.abs(q.Y - roof.Size.Y / 2) < 0.01 and math.abs(q.X) <= 33.5 and math.abs(q.Z) <= 23 then
		mounted += 1
	end
end
assert(mounted == 8, "dispatch props separated from shop roof")
load("fresh/DistrictKit.luau")(model, g, site, core)
local function checkClocks(text, district)
	local count = 0
	for _, panel in (district or model):GetChildren() do
		if panel.Name == "Lap clock" then
			count += 1
			assert(panel.Paint.Lettering.Text:find(text, 1, true), "lap display is stale")
		end
	end
	assert(count == 2, "missing lap boards")
end
checkClocks("OPEN")
local crown = model["Tin Crown"].Paint.Lettering
assert(crown.Text:find("RAWLS   /   24.0 SEC", 1, true), "missing club record")
local trial = model["Trial rules"].Paint.Lettering
assert(trial.Text:find("BEAT RAWLS   24.0 SEC", 1, true), "initial target")
local bridge = load("fresh/Flyover.luau").build(root, g, site)
local roads = {}
local bayDecks = 0
for _, part in root:GetDescendants() do
	if part:IsA("BasePart") and part.CanCollide then
		if part:HasTag("CountyDeck") then
			assert(part.Name == "Apron" or part.Name == "Plinth", "unexpected tagged surface")
			bayDecks += 1
		end
		local road = part.Name == "Asphalt" and (part.Parent == bridge or part.Parent == root.TrackDeck)
		table.insert(if road then roads else walls, {
			name = part.Name,
			cf = part.CFrame,
			size = part.Size,
			deck = part:HasTag("CountyDeck"),
		})
	end
end
assert(bayDecks == 4, "both garage floors and approaches must support cab wheels")
do
	local obstacles = table.clone(walls)
	table.move(roads, 1, #roads, #obstacles + 1, obstacles)
	require("./helpers/bypass-site")(1, slots, obstacles)
end
local sectors = {}
local function key(x, z)
	return math.floor(x / 48) * 2048 + math.floor(z / 48)
end
for _, wall in walls do
	local center = wall.cf.Position
	local radius = wall.size.Magnitude / 2 + 10
	for x = center.X - radius, center.X + radius + 48, 48 do
		for z = center.Z - radius, center.Z + radius + 48, 48 do
			local k = key(x, z)
			sectors[k] = sectors[k] or {}
			table.insert(sectors[k], wall)
		end
	end
end
local function paving(xx, zz, y, driving)
	for _, w in sectors[key(xx, zz)] or {} do
		if driving and not w.deck then
			continue
		end
		if w.name ~= "Plinth" and w.name ~= "Apron" then
			continue
		end
		local n = w.cf.UpVector
		local h = (n:Dot(w.cf.Position - V(xx, 0, zz)) + w.size.Y / 2) / n.Y
		local localPoint = w.cf:PointToObjectSpace(V(xx, h, zz))
		if math.abs(localPoint.X) <= w.size.X / 2 and math.abs(localPoint.Z) <= w.size.Z / 2 then
			y = math.max(h, y)
		end
	end
	return y
end
local function surface(x, z)
	local y = sample(x, z).Y
	local best = -math.huge
	for _, r in roads do
		local n = r.cf.UpVector
		local h = (n:Dot(r.cf.Position - V(x, 0, z)) + r.size.Y / 2) / n.Y
		local p = r.cf:PointToObjectSpace(V(x, h, z))
		if math.abs(p.X) <= r.size.X / 2 and math.abs(p.Z) <= r.size.Z / 2 then
			best = math.max(best, h)
		end
	end
	return math.max(y, best), best >= y
end
local track = root.TrackDeck:GetChildren()
assert(#track == 20, "expected 18 curve chords and two straight links")
local lightParts = { ["Lamp shoe"] = true, ["Light standard"] = true, ["Buckled mast"] = true,
	["Swan neck"] = true, ["Lamp hood"] = true, ["Clouded lens"] = true }
local standards = 0
for _, item in model:GetChildren() do
	if lightParts[item.Name] then
		assert(not item.CanCollide and not item.CanTouch and not item.CanQuery)
		if item.Name == "Light standard" then
			standards += 1
		end
		for _, road in track do
			local localFrame = road.CFrame:ToObjectSpace(item.CFrame)
			local half = item.Size / 2
			local extent = localFrame.RightVector:Abs() * half.X + localFrame.UpVector:Abs() * half.Y
				+ localFrame.LookVector:Abs() * half.Z
			assert(math.abs(localFrame.X) - extent.X >= 13 or localFrame.Y - extent.Y > 14
				or math.abs(localFrame.Z) - extent.Z > road.Size.Z / 2, "lamp intrudes into driving lane")
		end
	end
end
assert(standards == 4, "missing interchange lights")
local spans = {}
for _, part in track do
	assert(
		part.Name == "Asphalt" and part.Material == rb.Enum.Material.Asphalt and part.CanCollide,
		"invalid ramp deck"
	)
	assert(part.Size.X == 32, "ramp deck width")
	local cf = part.CFrame * F(0, part.Size.Y / 2, 0)
	for _, side in { -1, 1 } do
		local p = cf * V(15.2 * side, 1, 0)
		local found = false
		for _, w in sectors[key(p.X, p.Z)] or {} do
			if w.name == "Barrier" and (w.cf.Position - p).Magnitude < 0.01 then
				found = true
				break
			end
		end
		assert(found, "barrier does not follow the widened deck")
	end
	local x, z = cf.X - site.x - 154, site.z + 132 - cf.Z
	if x > 0 then
		local i = math.ceil(math.deg(math.atan2(x, z)) / 10)
		local a = math.rad(i * 10 - 5)
		assert(math.abs(x - 60 * math.cos(math.rad(5)) * math.sin(a)) < 0.01, "curve chord X")
		assert(math.abs(z - 60 * math.cos(math.rad(5)) * math.cos(a)) < 0.01, "curve chord Z")
		assert(not spans[i], "repeated curve chord")
		spans[i] = true
	end
end
for i = 1, 18 do
	assert(spans[i], "missing curve chord " .. i)
end
for _, degrees in { 0, 40, 90, 140, 180 } do
	local a = math.rad(degrees)
	local x, z = site.x + 154 + 60 * math.sin(a), site.z + 132 - 60 * math.cos(a)
	local deckY, covered = surface(x, z)
	assert(covered, "pier joint has no asphalt")
	local pier
	for _, w in sectors[key(x, z)] or {} do
		if w.name == "Fluted pier" and math.abs(w.cf.X - x) < 0.01 and math.abs(w.cf.Z - z) < 0.01 then
			pier = w
			break
		end
	end
	assert(pier, "missing curve pier at " .. degrees)
	assert(pier.cf.Y - pier.size.Y / 2 < sample(x, z).Y, "pier does not reach terrain")
	assert(math.abs(deckY - (pier.cf.Y + pier.size.Y / 2) - 3) < 0.1, "pier does not meet the deck edge")
end
local hits = {}
local function clearance(p, top)
	for _, w in sectors[key(p.X, p.Z)] or {} do
		if (w.cf.Position - p).Magnitude > w.size.Magnitude / 2 + 10 then
			continue
		end
		for h = 1, top or 9, if top then 0.5 else 2 do
			local d = w.cf:PointToObjectSpace(p + V(0, h, 0))
			if math.abs(d.X) <= w.size.X / 2 and math.abs(d.Z) <= w.size.Z / 2 and math.abs(d.Y) <= w.size.Y / 2 then
				if not hits[w.name] then
					print(w.name, p.X - site.x, p.Z - site.z, w.cf.Position.X - site.x, w.cf.Position.Z - site.z)
				end
				hits[w.name] = true
			end
		end
	end
end
local run = load("fresh/LastExitRun.luau")
local award = 0
run.install(root, site, function(n)
	award += n
end)
local car = {
	body = {
		GetPivot = function(self)
			return self.CFrame
		end,
		SetAttribute = function(self, k, v)
			self[k] = v
		end,
	},
	speed = 24,
}
car.body.CFrame = rb.CFrame.lookAt(V(0, 0, 0), V(1, 0, 0))
local centerline = {}
local time = 0
local function trace(x, z, sx, sz, onTrack)
	for d = -6, 6, 3 do
		local xx, zz = site.x + x + d * sx, site.z + z + d * sz
		local y, covered = surface(xx, zz)
		local point = V(xx, if math.abs(x + 312) < 7 and z >= 289 and z <= 318 then paving(xx, zz, y) else y, zz)
		if onTrack then
			assert(covered, "missing asphalt " .. x .. " " .. z .. " " .. d)
		end
		clearance(point)
		if d == 0 then
			if onTrack then
				table.insert(centerline, point)
			end
			run.step(car, point, covered, time)
		end
	end
	time += 1 / car.speed
end
for x = -205, 154 do
	trace(x, 72, 0, 1, x >= -150)
end
for i = 1, 189 do
	local a = i * math.pi / 189
	trace(154 + 60 * math.sin(a), 132 - 60 * math.cos(a), math.sin(a), -math.cos(a), true)
end
for x = 153, 17, -1 do
	trace(x, 192, 0, 1, x >= 46)
end
-- Sweep the 12-by-26-stud pickup across both sides of the curve.
for degrees = 0, 180, 5 do
	local a = math.rad(degrees)
	local sin, cos = math.sin(a), math.cos(a)
	for _, offset in { -7, 7 } do
		for _, side in { -6, 0, 6 } do
			for _, length in { -13, 0, 13 } do
				local r = 60 + offset + side
				local x = site.x + 154 + r * sin + length * cos
				local z = site.z + 132 - r * cos + length * sin
				local y, covered = surface(x, z)
				assert(covered, "pickup footprint leaves asphalt at " .. degrees .. " degrees")
				clearance(V(x, y, z), 10.5)
			end
		end
	end
end
assert(award == 5, "race reward " .. award)
assert(type(update) == "function", "scoreboard subscription missing")
update()
checkClocks(string.format("%.1f SEC", root:GetAttribute("LastExitBest")))
assert(root:GetAttribute("LastExitBest") > 24 and crown.Text:find("RAWLS"), "slow lap took the crown")

-- A faster entrant crosses the deck while the first car returns via Bay 04.
-- Reuse the measured asphalt trace, including the two narrow timing gates.
local function race(driver, start)
	for i, point in centerline do
		run.step(driver, point, true, start + i / driver.speed)
	end
end
local entrant = {
	speed = 28,
	body = { GetPivot = car.body.GetPivot, SetAttribute = car.body.SetAttribute, CFrame = car.body.CFrame },
}
race(entrant, time)
local best = root:GetAttribute("LastExitBest")
assert(best < 24 and award == 5 and entrant.body.RunText:find("Best"), "second driver record or cooldown")
update()
local crewTime = string.format("%.1f SEC", best)
local function checkRecord(district)
	checkClocks(crewTime, district)
	local plate = district["Tin Crown"].Paint.Lettering
	local sign = district["Trial rules"].Paint.Lettering
	assert(plate.Text:find("CREW   /   " .. crewTime, 1, true), "Bay 04 crown does not match the entrant")
	assert(sign.Text:find("BEAT CREW   " .. crewTime, 1, true), "start still challenges Rawls")
	assert(sign.Text:find("90 SEC", 1, true), "missing shared payout interval")
end
checkRecord(model)
local route = {
	{ 17, 192 },
	{ -54, 192 },
	{ -70, 207 },
	{ -84, 312 },
	{ -312, 318 },
	{ -312, 289 },
	{ -312, 318 },
	{ -224, 318 },
	{
		-232,
		72,
	},
	{
		-205,
		72,
	},
}
for i = 2, #route do
	local a, b = route[i - 1], route[i]
	local dx, dz = b[1] - a[1], b[2] - a[2]
	local dist = math.sqrt(dx * dx + dz * dz)
	for j = 0, math.floor(dist) do
		trace(a[1] + dx * j / dist, a[2] + dz * j / dist, -dz / dist, dx / dist, false)
	end
end
-- The original driver beats Rawls but falls short of the new crew record.
-- A late observer can read every board without seeing a lap or an event.
car.speed = 26
race(car, time)
assert(root:GetAttribute("LastExitBest") == best and award == 5, "returning driver replaced the record")
assert(car.body.RunText:find(string.format("Best %.1fs", best), 1, true), "wrong record in the returning car")
local late = root["Asphalt Comanches"]:Clone()
checkRecord(late)
late:Destroy()
-- Isolate the rounding boundary. Rawls keeps a displayed tie.
for _, case in { { 23.98, "RAWLS", "24.0 SEC" }, { 23.95, "CREW", "23.9 SEC" }, { 23.93, "CREW", "23.9 SEC" } } do
	root:SetAttribute("LastExitBest", case[1])
	update()
	assert(crown.Text:find(case[2] .. "   /   " .. case[3], 1, true), "wrong Tin Crown holder")
	assert(trial.Text:find("BEAT " .. case[2] .. "   " .. case[3], 1, true), "wrong target after rounding")
	checkClocks(case[3])
end
print("PASS two drivers, returning car, one award and four shared signs for a late observer", crewTime)
-- Trace the newly opened aprons and the 12-stud pickup corridors through the bay doors.
local function visit(x, z0, z1, half)
	local last = {}
	local worst = 0
	for z = z0, z1, -1 do
		for dx = -half, half do
			local xx, zz = site.x + x + dx, site.z + z
			local y = paving(xx, zz, sample(xx, zz).Y)
			clearance(V(xx, y, zz), 10.5)
			if last[dx] then
				worst = math.max(worst, math.abs(last[dx] - y))
			end
			last[dx] = y
		end
	end
	print("Bay", x, "max step", worst)
	assert(worst < 0.35, "abrupt entry")
end
visit(-312, 318, 276, 6)
visit(-312, 276, 249, 6)
visit(109, -25, -84, 6)
visit(109, -84, -104, 6)
visit(109, -104, -126, 6)
-- Follow the real inbound county highway, then peel onto the southbound
-- trial road and wrap a 26-stud pickup onto the ramp with a 38-stud turn.
local road, freight
for _, r in cfg.roads do
	if r.bx == site.x and r.bz == site.z and r.az == 0 and r.ax == 514 then
		road = r
	elseif r.bx == site.x and r.bz == site.z and r.ax == 1850 and r.az == 626 then
		freight = r
	end
end
assert(road, "missing Boneyard approach")
assert(freight, "missing north freight approach")
local function truck(x, z, angle)
	local cf = F(site.x + x, 0, site.z + z) * rb.CFrame.Angles(0, angle, 0)
	for _, dx in { -6, 0, 6 } do
		for _, dz in { -13, 0, 13 } do
			local q = cf * V(dx, 0, dz)
			clearance(V(q.X, paving(q.X, q.Z, sample(q.X, q.Z).Y, true), q.Z), 10.5)
		end
	end
end
-- Back west from Bay 03, then drive east and turn north for the Strawn fork.
for i = 0, 38 do
	local a = i * math.pi / 76
	truck(-350 + 38 * math.cos(a), 280 + 38 * math.sin(a), -a)
end
for x = -350, -262 do
	truck(x, 318, -math.pi / 2)
end
for i = 0, 38 do
	local a = i * math.pi / 76
	truck(-262 + 38 * math.sin(a), 280 + 38 * math.cos(a), a - math.pi / 2)
end
for z = 280, 34, -1 do
	truck(-224 - 19 * (280 - z) / 246, z, math.atan(19 / 246))
end
-- Turn off the motel road to load salvage alongside the service van.
for i = 0, 24 do
	local a = i * math.pi / 48
	truck(177 + 38 * math.cos(a), -133 + 38 * math.sin(a), -a)
end
for x = 177, 159, -1 do
	truck(x, -95, -math.pi / 2)
end
local slope = (road.bx - road.ax) / (road.bz - road.az)
local north = (freight.bx - freight.ax) / (freight.bz - freight.az)
local bx, bz, reach = load("fresh/TruckFreight.luau").zone(slots, 1)
local bay = V(bx - site.x, 0, bz - site.z)
local marketRoute = load("cab/Route.luau").itinerary(
	{ districts = slots, roads = cfg.roads },
	{ kind = "wilderness", hub = 1, x = bx, z = bz }
)
local function stop(back)
	local node = marketRoute[#marketRoute - back]
	return V(node.x - site.x, 0, node.z - site.z)
end
local junction, turn = stop(2), stop(1)
assert(junction == V(0, 0, 0) and (turn - V(40, 0, -5)).Magnitude < 1 and stop(0) == bay, "market turn changed")
-- Both freight pickups fit the clearance envelope used for the race.
local span = bank.Pickup:GetAttribute("Span") * 0.88
assert(span.X <= 12 and span.Z <= 26 and span.Y <= 10.5, "pickup exceeds clearance envelope")
-- Round the GPS corners with a common tangent at the midpoint.
local function curve(a, b, c)
	local last
	for i = 0, 64 do
		local t = i / 64
		local p, q = a:Lerp(b, t), b:Lerp(c, t)
		local at = p:Lerp(q, t)
		local y = sample(site.x + at.X, site.z + at.Z).Y
		if last then
			assert(math.abs(y - last.y) <= 0.35 * (at - last.point).Magnitude, "market grade")
		end
		last = { y = y, point = at }
		truck(at.X, at.Z, math.atan2(q.X - p.X, q.Z - p.Z))
	end
end
for _, gradient in { slope, north } do
	curve(V(-43 * gradient, 0, -43), junction, turn / 2)
end
curve(turn / 2, turn, bay)
local stripe = model["Unload line"].CFrame
local center = stripe.Position - V(site.x, stripe.Position.Y, site.z + 14)
assert((center - bay).Magnitude + 13 < reach, "paint outside freight zone")
-- Walk down the driver's side, between the signs and up to the trader.
for z = 32, 65 do
	local x = if z < 47 then 55 elseif z < 56 then 55 - (z - 47) else 46 - (z - 56)
	for side = -2, 2 do
		clearance(sample(site.x + x + side, site.z + z), 7.5)
	end
end
assert(next(hits) == nil, "buyer approach obstructed")
print("PASS Last Exit freight turn, unload bay and market aisle")
-- Sweep the same pickup in each direction, out to the edge of the asphalt.
local angle = math.atan(north)
for _, side in { -1, 1 } do
	local offset = side * (freight.halfWidth - 6)
	for z = freight.az - site.z, 0, 2 do
		truck(
			z * north + offset * math.cos(angle),
			z - offset * math.sin(angle),
			if side < 0 then angle else angle + math.pi
		)
	end
end
for z = -465, 0, 4 do
	truck(z * slope, z, math.atan(slope))
end
for z = -316, 34, 3 do
	truck(-243, z, 0)
end
for i = 0, 24 do
	local a = i * math.pi / 48
	truck(-205 - 38 * math.cos(a), 34 + 38 * math.sin(a), a)
end
-- Strawn drivers staying on the highway can pull into service, back out
-- and take the straight past the tire mast before turning onto the start lane.
local radius = 38
local heading = math.atan(slope)
local tangent = radius * math.tan((math.pi / 2 - heading) / 2)
for i = 0, 24 do
	local a = heading + (math.pi / 2 - heading) * i / 24
	truck(tangent - radius * math.cos(a), -radius + radius * math.sin(a), a)
end
for x = math.ceil(tangent), 109 - radius do
	truck(x, 0, math.pi / 2)
end
for i = 0, 24 do
	local a = i * math.pi / 48
	truck(109 - radius + radius * math.sin(a), -radius + radius * math.cos(a), math.pi / 2 + a)
end
for i = 0, 24 do
	local a = i * math.pi / 48
	truck(109 - radius + radius * math.sin(a), -radius - 13 + radius * math.cos(a), math.pi / 2 + a)
end
for x = 71, -205, -2 do
	truck(x, -13, math.pi / 2)
end
for i = 0, 24 do
	local a = i * math.pi / 48
	truck(-205 - radius * math.sin(a), 25 - radius * math.cos(a), a - math.pi / 2)
end
local fork = model["Club colors"]
assert(fork.Paint.Lettering.Text:find("ASPHALT COMANCHES", 1, true), "unmarked fork")
local function visible(board, x, z, minimum)
	local target = board.CFrame * V(0, 0, board.Size.Z / 2)
	local eye = sample(site.x + x, site.z + z) + V(0, 6, 0)
	assert((eye - target).Magnitude < board.Paint.MaxDistance, board.Name .. " out of range")
	assert((eye - target).Unit:Dot(-board.CFrame.LookVector) > (minimum or 0.65), "unreadable " .. board.Name)
	for i = 0, 199 do
		local p = eye:Lerp(target, i / 200)
		assert(p.Y > sample(p.X, p.Z).Y, "ridge hides sign")
		for _, w in sectors[key(p.X, p.Z)] or {} do
			local q = w.cf:PointToObjectSpace(p)
			assert(
				math.abs(q.X) > w.size.X / 2 or math.abs(q.Y) > w.size.Y / 2 or math.abs(q.Z) > w.size.Z / 2,
				w.name .. " hides " .. board.Name
			)
		end
	end
end
for _, z in { -550, -480, -410 } do
	visible(fork, z * slope, z, 0.8)
end
local header = model["Station header"]
assert(header.Paint.Lettering.Text == "RED ROCKET", "missing inbound station name")
-- The mast comes into range as the driver passes the club fork.
for _, z in { -350, -305, -250, -150, -95 } do
	visible(header, z * slope, z, 0.8)
	visible(model["Service turn"], z * slope, z)
end
local function read(text, x, z)
	for _, p in model:GetChildren() do
		local panel = p:FindFirstChild("Paint")
		if panel and panel.Lettering.Text:find(text, 1, true) then
			visible(p, x, z)
			return
		end
	end
	error("missing direction " .. text)
end
-- Read the north entrance before the fuel mast takes over. Check the same
-- marker from the service turn and after joining the road back to Wattz.
for _, z in { -610, -440, -285 } do
	read("I-20 LOOP\nPIT ROW", z * north, z)
end
for _, z in { -210, -150, -95 } do
	visible(header, z * north, z)
	visible(model["Service turn"], z * north, z)
end
for _, p in { junction, turn, bay } do
	read("LAST EXIT MARKET\nFREIGHT  /  UNLOAD", p.X, p.Z)
end
local signal = model["Market signal"]
local zone = root["Last Exit Market"]
zone:SetAttribute("LoopPlan", 1)
planUpdate()
assert(not model:FindFirstChild("Loop crew"), "freight deployed before market opened")
zone:SetAttribute("LoopPlan", 0)
marketPrompts["Rusted wreck"]()
marketUpdate()
assert(signal.Material ~= rb.Enum.Material.Neon, "signal lit before relay installation")
marketPrompts["Dark sign"]()
marketUpdate()
assert(signal.Material == rb.Enum.Material.Neon, "market signal stayed dark")
for _, p in { junction, turn, bay } do
	read("LAST EXIT MARKET\nFREIGHT  /  UNLOAD\nREPAIRS OPEN", p.X, p.Z)
end
read("WATTZ\nFREIGHT RD", 75, -13)
for _, z in { 0, -85, -160 } do
	read("WATTZ\nFREIGHT RD", z * north, z)
end
read("<<  RACE RAMP", 75, -13)
read("<<  RACE RAMP", -95, -13)
read("04  CROWN  >>", -75, 248)
-- Both pit crews lead back to the same junction. Stay north past the
-- race start and follow the reverse face of the club sign toward Strawn.
for _, x in { -396, -338, -312, -268 } do
	read("<<  REJOIN\n<<  BONEYARD", x, 318)
end
read("BONEYARD  >>", -130, 314)
read("BONEYARD  ↑", -230, 161)
for _, z in { -13, -75, -150, -210 } do
	read("<<  STRAWN", -243, z)
end
read("<<  RACE START", -243, 15)
visible(model["Trial rules"], -243, -52)
visible(model["Trial rules"], -243, 8)
visible(model["Tin Crown"], -264, 318)
-- Follow a marked street to a garage or the start of the pickup trace.
-- Check the center against the paint and the full six-stud walk against the kit.
local function walk(name, points)
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local dist = math.sqrt(dx * dx + dz * dz)
		local steps = math.ceil(dist)
		for side = -3, 3, 1.5 do
			local last
			for j = 0, steps do
				local x = site.x + a[1] + dx * j / steps - side * dz / dist
				local z = site.z + a[2] + dz * j / steps + side * dx / dist
				local ground = sample(x, z).Y
				local slab = paving(x, z, -math.huge)
				local y = math.max(ground, slab)
				if side == 0 and slab == -math.huge then
					local paint = noise.SampleColumn(x, z, cfg.seed, cfg.craters, cfg.roads, {}, cfg.biomes)
					assert(math.abs(paint.height - ground) < 0.001, name .. " changes terrain")
					assert(paint.roadMask + paint.dirtRoadMask > 0, name .. " loses the trail at " .. x .. ", " .. z)
				end
				assert(
					not last or math.abs(y - last) <= 0.75 * dist / steps,
					name .. " too steep at " .. x .. ", " .. z
				)
				clearance(V(x, y, z), 7.5)
				last = y
			end
		end
	end
end
walk("Gate Street", { { -338, -441 }, { -266, -496 }, { -155, -370 }, { -243, -316 }, { -243, -13 } })
walk("Tire shops", { { -568, -145 }, { -572, -9 }, { -459, -13 }, { -243, -13 } })
walk("Shared start lane", { { -243, -13 }, { -243, 34 }, { -238, 53 }, { -224, 67 }, { -205, 72 } })
walk("East service", {
	{ 263, 53 },
	{ 382, 36 },
	{ 393, -52 },
	{ 109, -14 },
	{ 94, -19 },
	{ 94, -68 },
	{ 109, -75 },
	{ 109, -100 },
	{ 114, -125 },
})
walk("Uphill terraces", {
	{ 281, 448 },
	{ 264, 397 },
	{ 238, 353 },
	{ 240, 335 },
	{ 219, 316 },
	{ 195, 325 },
	{ -61, 323 },
	{ -84, 312 },
	{ -275, 317 },
	{ -312, 316 },
	{ -312, 276 },
	{ -338, 276 },
	{ -338, 259 },
})
visible(fork, -195, -345)
visible(model["Trial rules"], -385, -13)
read("LAST EXIT  /  START", -205, 72)
visible(model["Fuel sign"], 393, -52)
visible(model["Tin Crown"], -275, 317)
-- A crew pickup parked nose-in, just beyond the lift trays.
walk("Mechanic to driver door", { { -338, 259 }, { -338, 276 }, { -319, 276 } })
local driver = V(-312, 0, 278) + bank.Pickup:GetAttribute("VehicleSeat") * 0.82
assert((driver - V(-319, 3, 276)).Magnitude <= 7, "Bay 03 drive prompt out of reach")
-- Talk is bound to the stock UpperTorso. Trace the aisle to each mechanic.
assert(#crew == 3, "missing pit crew")
local torso = bank.Scrapper.UpperTorso.CFrame
for _, hand in crew do
	local x, z, entry = -396, 268, 286
	if hand.cf.X > site.x then
		x, z, entry = 114, -125, -100
	elseif hand.cf.X > site.x - 380 then
		x, z, entry = -338, 259, 286
	end
	local floor = hand.cf.Y - hand.size.Y / 2
	for j = entry, z, -1 do
		for i = -2, 2 do
			clearance(V(site.x + x + i, floor, site.z + j), 7.5)
		end
	end
	local scale = hand.size.Y / bank.Scrapper:GetAttribute("Span").Y
	local anchor = hand.cf * (torso.Position * scale - V(0, hand.size.Y / 2, 0))
	local facing = hand.cf:VectorToWorldSpace(torso.LookVector)
	local player = V(site.x + x, floor + 3, site.z + z) - anchor
	assert(player.Magnitude <= 7, "mechanic out of reach")
	assert(facing:Dot(player.Unit) > 0.8, "mechanic faces away from service aisle at " .. x)
end
assert(#street == 4, "starter hardware")
for _, item in street do
	local finish = item.mesh:FindFirstChildOfClass("SurfaceAppearance")
	assert(finish and finish.Color.R > finish.Color.B, "missing sunfade")
	local offset = item.cf.Position - V(site.x, 0, site.z)

	for _, r in cfg.roads do
		local lane = V(r.bx - r.ax, 0, r.bz - r.az)
		local delta = V(offset.X + site.x - r.ax, 0, offset.Z + site.z - r.az)
		local dist = (delta - lane * math.clamp(delta:Dot(lane) / lane:Dot(lane), 0, 1)).Magnitude
		assert(
			dist > r.halfWidth + r.shoulder + math.sqrt(item.size.X ^ 2 + item.size.Z ^ 2) / 2,
			item.name .. " on shoulder at " .. offset.X .. "," .. offset.Z
		)
	end
end
local function checkDeployment(district, role, freightLane)
	local group = district["Loop crew"]
	planUpdate()
	assert(group == district["Loop crew"] and #group:GetChildren() == 5 and group[role], "crew missing or replaced")
	local staff = { Loader = true, Dispatcher = true, Marshal = true, ["Tire hand"] = true }
	for _, asset in group:GetChildren() do
		local actor = staff[asset.Name] == true
		assert(asset:HasTag("DistrictStaff") == actor, "wrong staff tag on " .. asset.Name)
		if actor then
			assert(asset:GetAttribute("DistrictRole") == asset.Name, "wrong district role")
			assert(asset:GetAttribute("DistrictFaction") == 6, "wrong SPECIAL faction")
			assert(asset.ModelStreamingMode == rb.Enum.ModelStreamingMode.Atomic, "partial district actor")
		end
		local at = asset:GetPivot().Position
		assert(math.abs(at.Y - sample(at.X, at.Z).Y) < 0.01, "ungrounded " .. asset.Name)
		for _, part in asset:GetChildren() do
			assert(not part.CanCollide and not part.CanTouch and not part.CanQuery, "solid prop")
			local r = part.Size.Magnitude / 2
			if freightLane then
				assert(part.CFrame.X - site.x - r > 57, "driver aisle blocked")
			else
				assert(part.CFrame.Z - site.z + r < 52 and part.CFrame.X - site.x - r > -222, "race ramp blocked")
			end
			for _, w in sectors[key(part.CFrame.X, part.CFrame.Z)] or {} do
				local p = w.cf:PointToObjectSpace(part.CFrame.Position)
				local h = w.size / 2
				assert(
					math.abs(p.X) > h.X + r or math.abs(p.Y) > h.Y + r or math.abs(p.Z) > h.Z + r,
					asset.Name .. " hits " .. w.name
				)
			end
		end
	end
	return group
end
local before = #model:GetDescendants()
zone:SetAttribute("LoopPlan", 1)
planUpdate()
local loaders = checkDeployment(model, "Loader", true)
read("LAST EXIT MARKET\nFREIGHT  /  UNLOAD\nREPAIRS OPEN\nAUTO CARAVANS +20%", bay.X, bay.Z)
zone:SetAttribute("LoopPlan", 2)
planUpdate()
local marshals = checkDeployment(model, "Marshal", false)
assert(not loaders.Parent, "stale loaders")
read("LAST EXIT MARKET\nFREIGHT  /  UNLOAD\nREPAIRS OPEN\nVEHICLES +10%", bay.X, bay.Z)
zone:SetAttribute("Stage", "wreck")
marketUpdate()
assert(
	not marshals.Parent and #model:GetDescendants() == before and signal.Material == rb.Enum.Material.Metal,
	"stale deployment"
)
zone:SetAttribute("Stage", "open")
removed()
assert(not marketUpdate and not planUpdate, "orphan market listener")
assert(not update, "orphan timing listener")
local restored = load("fresh/Comanches.luau")(root, g, site, core)
checkDeployment(restored, "Tire hand", false)
zone:SetAttribute("LoopPlan", 0)
planUpdate()
assert(not restored:FindFirstChild("Loop crew"), "stale plan")
removed()
print("PASS Last Exit freight and racing choices, grounded crews, clearance, reset and late restore")
assert(next(hits) == nil, "obstructions")
print("PASS Gate Street and tire shops to Last Exit, east and uphill housing to the mechanics")
print("PASS Strawn to service, three mechanics, six gates, five scrap, Bay 03, Tin Crown and return")

local storage = rb.Instance.new("Folder")
local template = rb.Instance.new("Model")
template.Name = "ComancheStation"
template.Parent = storage
local part = rb.Instance.new("Part")
part.Name = "TestCanopy"
part.Size = V(32, 2, 20)
part.CFrame = F(0, 12, 0)
part.Parent = template
env.game = { GetService = function(_, name)
	assert(name == "ServerStorage")
	return storage
end }
local replaced = load("fresh/Comanches.luau")(root, g, site, core)
assert(not replaced:FindFirstChild("Station header") and not replaced:FindFirstChild("Canopy column"))
local canopy = replaced.ComancheStation.TestCanopy
assert(canopy.Anchored and not canopy.CanTouch)
assert(canopy.CFrame.X == site.x + 98 and canopy.CFrame.Z == site.z - 98)
assert(part.CFrame == F(0, 12, 0))
removed()
print("PASS replacement station suppresses original and preserves the template")

if fs.isFile("kit/ComancheStation.rbxm") then
	template:Destroy()
	local real = rb.deserializeModel(fs.readFile("kit/ComancheStation.rbxm"))[1]
	real.Parent = storage
	local live = load("fresh/Comanches.luau")(root, g, site, core)
	assert(not live:FindFirstChild("Station header"), "duplicate station")
	local meshes = 0
	for _, item in live.ComancheStation:GetDescendants() do
		assert(not item:IsA("LuaSourceContainer"), "embedded code")
		if item:IsA("MeshPart") then
			meshes += 1
			assert(item.Anchored and not item.CanTouch)
		end
	end
	assert(meshes == 13 and live.ComancheStation:GetAttribute("PackId") == "7924004700")
	removed()
	print("PASS supplied 7924004700 truck stop, 13 anchored meshes, no scripts or duplicate station")
end
