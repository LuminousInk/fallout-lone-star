-- Scripted county trip. Exercise real stop registration and streaming, with a tile
-- ledger in place of terrain writes. Sweep the kit pickup, without simulating tires.
local fs, rb = require("@lune/fs"), require("@lune/roblox")
local load = require("@lune/luau").load
local stream, crew = require("../fresh/StreamPass"), require("../fresh/MovingCrew")
local V, F = rb.Vector3.new, rb.CFrame
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local root, env = rb.Instance.new("Folder"), table.clone(rb)
local function run(source)
	return load(source, { environment = env })()
end
local slots = require("../fresh/Slots")(run(fs.readFile("src/shared/WorldBibleCatalog.luau")))
local cfg = require("../fresh/Plan")(slots)
local noise = require("../strawn-world/WastelandNoise")
local terrain = {}
local function tile(x, z, far)
	local key = x * 1000 + z
	local stage = if far then 1 else 2
	if (terrain[key] or 0) >= stage then
		return false
	end
	terrain[key] = stage
	return true
end
local function ready(x, z)
	return terrain[math.floor(x / 128) * 1000 + math.floor(z / 128)] == 2
end
local function sample(x, z)
	assert(ready(x, z), string.format("missing near terrain at %.1f %.1f", x, z))
	return V(x, noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, cfg.pads, cfg.biomes).height, z)
end
local blockers = {}
local function block(name, cf, size)
	table.insert(blockers, { name = name, cf = cf, half = size / 2 })
end
local ground = { required = sample }
function ground.put(parent, name, x, z, angle, scale, mode)
	local cf = F.new(sample(x, z)) * F.Angles(0, math.rad(angle), 0)
	local model = bank[name]:Clone()
	local span = model:GetAttribute("Span") * scale
	if mode == "solid" or mode == "building" then
		block(name, cf, span)
	end
	-- Dry Jack seats its non-colliding pumps above the islands. The islands
	-- themselves are collidable and included separately below.
	if name == "Pump" then
		return { PivotTo = function() end }, cf, span
	end
	for _, part in model:GetChildren() do
		part.CFrame = cf * part.CFrame
	end
	model.Parent = parent
	return model, cf, span
end
local binding, scrap, timer = nil, 0, nil
env.task = {
	delay = function(seconds, callback)
		assert(seconds == 90 and not timer, "duplicate cooldown")
		timer = callback
	end,
}
env.workspace = root
local salvage = run(fs.readFile("fresh/SalvageClaim.luau"))
env.rewardOre = function(box, name)
	assert(name == "Dry Jack" and not binding, "duplicate reward")
	local key = rb.Instance.new("ProximityPrompt")
	key.Enabled = true
	key.Parent = box
	local claim = salvage(box, function(n)
		scrap += n
	end, 4, 90)
	binding = function(person)
		claim(person, key)
	end
end
-- Register stops using the same closure bindings, ranges and footprints as Start.
env.root, env.cfg, env.ground = root, cfg, ground
env.streets = require("../fresh/CityBlocks")(bank)
env.script = { Parent = setmetatable({}, {
	__index = function(_, name)
		return name
	end,
}) }
local modules = {}
env.require = function(name)
	if not modules[name] then
		modules[name] = run(fs.readFile("fresh/" .. name .. ".luau"))
	end
	return modules[name]
end
local startup = fs.readFile("fresh/Start.server.luau")
local definitions = assert(startup:match("(local copper = require.-)local rewardOre"), "stop definitions")
local registry = assert(startup:match("(local stops = {}.-)local dispatchers"), "stop registration")
local all = run(definitions .. registry .. "return stops")
local selected = {
	["Dry Jack"] = true,
	["Saddle Junction"] = true,
	["Saddle divide"] = true,
	["Twin Tanks"] = true,
	["Freight junction"] = true,
	["North crossbuck"] = true,
	["Mission crossbuck"] = true,
	["Webb crossbuck"] = true,
	["Skyway Motel"] = true,
	["South crossbuck"] = true,
	["Wattz freight road"] = true,
	["Last shift bus"] = true,
	["Starlite Drive-In"] = true,
	["Last well"] = true,
	["Lease 17 housing"] = true,
}
local stops = {}
for _, site in all do
	if selected[site.name] then
		table.insert(stops, site)
	end
end
assert(#stops == 15, "missing route stops")
local nextJob
local function defer(fn, i)
	assert(not nextJob, "parallel assembly")
	nextJob = function()
		fn(i)
	end
end
local districts = {}
local build = crew(slots, tile, defer, function(i)
	assert(not districts[i], "duplicate district")
	districts[i] = true
end, stops)

-- Follow consecutive survey links. Round the sharp turns with circular arcs.
-- The minimum radius is above Cab's low-speed limit of 11/1.18 studs.
local function roadPath(ids)
	local nodes = {}
	for _, id in ids do
		local r = cfg.roads[math.abs(id)]
		local a, b = V(r.ax, 0, r.az), V(r.bx, 0, r.bz)
		if id < 0 then
			a, b = b, a
		end
		if #nodes == 0 then
			table.insert(nodes, a)
		end
		assert((nodes[#nodes] - a).Magnitude < 0.01, "disconnected road " .. id)
		table.insert(nodes, b)
	end
	local positions = {}
	local function line(a, b)
		local n = math.ceil((b - a).Magnitude / 2)
		for j = 0, n - 1 do
			table.insert(positions, a:Lerp(b, j / n))
		end
	end
	local start = nodes[1]
	for i = 2, #nodes - 1 do
		local p = nodes[i]
		local u, v = (p - nodes[i - 1]).Unit, (nodes[i + 1] - p).Unit
		local angle = math.atan2(u:Cross(v).Y, u:Dot(v))
		local radius = if math.abs(angle) > 2 then 11 else 20
		local cut = math.tan(math.abs(angle) / 2) * radius
		local a = p - u * cut
		assert((a - start):Dot(u) > 0, "bend longer than link")
		line(start, a)
		local offset = u:Cross(V(0, 1, 0)) * math.sign(angle) * radius
		local n = math.ceil(radius * math.abs(angle))
		for j = 0, n - 1 do
			local onBend = a - offset + F.Angles(0, angle * j / n, 0) * offset
			local d = onBend - p
			local inbound = (d - u * math.min(d:Dot(u), 0)).Magnitude
			local outbound = (d - v * math.max(d:Dot(v), 0)).Magnitude
			assert(
				inbound <= cfg.roads[math.abs(ids[i - 1])].halfWidth
					or outbound <= cfg.roads[math.abs(ids[i])].halfWidth,
				"pickup center left the bend"
			)
			table.insert(positions, onBend)
		end
		start = p + v * cut
	end
	line(start, nodes[#nodes])
	table.insert(positions, nodes[#nodes])
	return positions
end
local trip = roadPath({ -34, 30, 35, 36 })
local oil = roadPath({ 46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56 })
local fork = roadPath({ -35, 31, 32, 33, -40, -39, -38, -37 })
local fromLoop = roadPath({ -41, -40 })
local toWebb = roadPath({ 12, 13, 14 })
local function driver()
	local h = { Health = 100 }
	h.SeatPart = { Occupant = h, AssemblyRootPart = {} }
	local char = {
		FindFirstChildOfClass = function()
			return h
		end,
	}
	function char:GetPivot()
		return self.frame
	end
	return { Character = char }
end
local party = { driver(), driver() }
for _, i in { 4, 7 } do
	local site = slots[i]
	local focus = {
		Position = V(site.x, 0, site.z),
		IsA = function()
			return true
		end,
	}
	table.insert(party, { ReplicationFocus = focus })
end
local seat = bank.Pickup:GetAttribute("VehicleSeat")
local function place(player, path, i, dir)
	local forward = path[math.min(#path, i + 1)] - path[math.max(1, i - 1)]
	local frame = F.lookAt(path[i], path[i] + forward * dir)
	local char = player.Character
	char.frame = frame * F.new(seat)
	char:FindFirstChildOfClass("Humanoid").SeatPart.AssemblyRootPart.Position = path[i]
end
local function advance()
	stream.step(stream.focus(party), tile, function(points)
		local function cover(p)
			for dx = -128, 128, 128 do
				for dz = -128, 128, 128 do
					assert(ready(p.X + dx, p.Z + dz), "lost player or seat coverage")
				end
			end
		end
		for _, player in party do
			local char = player.Character
			if char then
				cover(char:GetPivot().Position)
				cover(char:FindFirstChildOfClass("Humanoid").SeatPart.AssemblyRootPart.Position)
			else
				cover(player.ReplicationFocus.Position)
			end
		end
		return build(points)
	end)
	if nextJob then
		local job = nextJob
		nextJob = nil
		job()
	end
end
local function drive(path, dir)
	local frames = math.ceil(math.max(#path, #oil) / 5)
	for step = 0, frames do
		local t = step / frames
		if dir < 0 then
			t = 1 - t
		end
		local i, j = math.round(t * (#path - 1)) + 1, math.round(t * (#oil - 1)) + 1
		place(party[1], path, i, dir)
		place(party[2], oil, j, dir)
		advance()
		for _, site in stops do
			local pos = V(site.x, 0, site.z)
			if math.min((path[i] - pos).Magnitude, (oil[j] - pos).Magnitude) < 240 then
				assert(root:FindFirstChild(site.name), site.name .. " late on approach")
			end
		end
	end
end
place(party[1], trip, 1, 1)
place(party[2], oil, 1, 1)
for _ = 1, 5 do
	advance()
end
assert(binding, "Dry Jack not available before departure")
binding(party[1])
binding(party[2])
assert(scrap == 4, "duplicate salvage")
drive(trip, 1)
drive(trip, -1)
timer()
timer = nil
binding(party[2])
assert(scrap == 8, "return reward missing")
drive(fork, 1)
drive(fork, -1)
drive(fromLoop, 1)
drive(fromLoop, -1)
drive(toWebb, 1)
drive(toWebb, -1)
assert(districts[4] and districts[7] and districts[5], "distant settlement starved")
assert(#root:GetChildren() == #stops, "duplicate stops")

-- Horizontal separating axes, including collidable station parts and full kit
-- spans. The 12 x 28 sweep is wider and longer than the shipped pickup.
for _, site in stops do
	local model = assert(root:FindFirstChild(site.name), site.name)
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p.CanCollide then
			block(p.Name, p.CFrame, p.Size)
		end
	end
end
local pickup = bank.Pickup:GetAttribute("Span")
assert(pickup.X <= 12 and pickup.Z <= 28, "recheck larger vehicle")
local function extent(cf, half, axis)
	return math.abs(cf.RightVector:Dot(axis)) * half.X
		+ math.abs(cf.LookVector:Dot(axis)) * half.Z
		+ math.abs(cf.UpVector:Dot(axis)) * half.Y
end
local function sweep(path)
	local least = math.huge
	for i, p in path do
		local cf = F.lookAt(p, p + path[math.min(#path, i + 1)] - path[math.max(1, i - 1)])
		for _, b in blockers do
			local delta = b.cf.Position - p
			if math.abs(delta.X) > 110 or math.abs(delta.Z) > 110 then
				continue
			end
			local gap = -math.huge
			for _, dir in { cf.RightVector, cf.LookVector, b.cf.RightVector, b.cf.LookVector } do
				local horizontal = V(dir.X, 0, dir.Z)
				if horizontal.Magnitude < 0.001 then
					continue
				end
				local axis = horizontal.Unit
				gap = math.max(
					gap,
					math.abs(delta:Dot(axis)) - extent(cf, V(6, 0, 14), axis) - extent(b.cf, b.half, axis)
				)
			end
			assert(gap > 0, b.name .. " clips pickup at " .. tostring(p))
			least = math.min(least, gap)
		end
	end
	assert(least < 100, "no roadside geometry tested")
	return math.floor(least * 10) / 10
end
print("PASS scripted trip and return, four players, both driver seats, fifteen stops, shared salvage")
print(
	"Pickup margins in studs, Starlite / Wattz fork / I-20 / Lease 17 / Webb",
	sweep(trip),
	sweep(fork),
	sweep(fromLoop),
	sweep(oil),
	sweep(toWebb)
)
