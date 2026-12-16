local E = require("../fresh/Enterprise")(require("../fresh/Pacts"))
local R = require("../fresh/Round")
local t, s = E.new(), R.new()
local codec = E.codec(t, R)
assert(not E.allocateLoop(t, 1) and E.beginJob(t, 6) and not E.allocateLoop(t, 2), "repair market first")
E.clear(t, 6)
local base = codec.save(s)
for _, bad in { 0, 3, -1, false, 1.5, "1" } do
	assert(not E.allocateLoop(t, bad), "invalid routing")
end
for plan = 1, 2 do
	assert(E.allocateLoop(t, plan) and not E.allocateLoop(t, 3-plan), "decision lock")
	local code = codec.save(s)
	assert(code:match("^STR13%-") and code:match("%-0%-0%-0%-" .. plan .. "$"), "independent routing")
	for _, bad in { "0", "3", "1.5", "", "-1" } do
		assert(not codec.load((code:gsub("%d+$", bad))), "invalid channel")
	end
	t.cleared = 0
	assert(not codec.load(codec.save(s)), "unearned choice")
	codec.restore(s, assert(codec.load(code)))
	assert(t.loopPlan == plan and t.perdidoPlan == 0 and codec.save(s) == code, "round trip")
	codec.restore(s, assert(codec.load(base)))
	assert(t.loopPlan == 0 and codec.save(s) == base, "legacy rollback")
end
t.goods = 2
s.wave = 1
local dist = { 2700 }
local terms = E.terms(t, 1, 2)
local pay, normal = E.quote(t, dist[1], false, 1, terms)
assert(normal == 140 and terms.delay == 20, "dust fixture")
assert(E.work(t, s, "dispatch", 1, dist, nil, nil, 1), "dispatch")
local eta = t.eta
assert(E.allocateLoop(t, 1), "open lane")
local saved = codec.save(s)
codec.restore(s, assert(codec.load(saved)))
assert(t.eta == eta and t.trip == eta and t.payout == pay, "in-flight quote changed")
local revised, faster = E.quote(t, dist[1], false, 1, terms)
assert(revised == pay and faster == 120, "discount driving only")
local _, manual = E.quote(t, dist[1], true, 1, terms)
assert(manual == 120, "freight lane changed player travel")
print("PASS Last Exit eligibility, STR13, frozen shipment, dust delay and driving speed")
