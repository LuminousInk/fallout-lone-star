local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local env = table.clone(rb)
local function load(path)
	return luau.load(fs.readFile(path), { environment = env })()
end
local slots = require("../fresh/Slots")(load("src/shared/WorldBibleCatalog.luau"))
local cfg = require("../fresh/Plan")(slots)
local site = slots[7]
local noise = require("../strawn-world/WastelandNoise")
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local V, F = rb.Vector3.new, rb.CFrame.new
local function sample(x, z)
	return V(x, noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height, z)
end
-- Ground.put seats the crate and van at different depths along the terrain normal.
-- Lune supplies the terrain hit and transforms for the stock models.
local ground = require("./helpers/job-ground")(bank, sample)
local walls = {}
local props = {}
local function put(parent, key, x, z, yaw, scale, mode)
	if parent.Name == "Valet water desk" then
		return ground.put(parent, key, x, z, yaw, scale, mode)
	end
	local item = { name = key, size = bank[key]:GetAttribute("Span") * scale }
	if key == "NewsRack" then
		item.glass = bank.NewsRack.glass:Clone()
		item.glass.Parent = parent
	elseif parent.Name == "Pruitt Express" then
		item.case = rb.Instance.new("Part")
		item.case.Name = key
		item.case.Size = item.size
		item.case.Parent = parent
	end
	function item:PivotTo(cf)
		self.cf = cf * F(0, self.size.Y / 2, 0)
		if self.case then
			self.case.CFrame = self.cf
		end
	end
	item:PivotTo(F(sample(x, z)) * rb.CFrame.Angles(0, math.rad(yaw), 0))
	table.insert(props, item)
	if mode == "solid" or mode == "building" then
		table.insert(walls, item)
	end
	return item
end
-- Ground.required hits the ravine water surface before its bed.
local waterline = -28
local g = {
	bed = function(x, z)
		return sample(x, z).Y
	end,
	required = function(x, z)
		return V(x, math.max(waterline, sample(x, z).Y), z)
	end,
	put = put,
}
local changed, waterChanged
rb.implementMethod("Model", "GetAttributeChangedSignal", function(_, key)
	assert(key == "FieldStep" or key == "SinkholePlan", "unexpected desk signal")
	return {
		Connect = function(_, fn)
			if key == "SinkholePlan" then
				waterChanged = fn
				return {}
			end
			changed = fn
			return {
				Disconnect = function()
					changed = nil
				end,
			}
		end,
	}
end)
-- Record the real departure requests, advancing each directly to its destination.
local departures = {}
env.TweenInfo = {
	new = function(seconds)
		return seconds
	end,
}
env.game = {
	GetService = function(_, service)
		assert(service == "TweenService", "unexpected service " .. service)
		return {
			Create = function(_, item, seconds, goal)
				assert(seconds > 0 and not departures[item], "duplicate or instant departure")
				return {
					Play = function()
						departures[item] = goal.CFrame.Position - item.CFrame.Position
						item.CFrame = goal.CFrame
					end,
				}
			end,
		}
	end,
}
local model = load("fresh/Sinkhole.luau")(rb.Instance.new("Workspace"), g, site)
local vesselProps = #props
local submerged = 0
for _, obj in model:GetChildren() do
	if obj.Name == "Anchorage" then
		local center = obj.CFrame.Position
		local rock = sample(center.X, center.Z).Y
		assert(center.Y - obj.Size.Y / 2 < rock, "bridge anchored to water surface")
		if rock < waterline - 4 then
			submerged += 1
		end
	end
end
assert(submerged >= 4, "missing flooded footings")
local entries = require("../fresh/DistrictPlan")(load("fresh/SinkholeBlocks.luau"), site, cfg.roads)
load("fresh/DistrictKit.luau")(model, { put = ground.put, required = g.required }, site, entries)
-- Use the real baggage counter. Lune stores Position independently of CFrame.
local marquee, keyBoard
for _, p in model:GetChildren() do
	if p.Name == "Glass" then
		p.Position = p.CFrame.Position
	elseif p.Name == "Route" and p.CFrame.X < site.x then
		marquee = p:FindFirstChildWhichIsA("TextLabel", true)
	elseif p.Name == "Route" then
		keyBoard = p:FindFirstChildWhichIsA("TextLabel", true)
	end
end
load("fresh/Valet.luau")(model, ground, site)
for _, p in model:GetDescendants() do
	if p:IsA("BasePart") and p.CanCollide then
		table.insert(walls, { name = p.Name, cf = p.CFrame, size = p.Size })
	end
end

local function check(x, z, h)
	local pos = V(site.x + x, h + 3.5, site.z + z)
	for _, w in walls do
		if math.abs(w.cf.X - pos.X) > w.size.Magnitude / 2 + 2 then
			continue
		end
		local q = w.cf:PointToObjectSpace(pos)
		if
			math.abs(q.X) < w.size.X / 2 + 2
			and math.abs(q.Y) < w.size.Y / 2 + 2
			and math.abs(q.Z) < w.size.Z / 2 + 2
		then
			error(string.format("%s blocks path at (%0.1f, %0.1f)", w.name, x, z))
		end
	end
end
local points = { { 94, -47 }, { 52, -43 }, { 27, -15 }, { 9, 24 }, { -64, 104 }, { -122, 110 } }
local max = 0
for i = 2, #points do
	local a, b = points[i - 1], points[i]
	local n = math.ceil(math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2))
	local prev
	for j = 0, n do
		local x, z = a[1] + (b[1] - a[1]) * j / n, a[2] + (b[2] - a[2]) * j / n
		local h = sample(site.x + x, site.z + z).Y
		if prev then
			max = math.max(max, math.abs(h - prev))
		end
		prev = h
		check(x, z, h)
	end
end
assert(max < 0.55, "Steep approach at the valet")
local deck = model:GetAttribute("DeckY")
local start = sample(site.x + 35, site.z).Y - 0.28
for x = 35, 866 do
	local h = start + (deck - start) * math.min(1, (x - 35) / 62)
	check(x, 0, h)
	local supported = false
	for _, w in walls do
		if math.abs(w.cf.X - site.x - x) > w.size.Magnitude / 2 then
			continue
		end
		local q = w.cf:PointToObjectSpace(V(site.x + x, h - 0.2, site.z))
		if math.abs(q.X) <= w.size.X / 2 and math.abs(q.Y) <= w.size.Y / 2 and math.abs(q.Z) <= w.size.Z / 2 then
			supported = true
			break
		end
	end
	assert(supported, "Bridge gap at " .. x)
end
print("Sinkhole: Last Fare corridor clear, max rise", max, "bridge support and clearance OK")

local function walk(segments)
	for i = 2, #segments do
		local a, b = segments[i - 1], segments[i]
		local n = math.ceil((b - a).Magnitude)
		for j = 0, n do
			local v = a:Lerp(b, j / n)
			check(v.X, v.Z, deck + v.Y)
			local feet = V(site.x + v.X, deck + v.Y - 0.22, site.z + v.Z)
			local support = false
			for _, w in walls do
				if math.abs(w.cf.X - feet.X) > w.size.Magnitude / 2 then
					continue
				end
				local pt = w.cf:PointToObjectSpace(feet)
				if
					math.abs(pt.X) < w.size.X / 2
					and math.abs(pt.Y) < w.size.Y / 2
					and math.abs(pt.Z) < w.size.Z / 2
				then
					support = true
					break
				end
			end
			assert(support, string.format("Missing support at %.1f %.1f %.1f", v.X, v.Y, v.Z))
		end
	end
end
walk({
	V(341, 0, 0),
	V(341, 0, 43),
	V(346, 0, 43),
	V(387, 17, 43),
	V(393, 17, 43),
	V(393, 17, 30),
	V(399, 17, 30),
	V(435, 34, 30),
	V(440, 34, 30),
	V(440, 34, 20),
	V(411, 34, 20),
})
walk({ V(393, 17, 30), V(394.5, 17, 30), V(394.5, 17, -3), V(432, 17, -3) })
walk({ V(416, 0, 0), V(416, 0, -7) })
walk({ V(866, 0, 0), V(873, 0, 0), V(873, 0, -24), V(906, 0, -24), V(906, 0, 24), V(873, 0, 24), V(873, 0, 0) })
-- A crew coming from the east flats can cross the fault on foot without
-- jumping the intake fence, swimming the canal or dropping from the deck.
local shore = sample(site.x + 1140, site.z).Y - 0.22
assert(math.abs(shore - deck) < 0.35 * 96, "steep service crossing")
walk({ V(906, 0, -24), V(914, 0, -24), V(914, 0, 0), V(1044, 0, 0), V(1140, shore - deck, 0) })
for _, z in { -3, 3 } do
	walk({ V(920, 0, z), V(1044, 0, z), V(1140, shore - deck, z) })
end
-- Follow the actual painted lines, including the narrow back alley.
local reached = {}
local function trace(x, z)
	local id = x .. "/" .. z
	if reached[id] then
		return
	end
	reached[id] = true
	for _, road in cfg.roads do
		if not road.isDirt then
			continue
		end
		local ax, az, bx, bz = road.ax - site.x, road.az - site.z, road.bx - site.x, road.bz - site.z
		if bx == x and bz == z then
			ax, az, bx, bz = bx, bz, ax, az
		end
		if ax ~= x or az ~= z or reached[bx .. "/" .. bz] then
			continue
		end
		local steps = math.ceil(math.sqrt((bx - x) ^ 2 + (bz - z) ^ 2))
		local previous
		for j = 0, steps do
			local u, v = x + (bx - x) * j / steps, z + (bz - z) * j / steps
			local h = sample(site.x + u, site.z + v).Y
			assert(h > waterline and (not previous or math.abs(h - previous) < 0.55), "broken east street")
			check(u, v, h)
			previous = h
		end
		trace(bx, bz)
	end
end
trace(1140, 0)
assert(reached["1520/0"] and reached["1196/-182"] and reached["1204/125"], "missing street link to bridge")
-- Trace to the painted face, not the center of the panel. A post can obscure
-- a word even when the center and both ends of the board are in the clear.
local blockers = table.clone(props)
for _, p in model:GetDescendants() do
	if p:IsA("BasePart") then
		table.insert(blockers, { name = p.Name, cf = p.CFrame, size = p.Size, part = p })
	end
end
local function intersects(w, eye, ray)
	local o = w.cf:PointToObjectSpace(eye)
	local d = w.cf:VectorToObjectSpace(ray)
	local near, far = 0, 1
	for _, axis in { "X", "Y", "Z" } do
		local r = w.size[axis] / 2
		if math.abs(d[axis]) < 1e-5 then
			if math.abs(o[axis]) > r then
				return false
			end
		else
			local a, b = (-r - o[axis]) / d[axis], (r - o[axis]) / d[axis]
			near, far = math.max(near, math.min(a, b)), math.min(far, math.max(a, b))
			if near > far then
				return false
			end
		end
	end
	return true
end
local function readSign(name, x, z, face, cue)
	local sign = model[name]
	local floor = if x >= 1140 or x < 35 then sample(site.x + x, site.z + z).Y else deck
	local eye = V(site.x + x, floor + 4.5, site.z + z)
	local offset = eye - sign.CFrame.Position
	local side = if face == rb.Enum.NormalId.Back then 1 else -1
	assert(-side * sign.CFrame.LookVector:Dot(offset.Unit) > 0.5, name .. " faces away")
	local paint
	for _, gui in sign:GetChildren() do
		if gui:IsA("SurfaceGui") and gui.Face == face then
			paint = gui
		end
	end
	assert(paint and paint.TextLabel.Text:find(cue, 1, true) and offset.Magnitude < paint.MaxDistance, name)
	for _, u in { -0.4, -0.275, 0, 0.275, 0.4 } do
		local goal = sign.CFrame:PointToWorldSpace(V(sign.Size.X * u, 0, side * sign.Size.Z / 2))
		local ray = goal - eye
		for step = 1, ray.Magnitude, 3 do
			local p = eye + ray.Unit * step
			assert(p.Y > sample(p.X, p.Z).Y, name .. " behind terrain")
		end
		for _, w in blockers do
			if
				w.cf == sign.CFrame
				or math.abs(w.cf.X - (eye.X + goal.X) / 2) > (math.abs(ray.X) + w.size.Magnitude) / 2
			then
				continue
			end
			assert(not intersects(w, eye, ray), name .. " hidden at " .. x .. " by " .. w.name)
		end
	end
end
local front, back = rb.Enum.NormalId.Front, rb.Enum.NormalId.Back
readSign("East bank sign", 1275, 4, back, "VALET")
readSign("East bank sign", 1200, 19, back, "VALET")
readSign("East bank sign", 1044, 0, back, "SALOON")
readSign("East bank sign", 914, 0, front, "FLATS")
for _, z in { -24, 24 } do
	readSign("Water fork", 914, z, back, "NINETY TWO")
end
readSign("Saloon stairs", 440, 0, back, "←  BAR")
readSign("Saloon stairs", 306, 0, front, "UPPER DECK")
readSign("Boarding gate", 416, 0, back, "VALET")
readSign("Boarding gate", 178, 0, back, "KEYS")
print("PASS east street turn, service crossing, both registry paths, saloon stairs and valet sightlines")

print("PASS both upper ramps, bar, hatch and water circuit")
local exits = 0
for _, ladder in model:GetChildren() do
	if ladder.Name ~= "Rescue ladder" then
		continue
	end
	local cf = ladder.CFrame
	local x, z = cf.X - site.x, cf.Z - site.z
	assert(ladder:IsA("TrussPart") and ladder.CanCollide and ladder.Anchored, "unusable rescue ladder")
	assert(math.abs(cf.Y + ladder.Size.Y / 2 - deck) < 0.01, "raised ladder lip")
	assert(cf.Y - ladder.Size.Y / 2 <= waterline - 6 and sample(cf.X + 3, cf.Z).Y < waterline - 6, "dry exit")
	for h = waterline - 4, deck do
		check(x + 3.1, z, h)
	end
	walk({ V(x, 0, z), V(x - 5.5, 0, z), V(x - 5.5, 0, 0) })
	exits += 1
end
assert(exits == 2, "missing rescue landing")
print("PASS submerged rescue ladders, climb clearance and both returns to the bridge")

local clerks, spouts = 0, 0
-- Inspect cargo installed by Shaft 92 separately from street-level props.
for i = 1, vesselProps do
	local item = props[i]
	local x, z = item.cf.X - site.x, item.cf.Z - site.z
	local base = item.cf.Y - item.size.Y / 2
	if x > 300 then
		local height = if x > 800 then 0 elseif z > -20 then 17 else 0
		if item.name == "Pump" then
			spouts += 1
			assert(math.abs(base - deck - 5.4) < 0.01 and math.abs(z + 33.2) < 0.01, "missing filter tap")
		else
			assert(math.abs(base - deck - height) < 0.01, "floating deck item " .. item.name)
			if x > 800 then
				assert((x - 890) ^ 2 + z ^ 2 < 50 ^ 2, "cargo outside intake")
			else
				assert(x > 350 and x < 510 and math.abs(z) < 35, "cargo outside saloon")
			end
			if item.name == "Scrapper" then
				clerks += 1
			end
		end
	end
end
assert(clerks == 3 and spouts == 2, "missing water staff or fixtures")
assert(
	model["Water fork"].CFrame.LookVector.X < -0.99 and model["Sealed 92"].CFrame.Y > deck,
	"missing shaft direction"
)
print("PASS saloon crew and water trade, mounted taps and shaft signs")

local claim, keys
for _, p in model:GetChildren() do
	if p.Name == "Claim board" then
		local label = p:FindFirstChildWhichIsA("TextLabel", true)
		if p.CFrame.X < site.x then
			claim = label
		else
			keys = label
		end
	end
end
local signs = { keyBoard }
for _, v in { { "North fares", rb.Enum.NormalId.Front }, { "West fares", rb.Enum.NormalId.Left } } do
	local sign = model[v[1]]
	assert(sign.Paint.Face == v[2] and sign.Paint.TextLabel.Text:find("KEYS"), "missing inbound directions")
	table.insert(signs, sign.Paint.TextLabel)
end
assert(
	model.glass.Paint.Face == rb.Enum.NormalId.Right
		and model.glass.CFrame.RightVector.Z > 0.99
		and model.glass.Paint.TextLabel.Text:find("PRUITT"),
	"newsstand facing"
)
local function approach(x, z, tx, tz)
	for k = 0, 100 do
		local u, v = x + (tx - x) * k / 100, z + (tz - z) * k / 100
		check(u, v, sample(site.x + u, site.z + v).Y)
	end
end
-- The eastern coach leaves room to walk behind it and pass on either lane.
local coach
for _, p in model:GetChildren() do
	if p.Name == "Bus" and p:GetPivot().X > site.x + 1100 then
		coach = p:GetPivot()
	end
end
assert(coach, "missing east coach")
local depth = sample(coach.X, coach.Z).Y - coach.Y
assert(depth > 0 and depth < 1, "east coach floating or buried")
for _, offset in { -5, 0, 5 } do
	approach(1196 + offset, -182, 1200 + offset, 19)
end
approach(1174, -165, 1174, -135)
approach(1200, 19, 1167, 4)
print("PASS east coach stop, boulevard lanes and intake turn")
local westRoad
local approaches = 0
for _, road in cfg.roads do
	if not road.isDirt and road.bx == site.x and road.bz == site.z then
		local direction = V(road.ax - site.x, 0, road.az - site.z).Unit
		local entry = direction * 160
		approach(entry.X, entry.Z, 0, 0)
		if direction.X < 0 then
			westRoad = direction
		end
		approaches += 1
	end
end
assert(approaches == 2 and westRoad, "missing inbound roads")
-- Pass the western cross street in both lanes, then sight the
-- stripped pickup from the Webb road and the tenement row.
local side = V(-westRoad.Z, 0, westRoad.X)
for _, offset in { -7, 0, 7 } do
	local a, b = westRoad * 610 + side * offset, westRoad * 160 + side * offset
	approach(a.X, a.Z, b.X, b.Z)
end
local wreck
for _, p in model:GetChildren() do
	if p.Name == "Stripped" and p:GetPivot().X < site.x then
		wreck = p:FindFirstChildWhichIsA("BasePart")
	end
end
assert(wreck, "missing west junction pickup")
for _, distance in { 590, 410 } do
	local pos = westRoad * distance
	local eye = sample(site.x + pos.X, site.z + pos.Z) + V(0, 4.5, 0)
	local ray = wreck.CFrame.Position - eye
	for step = 1, ray.Magnitude do
		local p = eye + ray.Unit * step
		assert(p.Y > sample(p.X, p.Z).Y, "pickup behind rise")
	end
	for _, w in blockers do
		if w.part ~= wreck then
			assert(not intersects(w, eye, ray), "pickup hidden by " .. w.name)
		end
	end
end
print("PASS Webb highway lanes and west junction pickup sightlines in both directions")
approach(0, 0, 27, -15)
approach(-85, 106, -85, 97)
approach(9, 24, 35, 0)
-- Sweep the painted 16-stud lane through the receiving turn to the buyer.
local bx, bz, bayRadius = require("../fresh/TruckFreight").zone(slots, 3)
local berth = V(bx - site.x, 0, bz - site.z)
local bend = V(-64, 0, 104)
local inbound = V(9, 0, 24)
local along = (bend - inbound).Unit
local across = V(along.Z, 0, -along.X)
assert((berth - bend).Magnitude < bayRadius, "valet turn outside freight zone")
for lane = -6, 6, 3 do
	local a, b = inbound + across * lane, bend + across * lane
	approach(a.X, a.Z, b.X, b.Z)
end
local function checkBay(district, state)
	local paint = district["Freight bay"].Paint
	local strip = district["Bay light"]
	assert(paint.TextLabel.Text == "FREIGHT " .. state and paint.LightInfluence == 0, "stale or dim freight sign")
	assert(strip.Material == rb.Enum.Material.Neon and strip.Color == paint.TextLabel.TextColor3, "bay light mismatch")
	return strip.Color
end
local locked = checkBay(model, "LOCKED")
readSign("Freight bay", 0, 0, front, "FREIGHT LOCKED")
readSign("Freight bay", -25, 61, front, "FREIGHT LOCKED")
print("PASS freight turn clearance and incoming bay sign from junction and approach")
local gate = model["Boarding gate"]
assert(gate.CFrame.LookVector.X < -0.99 and gate.CFrame.Y - gate.Size.Y / 2 > deck + 9, "boarding gate clearance")
local tram = model["Pruitt Express"]
local tray = tram["Baggage tray"]
local startTray = tray.CFrame
local pickup = tram.Traveler.CFrame.Position
local lamp = tram["Dispatch lamp"]
local idle = lamp.Color
-- FieldJobs selects the actual stop in the loaded district. Dispatch its
-- changes to both the baggage counter and the prompt observers under Lune.
local prompts, observers, zone = {}, {}, {}
function zone:GetDescendants()
	return model:GetDescendants()
end
function zone:SetAttribute(key, value)
	model:SetAttribute(key, value)
	changed()
	for _, fn in observers do
		fn()
	end
end
function zone:GetAttributeChangedSignal(key)
	assert(key == "FieldStep", "unexpected Shaft 92 job signal")
	return {
		Connect = function(_, fn)
			table.insert(observers, fn)
			return {}
		end,
	}
end
local jobsEnv = table.clone(rb)
jobsEnv.Instance = {
	new = function()
		return { Destroying = { Once = function() end } }
	end,
}
local install = luau.load(fs.readFile("fresh/FieldJobs.luau"), { environment = jobsEnv })()
local paid = 0
install(zone, site, function(target, title, action, trigger, radius)
	assert(title == "Last Fare" and radius == 12, action)
	local key = rb.Instance.new("ProximityPrompt")
	key.MaxActivationDistance = radius
	key.Parent = target:FindFirstChildWhichIsA("BasePart")
	table.insert(prompts, { key = key, trigger = trigger })
	return key
end, function(amount)
	paid += amount
end)
local function use(step, name, stop)
	local prompt = assert(prompts[step], "missing Last Fare prompt")
	local key = prompt.key
	local part = key.Parent
	assert(key.Enabled and not key.RequiresLineOfSight and part.Parent.Name == name, "inactive " .. name)
	local floor = sample(site.x + stop[1], site.z + stop[2])
	local eye = floor + V(0, 4.5, 0)
	local goal = part.CFrame.Position
	assert((floor + V(0, 3, 0) - goal).Magnitude <= key.MaxActivationDistance, name .. " out of range")
	for i = 0, 12 do
		local p = eye:Lerp(goal, i / 12)
		assert(p.Y > sample(p.X, p.Z).Y, "buried " .. name)
	end
	for _, w in blockers do
		if w.part ~= part then
			assert(not intersects(w, eye, goal - eye), name .. " hidden by " .. w.name)
		end
	end
	prompt.trigger({}, key)
end
assert(marquee.Text:find("VALET") and claim.Text:find("LOST"), "claim opens prematurely")
use(1, "Crate", points[1])
assert(checkBay(model, "LOCKED") == locked, "early buyer signal")
local waiting = lamp.Color
assert(waiting ~= idle and not next(departures) and not tram:FindFirstChild("Crate"), "early baggage departure")
for _, sign in signs do
	assert(sign.Text:find("VAN AT VALET"), "stale arrival cue")
end
assert(marquee.Text:find("VAN") and claim.Text:find("LOST"), "missing van direction")
use(2, "Van", points[#points])
local open = checkBay(model, "OPEN")
assert(open ~= locked, "unchanged bay light")
readSign("Freight bay", -25, 61, front, "FREIGHT OPEN")
assert(paid == 8 and not prompts[2].key.Enabled, "luggage handoff")
print("PASS Last Fare crate and van prompt sightlines, range and handoff")
for _, sign in signs do
	assert(sign.Text:find("VAULT 39"), "completed job still advertised")
end
assert(
	marquee.Text:find("CHECKED IN") and marquee.Text:find("SALOON") and claim.Text:find("RECEIVED"),
	"missing claim receipt or saloon direction"
)
assert(keys.Text == "LAST  FERRY" and not changed, "wrong kiosk or leaked listener")
print("PASS inbound paths, newsstand, three key boards and luggage receipt")
local delivery = tram.Traveler.CFrame.Position
local travel = delivery - pickup
assert(travel.X > 390 and lamp.Color ~= waiting, "missing steamer delivery")
local cases = 0
for _, p in tram:GetChildren() do
	if p:IsA("BasePart") then
		assert((departures[p] - travel).Magnitude < 0.01, "stranded " .. p.Name)
		if p.Name == "Crate" then
			cases += 1
			local offset = tray.CFrame:PointToObjectSpace(p.CFrame.Position)
			assert(math.abs(offset.Y - (p.Size.Y + tray.Size.Y) / 2) < 0.01, "floating luggage")
			assert(
				math.abs(offset.X) + p.Size.X / 2 <= tray.Size.X / 2
					and math.abs(offset.Z) + p.Size.Z / 2 <= tray.Size.Z / 2,
				"overhang"
			)
		end
	end
end
assert(cases == 2, "wrong luggage count")
local west, east, roof
for _, p in model:GetChildren() do
	if p.Name == "Baggage sheave" then
		if p.CFrame.X < site.x then
			west = p.CFrame.Position
		else
			east = p.CFrame.Position
		end
	elseif p.Name == "Toll roof" and p.CFrame.X < site.x then
		roof = p
	end
end
for j = 0, 100 do
	local axle = pickup:Lerp(delivery, j / 100)
	assert((axle - west):Cross((east - west).Unit).Magnitude < 0.01, "off the line")
	local center = startTray.Position:Lerp(tray.CFrame.Position, j / 100)
	local floor = center.Y - tray.Size.Y / 2
	if center.X < roof.CFrame.X + roof.Size.X / 2 + tray.Size.X / 2 then
		assert(floor > roof.CFrame.Y + roof.Size.Y / 2, "tram catches roof")
	end
	assert(floor - sample(center.X, center.Z).Y > 10, "tram catches terrain")
end
print("PASS Pruitt Express dispatch, two supported cases and overhead clearance")
local function checkDesk(district, role, news, office)
	local desk = district["Valet water desk"]
	local sign = district["Water allocation"]
	assert(sign.Paint.TextLabel.Text == district["Water office"].Paint.TextLabel.Text, "stale allocation above staff")
	assert(sign.Paint.Face == rb.Enum.NormalId.Back and not sign.CanCollide, "van approach obstructed")
	local lens = district["Office light"]
	assert(lens.SpotLight.Face == rb.Enum.NormalId.Bottom and math.abs(sign.CFrame.Y - lens.CFrame.Y - 1.65) < 0.01, "desk lighting")
	waterChanged()
	assert(
		district["Valet water desk"] == desk and #desk:GetChildren() == 5 and desk[role],
		"missing or duplicate crew"
	)
	assert(district.glass.Paint.TextLabel.Text:find(news, 1, true), "wrong water headline")
	assert(district["Water office"].Paint.TextLabel.Text:find(office, 1, true), "wrong water allocation")
	for _, asset in desk:GetChildren() do
		local actor = asset:FindFirstChild("UpperTorso") ~= nil
		assert(asset:HasTag("DistrictStaff") == actor, "wrong desk staff tag")
		if actor then
			assert(asset:GetAttribute("DistrictRole") == asset.Name, "wrong desk role")
			assert(asset:GetAttribute("DistrictFaction") == 7, "wrong SPECIAL faction")
			assert(asset.ModelStreamingMode == rb.Enum.ModelStreamingMode.Atomic, "partial desk rig")
		end
		local at = asset:GetPivot().Position
		assert(math.abs(at.Y - sample(at.X, at.Z).Y) < 0.01 and at.Y > waterline, "ungrounded " .. asset.Name)
		for _, part in asset:GetChildren() do
			assert(not part.CanCollide and not part.CanTouch and not part.CanQuery, "solid desk prop")
			local r = part.Size.Magnitude / 2
			assert(
				part.CFrame.Z - site.z + r < 97 and part.CFrame.X - site.x + r < -108,
				"encroaching on claim or path"
			)
			for _, w in blockers do
				local d = w.cf:PointToObjectSpace(part.CFrame.Position)
				local h = w.size / 2
				assert(
					math.abs(d.X) > h.X + r or math.abs(d.Y) > h.Y + r or math.abs(d.Z) > h.Z + r,
					asset.Name .. " hits " .. w.name
				)
			end
		end
	end
	return desk
end
local baseline = #model:GetDescendants()
local headline = model.glass.Paint.TextLabel.Text
model:SetAttribute("SinkholePlan", 1)
waterChanged()
local contract = checkDesk(model, "Shipping clerk", "+4 CAPS", "WATER CONTRACT")
model:SetAttribute("SinkholePlan", 2)
waterChanged()
local cistern = checkDesk(model, "Public tank", "+1 RESIDENT PER WIN", "OPEN CISTERN")
assert(not contract.Parent and checkBay(model, "OPEN") == open, "stale water contract")
model:SetAttribute("SinkholePlan", 0)
waterChanged()
assert(
	not cistern.Parent and #model:GetDescendants() == baseline and model.glass.Paint.TextLabel.Text == headline,
	"stale cistern"
)
local restored = load("fresh/Sinkhole.luau")(rb.Instance.new("Folder"), g, site)
restored:SetAttribute("SinkholePlan", 2)
waterChanged()
assert(not restored:FindFirstChild("Valet water desk"), "crew arrived before handoff")
restored:SetAttribute("FieldStep", 3)
changed()
checkDesk(restored, "Traveler", "WITH A BED AND WATER", "OPEN CISTERN")
print("PASS water contract and open cistern, grounded crews, clear claim aisle, reset and late restore")
assert(checkBay(restored, "OPEN") == open and not changed, "saved buyer did not reopen")
print("PASS freight sign and light on handoff and direct restore")

-- Freight route 3 serves Sinkhole (save slot 7). Use the pre-handoff collision snapshot.
require("./helpers/bypass-site")(3, slots, walls)
