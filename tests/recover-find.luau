local E = require("../fresh/Enterprise")(require("../fresh/Pacts"))
local Round = require("../fresh/Round")
local t, state = E.new(), Round.new()

local function check(id, expected)
	local ok, receipt = E.recoverFind(t, state, id)
	assert(ok == expected and type(receipt) == "string" and #receipt > 0, id)
end

t.ore = 998
check("copper_adit", true)
check("copper_adit", false)
assert(t.ore == 999, "ore cap")

check("palo_pinto_ranch", false)
assert(t.reserve == 0, "missing locker")
t.plots = E.layout(t) + 1024
t.reserve = 25
check("palo_pinto_ranch", false)
assert(t.reserve == 25, "partial reserve")
t.reserve = 24
check("palo_pinto_ranch", true)
assert(t.reserve == 30, "reserve cap")

check("brazos_diner", false)
t.injured, t.recovery = 2, 42
check("brazos_diner", true)
assert(t.recovery == 12 and t.injured == 2, "active recovery")
local quote, prompt = E.findQuote(t, state, "brazos_diner")
assert(quote == "4 scrap or 12s care" and prompt == "12s care", "overstated care")
check("brazos_diner", true)
assert(t.recovery == 0 and t.injured == 0, "completed recovery")

t.ammo = 994
check("phantom_diversion", false)
assert(t.ammo == 994, "partial ammo")
t.ammo = 993
check("phantom_diversion", true)
assert(t.ammo == 999, "ammo cap")

state.scrap = 0
check("caliche_salvage", false)
t.engine = 1
check("caliche_salvage", false)
assert(state.scrap == 0, "missing hauler")
t.engine = 2
state.scrap = 999993
check("caliche_salvage", false)
assert(state.scrap == 999993, "partial scrap")
state.scrap = 999992
check("caliche_salvage", true)
assert(state.scrap == 999999, "scrap cap")
check("unknown", false)
for _, id in E.findIds do
	state.scrap = 999996
	local full = E.findQuote(t, state, id)
	assert(full:find("Need room for 4 scrap", 1, true), "unavailable primary " .. id)
	assert(not E.recoverFind(t, state, id, true) and state.scrap == 999996, "partial payout " .. id)
	state.scrap = 999995
	assert(E.recoverFind(t, state, id, true) and state.scrap == 999999, "exact payout " .. id)
end
print("PASS recover-find / five payouts, capacity and prerequisites")
