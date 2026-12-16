local Pacts = require("../fresh/Pacts")
local Round = require("../fresh/Round")
local E = require("../fresh/Enterprise")(Pacts)
local markets = { 6, 4, 7, 8 }
for crew, hub in { 4, 4, 3, 2, 2, 1, 3 } do
	local t, state = E.new(), Round.new()
	local base = E.offers[hub].price
	t.goods = 2
	E.clear(t, crew)
	E.clear(t, markets[hub])
	assert(E.relations(t, state, crew, true), "first aid")
	assert(E.counterOffer(t, hub).price == base, "discount below maximum trust")
	assert(E.relations(t, state, crew, true), "second aid")
	local offer = E.counterOffer(t, hub)
	assert(
		offer.soleSponsor == crew and offer.sponsor == Pacts.list[crew].name and offer.price == base - 1,
		"wrong sponsor or market"
	)
	assert(E.offers[hub].price == base, "base price mutated")
	t.caps = base - 2
	assert(not E.buyLocal(t, hub) and E.stock(t, hub) == 2, "insufficient caps charged")
	t.caps += 1
	assert(E.buyLocal(t, hub) and t.caps == 0 and E.stock(t, hub) == 1, "discounted sale")
	local codec = E.codec(t, Round)
	local saved = assert(codec.load(codec.save(state)), "discounted checkpoint")
	state.hull = 70
	assert(E.relations(t, state, crew, false) and E.counterOffer(t, hub).price == base, "favor kept discount")
	codec.restore(state, saved)
	assert(E.counterOffer(t, hub).price == base - 1 and E.stock(t, hub) == 1, "restore")
end
local t = E.new()
t.goods = 4
for _, crew in { 4, 5 } do
	E.clear(t, crew)
	for _ = 1, 2 do
		assert(E.relations(t, Round.new(), crew, true), "shared buyer aid")
	end
end
assert(E.counterOffer(t, 2).price == 6 and E.counterOffer(t, 2).soleSponsor == nil, "two sponsors stacked")
t.allies = 1
assert(E.counterOffer(t, 2).price == 7, "rival buyer retained discount")
t.allies = 0
E.clear(t, 6)
t.goods = 2
for _ = 1, 2 do
	assert(E.relations(t, Round.new(), 6, true), "Last Exit aid")
end
t.allies = 2
assert(E.counterOffer(t, 1).price == 4, "rival sponsor retained discount")
print("PASS seven trust sponsors, Caps, stock, favor cost, restore, shared counters and rivals")
