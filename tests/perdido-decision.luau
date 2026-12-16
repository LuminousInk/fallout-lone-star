local P = require("../fresh/Pacts")
local E = require("../fresh/Enterprise")(P)
local R = require("../fresh/Round")
local t, s = E.new(), R.new()
local codec = E.codec(t, R)
assert(not E.allocatePerdido(t, 1) and E.beginJob(t, 5) and not E.allocatePerdido(t, 2), "fit first")
E.clear(t, 5)
local base = codec.save(s)
for _, bad in { 0, 3, -1, false, 1.5, "1" } do
	assert(not E.allocatePerdido(t, bad), "invalid routing")
end
for plan = 1, 2 do
	assert(E.allocatePerdido(t, plan) and not E.allocatePerdido(t, 3 - plan), "decision lock")
	local code = codec.save(s)
	assert(code:match("^STR12%-") and code:match("%-0%-0%-" .. plan .. "$"), "independent routing")
	for _, bad in { "0", "3", "1.5", "", "-1" } do
		assert(not codec.load((code:gsub("%d+$", bad))), "bad suffix")
	end
	t.cleared = 0
	assert(not codec.load(codec.save(s)), "unearned Governor")
	codec.restore(s, assert(codec.load(code)))
	assert(t.perdidoPlan == plan and t.phantomPlan == 0 and codec.save(s) == code, "round trip")
	codec.restore(s, assert(codec.load(base)))
	assert(t.perdidoPlan == 0 and codec.save(s) == base, "legacy rollback")
end
local hit = E.damage(t, 12)
assert(E.allocatePerdido(t, 2) and E.damage(t, 12) == hit - 1, "reserve")
t.caps = 47
assert(not E.work(t, s, "reactor") and t.reactor == 0, "reactor still needs caps")
t.caps = 48
assert(E.work(t, s, "reactor") and t.caps == 0 and E.damage(t, 12) == hit - 4, "reactor synergy")
assert(select(2, E.damage(t, 12)) == 2, "paid reactor credit")
assert(E.damage(t, 1) == 1 and select(2, E.damage(t, 1)) == 0, "minimum loss")
codec.restore(s, assert(codec.load(base)))
t.workers, t.drivers, t.militia = 3, 0, 0
s.scrap = 6
assert(E.work(t, s, "refine") and E.allocatePerdido(t, 1), "allocate during active shift")
assert(s.scrap == 0 and t.batch == 3, "no retrospective discount")
while t.shift > 0 do
	E.step(t)
end
for balance = 0, 7 do
	s.scrap = balance
	local cost, count = E.previewShift(t, s, P.effects(t.allies))
	local expected = math.min(3, math.ceil(balance / 2))
	assert(count == expected and cost == math.max(0, 2 * expected - 1), "one discount per batch")
end
assert(not E.work(t, s, "refine", 2) and s.scrap == 7, "unauthorized labor increase")
assert(E.work(t, s, "refine", 3) and s.scrap == 2 and t.batch == 3, "three hands cost five")
print("PASS Governor unlock, paid reactor, floor, batch pricing, STR12 and older saves")
