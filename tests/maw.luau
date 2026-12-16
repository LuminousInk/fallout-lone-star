-- Measure the real four-stud grid and shipped mill, without Studio physics.
local rb, fs = require("@lune/roblox"), require("@lune/fs")
local load = require("@lune/luau").load
local path = require("@lune/process").args[1] or "build/local-play.rbxl"
local place = rb.deserializePlace(fs.readFile(path))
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
local tiles = {}
local function sample(x, z)
	local a, b = math.floor(x / 128) * 128, math.floor(z / 128) * 128
	local k = a * 32768 + b
	if not tiles[k] then
		tiles[k] = noise.SampleChunkGrid(a, b, 32, 4, cfg.seed, cfg.craters, cfg.roads, {}, cfg.biomes)
	end
	local grid = tiles[k]
	local u, v = (x - a) / 4 + 0.5, (z - b) / 4 + 0.5
	local i, j = math.floor(u), math.floor(v)
	local r, s = u - i, v - j
	local w, t = grid.cols, grid.heights
	local cell = i * w + j + 1
	return V(x, (t[cell] * (1 - s) + t[cell + 1] * s) * (1 - r) + (t[cell + w] * (1 - s) + t[cell + w + 1] * s) * r, z)
end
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
for _, obj in mill:GetDescendants() do
	if obj:IsA("BasePart") and obj.Name == "Bucket" then
		buckets += 1
		assert(obj.CFrame.Y - height(obj.CFrame.Position) > 8, "bucket buried")
	elseif obj.Name == "Pier" then
		assert(obj.CFrame.Y - obj.Size.Z * 0.5 < height(obj.CFrame.Position), "floating pier")
	end
end
assert(buckets == 12 and mill:FindFirstChild("Slag smoke", true), "incomplete excavator or stack")
local eye = lip + V(0, height(lip) + 5, 0)
for _, part in { mill.Pivot, mill["Stack lip"] } do
	for i = 1, 199 do
		local q = eye:Lerp(part.CFrame.Position, i / 200)
		assert(q.Y > height(q), "rim hides " .. part.Name)
	end
end
print("PASS Rust-Maw wheel and chimney above the skyline from the entry bench, trestle feet and shared chain salvage")
