-- Check the shipped content, and the approach from both ends of the saddle.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local load = require("@lune/luau").load
local file = require("@lune/process").args[1] or "build/local-play.rbxl"
local game = rb.deserializePlace(fs.readFile(file))
local bank = game:GetService("ServerStorage").Salvage
local services = game:GetService("ServerScriptService")
local folder = services.Strawn
local env = table.clone(rb)
local function module(obj)
	return load(obj.Source, { environment = env })()
end
local cfg = module(folder.Plan)(module(folder.Slots)(module(services.Bible)))
local noise = module(services.world.WastelandNoise)
env.script = { Parent = { Signs = module(folder.Signs) } }
env.require = function(m)
	return m
end
local scenes = module(folder.Saddle)
local V, F = rb.Vector3.new, rb.CFrame.new
local expected = {
	Oxide = 2778622343,
	Stripped = 8178175195,
	Husk = 475503981,
	Tenement = 127967694779150,
	Cistern = 115112553794888,
	Meter = 115112553794888,
	HeaderTank = 18929036939,
	Horsehead = 15192621369,
	Bus = 9215374244,
	Hulk = 9213436305,
	Shed = 10840661513,
	Pole = 6370681139,
	Litter = 8561543679,
	Couch = 16703737576,
	FireDrum = 11090194940,
	Cargo = 8764267622,
}
local function sample(x, z)
	return V(x, noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height, z)
end
assert(#bank.Tenement:GetChildren() == 2, "separated pipework")
local used, props = {}, {}
local root = rb.Instance.new("Folder")
for _, site in scenes do
	local g = { required = sample }
	function g.put(parent, key, x, z, angle, scale, mode)
		local obj = bank[key]:Clone()
		local cf = F(sample(x, z)) * rb.CFrame.Angles(0, math.rad(angle), 0)
		local span = obj:GetAttribute("Span") * scale
		if
			site.name == "Last shift bus"
			or site.name == "Saddle divide"
			or site.name == "Skyway Motel"
			or site.name == "Twin Tanks"
			or site.name == "Freight junction"
			or site.name == "Wattz freight road"
			or site.name:find("crossbuck")
		then
			local sink = if mode == "upright" or mode == "building" then 0 elseif key == "Bus" then 0.49 else 0.22
			table.insert(
				props,
				{ site = site.name, name = key, half = span * 0.5, cf = cf * F(0, span.Y / 2 - sink, 0) }
			)
		end
		if expected[key] then
			assert(tonumber(obj:GetAttribute("StoreId")) == expected[key], key)
			used[key] = true
		end
		for i = -1, 1, 2 do
			for j = -1, 1, 2 do
				local p = cf * V(i * span.X / 2, 0, j * span.Z / 2)
				assert(site.reserved(p.X, p.Z, 0), key .. " overlaps random scatter")
				assert(
					math.floor(p.X / 128) == math.floor(site.x / 128)
						and math.floor(p.Z / 128) == math.floor(site.z / 128),
					key .. " crosses tile"
				)
			end
		end
		for _, p in obj:GetChildren() do
			p.CFrame = cf * p.CFrame
		end
		obj.Parent = parent
		return obj, cf, span
	end
	assert(site.kind == "scenery", "unexpected map pin")
	site.build(root, g)
end
for key in expected do
	assert(used[key], "missing " .. key)
end
local board = root["Saddle Junction"]["Saddle turn"]
local turn = V(1200, 0, -3700)
local least = math.huge
for _, origin in { V(125, 0, -4400), V(2798, 0, -3248) } do
	local dir = (origin - turn).Unit
	assert(math.abs(board.CFrame.LookVector:Dot(dir)) > 0.94, "wrong sign angle")
	-- Eastbound the sign is before the fork, westbound it is beyond it.
	local projected = (board.CFrame.Position - turn):Dot(dir)
	for dist = 210, 410, 40 do
		local road = turn + dir * (projected + dist)
		local eye = sample(road.X, road.Z) + V(0, 5, 0)
		local target = board.CFrame.Position - V(0, 4, 0)
		assert((target - eye).Magnitude < 460, "sign outside GUI range")
		for i = 1, 99 do
			local v = eye:Lerp(target, i / 100)
			least = math.min(least, v.Y - sample(v.X, v.Z).Y)
		end
	end
end
assert(least > 0, "sign eclipsed by ridge " .. least)
print("PASS saddle, housing and well, two sightlines, minimum ground gap", least)

-- Trace the two return lanes over the streamed four-stud grid. The old
-- reverse panel showed a turn to Wattz even when arriving FROM Wattz.
local grids = {}
local function gridHeight(p)
	local x, z = p.X, p.Z
	local ox, oz = math.floor(x / 128) * 128, math.floor(z / 128) * 128
	local id = ox * 100000 + oz
	if not grids[id] then
		grids[id] = noise.SampleChunkGrid(ox, oz, 32, 4, cfg.seed, cfg.craters, cfg.roads, cfg.pads, cfg.biomes)
	end
	local grid = grids[id]
	local u, v = (x - ox) / 4 + 0.5, (z - oz) / 4 + 0.5
	local i, j = math.floor(u), math.floor(v)
	local a, b = u - i, v - j
	local k = i * grid.cols + j + 1
	local h = grid.heights
	return (h[k] * (1 - b) + h[k + 1] * b) * (1 - a) + (h[k + grid.cols] * (1 - b) + h[k + grid.cols + 1] * b) * a
end
local function visible(eye, target, except)
	for i = 1, 149 do
		local p = eye:Lerp(target, i / 150)
		if p.Y <= gridHeight(p) then
			return false, "ridge"
		end
	end
	for _, obj in props do
		if obj == except or obj.name == except or (obj.cf.Position - target).Magnitude > 120 then
			continue
		end
		local start = obj.cf:PointToObjectSpace(eye)
		local delta = obj.cf:VectorToObjectSpace(target - eye)
		local near, far = 0, 1
		for _, axis in { "X", "Y", "Z" } do
			local d, v, w = delta[axis], start[axis], obj.half[axis]
			if math.abs(d) < 1e-6 then
				if math.abs(v) > w then
					far = -1
				end
			else
				local a, b = (-w - v) / d, (w - v) / d
				near, far = math.max(near, math.min(a, b)), math.min(far, math.max(a, b))
			end
		end
		if near <= far then
			return false, obj.name
		end
	end
	return true
end
local function legends(panel, face)
	for _, gui in panel:GetChildren() do
		if gui.Face == face then
			local text = {}
			for _, item in gui:GetChildren() do
				if item.Name == "Legend" then
					table.insert(text, item.Text)
				end
			end
			return table.concat(text, " ")
		end
	end
	error("missing return face")
end
-- Include the full mesh bounds near the turn and the last shift poles.
local clearance = math.huge
for _, prop in props do
	if
		prop.name == "Pole"
		or prop.site == "Skyway Motel"
		or prop.site == "Twin Tanks"
		or prop.site == "Wattz freight road"
	then
		for _, j in { -1, 1 } do
			for _, k in { -1, 1 } do
				local p = prop.cf * V(j * prop.half.X, 0, k * prop.half.Z)
				for _, r in cfg.roads do
					local a = V(r.ax, p.Y, r.az)
					local d = V(r.bx, p.Y, r.bz) - a
					local nearest = a + d * math.clamp((p - a):Dot(d) / d:Dot(d), 0, 1)
					clearance = math.min(clearance, (p - nearest).Magnitude - r.halfWidth - r.shoulder)
				end
			end
		end
	end
end
assert(clearance > 10, "prop crowds the shoulder " .. clearance)
print("PASS phone line, Twin Tanks and freight approaches, narrowest shoulder gap", clearance)
local fork = root["Saddle divide"]["Return fork"]
local function road(i)
	local r = cfg.roads[i]
	assert(r.ax == turn.X and r.az == turn.Z, "Saddle Junction moved")
	return (V(r.bx, 0, r.bz) - turn).Unit
end
local function driver(origin, dir, offset)
	local p = origin + dir:Cross(V(0, 1, 0)) * offset
	return p + V(0, gridHeight(p) + 4, 0)
end
-- The broad turn in front of the motel leads west to the runway. Use
-- the actual vehicle width and wheelbase from the shipped pickup.
local motel = root["Skyway Motel"].Vacancy
local bend = V(-4104, 0, 2360)
local span = bank.Pickup:GetAttribute("Span")
local axleOffset, wheelTrack = span.Z * 0.31, span.X * 0.42
local peakGrade, peakBank = 0, 0
for index = 12, 14 do
	local r = cfg.roads[index]
	local a, b = V(r.ax, 0, r.az), V(r.bx, 0, r.bz)
	local forward = (b - a).Unit
	local right = forward:Cross(V(0, 1, 0))
	for _, offset in { -4, 0, 4 } do
		for dist = 0, (b - a).Magnitude, 2 do
			local p = a + forward * dist + right * offset
			local grade = math.abs(gridHeight(p + forward * axleOffset) - gridHeight(p - forward * axleOffset))
				/ (2 * axleOffset)
			local bankAngle = math.abs(gridHeight(p + right * wheelTrack) - gridHeight(p - right * wheelTrack))
				/ (2 * wheelTrack)
			peakGrade, peakBank = math.max(peakGrade, grade), math.max(peakBank, bankAngle)
		end
	end
	if index == 12 then
		continue
	end
	local approach = if index == 13 then -forward else forward
	local face = if index == 13 then rb.Enum.NormalId.Front else rb.Enum.NormalId.Back
	assert(legends(motel, face):find(if index == 13 then "WEBB FIELD" else "SAN SABA"), "wrong motel directions")
	for d = 140, 390, 10 do
		for _, offset in { -4, 4 } do
			local eye = driver(bend + approach * d, approach, offset)
			local delta = eye - motel.CFrame.Position
			local normal = motel.CFrame.LookVector * (if index == 13 then 1 else -1)
			assert(normal:Dot(delta.Unit) > 0.59 and delta.Magnitude < 460, "motel read angle or range")
			local clear, why = visible(eye, motel.CFrame.Position - V(0, 3, 0))
			assert(clear, tostring(why) .. " hides motel from road " .. index .. " at " .. d)
		end
	end
end
assert(peakGrade < 0.35 and peakBank < 0.35, "Webb road grade or cross slope")
print(
	string.format(
		"PASS Skyway visible from both approaches, Webb road peak axle grade %.3f and cross slope %.3f",
		peakGrade,
		peakBank
	)
)
local towardFilm = road(35)
for _, leg in { 31, 35 } do
	local dir = road(leg)
	local front = leg == 35
	local normal = fork.CFrame.LookVector * (if front then 1 else -1)
	local text = legends(fork, if front then rb.Enum.NormalId.Front else rb.Enum.NormalId.Back)
	assert(text:find("DRY JACK") and text:find(if front then "←  WATTZ" else "STARLITE  →"), text)
	for dist = 140, 420, 20 do
		for _, offset in { -5, 5 } do
			local eye = driver(turn + dir * dist, dir, offset)
			local delta = eye - fork.CFrame.Position
			assert(
				delta.Magnitude < 460 and normal:Dot(delta.Unit) > 0.53 and dir:Dot(delta.Unit) > 0.79,
				"return board angle"
			)
			for _, dx in { -10, 0, 10 } do
				local ok, hit = visible(eye, fork.CFrame * V(dx, -4, 0))
				assert(ok, tostring(hit) .. " covers the return fork at " .. dist)
			end
		end
	end
end
assert(not legends(board, rb.Enum.NormalId.Back):find("WATTZ"), "conflicting instruction on old sign")
local bus
for _, obj in props do
	if obj.site == "Last shift bus" and obj.name == "Bus" then
		bus = obj
	end
end
local center = turn + towardFilm * (bus.cf.Position - turn):Dot(towardFilm)
local fewest = 3
for _, direction in { -1, 1 } do
	for d = 100, 450, 10 do
		local eye = driver(center + towardFilm * direction * d, towardFilm, -5 * direction)
		local seen = 0
		local why
		for _, z in { -13, 0, 13 } do
			local ok, hit = visible(eye, bus.cf * V(0, 3, z), "Bus")
			if ok then
				seen += 1
			else
				why = hit
			end
		end
		fewest = math.min(fewest, seen)
		assert(seen >= 2, string.format("%s hides the bus from %d", tostring(why), direction * d))
	end
end
print("PASS Saddle divide from Wattz and Starlite at 140–420 studs, last shift roof targets visible", fewest, "of 3")

-- Route 5 crosses a rise at the rails. Check both lines from both
-- lanes, including the leg from the I-20 interchange to the same fork.
local junction = V(1850, 0, 626)
local function approach(panel, side, id, expectedText, first, last)
	local r = cfg.roads[id]
	local a, b = V(r.ax, 0, r.az), V(r.bx, 0, r.bz)
	if a ~= junction then
		a, b = b, a
	end
	assert(a == junction, "freight road moved")
	local dir = (b - a).Unit
	local normal = panel.CFrame.LookVector * (if side == rb.Enum.NormalId.Front then 1 else -1)
	assert(legends(panel, side) == expectedText, "wrong freight turn")
	for distance = first, last, 10 do
		for _, offset in { -5, 5 } do
			local eye = driver(a + dir * distance, dir, offset)
			local delta = eye - panel.CFrame.Position
			assert(
				delta.Magnitude < 460 and normal:Dot(delta.Unit) > 0.78,
				"unreadable " .. panel.Name .. " at " .. distance
			)
			for _, x in { -0.34, 0, 0.34 } do
				local ok, hit = visible(eye, panel.CFrame * V(x * panel.Size.X, -panel.Size.Y * 0.32, 0))
				assert(ok, tostring(hit) .. " hides " .. panel.Name .. " at " .. distance)
			end
		end
	end
end
local freight = root["Freight junction"]["Freight fork"]
local back = root["Wattz freight road"]["County turn"]
approach(freight, rb.Enum.NormalId.Front, 33, "←  WATTZ I-20  ↑", 165, 490)
approach(freight, rb.Enum.NormalId.Back, 41, "SADDLE  ↑ WATTZ  →", 100, 360)
approach(back, rb.Enum.NormalId.Front, 40, "SADDLE  → ←  I-20", 235, 560)
print("PASS freight directions from Route 5, I-20 and Wattz across both lanes")

local long = road(31)
local count = 0
for _, prop in props do
	if prop.site ~= "Twin Tanks" or prop.name ~= "HeaderTank" then
		continue
	end
	local roof = prop.cf * V(0, prop.half.Y - 2, 0)
	local station = turn + long * (roof - turn):Dot(long)
	for _, side in { -1, 1 } do
		for dist = 100, 440, 20 do
			local eye = driver(station + long * side * dist, long, -5 * side)
			local ok, hit = visible(eye, roof, prop)
			assert(ok, tostring(hit) .. " hides the radiator shop at " .. dist)
		end
	end
	count += 1
end
assert(count == 2, "missing radiator tower")
print("PASS Twin Tanks skyline, both approaches from 100 to 440 studs")

-- Seat the actual shipped span groups in reverse tile order. Cab follows
-- terrain, so measure both the iron at tire height and the colliding bed.
local network = game:GetService("Workspace").Boneyard["Rail network"]
for _, piece in network:GetDescendants() do
	if piece:IsA("BasePart") then
		piece.Position = piece.CFrame.Position
	end
end
local fit = module(folder.RailBed)(network, {
	sample = function(x, z)
		return V(x, gridHeight(V(x, 0, z)), z)
	end,
}, cfg.roads)
local main = module(folder.Mainline)
local function crossing(id, branch, intersection)
	local roadLink = cfg.roads[id]
	local from, to = V(roadLink.ax, 0, roadLink.az), V(roadLink.bx, 0, roadLink.bz)
	local direction = (to - from).Unit
	local right = direction:Cross(rb.Vector3.yAxis)
	local low, high = 0, 1
	for _ = 1, 22 do
		local p = from:Lerp(to, (low + high) / 2)
		if p.Z < main(p.X) - 10.5 then
			low = (low + high) / 2
		else
			high = (low + high) / 2
		end
	end
	local mid = if intersection then from + direction * (intersection - from):Dot(direction) else from:Lerp(to, low)
	local x, z = math.floor(mid.X / 128), math.floor(mid.Z / 128)
	for i = x + 1, x - 1, -1 do
		for j = z + 1, z - 1, -1 do
			fit(i, j)
		end
	end
	local peak, minimum, bed = -math.huge, math.huge, -math.huge
	local tracks = {}
	for _, part in (branch or network):GetChildren() do
		if not part:GetAttribute("TrackSpan") or math.abs(part.CFrame.X - mid.X) > 72 then
			continue
		end
		if part.Name ~= "Rail" and part.Name ~= "Ballast" then
			continue
		end
		for dz = -8, 8 do
			for _, dx in { -0.5, 0, 0.5 } do
				local point = part.CFrame * V(dx * part.Size.X, part.Size.Y / 2, dz)
				if math.abs((point - mid):Dot(right)) > roadLink.halfWidth then
					continue
				end
				local gap = point.Y - gridHeight(point)
				if part.Name == "Rail" then
					assert(not part.CanCollide and part.Material ~= rb.Enum.Material.Neon, "raised vehicle obstruction")
					peak, minimum = math.max(peak, gap), math.min(minimum, gap)
					tracks[math.round((point.Z - main(point.X)) / 21)] = true
				else
					bed = math.max(bed, gap)
				end
			end
		end
	end
	assert((branch or (tracks[0] and tracks[-1])) and bed > -1 and peak >= minimum, "missing track or ballast")
	assert(
		minimum >= 0 and peak < (if branch then 0.36 else 0.3) and bed < 0.05,
		"grade crossing lip " .. id .. " " .. minimum .. " " .. peak .. " " .. bed
	)
	print(
		string.format(
			"PASS road %d rail crowns %.3f to %.3f studs above asphalt, highest ballast %.3f",
			id,
			minimum,
			peak,
			bed
		)
	)
	return mid, direction, right
end
for _, id in { 37, 44 } do
	crossing(id)
end
crossing(37, assert(network:FindFirstChild("Wattz Spur"), "Wattz siding"), V(5371, 0, 120))
crossing(39, assert(network:FindFirstChild("Perdido Spur"), "Perdido siding"), V(3704, 0, 445))
local function checkSigns(id, north, south)
	local crossingPoint, toward, across = crossing(id)
	local truck = bank.Pickup:GetAttribute("Span")
	local axle = truck.Z * 0.31
	local pitch = 0
	for _, sign in { -1, 1 } do
		local scene = root[if sign == 1 then north else south]
		local plate = scene["Track count"]
		assert(plate.SurfaceGui.TextLabel.Text == "2 TRACKS", "missing second track warning")
		for _, offset in { -4, 4 } do
			for d = -65, 65 do
				local pos = crossingPoint + toward * (sign * d) + across * offset
				local delta = math.abs(gridHeight(pos + toward * axle) - gridHeight(pos - toward * axle))
				pitch = math.max(pitch, delta)
				assert(delta < axle, "pickup axle clearance")
			end
			for d = 135, 250, 5 do
				local eye = driver(crossingPoint - toward * (sign * d), toward, offset)
				local delta = eye - plate.CFrame.Position
				assert(
					delta.Magnitude < plate.SurfaceGui.MaxDistance and plate.CFrame.LookVector:Dot(delta.Unit) > 0.8,
					"crossing angle"
				)
				local clear, why = visible(eye, plate.CFrame.Position, "Pole")
				assert(clear, tostring(why) .. " obscures the crossing warning at " .. d)
			end
		end
	end
	print("PASS both crossing warnings, road " .. id .. " maximum pickup axle height difference", pitch)
end
checkSigns(12, "Mission crossbuck", "Webb crossbuck")
checkSigns(33, "North crossbuck", "South crossbuck")
