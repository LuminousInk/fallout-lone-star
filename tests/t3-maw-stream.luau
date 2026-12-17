-- Exercise the production registration, scheduler and claims with the baked kit.
-- A tile callback replaces Terrain and the timer queue substitutes for real time.
local rb, fs, load = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau").load
local env = table.clone(rb)
local function read(path)
	return load(fs.readFile(path .. ".luau"), { environment = env })()
end
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local slots = read("fresh/Slots")(read("src/shared/WorldBibleCatalog"))
local cfg = read("fresh/Plan")(slots)
local surface = require("./helpers/terrain-grid")(read("strawn-world/WastelandNoise"), cfg)
local root = rb.Instance.new("Folder")
local stream = read("fresh/StreamPass")
local schedule = read("fresh/MovingCrew")
local tiles, timers, markers, claims = {}, {}, {}, {}
local function key(x, z)
	return x * 1024 + z
end
local writes = 0
local function tile(x, z, far)
	local k = key(x, z)
	local state = if far then 1 else 2
	if (tiles[k] or 0) >= state then
		return false
	end
	tiles[k] = state
	writes += 1
	return true
end
local g = require("./helpers/job-ground")(bank, function(x, z)
	assert(
		tiles[key(math.floor(x / 128), math.floor(z / 128))] == 2,
		"ground queried before near coverage at " .. x .. "," .. z
	)
	return surface(x, z)
end)
env.game = {
	GetService = function()
		return {
			Salvage = bank,
			WaitForChild = function()
				return bank
			end,
		}
	end,
}
env.workspace = root
env.task = {
	delay = function(n, f)
		assert(n == 90, "wrong delay")
		table.insert(timers, f)
	end,
}
local claim = read("fresh/SalvageClaim")
local paid = 0
local function reward(box, name)
	assert(not claims[name], "duplicate prompt")
	local prompt = rb.Instance.new("ProximityPrompt")
	prompt.Enabled = true
	prompt.Parent = box
	local collect = claim(box, function(n)
		paid += n
	end, 4, 90)
	claims[name] = function()
		collect({}, prompt)
		collect({}, prompt)
	end
end
env.rewardOre = reward
local wanted = {
	["Maw junction"] = true,
	["Maw ore line"] = true,
	Chainwalk = true,
	["Rust-Maw Mill"] = true,
	["Rust-Maw Gate"] = true,
	["Red Dog Lime"] = true,
	["Buzzard Cut"] = true,
}
local built = {}
for _, site in require("./t3-helpers/stop-registry")(env, root, cfg, g, bank) do
	if not wanted[site.name] then
		continue
	end
	local runSite = site.run
	site.run = function()
		assert(not built[site.name], "duplicate build")
		runSite()
		built[site.name] = root:FindFirstChild(site.name)
	end
	table.insert(markers, site)
end
assert(#markers == 7, "missing server registration")
local waiting
local run = schedule(slots, tile, function(fn, id)
	assert(not waiting, "overlapping builders")
	waiting = function()
		fn(id)
	end
end, function()
	error("unexpected district")
end, markers)
local function drive(positions)
	for _ = 1, 150 do
		local more = stream.step(positions, tile, function(centers)
			local before = writes
			local pending = run(centers)
			assert(writes - before <= 8, "tile budget exceeded")
			return pending
		end)
		if waiting then
			local finish = waiting
			waiting = nil
			finish()
		end
		if not more then
			return
		end
	end
	error("crew stalled")
end
local V = rb.Vector3.new
local west, east = V(-1804, 0, 4542), V(-842, 0, 4938)
-- Each bridge landing is close enough to see from 360 studs out.
drive({ V(-5440, 0, -5996), V(-5440, 0, -4393), west, east })
local bridge = built.Chainwalk
assert(
	bridge and bridge:FindFirstChild("Loading floor") and bridge:FindFirstChild("Weigh station"),
	"late bridge at rim"
)
assert(built["Red Dog Lime"], "missing works")
claims.Chainwalk()
claims["Red Dog Lime"]()
drive({ V(-5440, 0, -5636), V(-5440, 0, -4753), west, east })
drive({ V(-5650, 0, -5140), V(1640, 0, -3560) })
for _, site in markers do
	assert(built[site.name], site.name .. " missing")
end
local skips, feet, ropes = 0, 0, 0
for _, p in built["Maw ore line"]:GetChildren() do
	if p.Name == "Ore bucket" then
		skips += 1
		assert(p.CFrame.Y - 7 > surface(p.CFrame.X, p.CFrame.Z).Y + 18, "bucket clips haul road")
	elseif p.Name == "Ore bent" then
		local foot = p.CFrame * V(0, 0, p.Size.Z / 2)
		assert(foot.Y < surface(foot.X, foot.Z).Y, "tower leg above ground")
		feet += 1
	elseif p.Name == "Haul rope" then
		ropes += 1
		for j = -4, 4 do
			local point = p.CFrame * V(0, 0, p.Size.Z * j / 8)
			assert(point.Y > surface(point.X, point.Z).Y + 14, "cable crosses rock")
		end
	end
end
assert(skips == 4 and feet == 8 and ropes == 16, "incomplete ore line")
claims["Rust-Maw Mill"]()
claims["Buzzard Cut"]()
assert(paid == 16 and #timers == 4, "reward raced")
drive({})
drive({ V(0, 0, 0) })
drive({ V(-5440, 0, -4753), V(-5440, 0, -5636), east, west })
for _, take in claims do
	take()
end
assert(paid == 16 and #timers == 4, "return paid early")
for _, reset in timers do
	reset()
end
for _, take in claims do
	take()
end
assert(paid == 32 and #timers == 8, "reward failed to reset")
print(
	"PASS four approaches, both Chainwalk landings, near terrain before placement, one builder, four shared claims, no re-entry payout until reset"
)
