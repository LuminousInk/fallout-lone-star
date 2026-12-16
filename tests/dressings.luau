local E = require("../fresh/Enterprise")(require("../fresh/Pacts"))
local R = require("../fresh/Round")
local t, s = E.new(), R.new()
local c = E.codec(t, R)
assert(not E.allocateDressings(t, 1), "unearned supplies")
assert(E.beginJob(t, 3) and not E.allocateDressings(t, 2), "unfinished clinic")
E.clear(t, 3)
for _, invalid in { 0, -1, 1.5, 3, "1", false } do
	assert(not E.allocateDressings(t, invalid), "invalid plan")
end
E.breach(t, 1)
assert(t.injured == 1 and t.recovery == 75, "baseline")
local undecided = c.save(s)
assert(E.allocateDressings(t, 1) and t.recovery == 45, "camp choice")
local camp = c.save(s)
assert(camp:match("^STR8%-") and #camp <= 256 and not E.allocateDressings(t, 2), "plan lock")
for _, ending in { "0", "3", "-1", "1.5", "" } do
	assert(not c.load((camp:gsub("%d+$", ending))), "bad plan")
end
local function reset(code)
	local saved = c.load(code)
	assert(saved, "cannot load decision")
	c.restore(s, saved)
	assert(c.save(s) == code, "code drift")
end
reset(camp)
for _ = 1, 44 do
	E.step(t)
end
assert(t.injured == 1 and t.recovery == 1, "camp recovered early")
E.step(t)
assert(t.injured == 0 and t.recovery == 0, "camp timer")
E.breach(t, 1)
assert(t.recovery == 45, "later injuries missed plan")
E.victory(t, s)
assert(t.injured == 1, "stacked both plans")
reset(undecided)
assert(E.allocateDressings(t, 2), "ward choice")
E.breach(t, 2)
assert(t.injured == 2 and t.recovery == 75, "ward baseline")
reset(c.save(s))
E.victory(t, s)
assert(t.injured == 1 and t.recovery == 75, "ward must release exactly one")
E.victory(t, s)
assert(t.injured == 0 and t.recovery == 0, "ward cleared last injury")
E.victory(t, s)
assert(t.injured == 0 and t.population == 3, "ward duplicated resident")
t.cleared = 0
assert(not c.load(c.save(s)), "unearned ward in checkpoint")
reset(camp)
t.recovery = 46
assert(not c.load(c.save(s)), "invalid camp downtime")
t.recovery = 45
t.reserve = 1
assert(not c.load(c.save(s)), "reserve without locker")
print("PASS Mercy Run requirement, 45s camp recovery, one per victory, restore and malformed decisions")
