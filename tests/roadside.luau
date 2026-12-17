local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local env = table.clone(rb)
local timer, now, reset
env.os = {
	clock = function()
		return now
	end,
}
env.task = {
	delay = function(seconds, fn)
		if seconds == 75 then
			assert(not reset, "duplicate reset")
			reset = fn
			return
		end
		assert(seconds == 12 and timer == nil, "More than one active cooldown")
		timer = fn
	end,
}
local road = luau.load(fs.readFile("fresh/Roadside.luau"), { environment = env })()
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local bible = luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = env })()
local slots = require("../fresh/Slots")(bible)
local cfg = require("../fresh/Plan")(slots)
local line = require("../fresh/Mainline")
local count = 0
local near = math.huge
local anchors, blockers = {}, {}
local function put(parent, id, x, z, yaw, scale)
	local size = bank[id]:GetAttribute("Span") * scale
	local a = math.rad(yaw)
	local rx = (math.abs(math.cos(a)) * size.X + math.abs(math.sin(a)) * size.Z) / 2
	local rz = (math.abs(math.sin(a)) * size.X + math.abs(math.cos(a)) * size.Z) / 2
	assert(math.floor((x - rx) / 128) == road.cx and math.floor((x + rx) / 128) == road.cx, id)
	assert(math.floor((z - rz) / 128) == road.cz and math.floor((z + rz) / 128) == road.cz, id)
	assert(math.abs(z - line(x)) > 40 + rz, "Track intrusion")
	for _, segment in cfg.roads do
		local u, v = segment.bx - segment.ax, segment.bz - segment.az
		local dx, dz = x - segment.ax, z - segment.az
		local t = math.clamp((dx * u + dz * v) / (u * u + v * v), 0, 1)
		local d = math.sqrt((dx - u * t) ^ 2 + (dz - v * t) ^ 2) - math.sqrt(rx ^ 2 + rz ^ 2)
		assert(d > segment.halfWidth + segment.shoulder, id)
		near = math.min(near, d)
	end
	anchors[id] = rb.Vector3.new(x, 0, z)
	if id ~= "Brush" then
		table.insert(blockers, { id = id, x = x, z = z, rx = rx, rz = rz })
	end
	count += 1
	local m = bank[id]:Clone()
	m.Parent = parent
	return m
end
local triggers = {}
local function prompt(model, _, _, cb)
	local key = rb.Instance.new("ProximityPrompt")
	key.Parent = model:FindFirstChildWhichIsA("BasePart")
	triggers[model.Name] = { key = key, fire = cb }
	return key
end
-- Walk the clear strip north of the van, then south around the lamp.
-- Use real kit bounds and the generated terrain, allowing a stud of clearance.
local function walk(hold)
	local noise = require("../strawn-world/WastelandNoise")
	local V = rb.Vector3.new
	local function ground(p)
		local y = noise.SampleColumn(p.X, p.Z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height
		return V(p.X, y, p.Z)
	end
	local start = anchors.Bench + V(0, 0, 4)
	local finish = anchors.Meter + V(0, 0, 5)
	assert(start.X < finish.X, "west bench directions")
	local previous = ground(start)
	local length = 0
	for _, waypoint in
		{ V(road.x - 3, 0, road.z + 7), V(road.x - 3, 0, road.z + 16), V(finish.X, 0, road.z + 16), finish }
	do
		local from = previous
		local steps = math.ceil((waypoint - V(from.X, 0, from.Z)).Magnitude * 2)
		for i = 1, steps do
			local p = ground(from:Lerp(waypoint, i / steps))
			for _, b in blockers do
				assert(math.abs(p.X - b.x) > b.rx + 1 or math.abs(p.Z - b.z) > b.rz + 1, "route blocked by " .. b.id)
			end
			length += (p - previous).Magnitude
			previous = p
		end
	end
	local seconds = length / 8 + hold
	assert(seconds < 12, "route too slow")
	print("PASS conservative 8 studs/s walk incl. lockbox hold", seconds, "s")
end
local function check(elapsed, expected, delayed)
	now, timer, reset = 0, nil, nil
	local root = rb.Instance.new("Folder")
	local payout = 0
	road.install(root, { put = put }, prompt, function(n)
		payout += n
	end)
	local bag, box, bench = triggers.Crate, triggers.Meter, triggers.Bench
	if not elapsed then
		walk(box.key.HoldDuration)
	end
	assert(bag.key.Enabled and not box.key.Enabled and not bench.key.Enabled, "locked")
	box.fire()
	bench.fire()
	assert(payout == 0 and not timer, "premature grant or timer")
	bag.fire()
	bag.fire()
	assert(box.key.Enabled and not bag.key.Enabled and bench.key.Enabled, "key state")
	assert(box.key.ActionText:find("6 scrap"), "safe payout")
	local text = box.key.Parent.Dispatch.TextLabel.Text
	assert(text:find("6 scrap") and text:find("West bench 8") and text:find("12s or get 3"), "missing pre-commit terms")
	if elapsed then
		bench.fire()
		bench.fire()
		assert(not bench.key.Enabled and timer and box.key.ActionText:find("8 scrap"), "risk not armed")
		now = elapsed
		if elapsed >= 12 and not delayed then
			timer()
			assert(box.key.ActionText:find("3 scrap"), "late offer")
		end
	end
	box.fire()
	if timer then
		timer()
	end
	box.fire()
	bag.fire()
	bench.fire()
	assert(
		payout == expected and not box.key.Enabled and not bag.key.Enabled and not bench.key.Enabled,
		"duplicate or wrong payout"
	)
	now += 75
	reset()
	reset = nil
	assert(bag.key.Enabled, "delivery never returned")
	bag.fire()
	if elapsed then
		assert(not bench.key.Enabled, "repeat bonus")
		bench.fire()
	else
		assert(bench.key.Enabled, "unused bonus missing")
	end
	assert(box.key.Enabled and box.key.ActionText:find("6 scrap"), "regular delivery missing")
	box.fire()
	assert(payout == expected + 6 and reset, "second delivery payout")
	local zone = root:FindFirstChild(road.name)
	zone.Parent = nil
	reset()
	assert(not bag.key.Enabled, "detached zone revived")
	zone:Destroy()
	root:Destroy()
end
check(nil, 6)
check(11.9, 8)
check(12, 3)
check(14, 3, true)
print(
	"PASS",
	count / 4,
	"props, nearest road center",
	near,
	"one-shot bonus, repeat deliveries, safe/fast/late and delayed timer"
)
