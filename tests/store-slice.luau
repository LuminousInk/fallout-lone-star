local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local run = require("@lune/process")
local game = rb.deserializePlace(fs.readFile(run.args[1] or "build/check.rbxl"))
local bank = game:GetService("ServerStorage").Salvage
for _, name in { "Hydrant", "NewsRack", "AirUnit", "StreetSignal", "StreetBarrel" } do
	assert(bank[name]:GetAttribute("StoreId") == "6370681139", "Missing City Props geometry " .. name)
end
local count = 0
for _, obj in bank:GetDescendants() do
	assert(
		obj:IsA("Model")
			or obj:IsA("BasePart")
			or obj:IsA("Decal")
			or obj:IsA("DataModelMesh")
			or obj:IsA("SurfaceAppearance"),
		obj.ClassName
	)
	if obj:IsA("BasePart") then
		assert(obj.Anchored and not obj.CanTouch and not obj.CanQuery and not obj.CanCollide, "Unsafe stock part")
		count += 1
	end
end
local service = game:GetService("ServerScriptService")
local function module(m)
	return luau.load(m.Source, { environment = table.clone(rb) })()
end
local slots = module(service.Strawn.Slots)(module(service.Bible))
local plan = module(service.Strawn.Plan)(slots)
local noise = module(service.world.WastelandNoise)
local trail = {}
module(service.Strawn.CopperBreaks).paint(trail)
assert(#trail > 0, "Missing ore trail")
for _, road in trail do
	local dx, dz = road.bx - road.ax, road.bz - road.az
	local length = math.sqrt(dx * dx + dz * dz)
	local previous
	for i = 0, math.floor(length / 4) do
		local t = i * 4 / length
		local h = noise.SampleColumn(
			road.ax + t * dx,
			road.az + t * dz,
			plan.seed,
			plan.craters,
			trail,
			{},
			plan.biomes
		).height
		assert(not previous or math.abs(h - previous) <= 1.4, "Ore Road grade above 35%")
		previous = h
	end
end
local round = module(service.Strawn.Round)
local scenes = module(service.Strawn.Scenes)
local regions = require("../src/shared/Catalog").locations
assert(#slots == #regions, "Save slot count changed")
for i, slot in slots do
	assert(slot.key == regions[i].key, "Region key moved")
end
assert(
	#plan.pads == 0 and #plan.craters == 17 and plan.shaft.faultBowl and table.find(plan.craters, plan.shaft),
	"Expected impact field and no graded building pads"
)
local grids = {}
local cells, roadPixels = 0, 0
local function get(x, z)
	local a, b = math.floor(x / 128) * 128, math.floor(z / 128) * 128
	local key = a .. ":" .. b
	if not grids[key] then
		local g = noise.SampleChunkGrid(a, b, 32, 4, plan.seed, plan.craters, plan.roads, {}, plan.biomes)
		local clear = noise.SampleChunkGrid(a, b, 32, 4, plan.seed, plan.craters, {}, {}, plan.biomes)
		for k, h in g.heights do
			assert(h == clear.heights[k], "road altered elevation")
			assert(h > -60 and h < 224, "Unexpected site height")
			if g.roadMask[k] > 0 then
				roadPixels += 1
			end
			cells += 1
		end
		grids[key] = g
	end
	return grids[key].heights[(math.floor((x - a) / 4) + 1) * 34 + math.floor((z - b) / 4) + 2]
end
local uses, maxDepth = 0, 0
for _, pair in { { slots[1], scenes.home }, { slots[5], scenes.oil } } do
	local site, scene = pair[1], pair[2]
	for _, item in scene do
		local key, x, z, yaw, scale, kind = unpack(item)
		local src = bank[key]
		assert(tonumber(src:GetAttribute("StoreId")) > 0, "Missing store ID")
		local size = src:GetAttribute("Span") * scale
		local cf = rb.CFrame.new(site.x + x, 0, site.z + z) * rb.CFrame.Angles(0, math.rad(yaw), 0)
		local low, high = math.huge, -math.huge
		for i = -1, 1 do
			for j = -1, 1 do
				local v = cf * rb.Vector3.new(i * size.X * 0.49, 0, j * size.Z * 0.49)
				local h = get(v.X, v.Z)
				low, high = math.min(low, h), math.max(high, h)
			end
		end
		if kind == "building" then
			print(key, "foundation range", low, high)
			maxDepth = math.max(maxDepth, high - low)
		end
		uses += 1
	end
end
assert(roadPixels > 0 and maxDepth < 2, "Road missing or foundation exceeds tolerance")
for n = 1, 4 do
	local state = round.new()
	state.scrap = 12
	for _ = 1, 4 do
		assert(round.build(state), "Construction failed")
	end
	assert(not round.build(state), "Unexpected fifth barricade")
	for i = 1, 10 do
		assert(round.begin(state, n), "Wave did not start")
		assert(not round.begin(state, n), "Duplicate wave")
		local total = state.remaining
		for j = 1, total do
			assert(round.resolve(state, false) == (j == total), "Incorrect wave completion")
		end
		local saved = round.save(state)
		state = assert(round.load(saved), "Cannot reload saved game")
		assert(state.wave == i and state.barricades == 4, "Round state changed after reload")
	end
end
assert(not round.load("FLS2-anything") and not round.load("STR1-0-0-5-900"), "Accepted invalid save")
print(
	"PASS",
	#bank:GetChildren(),
	"models",
	count,
	"parts",
	uses,
	"scene placements",
	cells,
	"unchanged heights",
	roadPixels,
	"road samples, 1-4 player round logic, 9 slot keys"
)
