local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local env = table.clone(rb)
local timer
env.task = {
	delay = function(seconds, fn)
		assert(seconds == 75 and timer == nil, "More than one active cooldown")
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
local payout = 0
road.install(root, { put = put }, prompt, function(n)
	payout += n
end)
local bag, box = triggers.Crate, triggers.Mail
for i = 1, 2 do
	assert(bag.key.Enabled and not box.key.Enabled, "Locked")
	box.fire()
	assert(payout == 6 * (i - 1), "Premature grant")
	bag.fire()
	bag.fire()
	assert(box.key.Enabled and not bag.key.Enabled, "Key state")
	box.fire()
	box.fire()
	bag.fire()
	assert(payout == 6 * i and not box.key.Enabled and not bag.key.Enabled, "Payment or cooldown")
	timer()
	timer = nil
end
print("PASS", count, "props, nearest road center", near, "two shared payouts", payout)
