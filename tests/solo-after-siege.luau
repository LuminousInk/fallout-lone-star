-- Reuse the solo fixture up to the first gate. Defer the two real field
-- prompts until after the defense. Count economy ticks, not travel or aiming.
local fs, luau = require("@lune/fs"), require("@lune/luau")
local Round = require("../fresh/Round")
local Horde = require("../fresh/Horde")
local Approach = require("../fresh/Approach")
local source = fs.readFile("tests/solo-economy.luau")
local setup, field = source:match('^(.-)(keys%["Stranded taxi"%]%(%).-)report%("Last Exit relay restored"%)')
assert(setup and field, "solo opening moved")
local start = luau.load(setup .. "\nlocal function clear()\n" .. field .. [[
end
return state, town, E, work, advance, clear, faction
]], {
	environment = {
		require = function(path)
			local module = require(path)
			return module
		end,
		print = function() end,
	},
})
local handler = assert(fs.readFile("fresh/Commerce.luau"):match("(function api.breach.-)%s+function api.boost"))

local function run(path)
	local s, t, E, work, advance, clear, market = start()
	assert(s.wave == 0 and s.barricades == 1 and not E.unlocked(t, 1), "unexpected starting gate or route")
	assert(t.workers == 1 and t.militia == 1 and t.drivers == 1 and t.caps == 0, "unexpected starting staff or caps")
	local prepaid = path == "paused"
	if prepaid then
		assert(work("refine"), "yard sweep must fund the first shift")
	end
	local damage = luau.load("local savedHull, wounds, api = 0, 0, {}\n" .. handler .. "\nreturn api.breach", {
		environment = { record = function() end, E = E, town = t, state = s, event = { FireAllClients = function() end } },
	})()
	assert(Round.begin(s, 1))
	local wave = Horde.plan(Approach, s.wave, 1, s.remaining)
	for i, unit in wave do
		local breach = path ~= "clean" and i <= 2
		local hit = if breach then damage(Round.damage(s, unit.role), unit.lane.name) else nil
		assert(Round.resolve(s, breach, unit.role, hit) == (i == #wave), "wave outcome")
	end
	E.victory(t, s)
	assert(s.wave == 1 and s.hull > 0 and not work("dispatch", 1), "shipped before field clearance")
	clear()
	assert(E.trust(t, market) == 1 and E.unlocked(t, 1) and t.caps == 0, "field clearance")
	local waitTicks = 0
	if path ~= "clean" then
		assert(t.injured == 1 and t.workers == 0 and E.free(t) == 0, "injury did not take the worker")
		assert(not work("recover") and not work("refine"), "untreated crew bypass")
		if prepaid then
			local left, scrap = t.shift, s.scrap
			advance(1)
			waitTicks = 1
			assert(t.shift == left and work("coverShift", 2), "watch cannot cover a stalled batch")
			assert(not work("coverShift", 3) and t.drivers == 1 and s.scrap == scrap, "duplicate coverage")
		elseif path == "wait" then
			waitTicks = t.recovery
			advance(waitTicks - 1)
			assert(not work("workers", 1), "early return")
			advance(1)
			assert(E.free(t) == 1 and not work("refine"), "recovery should release a hand for assignment")
			assert(work("workers", 1), "could not reassign recovered worker")
		else
			assert(work("militia", -1) and work("workers", 1), "cannot transfer watch to factory")
		end
	end
	if not prepaid then
		assert(work("refine"), "no affordable shift after clearance")
	end
	local duration = t.shift
	advance(duration)
	assert(t.goods == 1 and t.ammo > 0, "one paid batch should yield an export and ammunition")
	if t.militia == 0 then
		assert(work("workers", -1) and work("militia", 1), "could not restore watch")
	end
	assert(work("dispatch", 1))
	local payout, trip = t.payout, t.eta
	assert(trip > 0 and payout > 0 and t.goods == 0 and not work("dispatch", 1), "duplicate dispatch")
	advance(trip - 1)
	assert(t.caps == 0 and t.freight == 1, "early caravan payout")
	advance(1)
	assert(t.caps == payout and t.freight == 0 and t.eta == 0, "shared payment missing")
	if t.workers == 0 then
		assert(work("workers", 1), "the injured hand should be available again after the trip")
	end
	assert(t.workers == 1 and t.drivers == 1 and t.militia == 1, "opening crew not restored")
	advance(1)
	assert(t.caps == payout and work("medkits"), "duplicate payment or unaffordable first medkit")
	print(string.format("%s | wait %d + shift %d + freight %d ticks | +%d caps", path, waitTicks, duration, trip, payout))
end

for _, path in { "clean", "wait", "transfer", "paused" } do
	run(path)
end
print("PASS solo gate, siege, Last Exit clearance, worker coverage and shared freight")
