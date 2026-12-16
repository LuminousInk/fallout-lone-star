-- Solo rules trace. Desk and task callbacks run without walking, aiming, or
-- UI delays. Timestamps count production ticks only, never player session time.
local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local Round = require("../fresh/Round")
local pacts = require("../fresh/Pacts")
local E = require("../fresh/Enterprise")(pacts)
local Route = require("../cab/Route")
local Freight = require("../fresh/TruckFreight")
local state, town = Round.new(), E.new()
local env = table.clone(rb)
local function module(path)
	return luau.load(fs.readFile(path .. ".luau"), { environment = env })()
end
local slots = require("../fresh/Slots")(module("src/shared/WorldBibleCatalog"))
local data = { districts = slots, roads = require("../fresh/Plan")(slots).roads }
local x, z = Freight.zone(slots, 1)
local _, length = Route.itinerary(data, { kind = "wilderness", hub = 1, x = x, z = z })
assert(length and length > 0, "missing Last Exit route")
local distances = { length }
local function work(key, index)
	return E.work(town, state, key, index, distances)
end
local elapsed = 0
local function report(action)
	print(
		string.format(
			"tick %d | %s | %d scrap, %d goods, %d ammo, %d caps",
			elapsed,
			action,
			state.scrap,
			town.goods,
			town.ammo,
			town.caps
		)
	)
end
local timers = {}
env.task = {
	delay = function(delay, fn)
		table.insert(timers, { at = elapsed + delay, fire = fn })
	end,
}
local function advance(n)
	for _ = 1, n do
		elapsed += 1
		E.step(town)
		for i = #timers, 1, -1 do
			if timers[i].at <= elapsed then
				table.remove(timers, i).fire()
			end
		end
	end
end
local root = rb.Instance.new("Folder")
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local g = {
	put = function(parent, id)
		local m = bank[id]:Clone()
		m.Parent = parent
		return m
	end,
}
local keys = {}
local function prompt(model, title, _, callback)
	local key = rb.Instance.new("ProximityPrompt")
	key.Enabled = true
	key.Parent = model:FindFirstChildWhichIsA("BasePart")
	keys[title] = function()
		assert(key.Enabled, title)
		callback(nil, key)
	end
	return key
end
-- Load the shipping crate loop so a change to stock values or cooldowns
-- changes this route as well. The test harness supplies only scene bindings.
env.workspace = root
env.salvageClaim = module("fresh/SalvageClaim")
env.slots, env.root, env.g, env.V = slots, root, g, rb.Vector3.new
env.state, env.prompt = state, prompt
env.grant = function(amount)
	state.scrap = math.min(999999, state.scrap + amount)
end
local source = fs.readFile("fresh/Loop.luau")
local stock = assert(source:match("(local yardStock = .-)%s+local station = g.put"), "yard stock moved")
luau.load(stock, { environment = env })()
assert(state.scrap == 0 and town.goods == 0 and town.caps == 0 and not work("refine"), "fresh stock mismatch")
report("fresh camp")
for _, title in { "Rail spikes", "Coupler pins", "Brake shoes" } do
	keys[title]()
end
assert(Round.build(state) and state.barricades == 1, "yard no longer funds first gate")
report("yard sweep and gate")
local faction
for i, pact in pacts.list do
	if pact.key == "loop" then
		faction = i
	end
end
assert(faction, "missing market faction")
module("fresh/Market").install(root, g, slots[8], prompt, function(amount)
	E.clear(town, faction)
	env.grant(amount)
end, function(cost, amount)
	return Round.repair(state, cost, amount)
end, {
	beginJob = function()
		assert(E.beginJob(town, faction))
	end,
	bindJob = function() end,
})
keys["Stranded taxi"]()
keys["Dark sign"]()
assert(E.unlocked(town, 1))
report("Last Exit relay restored")
assert(not work("workers", 1), "overbooked the roster")
assert(work("militia", -1) and work("workers", 1), "blocked assignment")
assert(work("refine"))
local duration = town.shift
assert(duration > 0 and work("workers", -1), "cannot reassign shift")
local sent, reason = work("dispatch", 1)
assert(not sent and reason == "Sorting paused / Need 1 more hand", "paused shipment needs staffing advice")
assert(work("workers", 1))
sent, reason = work("dispatch", 1)
assert(not sent and reason == "Sorting / Goods ready in " .. duration .. "s", "working shift needs ETA")
report("watch reassigned to workshop")
advance(duration)
assert(work("workers", -1) and work("militia", 1), "watch cannot resume")
assert(town.goods >= 2, "not enough stock for export and watch")
report("shift complete and watch restored")
assert(work("dispatch", 1))
local payout, trip = town.payout, town.eta
assert(trip > 0 and not work("drivers", -1), "driver lock")
report("caravan outbound")
assert(work("munitions") and not work("munitions"), "double spent shipment")
local reset = timers[1].at - elapsed
assert(reset > 0 and reset < trip, "yard still waiting after caravan")
advance(reset)
report("yard crates available again")
advance(trip - reset - 1)
assert(town.caps == 0, "paid before return")
advance(1)
assert(town.caps == payout and town.freight == 0, "incorrect payment")
report("caravan back")
assert(work("medkits") and town.medkits == 1, "first shipment cannot fund medicine")
report("bought one medkit")
assert(Round.begin(state, 1))
local roster = require("../fresh/Horde").plan(require("../fresh/Approach"), state.wave, 1, state.remaining)
-- Assume two breaches and one defeat. Exercise the production injury
-- threshold without claiming real combat, movement or watch performance.
local handler = assert(fs.readFile("fresh/Commerce.luau"):match("(function api.breach.-)%s+function api.boost"))
local damageByLane = {}
local function record(side, key, amount)
	assert(key == "Damage" and amount > 0, "invalid breach entry")
	damageByLane[side] = (damageByLane[side] or 0) + amount
end
local breachDamage = luau.load("local savedHull, wounds, api = 0, 0, {}\n" .. handler .. "\nreturn api.breach", {
	environment = { record = record, E = E, town = town, state = state, event = { FireAllClients = function() end } },
})()
for i, unit in roster do
	local breach = i <= 2
	local hit = if breach then breachDamage(Round.damage(state, unit.role, unit.lane.name), unit.lane.name) else nil
	assert(Round.resolve(state, breach, unit.role, hit) == (i == #roster), "unexpected end of defense")
end
assert(damageByLane[roster[1].lane.name] + damageByLane[roster[2].lane.name] == 100 - state.hull, "wrong lane loss")
E.victory(town, state)
assert(state.wave == 1 and state.hull > 0 and town.injured == 1, "first wave injury mismatch")
local clinic = E.codec(town, Round)
local injury = assert(clinic.load(clinic.save(state)), "injury checkpoint")
assert(work("recover") and town.injured == 0 and town.medkits == 0, "treatment failed")
report("simulated first defense and treatment")
assert(E.free(town) == 1 and work("workers", 1), "cannot reassign after injury")
local manual = clinic.save(state)
clinic.restore(state, injury)
assert(work("recoverTo", 1) and clinic.save(state) == manual, "treat and assign differs from manual recovery")
keys["Rail spikes"]()
assert(work("refine"), "cannot resume production after treatment")
report("reassigned and resumed production")
print("PASS solo rules only | workshop ticks", duration, "caravan ticks", trip, "first payout", payout)
