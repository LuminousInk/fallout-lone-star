-- Test the shipped rig envelopes and the actual paths, not just their centerlines.
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local fs = require("@lune/fs")
local arg = require("@lune/process").args[1]
local place = rb.deserializePlace(fs.readFile(arg))
local server = place:GetService("ServerScriptService")
local function load(src)
	return luau.load(src.Source, { environment = table.clone(rb) })()
end
local lanes = load(server.Strawn.Approach)
local horde = load(server.Strawn.Horde)
local round = load(server.Strawn.Round)
local slots = load(server.Strawn.Slots)(load(server.Bible))
local cfg = load(server.Strawn.Plan)(slots)
local noise = require("../strawn-world/WastelandNoise")
local function ground(x, z)
	return noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height
end
local F = rb.CFrame.new
local bank = place:GetService("ServerStorage").Salvage
local bounds = bank.Mutant:GetAttribute("Span")
local walls = {}
local function add(name, cf, size)
	local pos = cf.Position
	local r = size.Magnitude / 2 + 5
	if math.min(math.abs(pos.X), math.abs(pos.Z)) > r + 8 then
		return
	end
	local function extent(v)
		local u = cf:VectorToObjectSpace(v)
		return (math.abs(u.X) * size.X + math.abs(u.Y) * size.Y + math.abs(u.Z) * size.Z) / 2
	end
	table.insert(
		walls,
		{ x = pos.X, z = pos.Z, w = extent(rb.Vector3.xAxis), d = extent(rb.Vector3.zAxis), name = name }
	)
end
for _, p in place:GetService("Workspace").Boneyard:GetDescendants() do
	if p:IsA("BasePart") and p.CanCollide and p.Name ~= "Ballast" then
		add(p:GetFullName(), p.CFrame, p.Size)
	end
end
for _, s in load(server.Strawn.Scenes).home do
	if s[6] == "solid" or s[6] == "building" then
		add(s[1], F(s[2], 0, s[3]) * rb.CFrame.Angles(0, math.rad(s[4]), 0), bank[s[1]]:GetAttribute("Span") * s[5])
	end
end
for _, gate in { { -15, 120, 90 }, { 122, -15, 0 }, { -122, 15, 0 }, { 15, 120, 90 } } do
	add(
		"built fence",
		F(gate[1], 0, gate[2]) * rb.CFrame.Angles(0, math.rad(gate[3]), 0),
		bank.Fence:GetAttribute("Span")
	)
end
local profiles = {}
for party = 1, 4 do
	for wave = 1, 60 do
		local state = round.new()
		state.wave = wave - 1
		round.begin(state, party)
		for _, p in horde.plan(lanes, wave, party, state.remaining) do
			local id = p.lane.name .. ":" .. p.offset
			if not profiles[id] or p.scale > profiles[id].scale then
				profiles[id] = p
			end
		end
	end
end
local count, maxStep, maxTilt, margin = 0, 0, 0, math.huge
for key, p in profiles do
	local previous
	local r = p.scale * bounds.X / 2
	for d = p.distance, lanes.breach, -1 do
		local x, z = lanes.point(p.lane, d, p.offset)
		local y = ground(x, z)
		if previous then
			maxStep = math.max(maxStep, math.abs(previous - y))
		end
		previous = y
		local foot = 0.55 * p.scale
		maxTilt = math.max(
			maxTilt,
			math.abs(
				ground(x + p.lane.z * foot, z - p.lane.x * foot) - ground(x - p.lane.z * foot, z + p.lane.x * foot)
			)
		)
		for _, w in walls do
			local gap = math.max(math.abs(x - w.x) - w.w, math.abs(z - w.z) - w.d) - r
			assert(gap >= 0, key .. " intersects " .. w.name .. " at " .. d)
			margin = math.min(margin, gap)
		end
	end
	count += 1
end
print("Horde paths", count, "worst step", maxStep, "foot delta", maxTilt, "static margin", margin)
assert(count == 12 and maxStep <= 0.35 and maxTilt < 0.65, "incomplete or steep approach")
