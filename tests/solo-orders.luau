-- Replay the same fresh solo camp through three opening allocations.
-- Production ticks exclude walking, fighting and time spent at menus.
local fs, luau = require("@lune/fs"), require("@lune/luau")
local source = fs.readFile("tests/solo-economy.luau")
local opening = assert(source:match('^(.-)report%("Last Exit relay restored"%)'), "solo opening moved")
local start = luau.load(opening .. [[
return state, town, E, work, advance, keys, distances, faction
]], { environment = {
	require = function(path)
		local m = require(path)
		return m
	end,
	print = function() end,
} })
local Round = require("../fresh/Round")
local Horde = require("../fresh/Horde")
local Approach = require("../fresh/Approach")
local handler = assert(
	fs.readFile("fresh/Commerce.luau"):match("(function api.breach.-)%s+function api.boost"),
	"breach callback moved"
)
local function run(order, care)
	local s, t, E, work, advance, keys, distances, market = start()
	assert(E.trust(t, market) == 1 and s.scrap == 5 and s.barricades == 1, "fresh market stock")
	local function night()
		assert(Round.begin(s, 1), "wave start")
		local roster = Horde.plan(Approach, s.wave, 1, s.remaining)
		local damage = luau.load("local savedHull, wounds, api = 0, 0, {}\n" .. handler .. "\nreturn api.breach", {
			environment = { record = function() end, E = E, town = t, state = s, event = { FireAllClients = function() end } },
		})()
		-- Hold two breaches constant to isolate damage, treatment and repair.
		for i, unit in roster do
			local hit = if i <= 2 then damage(Round.damage(s, unit.role, unit.lane.name), unit.lane.name) else nil
			assert(Round.resolve(s, i <= 2, unit.role, hit) == (i == #roster), "wave resolution")
		end
		E.victory(t, s)
		return s.hull
	end
	local ticks = 0
	if order == "water" then
		assert(work("water") and work("workers", -1) and work("drivers", 1), "water roster")
		assert(E.work(t, s, "dispatch", 1, distances, nil, nil, 2), "water export")
	else
		if order == "factory" then
			assert(work("militia", -1) and work("workers", 1), "factory staffing")
		else
			assert(Round.build(s), "second gate")
		end
		assert(work("refine"), "first shift")
		ticks = t.shift
		advance(ticks)
		assert(work("dispatch", 1), "first shipment")
	end
	ticks += t.eta
	advance(t.eta - 1)
	assert(t.caps == 0, "early payout")
	advance(1)
	local income = t.caps
	if order == "water" then
		assert(work("drivers", -1) and work("workers", 1), "release driver")
	elseif order == "factory" then
		assert(work("workers", -1) and work("militia", 1), "return watch")
	end
	local treated = not care and work("medkits")
	local firstHull = night()
	assert(t.injured == 1, "first injury")
	local waitTicks = t.recovery
	if care == "desk" then
		assert(work("buyCare", 1), "desk treatment and assignment")
		waitTicks = 0
	elseif treated then
		assert(work("recover"), "medkit use")
		waitTicks = 0
	else
		advance(waitTicks)
	end
	assert(t.injured == 0 and (care == "desk" or work("workers", 1)), "recovered worker")
	for _, title in { "Rail spikes", "Coupler pins", "Brake shoes" } do
		keys[title]()
	end
	local extra = 0
	if t.goods == 0 then
		assert(work("refine"), "restock shift")
		extra = t.shift
		advance(extra)
	end
	local exposed = E.terms(t, 1, E.day(s))
	assert(work("workers", -1) and work("militia", 1), "escort staffing")
	local escorted = E.terms(t, 1, E.day(s))
	assert(exposed.delay > escorted.delay and escorted.delay == 0, "dust mitigation")
	assert(work("dispatch", 1), "second shipment")
	local second = t.eta
	advance(second)
	local secondHull = night()
	assert(s.wave == 2 and secondHull > 0 and E.trust(t, market) == 1, "second defense")
	print(
		string.format(
			"%s | first %d ticks +%d caps | injury %d ticks | second +%d ticks incl processing | caps %d ammo %d scrap %d | hull %d -> %d | escort saves %d ticks",
			order,
			ticks,
			income,
			waitTicks,
			extra + second,
			t.caps,
			t.ammo,
			s.scrap,
			firstHull,
			secondHull,
			exposed.delay
		)
	)
	return { caps = t.caps, ticks = ticks, income = income, waitTicks = waitTicks, extra = extra, hull = secondHull, ammo = t.ammo }
end
local gate, factory, water = run("gate"), run("factory"), run("water")
assert(gate.hull > factory.hull and factory.extra < gate.extra, "gate versus factory")
assert(water.ticks < factory.ticks and water.income < factory.income, "water versus export")
assert(factory.ammo > water.ammo and gate.waitTicks == 0, "opening supplies")
local desk, free = run("gate", "desk"), run("gate", "free")
assert(desk.waitTicks == 0 and free.waitTicks == 75 and free.caps == desk.caps + 6, "free recovery tradeoff")
assert(desk.hull == free.hull and desk.ammo == free.ammo and desk.caps == gate.caps, "treatment parity")
print("PASS solo orders | 5 fresh camps, 10 shipments, 10 simulated nights")
