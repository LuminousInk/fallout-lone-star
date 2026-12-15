local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local env = table.clone(rb)
local timer
env.task = {
	delay = function(seconds, fn)
		assert(seconds == 2 and timer == nil, "More than one active cooldown")
		timer = fn
	end,
}
local market = luau.load(fs.readFile("fresh/Market.luau"), { environment = env })()
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local bible = luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = env })()
local slots = require("../fresh/Slots")(bible)
local cfg = require("../fresh/Plan")(slots)
local line = require("../fresh/Mainline")
local noise = require("../strawn-world/WastelandNoise")
local function height(x, z)
	return noise.SampleColumn(x, z, 2294, {}, {}, {}, cfg.biomes).height
end
local count = 0
local near = math.huge
local function put(parent, id, x, z, yaw, scale)
	local size = bank[id]:GetAttribute("Span") * scale
	local a = math.rad(yaw)
	local rx = (math.abs(math.cos(a)) * size.X + math.abs(math.sin(a)) * size.Z) / 2
	local rz = (math.abs(math.sin(a)) * size.X + math.abs(math.cos(a)) * size.Z) / 2
	assert(x - rx >= 1644 and x + rx <= 1696 and z - rz >= 1494 and z + rz <= 1530, id .. " near pier")
	assert(height(x, z) + size.Y < height(1620, 1440) + 26, id .. " through deck")
	assert(math.abs(z - line(x)) > 40 + rz, "Track intrusion")
	for _, segment in cfg.roads do
		local u, v = segment.bx - segment.ax, segment.bz - segment.az
		local dx, dz = x - segment.ax, z - segment.az
		local t = math.clamp((dx * u + dz * v) / (u * u + v * v), 0, 1)
		local d = math.sqrt((dx - u * t) ^ 2 + (dz - v * t) ^ 2) - math.sqrt(rx ^ 2 + rz ^ 2)
		assert(d > segment.halfWidth + segment.shoulder, id)
		near = math.min(near, d)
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
local root = rb.Instance.new("Folder")
local round = require("../fresh/Round")
local state = round.new()
state.scrap, state.hull = 6, 60
market.install(root, { put = put }, slots[8], prompt, function(v)
	state.scrap += v
end, function(cost, amount)
	return round.repair(state, cost, amount)
end)
local taxi, sign, shop = triggers.Taxi, triggers.Sign, triggers.Scrapper
assert(taxi.key.Enabled and not sign.key.Enabled and not shop.key.Enabled, "Bad initial state")
sign.fire()
shop.fire()
assert(state.scrap == 6 and state.hull == 60, "Early reward")
taxi.fire()
taxi.fire()
assert(not taxi.key.Enabled and sign.key.Enabled, "Missing relay")
sign.fire()
sign.fire()
assert(shop.key.Enabled and not sign.key.Enabled and state.scrap == 8, "Duplicate reward")
for i = 1, 3 do
	shop.fire()
	shop.fire()
	assert(state.scrap == math.max(0, 8 - i * 4) and state.hull == math.min(96, 60 + i * 18), "Invalid charge")
	timer()
	timer = nil
end
state.scrap = 10
shop.fire()
assert(state.hull == 100 and state.scrap == 6, "Repair cap")
timer()
timer = nil
shop.fire()
assert(state.scrap == 6, "Charged for undamaged hull")
local restored = assert(round.load(round.save(state)), "Invalid repair checkpoint")
assert(restored.hull == 100 and restored.scrap == 6, "Repair checkpoint state")
print("PASS", count, "market props, clearance from road", near, "single relay reward and shared trades")
