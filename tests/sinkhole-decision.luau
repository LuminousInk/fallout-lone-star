local P = require("../fresh/Pacts")
local E = require("../fresh/Enterprise")(P)
local R = require("../fresh/Round")
local t, s = E.new(), R.new()
local codec = E.codec(t, R)
assert(not E.allocateSinkhole(t, 1) and E.beginJob(t, 7) and not E.allocateSinkhole(t, 2), "finish Last Fare")
E.clear(t, 7)
local base = codec.save(s)
for _, bad in { 0, 3, -1, false, 1.5, "1" } do
	assert(not E.allocateSinkhole(t, bad), "invalid plan")
end
for plan = 1, 2 do
	assert(E.allocateSinkhole(t, plan) and not E.allocateSinkhole(t, 3 - plan), "decision lock")
	local code = codec.save(s)
	assert(code:match("^STR14%-") and code:match("%-0%-0%-0%-0%-" .. plan .. "$"), "standalone choice")
	for _, bad in { "0", "3", "1.5", "", "-1" } do
		assert(not codec.load((code:gsub("%d+$", bad))), "invalid plan accepted")
	end
	t.cleared = 0
	assert(not codec.load(codec.save(s)), "unearned benefit")
	codec.restore(s, assert(codec.load(code)))
	assert(t.sinkholePlan == plan and t.loopPlan == 0 and codec.save(s) == code, "isolated round trip")
	codec.restore(s, assert(codec.load(base)))
	assert(t.sinkholePlan == 0 and codec.save(s) == base, "older save restored")
end

assert(P.can(4, 7) and not P.can(7, 4) and P.effects(47).buyout, "asymmetric water buyout")
E.clear(t, 4)
t.allies, t.xp, t.water, s.scrap = 47, 7, 6, 10
local roads = { 2300, 4000, 5400, 6100 }
local function quote(manual, cargo)
	return E.quote(t, roads[3], manual, cargo, E.terms(t, 3, E.day(s)))
end
local manual, auto, ore = quote(true, 2), quote(false, 2), quote(false, 3)
assert(E.work(t, s, "load", 3, roads, 1, 0, 2) and t.payout == manual, "existing water order")
assert(E.allocateSinkhole(t, 1) and t.payout == manual, "in-flight payout must stay fixed")
assert(quote(true, 2) == manual + 4 and quote(false, 2) == auto + 4 and quote(false, 3) == ore, "flat premium")
local active = codec.save(s)
codec.restore(s, assert(codec.load(active)))
assert(E.work(t, s, "sell", nil, roads, 1, 3) and t.caps == manual, "sealed delivery after restore")
assert(E.work(t, s, "dispatch", 3, roads, nil, nil, 2) and t.payout == auto + 4, "next shipment")
local payout = t.payout
for _ = 1, t.eta + 1 do
	E.step(t)
end
assert(t.caps == manual + payout, "single payment")

codec.restore(s, assert(codec.load(base)))
assert(E.allocateSinkhole(t, 2), "open cistern")
E.victory(t, s)
assert(t.population == 3, "no room")
t.housing = 9
E.victory(t, s)
assert(t.population == 3, "no spare water")
E.clear(t, 3)
t.water, t.allies, t.xp = 12, 37, 7
E.victory(t, s)
assert(t.population == 7 and E.free(t) == 4, "Rosary and Sinkhole plus open cistern")
E.victory(t, s)
assert(t.population == 9, "bed cap")
local choices = { E.allocateWebb, E.allocatePhantom, E.allocateDressings, E.allocateWattz,
	E.allocatePerdido, E.allocateLoop, E.allocateSinkhole }
local fields = { "webbPlan", "phantomPlan", "dressingPlan", "wattzPlan", "perdidoPlan", "loopPlan", "sinkholePlan" }
for mask = 0, 127 do
	local camp = E.new()
	local save = E.codec(camp, R)
	for id, choose in choices do
		E.clear(camp, id)
		assert(choose(camp, 1 + bit32.extract(mask, id - 1)), "all district choices")
	end
	local code = save.save(s)
	local restored = assert(save.load(code), "invalid combined save")
	local fresh = E.new()
	local reader = E.codec(fresh, R)
	reader.restore(s, restored)
	for id, field in fields do
		assert(fresh[field] == 1 + bit32.extract(mask, id - 1), field .. " changed in " .. mask)
	end
	assert(reader.save(s) == code and #code <= 256, "combination drift")
end
print("PASS water buyout, frozen freight, bounded arrivals and 128 combinations")
