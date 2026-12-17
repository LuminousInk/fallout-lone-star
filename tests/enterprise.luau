local E = require("../fresh/Enterprise")(require("../fresh/Pacts"))
local Round = require("../fresh/Round")
local state, t = Round.new(), E.new()
local codec = E.codec(t, Round)
local distances = { 2800, 4100, 5800, 3050 }
local function doWork(action, index, car, hub, cargo)
	return E.work(t, state, action, index, distances, car, hub, cargo)
end
local function checkpoint()
	local code = codec.save(state)
	local saved = codec.load(code)
	assert(saved, "rejected own checkpoint: " .. code)
	local restoreTown, restoreState = E.new(), Round.new()
	local restoreCodec = E.codec(restoreTown, Round)
	restoreCodec.restore(restoreState, saved)
	assert(restoreCodec.save(restoreState) == code, "save round trip")
	return code
end
do
	local bonus = require("../fresh/Pacts").effects(0)
	local cost, batch, blocker = E.previewShift(t, state, bonus)
	assert(cost == 0 and batch == 0 and blocker == "Bring 2 scrap to start", "release worker")
	assert(doWork("workers", -1))
	state.scrap = 10
	assert(select(3, E.previewShift(t, state, bonus)) == "Assign a worker first", "labor blocker")
	assert(doWork("workers", 1))
	t.goods = 999
	assert(select(3, E.previewShift(t, state, bonus)) == "Ship goods to free storage", "return worker")
	t.goods = 0
end
state.scrap = 62
local first = checkpoint()
assert(first == Round.save(state) and first:sub(1, 4) == "STR1", "legacy camp code changed")
for _, action in { "pulse", "turret", "reactor", "engine", "support", "medkits" } do
	assert(not doWork(action), "advanced purchase with just scrap")
end
assert(not doWork("recruit") and doWork("housing") and not doWork("recruit"), "water required")
assert(doWork("water") and doWork("recruit") and doWork("workers", 1), "expansion")
assert(t.workers == 2 and E.free(t) == 0 and not doWork("drivers", 1), "overbooked shift")
local cost, batch = E.previewShift(t, state, require("../fresh/Pacts").effects(t.allies))
assert(cost == 4 and batch == 2, "wrong two-person quote")
assert(doWork("refine") and not doWork("refine"), "overlapping shifts")
assert(doWork("workers", -1))
E.step(t)
assert(not E.assist(t, "Sorting"), "assistance replaced missing worker")
assert(t.shift == 12 and doWork("workers", 1), "understaffed line ran")
local full = table.clone(t)
full.shift, full.goods = 2, 998
assert(not E.assist(full, "Packing"), "assistance overfilled storage")
E.step(full)
assert(full.shift == 2 and full.goods == 998 and full.ammo == 0, "packing overflow")
full.goods -= 1
E.step(full)
E.step(full)
assert(full.shift == 0 and full.goods == 999 and full.ammo == 6, "blocked goods lost")
local working = checkpoint()
assert(working:sub(1, 4) == "STR2", "missing crew")
for _ = 1, 12 do
	E.step(t)
end
assert(t.goods == 2 and t.ammo == 6 and state.scrap == 49, "shift inventory")
assert(not doWork("dispatch", 1) and t.goods == 2, "uncleared road")
for i, k in { 6, 4, 7, 8 } do
	E.clear(t, k)
	E.clear(t, k)
	assert(t.xp == i and E.unlocked(t, i), "hub mask or repeated reward")
	local caravan, seconds = E.quote(t, distances[i], false)
	local sale = E.quote(t, distances[i], true)
	assert(sale > caravan and seconds > 0, "manual premium")
end
assert(E.quote(t, distances[3], false) > E.quote(t, distances[1], false), "distance premium")
assert(doWork("dispatch", 2) and t.goods == 1 and not doWork("drivers", -1), "uncrewed caravan")
local payout = t.payout
local away = checkpoint()
assert(not doWork("load", 2, 1, 0) and not doWork("cancel", 2, 1, 0), "freight double booking")
for _ = 1, t.trip - 1 do
	assert(not E.step(t), "premature payment")
end
assert(E.step(t) == payout and not E.step(t) and t.caps == payout, "return pays once")
codec.restore(state, codec.load(away))
assert(t.eta == t.trip and t.caps == 0 and t.goods == 1, "restore staged caravan")
for _ = 1, t.trip do
	E.step(t)
end
assert(t.caps == payout and doWork("load", 1, 2, 0), "missing truck")
checkpoint()
assert(not doWork("sell", nil, 1, 1) and not doWork("sell", nil, 2, 2), "wrong driver or buyer")
local manual = t.payout
assert(doWork("sell", nil, 2, 1) and not doWork("sell", nil, 2, 1) and t.caps == payout + manual, "delivery replay")
assert(doWork("load", 3, 1, 0, 2) and state.scrap == 48 and t.goods == 0, "spare water filling")
assert(
	not doWork("cancel", nil, 1, 2) and doWork("cancel", nil, 1, 0) and state.scrap == 49 and t.goods == 0,
	"water refund"
)
assert(not doWork("dispatch", 1, nil, nil, 3), "fabricated ore")
t.ore = 1
assert(doWork("load", 4, 2, 0, 3) and t.ore == 0 and t.cargo == 3, "ore handoff")
checkpoint()
assert(doWork("cancel", nil, 2, 0) and t.ore == 1 and t.goods == 0, "ore refund")
t.caps = 153
for _, action in { "pulse", "turret", "reactor", "engine", "support", "medkits" } do
	assert(doWork(action), "paid upgrade refused")
end
assert(t.caps == 0 and not doWork("pulse"), "duplicate upgrade")
local before = E.damage(t, 27)
E.breach(t, 1)
assert(t.workers == 1 and t.injured == 1 and E.free(t) == 0, "injury scheduling")
checkpoint()
assert(doWork("recover") and t.medkits == 0 and t.recovery == 0, "infirmary")
E.breach(t, 1)
for _ = 1, 75 do
	E.step(t)
end
assert(E.free(t) == 1, "recovery")
t.xp = 7
E.clear(t, 1)
E.clear(t, 5)
t.allies = 15
assert(E.damage(t, 27) < before, "allied defense")
state.hull = 65
E.victory(t, state)
assert(state.hull == 65 + E.guardRepair and E.guardRepair == 3, "a posted guard mends three hull after a win")
checkpoint()
for field, invalid in
	{ cargo = 3, allies = 14, workers = 4, eta = 1, injured = 1, water = 5, caps = 1000000, ore = 1000 }
do
	local was = t[field]
	t[field] = invalid
	assert(not codec.load(codec.save(state)), "accepted malformed " .. field)
	t[field] = was
end
assert(not codec.load(working .. "-1") and not codec.load(working:sub(1, -3)) and not codec.load(42), "invalid suffix")
codec.restore(state, codec.load(first))
assert(checkpoint() == first and t.population == 3 and t.engine == 0 and t.caps == 0, "legacy reset")

-- A released shipment must settle at its saved price and ETA even after
-- a balance change. The literal fixture also pins STR2 field order.
local old = "STR2-12-2-0-90-3-3-3-1-1-1-0-0-0-0-0-255-7-27-0-0-0-0-0-0-1-0-1-17-0-0-125-0-1"
codec.restore(state, assert(codec.load(old), "STR2 dispatch load"))
assert(checkpoint() == old and E.step(t) == 17 and t.caps == 17, "legacy dispatch repriced")

local function camp(order)
	t, state = E.new(), Round.new()
	codec = E.codec(t, Round)
	for index = 1, 8 do
		E.clear(t, index)
	end
	state.scrap, t.allies = 20, order
end
for _, order in { 37, 73, 7 } do
	camp(order)
	assert(doWork("housing") and doWork("water"), "growth capacity")
	state.hull = 60
	E.victory(t, state)
	assert(t.population == (if order == 7 then 5 else 6), "growth bonus")
	-- One guard mends 3; the medic order adds 3 more.
	assert(state.hull == (if order == 7 then 63 else 66), "medic repair")
	E.victory(t, state)
	assert(t.population == 6, "capacity exceeded")
end
for _, order in { 45, 54, 4 } do
	camp(order)
	assert(doWork("workers", -1) and doWork("refine"), "robot-only shift")
	checkpoint()
	for _ = 1, t.shift do
		E.step(t)
	end
	assert(t.goods == (if order == 4 then 1 else 3) and t.ammo == t.goods * 3, "automated shift")
	assert(state.scrap == (if order == 4 then 18 else 16), "robot labor costs")
end
local function ship(order)
	camp(order)
	t.goods = 1
	assert(doWork("dispatch", 1))
	local duration = t.trip
	for _ = 1, duration do
		E.step(t)
	end
	assert(t.freight == 0 and t.caps > 0, "missing payment")
	return t.caps, duration
end
local _, soloTime = ship(6)
for _, order in { 56, 65 } do
	local _, duration = ship(order)
	assert(duration == 83 and duration < soloTime, "convoy turnaround")
end
for _, order in { 27, 72 } do
	local payoutPair = ship(order)
	assert(payoutPair == 19 and payoutPair > ship(7) and payoutPair > ship(2), "safe corridor payout")
end
for _, order in { 15, 51 } do
	camp(order)
	assert(E.damage(t, 36) == 19, "fortress breach")
end
for seats = 1, 4 do
	camp(1567)
	assert(Round.begin(state, seats) and state.remaining == 2 + seats, "crew siege size")
	local hit = E.damage(t, Round.damage(state, "Bullhorn"))
	Round.resolve(state, true, "Bullhorn", hit)
	assert(state.hull == 83, "stacked fortress defense")
end
camp(4257)
t.drivers, t.population, t.water, t.housing, t.ore = 4, 6, 6, 6, 1
assert(doWork("load", 3, 1, 0, 3), "load ore")
checkpoint()
-- Four drivers add the +30% dispatch bonus to the quote (71 caps before it).
assert(doWork("sell", nil, 1, 3) and t.caps == 85, "maximum trade stack " .. t.caps)
print(
	"PASS enterprise: crew limits, stock, four buyers, caravan and truck settlement, injuries, upgrades and STR1/STR2"
)

-- A remote buyer can open before the Last Exit junction is safe.
camp(0)
t.cleared = 0
E.clear(t, 4)
local firstTerms = E.terms(t, 2, 1)
E.clear(t, 6)
local onward = E.terms(t, 2, 1)
assert(firstTerms.safety == 1 and onward.safety == 2 and E.terms(t, 1, 1).safety == 1, "junction credit")
assert(
	E.quote(t, distances[2], false, 1, onward) > E.quote(t, distances[2], false, 1, firstTerms),
	"junction did not raise price"
)
for mask = 0, 15 do
	local town = E.new()
	town.allies = 27
	local buyers = {}
	for hub, district in { 6, 4, 7, 8 } do
		if bit32.btest(mask, 2 ^ (hub - 1)) then
			E.clear(town, district)
			table.insert(buyers, hub)
		end
	end
	for day = 1, 10 do
		local chosen = if day < 3 or #buyers == 0 then 0 else buyers[1 + (day - 3) % #buyers]
		for drivers = 0, 1 do
			town.drivers = drivers
			assert(E.jackpotHub(town, day) == chosen, "daily buyer changed with staffing")
			for hub = 1, 4 do
				local terms = E.terms(town, hub, day)
				assert(terms.jackpot == (hub == chosen and terms.safety >= 3), "open buyer or safety mismatch")
			end
		end
	end
end
for _, order in { 27, 72, 4257 } do
	camp(order)
	for day = 3, 10 do
		for hub = 1, 4 do
			local terms = E.terms(t, hub, day)
			assert(terms.jackpot == (hub == 1 + (day - 3) % 4), "jackpot rotation")
			assert(E.quote(t, distances[hub], true, 3, terms) <= 200, "payout cap")
		end
	end
	t.drivers = 0
	assert(not E.terms(t, 1, 3).jackpot, "low safety jackpot")
	t.drivers = 1
	state.wave = 2
	t.goods = 2
	assert(doWork("load", 1, 1, 0))
	local price = t.payout
	assert(price == E.quote(t, distances[1], true, 1, E.terms(t, 1, 3)), "load quote")
	assert(Round.begin(state, 1) and E.day(state) == 3, "day rotated at siege start")
	state.remaining = 0
	assert(
		E.day(state) == 4 and price > E.quote(t, distances[1], true, 1, E.terms(t, 1, 4)),
		"expired price before sale"
	)
	local frozen = checkpoint()
	codec.restore(state, codec.load(frozen))
	assert(doWork("sell", nil, 1, 1) and t.caps == price, "truck repriced on restore")
end
camp(47)
t.water, state.wave = 6, 2
local contract = E.terms(t, 1, 3)
assert(not contract.jackpot and contract.water == 1.5, "buyout terms")
local expected = math.floor((8 + distances[1] / 600) * 0.65 * 1.5 * 1.35 * 0.8)
assert(doWork("dispatch", 1, nil, nil, 2) and t.payout == expected and state.scrap == 19, "water buyout")
assert(
	t.water == 6 and E.quote(t, distances[1], false, 1, contract) == E.quote(t, distances[1], false, 1),
	"water premium affected normal goods or supply"
)
for _, order in { 0, 2, 4, 7 } do
	camp(order)
	assert(E.jackpotHub(t, 3) == 0, "buyer without pair")
	assert(not E.terms(t, 1, 3).jackpot and E.terms(t, 1, 3).water == 1, "unearned bonus")
end
print("PASS trade terms: Last Exit protection, jackpot rotation, sealed delivery and water buyout")

-- Exercise every combination of the seven pending physical handoffs.
for mask = 1, 127 do
	t, state = E.new(), Round.new()
	codec = E.codec(t, Round)
	for i = 1, 7 do
		if bit32.btest(mask, 2 ^ (i - 1)) then
			assert(E.beginJob(t, i) and not E.beginJob(t, i), "repeated job start")
		end
	end
	local code = checkpoint()
	assert(code:sub(1, 5) == "STR3-" and t.activeJobs == mask and #code <= 256, "pending job format")
	local prefix = code:match("^(.*%-)%d+$")
	assert(
		not codec.load(prefix .. "0") and not codec.load(prefix .. "128") and not codec.load(code .. "-2"),
		"invalid job bits"
	)
	for i = 1, 7 do
		if bit32.btest(mask, 2 ^ (i - 1)) then
			E.clear(t, i)
			assert(E.jobStage(t, i) == 3 and not E.beginJob(t, i), "cleared job reopened")
		end
	end
	local done = checkpoint()
	assert(done:sub(1, 5) == "STR2-" and t.activeJobs == 0, "unused job suffix")
	local conflicting = done:gsub("^STR2", "STR3") .. "-" .. mask
	assert(not codec.load(conflicting), "pending and completed simultaneously")
end
print("PASS all pending job combinations, validation and return to STR2 after completion")

state, t = Round.new(), E.new()
codec = E.codec(t, Round)
state.scrap = 2
E.clear(t, 6)
assert(doWork("refine") and not doWork("munitions"), "unfinished goods converted")
for _ = 1, t.shift do
	E.step(t)
end
local stock = checkpoint()
assert(doWork("munitions", 7) and t.ammo == 9 and t.goods == 0, "wrong ammunition conversion")
assert(not doWork("dispatch", 1) and not doWork("munitions"), "converted stock spent twice")
local spent = checkpoint()
codec.restore(state, assert(codec.load(spent)))
assert(not doWork("munitions") and t.ammo == 9, "restored conversion replay")
codec.restore(state, assert(codec.load(stock)))
assert(doWork("dispatch", 1) and not doWork("munitions") and t.ammo == 3, "freight diverted after departure")
codec.restore(state, assert(codec.load(stock)))
t.ammo = 994
assert(not doWork("munitions") and t.goods == 1 and t.ammo == 994, "overflow charged stock")
t.ammo = 993
assert(doWork("munitions") and t.goods == 0 and t.ammo == 999, "last pack did not fit")
print("PASS finished stock conversion, competing exports, capacity, checkpoint replay")

camp(0)
state.wave, t.goods = 1, 2
local dusty = E.terms(t, 1, E.day(state))
local clear = E.terms(t, 1, 1)
local _, usual = E.quote(t, distances[1], false, 1, clear)
local _, manualTime = E.quote(t, distances[1], true, 1, dusty)
assert(dusty.dust and dusty.delay == 20 and manualTime == usual and not clear.dust, "manual storm timing")
assert(doWork("dispatch", 1) and t.trip == usual + 20, "delayed trip")
local promised = t.payout
state.wave = 2
assert(not E.terms(t, 1, E.day(state)).dust and E.terms(t, 2, E.day(state)).dust, "front rotation")
codec.restore(state, assert(codec.load(checkpoint())))
assert(t.trip == usual + 20 and t.payout == promised, "overnight contract reset")
t.workers, t.militia = 0, 2
assert(E.terms(t, 1, 2).delay == 0 and t.eta == usual + 20, "escort applied retroactively")
print("PASS dust front, manual bypass, watch shift and frozen manifest")
