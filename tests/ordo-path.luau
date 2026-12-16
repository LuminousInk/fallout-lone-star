-- Walk the refinery and check the elevated returns against the assembled sanctuary.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local env = table.clone(rb)
local function load(path)
	return luau.load(fs.readFile(path), { environment = env })()
end
local slots = require("../fresh/Slots")(load("src/shared/WorldBibleCatalog.luau"))
local cfg = require("../fresh/Plan")(slots)
local site = slots[5]
local noise = require("../strawn-world/WastelandNoise")
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local V, F = rb.Vector3.new, rb.CFrame.new
local function sample(x, z)
	return V(x, noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height, z)
end
local walls = {}
local ground = require("./helpers/job-ground")(bank, sample)
local function put(parent, key, x, z, yaw, scale, mode)
	if parent and parent.Name == "Perdido shift" then
		return ground.put(parent, key, x, z, yaw, scale, mode)
	end
	local item = { name = key, size = bank[key]:GetAttribute("Span") * scale }
	function item:PivotTo(cf)
		self.cf = cf * F(0, self.size.Y / 2, 0)
	end
	local frame = F(sample(x, z)) * rb.CFrame.Angles(0, math.rad(yaw), 0)
	item:PivotTo(frame)
	if mode == "solid" or mode == "building" then
		table.insert(walls, item)
	end
	-- Lease 17 moves its decorative meter onto the pole.
	return if key == "Meter" then bank[key]:Clone() else item, frame
end
local g = { required = sample, put = put }
local root = rb.Instance.new("Folder")
local onOverride, onStage, onPlan
local relay = require("./helpers/governor-relay")(root)
rb.implementMethod("Folder", "GetAttributeChangedSignal", function(_, key)
	assert(key == "GovernorStage" or key == "PerdidoPlan", "unexpected depot signal")
	return {
		Connect = function(_, fn)
			if key == "GovernorStage" then
				onStage = fn
			else
				onPlan = fn
			end
			return {
				Disconnect = function()
					if key == "GovernorStage" then
						onStage = nil
					else
						onPlan = nil
					end
				end,
			}
		end,
	}
end)
local cleanup = {}
rb.implementProperty("Model", "Destroying", function()
	return {
		Once = function(_, fn)
			table.insert(cleanup, fn)
		end,
	}
end)
rb.implementMethod("Model", "GetAttributeChangedSignal", function(_, key)
	assert(key == "PumpWatchOffline", "unexpected watch signal")
	return {
		Once = function(_, fn)
			onOverride = fn
		end,
	}
end)
local model = load("fresh/Ordo.luau")(root, g, site)
-- Lune does not dispatch engine events. Keep even a queued second trigger
-- and resume the actual watch loop at each wait, without sleeping.
local trigger, loop, disconnects
rb.implementProperty("ProximityPrompt", "Triggered", function()
	return {
		Connect = function(_, fn)
			trigger, disconnects = fn, 0
			return {
				Disconnect = function()
					disconnects += 1
				end,
			}
		end,
	}
end)
local crew = {}
local players = {
	GetPlayers = function()
		return table.clone(crew)
	end,
}
env.game = {
	GetService = function(_, name)
		assert(name == "Players", "unexpected watch lookup " .. name)
		return players
	end,
}
env.workspace = { Raycast = function() end }
env.task = {
	spawn = function(fn)
		loop = coroutine.create(fn)
	end,
	wait = function(seconds)
		if coroutine.running() == loop then
			coroutine.yield(seconds)
		end
	end,
}
local function step(expected)
	local ok, delay = coroutine.resume(loop)
	assert(ok, delay)
	assert(delay == expected, "unexpected watch delay " .. tostring(delay))
	assert((coroutine.status(loop) == "dead") == (expected == nil), "watch loop lifetime")
end
env.RaycastParams = {
	new = function()
		return {}
	end,
}
local installWatch = load("fresh/OrdoSentries.luau")
local function watch(zone)
	installWatch(zone, g, site)
	local court = zone["Poseidon Energy - Pump Watch"]
	local terminal = court["Shift terminal"]
	terminal.Position = terminal.CFrame.Position -- Lune stores these separately.
	return court
end
local court = watch(model)
local firstTrail = #cfg.roads + 1
local entries = require("../fresh/DistrictPlan")(load("fresh/OrdoBlocks.luau"), site, cfg.roads)
-- The shift housing streams separately from the refinery. A returning
-- worker can reach it before the chapter opens.
local streets = load("fresh/CityBlocks.luau")(bank)
local core = streets.split(site, entries)
local cells = {}
streets.register(cells, root, g)
for _, cell in cells do
	cell.run()
end
local homes = 0
for _, item in walls do
	if item.name == "Tenement" then
		homes += 1
		assert(streets.reserved(item.cf.X, item.cf.Z, 0), "pumpjack on housing lot")
	end
end
assert(homes == 12, "incomplete shift housing")
load("fresh/DistrictKit.luau")(model, g, site, core)
load("fresh/CrackingUnit.luau").build(root, g, site)
load("fresh/ReceivingWalls.luau")(model, g, site)
local buggy, parkedBuggy
for _, row in load("fresh/Scenes.luau").oil do
	local item = put(root, row[1], site.x + row[2], site.z + row[3], row[4], row[5], row[6])
	if row[1] == "Buggy" then
		assert(not buggy, "duplicate refinery buggy")
		buggy, parkedBuggy = row, item
	end
end
put(root, "Crate", site.x + 56, site.z - 21, -7, 1, "solid")
env.script = { Parent = { Signs = load("fresh/Signs.luau") } }
env.require = function(m)
	return m
end
local housing
for _, scene in load("fresh/Saddle.luau") do
	if scene.x == 3264 and scene.z == 832 then
		housing = scene
		scene.build(root, g)
	end
end
assert(housing, "missing Lease 17 housing")
for _, part in root:GetDescendants() do
	if part:IsA("BasePart") and part.CanCollide then
		table.insert(walls, { name = part.Name, cf = part.CFrame, size = part.Size })
	end
end
local function path(a, b, w, floorAt, vehicle)
	local start = V(site.x + a[1], 0, site.z + a[2])
	local delta = V(b[1] - a[1], 0, b[2] - a[2])
	local axis = delta.Unit
	local span = V(-axis.Z, 0, axis.X)
	local nearby = {}
	for _, wall in walls do
		if wall == vehicle then
			continue
		end
		local dist = (wall.cf.Position - start)
		local r = wall.size.Magnitude / 2 + w
		if math.abs(dist:Dot(span)) <= r and dist:Dot(axis) >= -r and dist:Dot(axis) <= delta.Magnitude + r then
			table.insert(nearby, wall)
		end
	end
	local hits = {}
	local peak = 0
	for side = -w, w do
		local prev
		for i = 0, math.ceil(delta.Magnitude) do
			local p = start + delta * (i / math.ceil(delta.Magnitude)) + side * span
			local at = if floorAt then floorAt(p.X, p.Z) else sample(p.X, p.Z)
			if prev then
				peak = math.max(peak, math.abs(prev - at.Y))
			end
			prev = at.Y
			for _, wall in nearby do
				local d = wall.cf:PointToObjectSpace(at + V(0, 3.5, 0))
				local h = wall.size / 2
				if math.abs(d.X) < h.X and math.abs(d.Y) < h.Y + 2.5 and math.abs(d.Z) < h.Z then
					if not hits[wall] then
						print(wall.name, wall.cf.Position - V(site.x, 0, site.z), i, side)
						hits[wall] = true
					end
				end
			end
		end
	end
	local route = string.format(" (%g, %g) to (%g, %g)", a[1], a[2], b[1], b[2])
	assert(next(hits) == nil, "blocked path" .. route)
	assert(peak < 0.45, "high walking step" .. route)
end
path({ 0, 12 }, { 0, 0 }, 3)
path({ 0, 0 }, { 0, -20 }, 3)
-- Follow the streamed four-stud voxel heights through the curved oilfield road.
local grids = {}
local function roadSurface(x, z)
	local ox, oz = math.floor(x / 128) * 128, math.floor(z / 128) * 128
	local key = ox * 16384 + oz
	if not grids[key] then
		grids[key] = noise.SampleChunkGrid(ox, oz, 32, 4, cfg.seed, cfg.craters, cfg.roads, cfg.pads, cfg.biomes)
	end
	local grid = grids[key]
	local u, v = (x - ox) / 4 + 0.5, (z - oz) / 4 + 0.5
	local i, j = math.floor(u), math.floor(v)
	local a, b = u - i, v - j
	local h, k = grid.heights, i * grid.cols + j + 1
	local left = h[k] * (1 - b) + h[k + 1] * b
	local right = h[k + grid.cols] * (1 - b) + h[k + grid.cols + 1] * b
	return V(x, left * (1 - a) + right * a, z)
end
local west
local nextX, nextZ = site.x, site.z
for i = #cfg.roads, 1, -1 do
	local r = cfg.roads[i]
	if r.bx == nextX and r.bz == nextZ and r.ax < nextX then
		west = west or r
		local x = math.max(r.ax, housing.x)
		local z = if x == r.ax then r.az else r.az + (r.bz - r.az) * (x - r.ax) / (r.bx - r.ax)
		path({ x - site.x, z - site.z }, { nextX - site.x, nextZ - site.z }, 4, roadSurface)
		nextX, nextZ = x, z
		if x == housing.x then
			break
		end
	end
end
assert(west and nextX == housing.x, "housing cut off from the approach")
local function roadZ(x)
	return x * (west.az - site.z) / (west.ax - site.x)
end
path({ housing.x - site.x, housing.z - site.z }, { nextX - site.x, nextZ - site.z }, 3, roadSurface)
-- Walk off the highway to the cut-out, then west along the jack footing.
path({ -432, roadZ(-432) }, { -432, -30 }, 3, roadSurface)
path({ -432, -30 }, { -486, -30 }, 3, roadSurface)
-- Sweep the parked buggy and the first 56 studs of its departure.
assert(buggy, "missing refinery buggy")
local heading = rb.CFrame.Angles(0, math.rad(buggy[4]), 0).LookVector
local function axlePoint(along)
	return { buggy[2] + heading.X * along, buggy[3] + heading.Z * along }
end
path(axlePoint(-9), axlePoint(56), 6, roadSurface, parkedBuggy)
local spool = model["Removed spool"]
for _, side in { -1, 1 } do
	local endPoint = spool.CFrame * V(side * spool.Size.X / 2, 0, 0)
	local clearance = endPoint.Y - sample(endPoint.X, endPoint.Z).Y - spool.Size.Y / 2
	assert(clearance <= 0 and clearance > -0.35, "loose spool off the ground")
end
print("PASS west well shoulder, service aisle and grounded spool")
-- Walk the actual markings. A separate list of turns once walked around
-- the terminal while the trail on the ground led straight through it.
local trails = {}
for i = firstTrail, #cfg.roads do
	local r = cfg.roads[i]
	local a, b = { r.ax - site.x, r.az - site.z }, { r.bx - site.x, r.bz - site.z }
	path(a, b, r.halfWidth, roadSurface)
	local u, v = table.concat(a, ","), table.concat(b, ",")
	trails[u], trails[v] = trails[u] or {}, trails[v] or {}
	trails[u][v], trails[v][u] = true, true
end
local function connected(start, ...)
	local seen = {}
	local function walk(at)
		seen[at] = true
		for neighbor in trails[at] or {} do
			if not seen[neighbor] then
				walk(neighbor)
			end
		end
	end
	walk(start)
	for _, stop in { ... } do
		assert(seen[stop], "broken shift trail from " .. start .. " to " .. stop)
	end
end
connected("-546,119", "-672," .. math.round(roadZ(-672)), "-463," .. math.round(roadZ(-463)))
connected("-454,248", "-146,7", "-450,-165", "-88,-154")
connected("0,0", "-65,-84", "-30,-130", "-93,-269", "360,285", "458,267")
print("PASS settling tanks, western machine shops, receiving road and southeast ridge trail")
print("PASS shift bus stop, boiler court and both exits to the Lease 17 highway")
path({ -65, roadZ(-65) }, { -65, -6 }, 3)
local pier = model["Receiving pier"]
local pierY = pier.CFrame.Y + pier.Size.Y / 2
local receivingRamp = model["Receiving ramp"]
local normal = receivingRamp.CFrame.UpVector
local midpoint = receivingRamp.CFrame * V(0, receivingRamp.Size.Y / 2, 0)
assert(receivingRamp.CanCollide and math.abs(normal.Z / normal.Y) <= 0.35, "missing or steep receiving ramp")
local function pierFloor(x, z)
	if z <= pier.CFrame.Z + pier.Size.Z / 2 then
		return V(x, pierY, z)
	end
	local floor = roadSurface(x, z)
	if z > midpoint.Z + receivingRamp.Size.Z * normal.Y / 2 then
		return floor
	end
	return V(x, math.max(floor.Y, midpoint.Y - (z - midpoint.Z) * normal.Z / normal.Y), z)
end
path({ 68, -269 }, { 68, -402.25 }, 4, pierFloor)
-- Walk the clear six-stud aisle from the west load to the drop pipes.
path({ 38, -404.5 }, { 60, -404.5 }, 3, pierFloor)
path({ 60, -404.5 }, { 68, -402.25 }, 3, pierFloor)
path({ 68, -402.25 }, { 154, -402.25 }, 3, pierFloor)
local cargo = 0
for _, wall in walls do
	if wall.cf.Z - site.z < -390 and (wall.name == "Crate" or wall.name == "Drum" or wall.name == "OilBarrel") then
		local half = wall.size / 2
		for _, dx in { -half.X, half.X } do
			for _, dz in { -half.Z, half.Z } do
				local corner = pier.CFrame:PointToObjectSpace(wall.cf * V(dx, -half.Y, dz))
				assert(math.abs(corner.Y - pier.Size.Y / 2) < 0.01, "floating " .. wall.name)
				assert(
					math.abs(corner.X) < pier.Size.X / 2 and math.abs(corner.Z) < pier.Size.Z / 2,
					"overhanging " .. wall.name
				)
			end
		end
		cargo += 1
	end
end
assert(cargo == 6, "incomplete receiving load")
local fixtures = 0
for _, wall in walls do
	if wall.name == "Hydrant" or wall.name == "NewsRack" then
		local pos = wall.cf.Position
		local floor = if wall.name == "Hydrant" then pierY else sample(pos.X, pos.Z).Y
		assert(math.abs(pos.Y - wall.size.Y / 2 - floor) < 0.01, wall.name .. " unsupported")
		if wall.name == "Hydrant" then
			assert(
				pos.X - site.x - wall.size.X / 2 > 75 and pos.Z - site.z + wall.size.Z / 2 < -396,
				"hydrant obstruction"
			)
		else
			assert((pos.Z - site.z) + wall.size.Magnitude / 2 < -15, "time office in shoulder")
		end
		fixtures += 1
	end
end
assert(fixtures == 2, "missing city fixtures")
local duty = model["Shift directions"].SurfaceGui.TextLabel
assert(duty.Text:find("OVERRIDE") and duty.Text:find("GOVERNOR"), "missing direction")
local function sightline(start, sign)
	local delta = start - sign.CFrame.Position
	assert(delta.Magnitude < sign.SurfaceGui.MaxDistance, sign.Name .. " faded before arrival")
	assert(delta.Unit:Dot(-sign.CFrame.LookVector) > 0.7, sign.Name .. " facing away")
	for i = 0, 39 do
		local eye = start:Lerp(sign.CFrame.Position, i / 40)
		assert(eye.Y > roadSurface(eye.X, eye.Z).Y, sign.Name .. " hidden by terrain")
		for _, wall in walls do
			local d = wall.cf:PointToObjectSpace(eye)
			local h = wall.size / 2
			assert(
				math.abs(d.X) > h.X or math.abs(d.Y) > h.Y or math.abs(d.Z) > h.Z,
				"arrival sign blocked by " .. wall.name
			)
		end
	end
end
local start = sample(site.x, site.z + 12) + V(0, 5, 0)
sightline(start, model["Chapter name"])
sightline(start, model["Shift directions"])
local terminus = model["Perdido terminus"]
local message = terminus.SurfaceGui.TextLabel.Text
assert(message:find("PERDIDO") and message:find("TRACK ENDS"), "missing spur warning")
local spurs = require("../fresh/Spurs")(slots, require("../fresh/Mainline"))
local line = spurs[2]
assert(line.name == "Perdido", "missing Perdido siding")
local stop = line.points[#line.points]
local trackZ = stop[2] - site.z
path({ 0, trackZ }, { stop[1] - site.x, trackZ }, 8, roadSurface)
for _, x in { -80, -32, 12 } do
	sightline(roadSurface(site.x + x, stop[2]) + V(0, 5, 0), terminus)
end
print("PASS Perdido end-of-track warning, freight clearance and supported pier load")
local lease = model["Lease turn"]
local words = lease.SurfaceGui.TextLabel
assert(
	words.Text:find("← MACHINE CHOIR") and words.Text:find("GOVERNOR ↑") and words.Text:find("OVERRIDE"),
	"lost turn at Lease 17"
)
for _, x in { -150, -104, -76 } do
	sightline(roadSurface(site.x + x, site.z + roadZ(x)) + V(0, 5, 0), lease)
end
for _, side in { -1, 1 } do
	local corner = lease.CFrame * V(side * lease.Size.X / 2, 0, 0)
	assert(site.z + roadZ(corner.X - site.x) - corner.Z > west.halfWidth + west.shoulder, "sign in shoulder")
end
sightline(sample(site.x - 65, site.z - 26) + V(0, 5, 0), model["Watch fork"])
local marks = 0
for _, stripe in model:GetChildren() do
	if stripe.Name == "Shift trail" then
		marks += 1
		assert(not stripe.CanTouch and not stripe.CanQuery and not stripe.CanCollide, "solid shift stripe")
		for dz = -3, 3 do
			local p = stripe.CFrame * V(0, 0, dz)
			assert(math.abs(p.Y - sample(p.X, p.Z).Y) < stripe.Size.Y / 2, "detached shift stripe")
		end
	end
end
assert(marks == 5, "missing yellow marks to the override")
print("PASS Lease 17 road approach, choir turn and yellow shift trail")
print("PASS dispatch sightlines, shift desk and pier hydrant")
-- Stop within reach and split to either side of the pump-watch console.
local console = model["Poseidon Energy - Pump Watch"]["Shift terminal"]
local hand = sample(site.x - 65, site.z - 84) + V(0, 3, 0)
assert(
	(hand - console.CFrame.Position).Magnitude <= console.ProximityPrompt.MaxActivationDistance,
	"override out of reach"
)
path({ -65, -84 }, { -70, -84 }, 3)
path({ -70, -84 }, { -70, -106 }, 3)
path({ -70, -106 }, { -60, -115 }, 3)
-- Follow the actual ramp surfaces from the receiving road through the choir.
local slab = model["Choir foundation"]
local deckY = slab.CFrame.Y + slab.Size.Y / 2
local ramps = {}
for _, item in model:GetChildren() do
	if item.Name == "Choir ramp" then
		local side = math.sign(item.CFrame.Z - slab.CFrame.Z)
		local n = item.CFrame.UpVector
		assert(math.abs(n.Z / n.Y) <= 0.35 and item.CanCollide, "steep or missing ramp")
		local endZ = side * item.Size.Z / 2
		local landing = item.CFrame * V(0, item.Size.Y / 2, -endZ)
		assert(math.abs(landing.Y - deckY) < 0.05, "step at choir landing")
		for dx = -6, 6, 3 do
			local foot = item.CFrame * V(dx, item.Size.Y / 2, endZ)
			assert(foot.Y <= sample(foot.X, foot.Z).Y, "floating ramp foot")
		end
		ramps[side] = item
	end
end
local function choirFloor(x, z)
	local dist = z - slab.CFrame.Z
	if math.abs(dist) <= slab.Size.Z / 2 then
		return V(x, deckY, z)
	end
	local ramp = assert(ramps[math.sign(dist)], "missing entrance")
	local p = ramp.CFrame * V(0, ramp.Size.Y / 2, 0)
	local n = ramp.CFrame.UpVector
	local base = sample(x, z)
	if math.abs(z - p.Z) > ramp.Size.Z / 2 * n.Y then
		return base
	end
	return V(x, math.max(base.Y, p.Y - (z - p.Z) * n.Z / n.Y), z)
end
path({ -88, -269 }, { -88, -154 }, 4, choirFloor)
path({ -88, -154 }, { -60, -154 }, 3)
path({ -60, -154 }, { -60, -115 }, 3)
path({ -88, -209 }, { -66, -209 }, 3, choirFloor)
local timecard = model["Last timecard"].SurfaceGui.TextLabel
local lamp = model["Overtime lamp"].PointLight
assert(timecard.Text:find("ON SHIFT") and lamp.Enabled, "missing operator")
local books, paint = 0, 0
for _, fixture in model:GetChildren() do
	if fixture.Name == "Laminated verse" then
		books += 1
		assert(not fixture.CanQuery and not fixture.CanTouch, "book collision")
	elseif fixture.Name == "Vigil boundary" then
		paint += 1
		for x = -2, 2 do
			local position = fixture.CFrame * V(x, 0, 0)
			assert(math.abs(position.Y - sample(position.X, position.Z).Y) < 0.17, "detached threshold")
		end
	end
end
assert(books == 2 and paint == 5, "missing checklist or boundary")
local needle = model["Valve 9 hand"]
local status = model["Watch register"].SurfaceGui.TextLabel
local initial = needle.CFrame
assert(status.Text:find("ACTIVE"), "watch active")
local function actor(id, position)
	local body = { Parent = env.workspace, Position = position, Health = 100 }
	function body:GetPivot()
		return F(self.Position)
	end
	function body:FindFirstChildOfClass(name)
		assert(name == "Humanoid", "unexpected watch lookup " .. name)
		return self
	end
	function body:FindFirstChild(name)
		assert(name == "HumanoidRootPart", "unexpected watch lookup " .. name)
		return self
	end
	function body:TakeDamage(n)
		self.Health -= n
	end
	return { UserId = id, Parent = players, Character = body }
end
local function shutdown(zone, watchCourt)
	local prompt = watchCourt["Shift terminal"].ProximityPrompt
	local light = watchCourt["Pump status"]
	local initialColor = light.Color
	assert(prompt.Enabled and not zone:GetAttribute("PumpWatchOffline"), "premature shutdown")
	trigger(crew[1])
	assert(zone:GetAttribute("PumpWatchOffline") == true, "prompt did not signal the refinery")
	onOverride() -- Dispatch the observed attribute change to Ordo's Once listener.
	trigger(crew[2])
	assert(disconnects == 1 and not prompt.Enabled and light.Color ~= initialColor, "duplicate shutdown")
	step(nil)
	for _, name in { "Vesper 08", "Matins 11" } do
		local bot = watchCourt[name]
		assert(bot.Iris.Color == light.Color and bot.Pulse.Transparency == 1, "stale watch effect")
	end
end
local former = actor(1, hand)
local partner = actor(2, start)
crew[1], crew[2] = former, partner
trigger(partner)
assert(console.ProximityPrompt.Enabled, "remote override")
step(1.25)
former.Parent = nil
crew[1] = actor(1, hand)
trigger(former)
assert(console.ProximityPrompt.Enabled, "departed player used terminal")
step(1.5)
assert(former.Character.Health == 100 and crew[1].Character.Health == 100, "hit across reconnect")
step(1.25)
local prior = crew[1].Character
crew[1].Character = actor(1, hand).Character
step(1.5)
assert(prior.Health == 100 and crew[1].Character.Health == 100, "hit across respawn")
step(1.25)
partner.Character.Position = hand + V(2, 0, 0)
shutdown(model, court)
assert(crew[1].Character.Health == 100 and partner.Character.Health == 100, "hit after override")
print("PASS Pump Watch reconnect, respawn and simultaneous override during warning")
assert(words.Text:find("AT REST") and not words.Text:find("OVERRIDE"), "stale Lease 17 directions")
assert(timecard.Text:find("CLOCKED OUT") and not lamp.Enabled, "shift failed to close")
print("PASS Machine Choir ramps, through route and operator memorial")
assert(duty.Text:find("VIGIL"), "stale arrival notice")
assert(status.Text:find("AT REST") and needle.CFrame ~= initial, "watch did not stand down")
print("PASS vigil approaches and watch transition")
print("PASS governor approach, override approach, shift bell aisle and north works")

local counts = {}
local highest = -math.huge
for _, part in model:GetDescendants() do
	if
		part:IsA("BasePart")
		and (part.Name == "Crown return" or part.Name == "Choir feed" or part.Name == "Stack inspection ring")
	then
		counts[part.Name] = (counts[part.Name] or 0) + 1
		local p = part.CFrame.Position
		local half = math.abs(part.CFrame.RightVector.Y) * part.Size.X / 2 + part.Size.Y / 2
		assert(p.Y - half - sample(p.X, p.Z).Y > 30, "low pipe")
		highest = math.max(highest, p.Y)
	end
end
assert(
	counts["Crown return"] == 14 and counts["Choir feed"] == 5 and counts["Stack inspection ring"] == 2,
	"missing upper works"
)
print("PASS elevated return lines, high point", highest)

-- A second player's shipment reroutes both physical boards. The watch
-- remains independent, even if the terminal was bypassed on an earlier trip.
local function checkStacks(zone, online)
	local lit, dark = 0, 0
	for _, band in zone:GetChildren() do
		if band.Name == "Faded stripe" then
			if band.Material == rb.Enum.Material.Neon then
				local pos = band.CFrame.Position
				assert(pos.Y - sample(pos.X, pos.Z).Y > 140 and not band.CanCollide, "Low or solid stack beacon")
				lit += 1
			else
				dark += 1
			end
		end
	end
	assert(lit + dark == 10 and lit == (if online then 3 else 0), "Incorrect stack power")
end
checkStacks(model, false)
partner.Character.Position = sample(site.x + 56, site.z - 21) + V(0, 3, 0)
relay.recover(partner)
assert(root:GetAttribute("GovernorStage") == "deliver" and relay.paid() == 0, "governor recovery")
onStage()
local function checkReturn(desk, junction, online)
	assert(desk.Text:find("STRAWN RAIL ↘") and junction.Text:find("RAIL TO STRAWN ↑"), "missing return trip")
	for _, board in { desk, junction } do
		local instruction = if online then "NO. 6 ONLINE" else "FIT GOVERNOR AT NO. 6"
		assert(board.Text:find(instruction, 1, true), "incorrect governor handoff")
		assert(not board.Text:find(if online then "FIT GOVERNOR" else "ONLINE"), "stale governor instruction")
	end
end
checkReturn(duty, words, false)
assert(words.Text:find("AT REST") and duty.Text:find("VIGIL"), "watch reset by shipment")
for _, teardown in cleanup do
	teardown()
end
assert(not onStage and not onPlan and disconnects == 1, "stale refinery listener or repeated disconnect")
local late = load("fresh/Ordo.luau")(root, g, site)
local lateCourt = watch(late)
local arrival = late["Shift directions"].SurfaceGui.TextLabel
local turn = late["Lease turn"].SurfaceGui.TextLabel
checkReturn(arrival, turn, false)
checkStacks(late, false)
assert(arrival.Text:find("OVERRIDE"), "new watch lost its override")
root:SetAttribute("PerdidoPlan", 1)
onPlan()
assert(not late:FindFirstChild("Perdido shift"), "crew arrived before governor")
step(1.25)
partner.Parent = nil
crew[2] = actor(2, hand + V(2, 0, 0))
crew[1].Character.Position = relay.panel.Parent.CFrame.Position
relay.deliver(crew[1])
assert(root:GetAttribute("GovernorStage") == "online" and relay.paid() == 8, "lost governor handoff")
onStage()
checkReturn(arrival, turn, true)
checkStacks(late, true)
step(1.5)
assert(crew[1].Character.Health == 100 and crew[2].Character.Health == 100, "hit after leaving for Strawn")
crew[1].Character.Position = hand
step(1.25)
step(0.16)
assert(crew[1].Character.Health == 92 and lateCourt["Vesper 08"].Pulse.Transparency < 1, "missing pulse")
crew[1].Parent = nil
crew[1] = actor(1, hand)
shutdown(late, lateCourt)
assert(crew[1].Character.Health == 100 and crew[2].Character.Health == 100, "stale pulse after rejoining")
assert(relay.paid() == 8, "override changed crew reward")
checkReturn(arrival, turn, true)
assert(turn.Text:find("AT REST"), "stale late override")
checkStacks(late, true)
local function deployment(zone, role, text)
	local shift = zone["Perdido shift"]
	onPlan()
	assert(
		zone["Perdido shift"] == shift and #shift:GetChildren() == 4 and shift[role],
		"wrong or duplicate assignment"
	)
	assert(zone["Chapter name"].SurfaceGui.TextLabel.Text:find(text, 1, true), "wrong deployment label")
	for _, asset in shift:GetChildren() do
		local staff = asset.Name == "Sorter" or asset.Name == "Loader" or asset.Name == "Tank operator" or asset.Name == "Reserve guard"
		assert(asset:HasTag("DistrictStaff") == staff, "wrong staff tag on " .. asset.Name)
		if staff then
			assert(asset.ModelStreamingMode == rb.Enum.ModelStreamingMode.Atomic, "partial actor")
			assert(asset:GetAttribute("DistrictRole") == asset.Name, "wrong staff role")
			assert(asset:GetAttribute("DistrictFaction") == 5, "wrong SPECIAL faction")
		end
		local pivot = asset:GetPivot().Position
		assert(math.abs(pivot.Y - sample(pivot.X, pivot.Z).Y) < 0.01, "ungrounded " .. asset.Name)
		for _, p in asset:GetChildren() do
			assert(not p.CanCollide and not p.CanQuery and not p.CanTouch, "blocked route")
			local r = p.Size.Magnitude / 2
			assert(p.CFrame.X - site.x > 10 + r and p.CFrame.Z - site.z < -22 - r, "crate or desk approach")
			for _, wall in walls do
				local q = wall.cf:PointToObjectSpace(p.CFrame.Position)
				local h = wall.size / 2
				assert(
					math.abs(q.X) > h.X + r or math.abs(q.Y) > h.Y + r or math.abs(q.Z) > h.Z + r,
					asset.Name .. " intersects " .. wall.name
				)
			end
		end
	end
	return shift
end
local works = deployment(late, "Sorter", "1 LESS SCRAP")
root:SetAttribute("PerdidoPlan", 0)
onPlan()
assert(not works.Parent and late["Chapter name"].SurfaceGui.TextLabel.Text == "ORDO MACHINA", "stale works")
root:SetAttribute("PerdidoPlan", 2)
onPlan()
local reserve = deployment(late, "Reserve tank", "+2 WITH REACTOR")
checkReturn(arrival, turn, true)
root:SetAttribute("GovernorStage", "deliver")
onStage()
assert(not reserve.Parent, "reserve before delivery")
root:SetAttribute("GovernorStage", "online")
local restored = load("fresh/Ordo.luau")(root, g, site)
checkStacks(restored, true)
deployment(restored, "Tank operator", "BREACH +1")
print("PASS Perdido feedstock and reserve shifts, grounding, clearance, cleanup and late restore")
print("PASS shared shipment, live and restored stack power, return during pulse and sign cleanup")
