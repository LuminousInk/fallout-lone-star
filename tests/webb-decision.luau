local E = require("../fresh/Enterprise")(require("../fresh/Pacts"))
local R = require("../fresh/Round")
local t, s = E.new(), R.new()
local c = E.codec(t, R)
s.scrap = 50
local function restore(code)
	local saved = assert(c.load(code), "invalid checkpoint")
	c.restore(s, saved)
	assert(c.save(s) == code and #code <= 256, "drift")
end
assert(not E.allocateWebb(t, 1) and E.beginJob(t, 1) and not E.allocateWebb(t, 2), "need recorder")
E.clear(t, 1)
local old = c.save(s)
for _, bad in { 0, -1, 3, false, "1", 1.5 } do
	assert(not E.allocateWebb(t, bad), "malformed plan")
end
assert(E.allocateWebb(t, 1) and not E.allocateWebb(t, 2), "rescue lock")
local rescue = c.save(s)
assert(rescue:match("^STR10%-") and rescue:match("%-0%-0%-3$"), "Webb-only encoding")
for _, bad in { "0", "5", "-1", "1.5", "" } do
	assert(not c.load((rescue:gsub("%d+$", bad))), "malformed waiting")
end
assert(not c.load((rescue:gsub("^STR10", "STR11"))), "unsupported version")
t.cleared = 0
assert(not c.load(c.save(s)), "unearned rescue")
restore(rescue)
assert(t.webbWaiting == 2 and t.population == 3 and E.free(t) == 0, "camp already full")
E.victory(t, s)
assert(s.scrap == 52, "waiting salvage")
assert(E.work(t, s, "housing", 4) and t.webbWaiting == 2, "missing water ignored")
restore(c.save(s))
assert(
	E.work(t, s, "water", 9) and t.webbWaiting == 0 and t.population == 5 and E.free(t) == 2,
	"second utility did not admit survivors"
)
restore(c.save(s))
E.victory(t, s)
assert(t.population == 5 and s.scrap == 45, "duplicate salvage or arrivals")
t.webbWaiting = 1
assert(not c.load(c.save(s)), "open beds left idle")
restore(old)
assert(t.webbPlan == 0 and t.webbWaiting == 0 and E.kitCost(t) == 24, "legacy rollback")
t.housing, t.water, t.population = 6, 6, 5
assert(E.allocateWebb(t, 1) and t.webbWaiting == 1 and t.population == 6, "one vacancy")
restore(c.save(s))
E.victory(t, s)
assert(s.scrap == 51, "one waiting")
assert(E.work(t, s, "water", 7) and t.webbWaiting == 1, "missing housing ignored")
assert(E.work(t, s, "housing", 2) and t.population == 7 and t.webbWaiting == 0, "last survivor")
restore(old)
t.housing, t.water, t.population = 12, 12, 12
s.scrap = 999998
assert(E.allocateWebb(t, 1) and t.webbWaiting == 2, "full settlement")
E.victory(t, s)
assert(t.population == 12 and s.scrap == 999999, "camp limit")
restore(old)
assert(E.allocateWebb(t, 2) and E.kitCost(t) == 14, "fleet discount")
t.caps = 13
assert(not E.work(t, s, "engine") and t.caps == 13, "discount allowed negative balance")
t.caps = 17
assert(E.work(t, s, "engine") and t.caps == 3 and E.kitCost(t) == 3, "engine install")
restore(c.save(s))
assert(E.work(t, s, "fitKit", 3) and t.caps == 0 and not E.work(t, s, "fitKit", 2), "swap cost")
assert(t.population == 3 and t.webbWaiting == 0, "awarded both outcomes")
print("PASS Ground Crew utility gating, 0/1/2 vacancies, capped salvage, kit prices, STR10 and invalid codes")
