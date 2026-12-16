-- Verify both shoulders against every rotated corner, including non-colliding debris.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local env = table.clone(rb)
local function load(path)
	return luau.load(fs.readFile(path), { environment = env })()
end
local cfg = require("../fresh/Plan")(require("../fresh/Slots")(load("src/shared/WorldBibleCatalog.luau")))
local noise = require("../strawn-world/WastelandNoise")
local site = load("fresh/Highway.luau")
local V = rb.Vector3.new
local road
for _, segment in cfg.roads do
	if segment.ax == 1620 and segment.az == 1440 and segment.bx == 720 and segment.bz == 5580 then
		road = segment
		break
	end
end
assert(road, "missing interchange road")
local start = V(road.ax, 0, road.az)
local along = V(road.bx - road.ax, 0, road.bz - road.az).Unit
local across = V(along.Z, 0, -along.X)
local center = V(site.x, 0, site.z)
assert(math.abs((center - start):Dot(across)) < 0.05, "road alignment changed")
local function sample(x, z)
	assert(math.floor(x / 128) == 8 and math.floor(z / 128) == 30, "missing ground tile")
	return V(x, noise.SampleColumn(x, z, cfg.seed, cfg.craters, cfg.roads, {}, cfg.biomes).height, z), V(0, 1, 0)
end
local root = rb.Instance.new("Folder")
local signs = {}
site.build(root, { required = sample }, function(board, side, title, detail)
	local front = board.CFrame.LookVector
	local normal = if side == rb.Enum.NormalId.Front then front else -front
	local dot = normal:Dot(along)
	assert(math.abs(dot) > 0.75, "road sign faces away")
	signs[if dot < 0 then "south" else "north"] = string.upper(title .. " " .. detail)
end)
assert(signs.south and signs.south:find("SINKHOLE"), "missing southbound directions")
assert(signs.north and signs.north:find("I%-20"), "missing northbound directions")
local clearance = math.huge
local parts = 0
for _, part in root:GetDescendants() do
	if not part:IsA("BasePart") then
		continue
	end
	parts += 1
	assert(part.Anchored and not part.CanTouch and part.CanQuery == part.CanCollide, part.Name)
	local cf = part.CFrame
	local s = part.Size / 2
	for _, dx in { -s.X, s.X } do
		for _, dy in { -s.Y, s.Y } do
			for _, dz in { -s.Z, s.Z } do
				local point = cf * V(dx, dy, dz)
				assert(math.floor(point.X / 128) == 8 and math.floor(point.Z / 128) == 30, part.Name .. " crosses tile")
			end
		end
	end
	local extent = math.abs(cf.RightVector:Dot(across)) * s.X
		+ math.abs(cf.UpVector:Dot(across)) * s.Y
		+ math.abs(cf.LookVector:Dot(across)) * s.Z
	local gap = math.abs((cf.Position - center):Dot(across)) - extent
	assert(gap >= road.halfWidth + road.shoulder - 0.01, part.Name .. " on shoulder " .. gap)
	clearance = math.min(clearance, gap)
	assert(site.reserved(cf.Position.X, cf.Position.Z, 0), part.Name .. " outside reservation")
end
assert(parts > 0, "missing overpass")
for _, direction in { -1, 1 } do
	local last
	for step = -50, 50, 2 do
		local p = center + along * (step * direction) + across * (5 * direction)
		local height = sample(p.X, p.Z).Y
		if last then
			assert(math.abs(height - last) < 0.7, "grade exceeds 35%")
		end
		last = height
	end
end
print("PASS Split Crown", parts, "parts, both signs and lanes, minimum distance from center", clearance)
