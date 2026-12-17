-- Sweep the local approach and parking on the assembled place. County legs
-- follow turn instructions. Tire physics and other traffic need live QA.
local fs, rb, load = require("@lune/fs"), require("@lune/roblox"), require("@lune/luau").load
local file = require("@lune/process").args[1] or "build/local-play.rbxl"
local place = rb.deserializePlace(fs.readFile(file))
local yard = place:GetService("Workspace").Boneyard
local bank = place:GetService("ServerStorage").Salvage
local server = place:GetService("ServerScriptService")
local modules = server.Strawn
local V = rb.Vector3.new
local env = table.clone(rb)
env.workspace = {
	GetServerTimeNow = function()
		return 0
	end,
}
local function read(m)
	return load(m.Source, { environment = env })()
end
local slots = read(modules.Slots)(read(server.Bible))
local plan = read(modules.Plan)(slots)
local data = { districts = slots, roads = plan.roads }
local route = read(place:GetService("StarterPlayer").StarterPlayerScripts.Cab.Route)
local grid = require("./helpers/terrain-grid")(read(server.world.WastelandNoise), plan)
-- Grid values are cell samples. In Studio, rays at the transfer bridge,
-- west siding and southwest approach hit 1.99 to 2.02 studs higher.
-- Move both the chassis and ground-placed scenery onto that surface.
local function sample(x, z)
	return grid(x, z) + V(0, 2, 0)
end
local ground = require("./helpers/job-ground")(bank, sample)
local extras = rb.Instance.new("Folder")
local buggy, spawn, truck
for _, item in read(modules.Scenes).home do
	if item[1] == "Pickup" then
		truck = item
	else
		local prop = ground.put(extras, table.unpack(item))
		if item[1] == "Buggy" then
			buggy, spawn = prop, item
		end
	end
end
local pacts = read(modules.Pacts)
env.script = { Parent = { Pacts = pacts, BodyRig = read(modules.BodyRig) } }
env.require = function(m)
	return m
end
local populate = read(modules.Workforce)(extras, ground, read(modules.BuildSites), read(modules.Enterprise)(pacts).layout)
populate({
	population = 12,
	injured = 0,
	militia = 4,
	workers = 4,
	drivers = 4,
	housing = 12,
	water = 12,
	allies = 4527,
	turret = 1,
}, true)
local storage = place:GetService("ServerStorage")
if storage:FindFirstChild("YardStock") then
	local players = {}
	local services = {
		ServerStorage = storage,
		Players = {GetPlayers = function() return players end},
		TweenService = {Create = function(_, part, _, goal)
			return {Play = function() part.CFrame = goal.CFrame end}
		end},
	}
	env.game = {GetService = function(_, key) return services[key] end}
	env.task = {delay = function(_, fn) fn() end}
	env.TweenInfo = {new = function() return {} end}
	local kit = read(modules.YardGates)
	local g = {required = sample}
	kit.dress(extras, g)
	for i, site in kit.sites do
		local controls = {}
		local gate = kit.build(extras, g, i, function(_, _, _, toggle)
			table.insert(controls, toggle)
			return {}
		end)
		if i == 4 then
			ground.put(extras, "Fence", site[1], site[2], site[3], 1, "solid")
			continue
		end
		assert(#controls == 2, "missing post control")
		local function check(open)
			local count = 0
			for _, p in gate:GetChildren() do
				if p:GetAttribute("Slide") then
					local x = math.abs(gate:GetPivot():PointToObjectSpace(p.CFrame.Position).X)
					local edge = x - p.Size.X / 2
					assert(if open then edge >= site[5] / 2 else math.abs(edge) < 0.25, gate.Name)
					count += 1
				end
			end
			assert(count == 2)
		end
		check(false)
		controls[1]()
		check(true)
		controls[2]()
		check(false)
		controls[1]()
	end
	print("PASS three junk gates, both controls, closed seams and open widths")
else
	local gates = load("return " .. assert(modules.Loop.Source:match("local gates = (%b{})"), "missing build gates"))()
	for _, gate in gates do
		ground.put(extras, "Fence", gate[1], gate[2], gate[3], 1, "solid")
	end
end
local obstacles = {}
local function radius(part, n)
	local a = part.CFrame:VectorToObjectSpace(n):Abs()
	return a:Dot(part.Size) * 0.5
end
for _, model in { yard, extras } do
	for _, q in model:GetDescendants() do
		if q:IsA("BasePart") and q.CanCollide then
			local p = q.CFrame.Position
			local size = V(radius(q, rb.Vector3.xAxis), radius(q, rb.Vector3.yAxis), radius(q, rb.Vector3.zAxis))
			if
				math.max(math.abs(p.X) - size.X, math.abs(p.Z) - size.Z) < 550
				and math.min(math.abs(p.X) - size.X, math.abs(p.Z) - size.Z) < 142
			then
				table.insert(obstacles, { p = p, s = size, part = q })
			end
		end
	end
end
local function flat(point)
	return V(point.x, 0, point.z)
end
local size = bank.Pickup:GetAttribute("Span") * 0.82
local function sweep(start, finish, driving, ownVehicle)
	local delta = finish - start
	local length = delta.Magnitude
	assert(length > 0.1, "route stalled")
	local along = delta.Unit
	local across = along:Cross(rb.Vector3.yAxis)
	local r, w = if driving then size.X * 0.85 / 2 else 1.65, if driving then size.Z * 0.91 / 2 else 1.65
	local halfX, halfZ = math.abs(across.X) * r + math.abs(along.X) * w, math.abs(across.Z) * r + math.abs(along.Z) * w
	local candidates = {}
	for _, wall in obstacles do
		local d, s = wall.p, wall.s
		if
			(not ownVehicle or not wall.part:IsDescendantOf(ownVehicle))
			and math.abs(d.X - start.X - delta.X / 2) < s.X + halfX + math.abs(delta.X) / 2
			and math.abs(d.Z - start.Z - delta.Z / 2) < s.Z + halfZ + math.abs(delta.Z) / 2
		then
			table.insert(
				candidates,
				{ p = d, s = s, q = wall.part, a = radius(wall.part, along), b = radius(wall.part, across) }
			)
		end
	end
	local n = math.ceil(length)
	for i = 0, n do
		local pos = start:Lerp(finish, i / n)
		local h = sample(pos.X, pos.Z).Y
		if driving then
			local function slope(v, offset)
				local a, b = pos + v * offset, pos - v * offset
				return math.abs(sample(a.X, a.Z).Y - sample(b.X, b.Z).Y) / (2 * offset)
			end
			assert(
				slope(along, size.Z * 0.31) <= 0.5 and slope(across, size.X * 0.36) < 0.66,
				"chassis slope at " .. tostring(pos)
			)
		end
		for _, wall in candidates do
			local d, s = wall.p - pos, wall.s
			if
				math.abs(d.X) < s.X + halfX
				and math.abs(d.Z) < s.Z + halfZ
				and d.Y + s.Y > h + (if driving then 1.4 else 1.15)
				and d.Y - s.Y < h + 5.2
				and math.abs(d:Dot(along)) < wall.a + w
				and math.abs(d:Dot(across)) < wall.b + r
			then
				error(
					wall.q:GetFullName()
						.. " on "
						.. tostring(start)
						.. " to "
						.. tostring(finish)
						.. " at "
						.. tostring(pos)
				)
			end
		end
	end
end

-- The first fence used to stop the starter buggy within two studs.
assert(buggy and spawn, "starter buggy missing")
local origin = V(spawn[2], 0, spawn[3])
local pickupSize = size
size = bank.Buggy:GetAttribute("Span") * spawn[5]
sweep(origin, origin + rb.CFrame.Angles(0, math.rad(spawn[4]), 0).LookVector * 46, true, buggy)
local departure = origin
for _, label in { "Clear fence", "Rail crossing", "Container gap" } do
	local turn = route.next(data, departure, slots[8])
	assert(turn and turn.lane == label, "missed outbound instruction " .. label)
	sweep(departure, flat(turn), true, buggy)
	departure = flat(turn)
end
assert(departure.Z > 285 and math.abs(departure.X) < 8, "buggy missed the south opening")
size = pickupSize
local arrivals = {}
local function returnTrip(p)
	local target = route.priority(slots, nil, 4, p)
	assert(target == slots[1], "siege detour")
	for _ = 1, 90 do
		if route.arrival(p, true) then
			break
		end
		local nextTurn = route.next(data, p, target)
		assert(nextTurn, "county road ends outside camp")
		local point = flat(nextTurn)
		if math.max(math.abs(point.X), math.abs(point.Z)) <= 530 then
			-- Model the last 20 studs of the turn into the yard.
			local edge = point - p
			sweep(point - edge.Unit * math.min(20, edge.Magnitude), point, true)
		end
		p = point
	end
	local riding = true
	for _ = 1, 14 do
		local hint = assert(route.arrival(p, riding), "lost local route")
		local nextPoint = flat(hint)
		sweep(p, nextPoint, riding)
		p = nextPoint
		if hint.park then
			assert(riding and math.min(math.abs(p.X), math.abs(p.Z)) >= 16, "parking in siege lane")
			arrivals[hint.name] = true
			riding = false
		elseif hint.name == "Workshop" then
			assert(not riding and (p - V(-28, 0, 81)).Magnitude < 6, "wrong crew destination")
			return
		end
	end
	error("did not reach workshop")
end
for _, p in { V(-517, 0, 0), V(514, 0, 0), V(0, 0, 386), V(185, 0, 493), V(-167, 0, 467) } do
	returnTrip(p)
end
for i = 2, 9 do
	returnTrip(flat(slots[i]))
end
assert(arrivals["West parking"] and arrivals["South parking"] and arrivals["East parking"], "approach missing")
print("PASS siege return from eight districts and three approaches, stocked camp, pickup parking and foot route")
local freight = read(modules.TruckFreight)
for i = 1, 4 do
	local x, z = freight.zone(slots, i)
	local target = { x = x, z = z, kind = "wilderness", hub = i }
	local trip, dist = route.itinerary(data, target)
	local turns = {}
	local function expect(index, x0, z0)
		local site = slots[index]
		table.insert(turns, V(site.x + x0, 0, site.z + z0))
	end
	if i == 2 then
		expect(3, -195, 690)
		expect(3, -176, 622)
		expect(3, 24, 540)
		expect(3, 186, 540)
	elseif i == 3 then
		expect(7, 0, 0)
		expect(7, 9, 24)
	end
	for j, expected in turns do
		assert((flat(trip[#trip - #turns + j - 1]) - expected).Magnitude < 0.1, "caravan missed market turn " .. j)
	end
	local nextTurn = 1
	assert(trip and dist > 0 and flat(trip[1]).Magnitude > 70, "caravan starts on turntable")
	for j = 2, #trip do
		local a, b = flat(trip[j - 1]), flat(trip[j])
		if a.Magnitude < 530 and (a - b).Magnitude > 0.1 then
			sweep(a, b, true)
		end
	end
	local p = V(truck[2], 0, truck[3])
	if i == 1 then
		-- The ideal polyline used to start with an impossible turn into the garage.
		local forward = rb.CFrame.Angles(0, math.rad(truck[4]), 0).LookVector
		local first = flat(route.next(data, p, target)) - p
		assert(forward:Dot(first.Unit) > 0.98, "pickup points away from Last Exit")
		sweep(p, p + forward * 28, true)
	end
	for _ = 1, 90 do
		local q = route.next(data, p, target)
		if not q then
			break
		end
		local point = flat(q)
		if turns[nextTurn] and (point - turns[nextTurn]).Magnitude < 0.1 then
			nextTurn += 1
		end
		if p.Magnitude < 535 then
			sweep(p, point, true)
		end
		p = point
	end
	assert((p - flat(target)).Magnitude < 1, "buyer not reached")
	assert(nextTurn > #turns, "pickup skipped buyer " .. i .. " turn " .. nextTurn)
end
print("PASS four freight routes through the occupied Boneyard and shared market turns for pickup and caravan")
