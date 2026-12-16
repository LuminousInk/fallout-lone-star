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
	m:FindFirstChildWhichIsA("BasePart").CFrame = rb.CFrame.new(x, height(x, z), z)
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
local wreck, sign, shop = triggers.Husk, triggers.Sign, triggers.Scrapper
assert(wreck.key.Enabled and not sign.key.Enabled and not shop.key.Enabled, "Bad initial state")
sign.fire()
shop.fire()
assert(state.scrap == 6 and state.hull == 60, "Early reward")
wreck.fire()
wreck.fire()
assert(not wreck.key.Enabled and sign.key.Enabled, "Missing relay")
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
timer()
timer = nil

for initial = 1, 3 do
	local apply, selectRoute
	local starts, paid, trades = 0, 0, 0
	local commerce = {
		bindJob = function(key, restore)
			assert(key == "loop", "Wrong market binding")
			apply = restore
			restore(initial)
		end,
		bindLoop = function(callback)
			assert(apply and not selectRoute, "wrong loop registration order")
			selectRoute = callback
			if initial ~= 2 then
				callback(if initial == 3 then 1 else 0)
			end
		end,
		beginJob = function(key)
			assert(key == "loop", "Wrong relay job")
			starts += 1
			apply(2)
		end,
	}
	local loaded = rb.Instance.new("Folder")
	local survey = rb.Instance.new("StringValue")
	market.install(loaded, { put = put }, slots[8], prompt, function(amount)
		paid += amount
		apply(3)
	end, function()
		trades += 1
		return initial ~= 2
	end, commerce, survey)
	local wreck, relay, trader = triggers.Husk, triggers.Sign, triggers.Scrapper
	local function checkPin(stage)
		local target = if stage == 1 then wreck.key.Parent elseif stage == 2 then relay.key.Parent else nil
		local expected = if target then target.CFrame.Position else nil
		assert(survey:GetAttribute("Job_loop") == expected, "wrong market destination")
		assert(survey:GetAttribute("JobHint_loop") == ({ "Rusted wreck", "Fit relay" })[stage], "wrong GPS hint")
		assert(survey:GetAttribute("InProgress_loop") == (if stage == 2 then "Fit relay" else nil), "wrong resume hint")
	end
	checkPin(initial)
	local zone = loaded[market.name]
	local label = zone:FindFirstChild("LastExit", true).TextLabel
	local function has(text)
		return label.Text:find(text, 1, true)
	end
	if initial < 3 then
		assert(not has("Allies") and (has("Power out") or has("Fit the relay")), "premature route decision")
	end
	assert(
		wreck.key.Enabled == (initial == 1)
			and relay.key.Enabled == (initial == 2)
			and trader.key.Enabled == (initial == 3),
		"Incorrect restored prompts"
	)
	wreck.fire()
	wreck.fire()
	assert(starts == (if initial == 1 then 1 else 0) and paid == 0, "Restored wreck replayed")
	checkPin(math.max(initial, 2))
	if initial == 1 then
		apply(3) -- A newer checkpoint arrives before the crew fits the relay.
	end
	relay.fire()
	apply(2)
	wreck.fire()
	relay.fire()
	assert(paid == (if initial == 2 then 2 else 0) and trader.key.Enabled, "Restored relay replayed")
	checkPin(3)
	if initial == 2 then
		assert(not zone:GetAttribute("LoopPlan"), "premature restored choice")
		selectRoute(0)
	end
	if initial == 3 then
		assert(has("Auto caravans +20% speed") and zone:GetAttribute("LoopPlan") == 1, "restored freight lane")
	else
		assert(has("Strawn ledger / Allies"), "missing desk hint")
	end
	trader.fire()
	local hint = if initial == 2 then "Check camp damage and scrap" else "Repair crew dispatched"
	selectRoute(2)
	assert(has(hint) and has("Player vehicles +10% speed"), "lost repair or route cue")
	apply(3)
	apply(2)
	trader.fire()
	assert(trades == 1 and not trader.key.Enabled and not relay.key.Enabled, "Restore bypassed cooldown")
	checkPin(3)
	timer()
	timer = nil
	assert(
		trader.key.Enabled and has("Open for camp repairs") and has("Player vehicles +10% speed"),
		"cooldown lost restored route"
	)
	for _, plan in { 1, 2, 0, 2, 0 } do
		selectRoute(plan)
		local expected = ({ "Strawn ledger / Allies", "Freight lane", "Race circuit" })[plan + 1]
		assert(zone:GetAttribute("LoopPlan") == plan and has(expected) and has("Open for camp repairs"), "stale route")
		assert(trades == 1 and paid == (if initial == 2 then 2 else 0), "route award replay")
	end
end
print("PASS Last Exit restored relay, open shop and active trade cooldown")
