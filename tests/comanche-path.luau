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
local walls = {}
local function put(_, key, x, z, yaw, scale, mode)
	local item = { name = key, size = bank[key]:GetAttribute("Span") * scale }
	function item:PivotTo(cf)
		self.cf = cf * F(0, self.size.Y / 2, 0)
	end
	item:PivotTo(F(sample(x, z)) * rb.CFrame.Angles(0, math.rad(yaw), 0))
	if mode == "solid" or mode == "building" then
		table.insert(walls, item)
	end
	return item
end
local g = { required = sample, put = put }
local root = rb.Instance.new("Folder")
local entries = require("../fresh/DistrictPlan")(load("fresh/ComanchesBlocks.luau"), site, cfg.roads)
local update, removed
rb.implementMethod("Folder", "GetAttributeChangedSignal", function(_, key)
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
local model = load("fresh/Comanches.luau")(root, g, site, entries)
load("fresh/DistrictKit.luau")(model, g, site, entries)
local function checkClocks(text)
	local count = 0
	for _, panel in model:GetChildren() do
		if panel.Name == "Lap clock" then
			count += 1
			assert(panel.Paint.Lettering.Text:find(text, 1, true), "lap display is stale")
		end
	end
	assert(count == 2, "missing lap boards")
end
checkClocks("OPEN")
local bridge = load("fresh/Flyover.luau").build(root, g, site)
local roads = {}
for _, part in root:GetDescendants() do
	if part:IsA("BasePart") and part.CanCollide then
		local road = part.Name == "Asphalt" and (part.Parent == bridge or part.Parent == root.TrackDeck)
		table.insert(if road then roads else walls, { name = part.Name, cf = part.CFrame, size = part.Size })
	end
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
local function paving(xx, zz, y)
	for _, w in sectors[key(xx, zz)] or {} do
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
	speed = 26,
}
car.body.CFrame = rb.CFrame.lookAt(V(0, 0, 0), V(1, 0, 0))
local time = 0
local function trace(x, z, sx, sz, track)
	for d = -6, 6, 3 do
		local xx, zz = site.x + x + d * sx, site.z + z + d * sz
		local y, covered = surface(xx, zz)
		local point = V(xx, if math.abs(x + 312) < 7 and z >= 289 and z <= 318 then paving(xx, zz, y) else y, zz)
		if track then
			assert(covered, "missing asphalt " .. x .. " " .. z .. " " .. d)
		end
		clearance(point)
		if d == 0 then
			run.step(car, point, covered, time)
		end
	end
	time += 1 / 26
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
assert(award == 5, "race reward " .. award)
assert(type(update) == "function", "scoreboard subscription missing")
update()
checkClocks(string.format("%.1f SEC", root:GetAttribute("LastExitBest")))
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
removed()
assert(not update, "orphan timing listener")
assert(next(hits) == nil, "obstructions")
print("PASS I-20 through six gates, five scrap, bay 03 and return")
