-- Trace both pickup approaches to Red Dog on the shipped terrain.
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
local bank = place:GetService("ServerStorage").Salvage
local sample = require("./helpers/terrain-grid")(noise, cfg)
local g = require("./helpers/job-ground")(bank, sample)
env.script = { Parent = { Signs = read(folder.Signs) } }
env.require = function(m)
	return m
end
local site = read(folder.LimeWorks)
local box
local works = site.build(rb.Instance.new("Folder"), g, function(item, name)
	assert(not box and name == site.name, "wrong salvage")
	box = item
end)
assert(box and box:IsDescendantOf(works), "missing belt rollers")
local road
for _, r in cfg.roads do
	if r.ax == -4190 and r.az == 3560 and r.bx == 720 and r.bz == 5580 then
		road = r
	end
end
assert(road, "lost Webb route")
local first = V(road.ax, 0, road.az)
local track = V(road.bx, 0, road.bz) - first
local side = track.Unit:Cross(V(0, 1, 0))
local center = V(site.x, 0, site.z)
local mile = (center - first):Dot(track.Unit)
local bounds = site.bounds
local margin = math.huge
local function height(p)
	return sample(p.X, p.Z).Y
end
for _, part in works:GetDescendants() do
	if not part:IsA("BasePart") then
		continue
	end
	assert(part.Anchored and not part.CanTouch and (part.CanCollide or not part.CanQuery), "active decoration")
	local cf = part.CFrame
	if part.Name == "Bent" or part.Name == "Lime kiln" then
		local len = if part.Name == "Bent" then part.Size.Y else part.Size.X
		assert(cf.Y - len * 0.5 <= height(cf.Position), "unsupported " .. part.Name)
	end
	for i = -1, 1, 2 do
		for j = -1, 1, 2 do
			for k = -1, 1, 2 do
				local p = cf * (V(i, j, k) * part.Size * 0.5)
				local delta = p - center
				assert(
					delta.X >= bounds[1] and delta.X <= bounds[2] and delta.Z >= bounds[3] and delta.Z <= bounds[4],
					"streaming bounds"
				)
				assert(site.reserved(p.X, p.Z, 0), "dressing overlaps " .. part.Name)
				if part.CanCollide then
					margin = math.min(margin, (p - first):Dot(side))
				end
			end
		end
	end
end
assert(margin > 28, "pickup shoulder blocked")
local target = works.Monitor.CFrame.Position
for _, dir in { -1, 1 } do
	for d = 120, 500, 20 do
		local start = first + track.Unit * (mile + d * dir)
		local eye = sample(start.X, start.Z) + V(0, 4, 0)
		for i = 1, 150 do
			local q = eye:Lerp(target, i / 150)
			assert(q.Y > height(q), "kiln hidden by crest")
		end
	end
end
local peak, banking = 0, 0
for s = 8, track.Magnitude - 8, 4 do
	local p = first + track.Unit * s
	peak = math.max(peak, math.abs(height(p + track.Unit * 7) - height(p - track.Unit * 7)) / 14)
	banking = math.max(banking, math.abs(height(p + side * 5) - height(p - side * 5)) / 10)
end
assert(peak < 0.2 and banking < 0.2, "Webb approach too steep")
local pickup = box.WorldPivot.Position
local approach = pickup - side * 7
for i = 0, 28 do
	local p = approach - side * i * 2
	for _, part in works:GetDescendants() do
		if part:IsA("BasePart") and part.CanCollide then
			local offset = part.CFrame:PointToObjectSpace(sample(p.X, p.Z) + V(0, 3, 0))
			local gap = offset:Abs() - part.Size * 0.5
			assert(gap.X > 2 or gap.Z > 2 or gap.Y > 3, "blocked footpath " .. part.Name)
		end
	end
end
print(
	string.format(
		"PASS Red Dog Lime at %.0f of %.0f studs, %.1f to centerline, both skyline approaches to 500 studs, salvage walk, grade %.3f, bank %.3f",
		mile,
		track.Magnitude,
		margin,
		peak,
		banking
	)
)
