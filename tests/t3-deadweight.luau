-- Use the same stop registration, kit, voxel heights and reward code as the server.
-- Timed target properties stand in for TweenService interpolation.
local rb, fs, load = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau").load
local V = rb.Vector3.new
local env = table.clone(rb)
local function read(n)
	return load(fs.readFile(n .. ".luau"), { environment = env })()
end
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local slots = read("fresh/Slots")(read("src/shared/WorldBibleCatalog"))
local cfg = read("fresh/Plan")(slots)
local sample = require("./helpers/terrain-grid")(read("strawn-world/WastelandNoise"), cfg)
local root = rb.Instance.new("Folder")
local time, events = 0, {}
local function queue(t, f)
	table.insert(events, { t = time + t, f = f })
end
local function advance(t)
	while #events > 0 do
		table.sort(events, function(a, b)
			return a.t < b.t
		end)
		if events[1].t > t then
			break
		end
		local event = table.remove(events, 1)
		time = event.t
		event.f()
	end
	time = t
end
env.workspace = root
env.task = { delay = queue }
env.TweenInfo = {
	new = function(t)
		return t
	end,
}
env.game = {
	GetService = function(_, name)
		assert(name == "TweenService", "unexpected service " .. name)
		return {
			Create = function(_, object, t, values)
				assert(
					object:IsDescendantOf(root) and not object.CanCollide and not object.CanQuery,
					"moving collision"
				)
				return {
					Play = function()
						queue(t, function()
							for property, value in values do
								object[property] = value
							end
						end)
					end,
				}
			end,
		}
	end,
}
local claim = read("fresh/SalvageClaim")
local take, key, paid = nil, nil, 0
env.rewardOre = function(box, name, action, onCycle)
	assert(name == "Deadweight" and onCycle and not key and action:find("4 scrap"), "control registration")
	key = rb.Instance.new("ProximityPrompt")
	key.Enabled = true
	key.Parent = box:FindFirstChildWhichIsA("BasePart")
	take = claim(box, function(n)
		paid += n
	end, 4, 90, onCycle)
end
local g = require("./helpers/job-ground")(bank, sample)
local site
for _, stop in require("./t3-helpers/stop-registry")(env, root, cfg, g, bank) do
	if stop.name == "Deadweight" then
		assert(not site, "duplicate site")
		site = stop
		site.run()
	end
end
local yard = root.Deadweight
local shell = yard["Press stock"]:FindFirstChildWhichIsA("MeshPart")
local jaw, bed = yard["Moving jaw"], yard.Anvil
local initial, size, open = shell.CFrame, shell.Size, jaw.CFrame
local function bottom(p)
	return p.CFrame.Y - p.Size.Y / 2
end
local function top(p)
	return p.CFrame.Y + p.Size.Y / 2
end
local function contact()
	assert(math.abs(bottom(shell) - top(bed)) < 0.01 and math.abs(bottom(jaw) - top(shell)) < 0.01, "press contact")
end
take({}, key)
take({}, key)
advance(0.81)
contact()
advance(2.2)
contact()
assert(shell.Size.Y < size.Y * 0.3 and paid == 4 and not key.Enabled, "stroke missed")
advance(5.35)
assert(
	(shell.CFrame.Position - initial.Position):Dot(bed.CFrame.RightVector) > 23.9 and jaw.CFrame == open,
	"bale stuck"
)
advance(89.9)
assert(shell.Transparency == 1 and not key.Enabled, "premature restock")
advance(90)
assert(key.Enabled and shell.Transparency == 0 and shell.CFrame == initial and shell.Size == size, "stock drift")
take({}, key)
yard.Parent = nil
advance(181)
assert(not key.Enabled and paid == 8 and #events == 0, "removed scene restarted")
yard.Parent = root
print("PASS one shared crusher stroke and four scrap, bed contact, ejection, cooldown and detached shutdown")

local bales = {}
for _, m in yard:GetChildren() do
	if m.Name == "Bale" then
		table.insert(bales, m:FindFirstChildWhichIsA("MeshPart"))
	end
end
assert(#bales == 3, "missing outgoing stock")
table.sort(bales, function(a, b)
	return a.CFrame.Y < b.CFrame.Y
end)
local skid = yard.Skid
for _, p in bales do
	assert(math.abs(bottom(p) - top(skid)) < 0.01, "unsupported bale")
	skid = p
end
local r = cfg.roads[2]
local first = V(r.ax, 0, r.az)
local forward = (V(r.bx, 0, r.bz) - first).Unit
local side = forward:Cross(V(0, 1, 0))
local start = V(site.x, 0, site.z)
local limits = site.bounds
local margin, solids = math.huge, {}
local function ground(p)
	return sample(p.X, p.Z)
end
for _, p in yard:GetDescendants() do
	if not p:IsA("BasePart") then
		continue
	end
	assert(p.Anchored and not p.CanTouch and (p.CanCollide or not p.CanQuery), p.Name)
	if p.CanCollide then
		table.insert(solids, p)
	end
	for i = -1, 1, 2 do
		for j = -1, 1, 2 do
			for k = -1, 1, 2 do
				local q = p.CFrame * (V(i, j, k) * p.Size / 2)
				local d = q - start
				assert(
					d.X >= limits[1] and d.X <= limits[2] and d.Z >= limits[3] and d.Z <= limits[4],
					"streaming " .. p.Name
				)
				if p.CanCollide then
					margin = math.min(margin, (q - first):Dot(side))
				end
				if p.Name == "Bed" and j == -1 then
					assert(q.Y < ground(q).Y, "unsupported")
				end
			end
		end
	end
end
assert(margin > r.halfWidth + r.shoulder + 24, "narrow shoulder")
local function aisle(q, radius)
	for _, p in solids do
		local d = p.CFrame:PointToObjectSpace(q):Abs() - p.Size / 2
		assert(d.X > radius or d.Z > radius or d.Y > radius, "blocked by " .. p.Name)
	end
end
-- A circle around the pickup covers the full 15 by 28 stud envelope at any heading.
local parking = start - forward * 10 - side * 57
for _, sign in { -1, 1 } do
	local entry = first + forward * (875 + sign * 130)
	for i = 0, 65 do
		aisle(ground(entry:Lerp(parking, i / 65)) + V(0, 5, 0), 16)
	end
	for i = 1, 150 do
		local view = ground(first + forward * (885 + sign * 480)) + V(0, 5, 0)
		local q = view:Lerp(yard.Gland.CFrame.Position, i / 150)
		assert(q.Y > ground(q).Y, "hidden head")
	end
end
local foot = ground(key.Parent.CFrame.Position - side * 6) + V(0, 3, 0)
for i = 0, 36 do
	aisle(ground(parking:Lerp(foot, i / 36)) + V(0, 3, 0), 2)
end
assert((foot - key.Parent.CFrame.Position).Magnitude < 9, "wheel out of reach")
local route = require("../cab/Route")
local data = { districts = slots, roads = cfg.roads }
local target = route.priority(slots, nil, 5, parking)
assert(target == slots[1], "wrong defense")
local q = parking
for _ = 1, 15 do
	local nextPoint = route.next(data, q, target)
	if not nextPoint then
		break
	end
	q = V(nextPoint.x, 0, nextPoint.z)
end
assert(q.Magnitude < 81, "lost route home")
print(
	string.format(
		"PASS Deadweight %.1f studs off west road, two pickup entries, walk to controls, both terrain views, siege GPS to Strawn",
		margin
	)
)
