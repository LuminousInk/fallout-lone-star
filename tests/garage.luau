local E = require("../fresh/Enterprise")(require("../fresh/Pacts"))
local Round = require("../fresh/Round")
local Freight = require("../fresh/TruckFreight")
local Route = require("../cab/Route")
local fs, rb, luau = require("@lune/fs"), require("@lune/roblox"), require("@lune/luau")
local bible = luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
local slots = require("../fresh/Slots")(bible)
local data = { districts = slots, roads = require("../fresh/Plan")(slots).roads }
local distance = {}
for i = 1, 4 do
	local x, z = Freight.zone(slots, i)
	local _, length = Route.itinerary(data, { kind = "wilderness", hub = i, x = x, z = z })
	distance[i] = length
end
local t, s = E.new(), Round.new()
local codec = E.codec(t, Round)
local function work(action, index, car, zone, cargo)
	return E.work(t, s, action, index, distance, car, zone, cargo)
end
local function reload()
	local snapshot = codec.save(s)
	local loaded = assert(codec.load(snapshot), "fleet checkpoint")
	local kit, price = t.engine, t.payout
	t.engine, t.payout = 0, 0
	codec.restore(s, loaded)
	assert(t.engine == kit and t.payout == price and codec.save(s) == snapshot, "round trip")
end
t.caps = 23
assert(not work("fitKit", 2) and t.caps == 23, "short payment")
t.caps = 48
for _, i in { -1, 0, 1.5, 4, 7 } do
	assert(not work("fitKit", i), "invalid enum")
end
assert(not work("fitKit") and t.engine == 0 and t.caps == 48, "missing selection")
for i = 1, 8 do
	E.clear(t, i)
end
t.goods, t.water, t.ore, s.scrap = 8, 6, 1, 2
local price, normal = E.quote(t, distance[1], true, 1)
assert(work("engine") and t.caps == 24, "legacy purchase")
reload()
local _, fast = E.quote(t, distance[1], true, 1)
assert(fast < normal and not work("fitKit", 1), "speed benefit")
s.remaining = 2
assert(not work("fitKit", 2), "siege change")
s.remaining = 0
assert(work("fitKit", 2) and t.caps == 18, "hauler price")
t.goods = 1
assert(not work("load", 1, 1, 0) and t.goods == 1, "partial load")
t.goods = 2
assert(work("load", 1, 1, 0) and t.goods == 0 and t.payout == 2 * price, "double price")
assert(not work("fitKit", 3) and not work("engine"), "loaded change")
reload()
t.goods = 998
assert(not work("cancel", nil, 1, 0) and t.goods == 998 and t.freight == 1, "partial refund")
t.goods = 0
assert(work("cancel", nil, 1, 0) and t.goods == 2 and not work("cancel", nil, 1, 0), "refund twice")
for cargo = 2, 3 do
	local expected = E.quote(t, distance[1], true, cargo, E.terms(t, 1, 1))
	assert(work("load", 1, 1, 0, cargo) and t.payout == expected and work("cancel", nil, 1, 0), "non goods")
	assert(t.goods == 2 and t.ore == 1 and s.scrap == 2, "non goods inventory")
end
assert(work("dispatch", 1) and t.goods == 1 and t.eta == normal and not work("fitKit", 1), "caravan misuse")
while t.eta > 0 do
	E.step(t)
end
assert(work("fitKit", 3), "suspension change")
reload()
local single, seconds = E.quote(t, distance[1], true, 1)
assert(single == price and seconds == normal, "suspension price")
assert(work("fitKit", 2), "hauler refit")
t.allies = 4275
t.xp = 7
t.militia, t.workers = 2, 0
local maximum = 0
for hub, i in { 6, 4, 7, 8 } do
	t.goods = 8
	if i ~= 8 then
		E.relations(t, s, i, true)
	end
	s.wave = hub + 1
	assert(work("load", hub, 2, 0), "loaded pickup")
	reload()
	local before, sealed = t.caps, t.payout
	maximum = math.max(maximum, sealed)
	assert(work("sell", nil, 2, hub) and t.caps == before + sealed and not work("sell", nil, 2, hub), "delivery replay")
end
assert(maximum <= 200, "payout exceeded codec")
print("PASS three fleet kits, four routes, saved loads, refunds and one payment. Peak tested payout", maximum)

t.caps, t.ore = 999999, 1
assert(not work("load", 1, 2, 0, 3) and t.ore == 1 and t.freight == 0, "cargo lost at cap ceiling")
t.caps = 10
assert(work("load", 1, 2, 0, 3))
t.ore = 999
assert(not work("cancel", nil, 2, 0) and t.cargo == 3 and t.truck == 2, "full ore store lost cargo")
t.ore = 998
assert(work("cancel", nil, 2, 0) and t.ore == 999, "ore not returned after making room")
t.water, s.scrap = t.population + 1, 20
assert(work("load", 1, 2, 0, 2))
s.scrap = 999999
assert(not work("cancel", nil, 2, 0) and t.cargo == 2 and t.truck == 2, "full scrap store lost drum")
s.scrap -= 1
assert(work("cancel", nil, 2, 0) and s.scrap == 999999, "drum not refunded after making room")
print("PASS full stores retain cargo and reject unpayable shipments")
