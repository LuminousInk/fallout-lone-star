-- Measure the real four-stud grid and shipped mill, without Studio physics.
local rb, fs = require("@lune/roblox"), require("@lune/fs")
local load = require("@lune/luau").load
local placePath = require("@lune/process").args[1] or "build/local-play.rbxl"
local place = rb.deserializePlace(fs.readFile(placePath))
local service = place:GetService("ServerScriptService")
local folder = service.Strawn
local env = table.clone(rb)
local function read(item)
	return load(item.Source, { environment = env })()
end
local V = rb.Vector3.new
local slots = read(folder.Slots)(read(service.Bible))
local cfg = read(folder.Plan)(slots)
local noise = read(service.world.WastelandNoise)
local site = read(folder.MawMill)
local bank = place:GetService("ServerStorage").Salvage
assert(slots[9].key == "rustmaw" and #cfg.pads == 0, "legacy slot or terrain pads")
local sample = require("./helpers/terrain-grid")(noise, cfg)
local function height(pos)
	return sample(pos.X, pos.Z).Y
end
local origin = V(site.x, 0, site.z)
local entry = V(slots[9].x, 0, slots[9].z)
local mouth = math.atan2((entry.Z - site.z) / 0.91, entry.X - site.x)
local function point(t)
	local theta = mouth + t * math.pi * 2
	return origin + V(math.cos(theta), 0, 0.91 * math.sin(theta)) * (114 + 94 * t)
end
local peakGrade, peakBank = 0, 0
local pickup = bank.Pickup:GetAttribute("Span")
local axle, track = pickup.Z * 0.31, pickup.X * 0.42
local function check(p, dir)
	local side = dir:Cross(V(0, 1, 0))
	assert(noise.HaulClearance(p.X, p.Z, 0), "debris on the haul bench")
	for _, offset in { -5, 0, 5 } do
		local q = p + side * offset
		local grade = math.abs(height(q + dir * axle) - height(q - dir * axle)) / (2 * axle)
		local bankSlope = math.abs(height(q + side * track) - height(q - side * track)) / (2 * track)
		peakGrade = math.max(peakGrade, grade)
		peakBank = math.max(peakBank, bankSlope)
	end
end
for i = 0, 3200 do
	local t = i / 800
	check(point(t), (point(t + 0.001) - point(t - 0.001)).Unit)
end
local lip = point(4)
for i = 0, 160 do
	check(entry:Lerp(lip, i / 160), (lip - entry).Unit)
end
assert(peakGrade < 0.35 and peakBank < 0.35, "haul road too steep")
local floor = height(origin)
local rim = height(origin - V(600, 0, 0))
assert(floor > -62 and rim - floor > 140, "lost mine depth or missing voxels")
for i = 0, 4 do
	local p = point(i)
	local a = noise.SampleColumn(p.X, p.Z, cfg.seed, cfg.craters, {}, {}, cfg.biomes)
	local b = noise.SampleColumn(p.X, p.Z, cfg.seed, cfg.craters, cfg.roads, {}, cfg.biomes)
	assert(a.height == b.height and b.dirtRoadMask == 1, "missing bench or highway cut")
end
print(
	string.format(
		"PASS four haul turns, west rim to floor %.1f studs, peak axle grade %.3f and cross slope %.3f",
		rim - floor,
		peakGrade,
		peakBank
	)
)

local root = rb.Instance.new("Folder")
local ground = require("./helpers/job-ground")(bank, sample)
local timer, trigger, key
local paid = 0
env.workspace = root
env.task = {
	delay = function(seconds, fn)
		assert(not timer and seconds == 90, "duplicate cooldown")
		timer = fn
	end,
}
local claim = read(folder.SalvageClaim)
local mill = site.build(root, ground, function(box, name)
	assert(not trigger and name == site.name, "incorrect mill reward")
	key = rb.Instance.new("ProximityPrompt")
	key.Parent = box
	key.Enabled = true
	trigger = claim(box, function(amount)
		paid += amount
	end, 4, 90)
end)
trigger({}, key)
trigger({}, key)
assert(paid == 4 and timer and not key.Enabled, "duplicate ore award")
timer()
assert(key.Enabled, "reward did not reset")
local buckets = 0
local footings, drums, hooks = 0, 0, 0
local landmarks = { mill.Pivot, mill["Stack lip"], mill["Hoist axle"] }
assert(mill["Hoist axle"].CFrame.Y > rim + 35, "headframe below rim")
for _, obj in mill:GetDescendants() do
	if obj:IsA("BasePart") and obj.Name == "Bucket" then
		buckets += 1
		assert(obj.CFrame.Y - height(obj.CFrame.Position) > 8, "bucket buried")
	elseif obj.Name == "Pier" then
		assert(obj.CFrame.Y - obj.Size.Z * 0.5 < height(obj.CFrame.Position), "floating pier")
	elseif obj.Name == "Hoist footing" or obj.Name == "Winch bed" then
		if obj.Name == "Hoist footing" then
			footings += 1
		end
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				local corner = obj.CFrame * (obj.Size * V(x, -1, z) / 2)
				assert(corner.Y < height(corner), "floating " .. obj.Name)
			end
		end
	elseif obj.Name == "Winch drum" then
		drums += 1
	elseif obj.Name == "Hook block" then
		hooks += 1
		assert(obj.CFrame.Y > height(obj.CFrame.Position) + 25, "crane too low")
	elseif obj.Name == "Crane boom" then
		table.insert(landmarks, obj)
	end
end
assert(footings == 4 and drums == 2 and hooks == 2 and #landmarks == 5, "incomplete mill hoist")
assert(buckets == 12 and mill:FindFirstChild("Slag smoke", true), "incomplete excavator or stack")
local eye = lip + V(0, height(lip) + 5, 0)
for _, part in landmarks do
	for i = 1, 199 do
		local q = eye:Lerp(part.CFrame.Position, i / 200)
		assert(q.Y > height(q), "rim hides " .. part.Name)
	end
end
print("PASS entry sightlines to wheel, stack, cranes and headframe, grounded hoist and shared chain salvage")

-- Exercise the shipped crest and crossing with the same terrain grid.
env.game = place
env.script = { Parent = { Signs = read(folder.Signs) } }
env.require = function(value)
	return value
end
local locations = read(folder.MawCrossing)
local junction = locations[1].build(root, ground)
local winch
local crossing = locations[2].build(root, ground, function(box, location)
	assert(location == "Chainwalk", "wrong winch site")
	winch = box
end)
assert(winch and winch:IsDescendantOf(crossing), "no winch at far end")
local path, obstacles = {}, {}
for _, p in mill:GetChildren() do
	if p:IsA("BasePart") and p.CanCollide then
		table.insert(obstacles, p)
	end
end
local bottom = math.huge
for i, model in { junction, crossing } do
	local bounds = locations[i].bounds
	for _, p in model:GetDescendants() do
		if not p:IsA("BasePart") then
			continue
		end
		assert(p.Anchored and not p.CanTouch, p.Name .. " not passive")
		local cf = p.CFrame
		if p.CanCollide then
			table.insert(obstacles, p)
		end
		if p.Name == "Pier" then
			assert(cf.Y - p.Size.Y / 2 < height(cf.Position), "floating tower")
		elseif p.Name == "Cage plate" then
			bottom = math.min(bottom, cf.Y - height(cf.Position))
		elseif p.Name == "Deck" or p.Name == "Apron" then
			assert(p.CanCollide and cf.UpVector.Y > 0.9, "unsafe bridge slope")
			table.insert(path, p)
		end
		for _, lat in { -1, 1 } do
			for _, u in { -1, 1 } do
				for _, v in { -1, 1 } do
					local pt = cf * (p.Size * V(lat, u, v) * 0.5)
					local x, z = pt.X - locations[i].x, pt.Z - locations[i].z
					assert(
						x >= bounds[1] and x <= bounds[2] and z >= bounds[3] and z <= bounds[4],
						"outside streamed footprint " .. p.Name
					)
				end
			end
		end
	end
end
assert(bottom > 24 and bottom < 56 and #path > 2, "missing suspended cage or deck")
table.sort(path, function(a, b)
	return a.CFrame.Z > b.CFrame.Z
end)
local last
for i, p in path do
	local cf = p.CFrame
	local a, b = cf * V(0, p.Size.Y / 2, -p.Size.Z / 2), cf * V(0, p.Size.Y / 2, p.Size.Z / 2)
	if a.Z < b.Z then
		a, b = b, a
	end
	if last then
		assert((a - last).Magnitude < 0.4, "deck seam")
	else
		assert(math.abs(a.Y - height(a)) < 1, "south landing step")
		for j = 0, 100 do
			local q = lip:Lerp(a, j / 100)
			assert(
				math.abs(height(q) - height(q + V(2, 0, 0))) < 0.7
					and math.abs(height(q) - height(q + V(0, 0, 2))) < 0.7,
				"walk to gate"
			)
		end
	end
	if i == #path then
		assert(math.abs(b.Y - height(b)) < 1, "north landing step")
	end
	for j = 0, 20 do
		for _, dx in { -4, 0, 4 } do
			local q = a:Lerp(b, j / 20) + V(dx, 0, 0)
			assert(q.Y >= height(q) - 1, "buried deck")
		end
	end
	last = b
end
local function extent(cf, s, axis)
	return (
		s.X * math.abs(cf.RightVector:Dot(axis))
		+ s.Y * math.abs(cf.UpVector:Dot(axis))
		+ s.Z * math.abs(cf.LookVector:Dot(axis))
	) / 2
end
local clearance = math.huge
local function sweep(q, dir)
	local pos = sample(q.X, q.Z) + V(0, 5, 0)
	local cf = rb.CFrame.lookAt(pos, pos + dir)
	for _, p in obstacles do
		local delta = p.CFrame.Position - pos
		if delta.Magnitude > p.Size.Magnitude * 0.5 + 39 then
			continue
		end
		local gap = -math.huge
		for _, axis in
			{ cf.RightVector, cf.LookVector, V(0, 1, 0), p.CFrame.RightVector, p.CFrame.LookVector, p.CFrame.UpVector }
		do
			gap = math.max(
				gap,
				math.abs(delta:Dot(axis)) - extent(p.CFrame, p.Size, axis) - extent(cf, V(15, 12, 28), axis)
			)
		end
		assert(gap > 0, p.Name .. " blocks pickup")
		clearance = math.min(clearance, gap)
	end
end
for i = 0, 2400 do
	local t = i / 600
	sweep(point(t), (point(t + 0.0001) - point(t - 0.0001)).Unit)
end
local gate = V(-5100, 0, -4725)
for i = 0, 120 do
	sweep(lip:Lerp(gate, i / 120), (lip - gate).Unit)
end
local boards = 0
for _, board in junction:GetChildren() do
	if board.Name ~= "Direction board" then
		continue
	end
	boards += 1
	for i = 0, 20 do
		local q = if board.CFrame.X < -5250 then gate:Lerp(lip, i / 25) else point(3.88 + i * 0.004)
		local view = sample(q.X, q.Z) + V(0, 4, 0)
		local target = board.CFrame.Position - V(0, board.Size.Y * 0.28, 0)
		assert(board.CFrame.LookVector:Dot((view - target).Unit) > 0.8, "wrong approach")
		for k = 1, 99 do
			local p = view:Lerp(target, k / 100)
			assert(p.Y > height(p), "crest hides turn")
		end
	end
end
assert(boards == 2, "missing direction")
print(
	string.format(
		"PASS Chainwalk deck and both approaches, %.1f studs under cage, %.1f pickup margin, both weigh-station directions",
		bottom,
		clearance
	)
)

-- Walk from the north toe past the winch, then across the transfer ramp.
local deck, ramp, cue = crossing["Loading floor"], crossing.Ramp, crossing["Winch return"]
local lipY = deck.CFrame.Y + deck.Size.Y / 2
for x = -14, 14, 2 do
	for z = -12, 12, 2 do
		assert(height(deck.CFrame * V(x, 0, z)) < lipY, "rock through loading floor")
	end
end
local function walk(pos)
	for _, obj in obstacles do
		local q = obj.CFrame:PointToObjectSpace(pos + V(0, 3, 0)):Abs() - obj.Size * 0.5
		assert(q.X > 1.55 or q.Z > 1.55 or q.Y > 2.85, "crew path blocked by " .. obj.Name)
	end
end
local pathToWinch =
	{ sample(-5440, -5635), sample(-5446, -5645), sample(-5462, -5645), sample(-5463, -5630), sample(-5463, -5625) }
for i = 2, #pathToWinch do
	local a, b = pathToWinch[i - 1], pathToWinch[i]
	for j = 0, 20 do
		local p = a:Lerp(b, j / 20)
		walk(sample(p.X, p.Z))
	end
end
assert((pathToWinch[4] - winch.WorldPivot.Position).Magnitude < 11, "crew cannot reach winch")
local endA = ramp.CFrame * V(0, ramp.Size.Y / 2, ramp.Size.Z / 2)
local endB = ramp.CFrame * V(0, ramp.Size.Y / 2, -ramp.Size.Z / 2)
assert(
	math.abs(endA.Y - height(endA)) < 0.5 and math.abs(endB.Y - lipY) < 0.22 and ramp.CFrame.UpVector.Y > 0.96,
	"landing step"
)
for j = 0, 28 do
	walk(endA:Lerp(endB, j / 28))
	walk(endB + V(0, 0, j * 0.8))
end
local view = V(-5463, lipY + 5, -5595)
assert(
	cue.Route.Face == rb.Enum.NormalId.Back and (view - cue.CFrame.Position):Dot(cue.CFrame.LookVector) < 0,
	"return cue reversed"
)
local drop = lipY - height(deck.CFrame.Position)
assert(
	drop > 25 and crossing["Hook block"].CFrame.Y > height(crossing["Hook block"].CFrame.Position) + 10,
	"cliff freight buried"
)
print(
	string.format(
		"PASS Chainwalk loading camp %.1f studs above pit shelf, walk from bridge to winch and freight deck, return cue",
		drop
	)
)
