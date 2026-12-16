local Pacts = require("../fresh/Pacts")
local E = require("../fresh/Enterprise")(Pacts)
local Round = require("../fresh/Round")
local s, t = Round.new(), E.new()
local codec = E.codec(t, Round)
local roads = { 2800, 4100, 5800, 3050 }
t.goods = 35
for i = 1, 8 do
	E.clear(t, i)
end
assert(not E.order(t, 1), "unearned visitor")
for i = 1, 7 do
	assert(E.relations(t, s, i, true), "supply district")
end
local expected = { 1, 1, 2, 3, 3, 1, 2 }
for day = 1, 7 do
	local order = E.order(t, day)
	assert(order and order.crew == day and order.cargo == expected[day], "rotation")
	for hub, dist in roads do
		local terms = E.terms(t, hub, day)
		local ordinary = table.clone(terms)
		ordinary.order = nil
		for cargo = 1, 3 do
			for _, manual in { false, true } do
				local base, seconds = E.quote(t, dist, manual, cargo, ordinary)
				local paid, time = E.quote(t, dist, manual, cargo, terms)
				local premium = if order.hub == hub and order.cargo == cargo then 3 else 0
				assert(paid == base + premium and seconds == time, "misapplied buyer premium")
			end
		end
	end
end
assert(E.order(t, 8).crew == 1, "weekly rollover")
local hub = E.order(t, 1).hub
assert(E.relations(t, s, 1, true), "third point")
local quote = E.terms(t, hub, 1)
assert(quote.order.premium == 5, "maximum trust")
local price = E.quote(t, roads[hub], false, 1, quote)
assert(E.work(t, s, "dispatch", hub, roads) and t.payout == price, "sealed quote")
s.hull = 65
assert(E.relations(t, s, 1, false) and E.order(t, 1).crew == 2, "visitor stayed")
local code = codec.save(s)
codec.restore(s, assert(codec.load(code), "restoring shipment"))
assert(E.order(t, 1).crew == 2 and t.payout == price, "rerolled order")
local ticks = t.eta
for _ = 1, ticks + 1 do
	E.step(t)
end
assert(t.caps == price, "incorrect settlement")
t.allies = 47
assert(Pacts.effects(t.allies).buyout and not Pacts.valid(74), "water exclusion")
local seen = {}
for d = 1, 6 do
	local visit = E.order(t, d)
	seen[visit.crew] = true
	if visit.crew == 7 then
		local terms = E.terms(t, visit.hub, d)
		assert(terms.water == 1.5 and terms.order.premium == 3, "buyout stack")
	end
end
assert(seen[4] and seen[7], "lost water partners")
t.allies = 7
for d = 1, 7 do
	local order = E.order(t, d)
	assert(order.crew ~= 4 and order.hub ~= 2, "rival sponsored order")
end
local lone = E.new()
lone.goods = 1
E.clear(lone, 2)
assert(E.relations(lone, s, 2, true) and not E.order(lone, 1), "no market")
E.clear(lone, 6)
assert(not E.order(lone, 1), "visiting rival at interchange")
E.clear(lone, 8)
assert(E.order(lone, 1).hub == 4, "open neutral alternative")
print("PASS 7 visitors, 168 quotes, retirement, frozen shipment, rival routes and water buyout")
