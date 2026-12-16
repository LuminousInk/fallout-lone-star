local E = require("../fresh/Enterprise")(require("../fresh/Pacts"))
local R = require("../fresh/Round")
local horde = require("../fresh/Horde")
local approach = require("../fresh/Approach")
local town, state = E.new(), R.new()
local codec = E.codec(town, R)
assert(not E.allocatePhantom(town, 1) and E.beginJob(town, 2) and not E.allocatePhantom(town, 2), "must finish Dead Air")
E.clear(town, 2)
local base = codec.save(state)
for _, bad in { 0, 3, -1, false, 1.5, "1" } do
	assert(not E.allocatePhantom(town, bad), "invalid channel")
end
for plan = 1, 2 do
	assert(E.allocatePhantom(town, plan) and not E.allocatePhantom(town, 3 - plan), "relay choice must lock")
	local code = codec.save(state)
	assert(code:match("^STR11%-") and code:match("%-0%-" .. plan .. "$"), "relay-only suffix")
	for _, bad in { "0", "3", "1.5", "", "-1" } do
		assert(not codec.load((code:gsub("%d+$", bad))), "invalid relay accepted")
	end
	town.cleared = 0
	assert(not codec.load(codec.save(state)), "unearned relay")
	codec.restore(state, assert(codec.load(code)))
	assert(town.phantomPlan == plan and town.webbPlan == 0 and codec.save(state) == code, "relay round-trip")
	codec.restore(state, assert(codec.load(base)))
	assert(town.phantomPlan == 0 and codec.save(state) == base, "legacy rollback")
end
E.clear(town, 6) -- Last Exit crossing
town.drivers, town.militia = 1, 0
local before = E.terms(town, 1, 2)
assert(E.allocatePhantom(town, 1))
local after = E.terms(town, 1, 2)
assert(before.delay == 20 and after.delay == 0 and after.price > before.price, "dust coverage")
town.militia = 6
assert(E.terms(town, 1, 2).safety == 4, "route safety cap")
for party = 1, 4 do
	for wave = 1, 50 do
		local plain = horde.plan(approach, wave, party, 12)
		local warned = horde.plan(approach, wave, party, 12, 8)
		for i, p in warned do
			assert(p.at == plain[i].at + 8 and p.index == plain[i].index and p.at >= 8, "roster order and delay")
		end
		for _, lane in approach.lanes do
			local n, eta = horde.forecast(lane, approach.breach, {}, plain, 0)
			local count, delayed, active = horde.forecast(lane, approach.breach, {}, warned, 0)
			assert(n == count and delayed == eta + 8 and active == 0, "forecast drift")
		end
	end
end
print("PASS Phantom eligibility, legacy restore, dust, safety cap and 200 forecast comparisons")
