-- Both rock seats, the broken span and the salvage route, on the four-stud grid.
local rb, fs, load = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau").load
local env = table.clone(rb)
local function read(n)
	return load(fs.readFile(n .. ".luau"), { environment = env })()
end
local cfg = read("fresh/Plan")(read("fresh/Slots")(read("src/shared/WorldBibleCatalog")))
local sample = require("./helpers/terrain-grid")(read("strawn-world/WastelandNoise"), cfg)
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local g = require("./helpers/job-ground")(bank, sample)
env.script = { Parent = { Signs = read("fresh/Signs") } }
env.require = function(m)
	return m
end
local V = rb.Vector3.new
local site = read("fresh/BuzzardCut")
local box
local model = site.build(rb.Instance.new("Folder"), g, function(item)
	box = item
end)
local function ground(p)
	return sample(p.X, p.Z)
end
local r = cfg.roads[35]
local first = V(r.ax, 0, r.az)
local direction = (V(r.bx, 0, r.bz) - first).Unit
local across = direction:Cross(V(0, 1, 0))
local center = first + direction * 490
local hard, margin, piers = {}, math.huge, 0
for _, p in model:GetDescendants() do
	if not p:IsA("BasePart") then
		continue
	end
	assert(p.Anchored and not p.CanTouch and (p.CanCollide or not p.CanQuery), p.Name)
	if p.CanCollide then
		table.insert(hard, p)
	end
	local cf = p.CFrame
	local foot = math.huge
	local lo, hi = math.huge, -math.huge
	for i = -1, 1, 2 do
		for j = -1, 1, 2 do
			for k = -1, 1, 2 do
				local q = cf * (p.Size * V(i, j, k) * 0.5)
				local off = (q - center):Dot(across)
				lo, hi = math.min(lo, off), math.max(hi, off)
				local x, z = q.X - site.x, q.Z - site.z
				local b = site.bounds
				assert(
					x >= b[1] and x <= b[2] and z >= b[3] and z <= b[4] and site.reserved(q.X, q.Z, 0),
					"outside footprint " .. p.Name
				)
				if p.Name == "Pier" and j == -1 then
					foot = math.min(foot, ground(q).Y - q.Y)
				end
			end
		end
	end
	if p.CanCollide then
		assert(lo * hi > 0, "spans lower road: " .. p.Name)
		margin = math.min(margin, math.abs(lo), math.abs(hi))
	end
	if p.Name == "Pier" then
		piers += 1
		assert(foot >= 0.9, "floating pier")
	end
end
assert(piers == 8 and margin > r.halfWidth + r.shoulder + 10, "encroachment on wash")
local north, south = model["North deck"], model["South deck"]
local function deckEdge(deck, z)
	return deck.CFrame * V(0, deck.Size.Y / 2, z * deck.Size.Z / 2)
end
for _, q in { deckEdge(north, -1), deckEdge(south, 1) } do
	assert(math.abs(ground(q).Y - q.Y) < 2, "deck detached from shelf")
end
local slide = model["Fallen span"]
local top = deckEdge(slide, -1)
local toe = deckEdge(slide, 1)
assert((top - deckEdge(south, -1)).Magnitude < 0.1 and toe.Y <= ground(toe).Y, "broken slab detached")
local ladder, board = model["Service ladder"], model["Service panel"]
local crest = ladder.CFrame * V(0, ladder.Size.Y / 2, 0)
local lip = deckEdge(north, 1)
assert(ladder:IsA("TrussPart") and ladder.CanCollide and crest.Y - ladder.Size.Y < ground(crest).Y, "ladder base")
assert(math.abs(crest.Y - lip.Y) < 0.05 and crest.Y - ground(crest).Y > 60, "ladder top")
local cf = board.CFrame
assert(
	cf.LookVector:Dot(direction) > 0.98 and cf.UpVector:Cross(cf.LookVector):Dot(crest - cf.Position) > 0,
	"ladder direction"
)
local function clear(p)
	for _, obj in hard do
		if obj == ladder then
			continue
		end
		local q = obj.CFrame:PointToObjectSpace(p):Abs() - obj.Size * 0.5
		assert(q.X > 1.6 or q.Y > 2.55 or q.Z > 1.6, "blocked by " .. obj.Name)
	end
end
local bottom = ground(crest + direction * 2.25)
local exit = crest + direction * 2.25
local path =
	{ ground(center + direction * 19), bottom, exit, crest - direction * 10, box.WorldPivot.Position - across * 7 }
for i = 2, #path do
	local a, b = path[i - 1], path[i]
	for j = 0, 40 do
		local q = a:Lerp(b, j / 40)
		clear((if i == 2 then ground(q) else q) + V(0, 3, 0))
	end
end
local function visible(a, b)
	for j = 1, 119 do
		local p = a:Lerp(b, j / 120)
		assert(p.Y > ground(p).Y, "terrain obscures crossing")
	end
end
for _, i in { -1, 1 } do
	for d = 100, 450, 25 do
		local view = ground(center + direction * (i * d)) + V(0, 5, 0)
		visible(view, lip)
		visible(view, model["Beacon hood"].CFrame.Position)
	end
end
visible(lip + V(0, 5, 0), ground(center) + V(0, 5, 0))
print(
	string.format(
		"PASS Buzzard Cut, 8 supported piers, %.1f studs from lower road center, %.1f above wash, both terrain sightlines, ladder and walk to relay",
		margin,
		lip.Y - ground(center).Y
	)
)
