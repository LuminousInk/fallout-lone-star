local Pacts = require("../fresh/Pacts")
local Round = require("../fresh/Round")
local E = require("../fresh/Enterprise")(Pacts)
local t, s = E.new(), Round.new()
local codes = E.codec(t, Round)
local function shop(action)
	return E.work(t, s, action)
end
local function reload(code)
	local saved = assert(codes.load(code), "rejected counter stock")
	codes.restore(s, saved)
	assert(codes.save(s) == code and #code <= 256, "checkpoint changed")
end
local legacy = codes.save(s)
t.caps = 200
assert(not E.buyLocal(t, 1) and not E.buyLocal(t, 5), "closed route sold")
for _, i in { 6, 4, 7, 8 } do
	E.clear(t, i)
end
local full = codes.save(s)
assert(E.beginJob(t, 1), "job setup")
t.goods = 10
assert(E.relations(t, s, 4, true), "standing setup")
for i, offer in E.offers do
	local before = t.caps
	for n = 1, 2 do
		assert(E.buyLocal(t, i) and t.caps == before - offer.price * n and E.stock(t, i) == 2 - n, "stock decrement")
	end
	local soldOut = codes.save(s)
	assert(not E.buyLocal(t, i) and codes.save(s) == soldOut, "overdraw")
	reload(soldOut)
end
assert(t.ammo == 36 and t.medkits == 4 and E.trust(t, 4) == 2 and E.jobStage(t, 1) == 2, "cross-field contamination")
assert(shop("support") and shop("medkits") and shop("medkits"), "Strawn counter")
local empty = codes.save(s)
assert(empty:match("^STR5") and not shop("medkits") and codes.save(s) == empty, "empty counter mutation")
for _, invalid in { 0, 3, 12, 48, 192, 768, 2048 } do
	assert(not codes.load((empty:gsub("%d+$", tostring(invalid)))), "invalid counter encoding")
end
reload(legacy)
assert(t.sold == 0 and t.caps == 0 and E.stock(t, 6) == 1, "legacy import")
reload(empty)
local distances = { 2800, 4100, 5800, 3050 }
assert(E.work(t, s, "load", 3, distances, 1, 0) and E.work(t, s, "cancel", nil, nil, 1, 0), "physical cancellation")
assert(E.stock(t, 3) == 0 and E.stock(t, 5) == 0, "cancel refilled shops")
assert(E.work(t, s, "load", 3, distances, 1, 0) and E.work(t, s, "sell", nil, nil, 1, 3), "physical delivery")
assert(E.stock(t, 3) == 1 and E.stock(t, 5) == 1 and E.stock(t, 4) == 0, "wrong shop refilled")
assert(E.work(t, s, "dispatch", 2, distances), "caravan")
for _ = 1, t.eta + 1 do
	E.step(t)
end
assert(E.stock(t, 2) == 1 and E.stock(t, 5) == 2 and E.stock(t, 6) == 0, "caravan stock")
E.victory(t, s)
assert(E.stock(t, 6) == 1 and E.stock(t, 3) == 1 and E.stock(t, 1) == 0, "siege reset district stock")
reload(full)
t.ammo, t.medkits = 994, 9
assert(not E.buyLocal(t, 1) and not E.buyLocal(t, 4) and t.sold == 0 and t.caps == 200, "capacity oversell")
for _, pair in { { "engine", 24 }, { "reactor", 48 } } do
	reload(full)
	t.caps = pair[2]
	local fork = codes.save(s)
	assert(shop("medkits") and not shop(pair[1]) and t.caps == pair[2] - 6, "upgrade overspent")
	reload(fork)
	assert(shop(pair[1]) and not shop("medkits") and t.caps == 0 and t.sold == 0, "upgrade first")
end
print("PASS six local inventories, both freight types, STR5, upgrade tradeoffs and siege refill")
