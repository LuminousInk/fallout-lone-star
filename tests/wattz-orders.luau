local P = require("../fresh/Pacts")
local E = require("../fresh/Enterprise")(P)
local R = require("../fresh/Round")
local t, s = E.new(), R.new()
s.scrap, t.goods = 50, 20
local c = E.codec(t, R)
local routes = { 100, 600, 700, 800 }
local function carry(action, hub, kind, zone)
	return E.work(t, s, action, hub, routes, 1, zone or 0, kind)
end
local function reload(code)
	local saved = assert(c.load(code), "invalid checkpoint")
	c.restore(s, saved)
	assert(c.save(s) == code and #code <= 256, "Wattz restore drift")
end
assert(not E.allocateWattz(t, 1) and E.beginJob(t, 4) and not E.allocateWattz(t, 2), "unearned plan")
E.clear(t, 4)
E.clear(t, 6)
for _, v in { false, 0, 3, 1.5, "1" } do
	assert(not E.allocateWattz(t, v), "invalid plan")
end
local baseline = c.save(s)
assert(E.work(t, s, "refine") and t.shift == 12, "base shift")
assert(E.allocateWattz(t, 1) and t.shift == 12 and not E.allocateWattz(t, 2), "repriced shift")
reload(c.save(s))
for _ = 1, 12 do
	E.step(t)
end
assert(E.work(t, s, "refine") and t.shift == 10 and s.scrap == 46, "repaired press")
assert(E.shiftSeconds(t, { production = 10 }) == 3, "minimum shift")
reload(baseline)
assert(t.wattzPlan == 0 and t.wattzOrders == 0, "legacy plan")
t.engine = 2
assert(carry("load", 2, 1), "existing hauler load")
local ordinary = t.payout
assert(E.allocateWattz(t, 2) and not t.wattzTicket and t.wattzOrders == 3, "existing manifest changed")
reload(c.save(s))
assert(carry("sell", 2, 1, 2) and t.caps == ordinary and t.wattzOrders == 3, "old manifest used order")
local priority = c.save(s)
assert(priority:match("^STR9%-") and priority:match("%-0%-5$"), "Wattz without Mercy")
for _, bad in { "0", "6", "7", "8", "9", "-1", "1.5" } do
	assert(not c.load((priority:gsub("%d+$", bad))), "bad outlet code")
end
t.cleared = 0
assert(not c.load(c.save(s)), "order without clearance")
reload(priority)
local inventory = t.goods
assert(carry("load", 2, 1) and t.payout == ordinary + 8 and t.wattzTicket, "flat hauler bonus")
reload(c.save(s))
assert(
	carry("cancel", 2, 1) and t.goods == inventory and t.wattzOrders == 3 and not t.wattzTicket,
	"unload spent bonus"
)
t.water = 6
t.ore = 1
for _, pair in { { 2, 2 }, { 2, 3 }, { 1, 1 } } do
	assert(carry("load", pair[1], pair[2]) and not t.wattzTicket, "wrong cargo or route")
	assert(carry("sell", pair[1], pair[2], pair[1]) and t.wattzOrders == 3, "spent wrong order")
end
local total = t.caps
for order = 1, 4 do
	local manual = order % 2 == 0
	local deal = E.terms(t, 2, E.day(s))
	deal.priority = false
	local expected = E.quote(t, 600, manual, 1, deal) + (if order <= 3 then 8 else 0)
	assert(carry(if manual then "load" else "dispatch", 2, 1) and t.payout == expected, "wrong new quote")
	reload(c.save(s))
	if manual then
		assert(carry("sell", 2, 1, 2) and not carry("sell", 2, 1, 2), "duplicate sale")
	else
		for _ = 1, t.eta do
			E.step(t)
		end
	end
	total += expected
	assert(t.wattzOrders == math.max(0, 3 - order) and t.caps == total and not t.wattzTicket, "order settlement")
	reload(c.save(s))
end
assert(t.wattzPlan == 2 and not E.allocateWattz(t, 1), "exhausted orders reopened")
print("PASS repaired shifts, old manifests, cancellations, Hauler, two routes, goods only, exhaustion and STR9")
