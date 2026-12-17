--!nonstrict
-- T3 regression: vehicles and freight, trading and faction standing.
-- Every freight hub must be reachable, pay out once and never strand cargo.
local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local pacts = require("../fresh/Pacts")
local E = require("../fresh/Enterprise")(pacts)
local Round = require("../fresh/Round")
local Route = require("../cab/Route")
local Freight = require("../fresh/TruckFreight")
local env = table.clone(rb)
local function module(path)
	return luau.load(fs.readFile(path .. ".luau"), { environment = env })()
end
local slots = require("../fresh/Slots")(module("src/shared/WorldBibleCatalog"))
local data = { districts = slots, roads = require("../fresh/Plan")(slots).roads }

-- Every buyer hub has a pickup zone and a finite drivable route.
local distances = {}
for hub = 1, 4 do
	local x, z = Freight.zone(slots, hub)
	assert(x and z, "hub " .. hub .. " has no pickup zone")
	local _, length = Route.itinerary(data, { kind = "wilderness", hub = hub, x = x, z = z })
	assert(length and length > 0 and length < 20000, "hub " .. hub .. " has no route")
	distances[hub] = length
end

-- A loaded pickup pays exactly once, only at its own buyer, and frees the driver.
for hub = 1, 4 do
	local t, s = E.new(), Round.new()
	t.goods, t.caps = 12, 0
	for i = 1, 8 do
		E.clear(t, i)
	end
	t.drivers = 1
	t.truck = 11
	local before = t.goods
	local ok, why = E.work(t, s, "load", hub, distances, 11, 0, 1)
	assert(ok, "hub " .. hub .. " load refused: " .. tostring(why))
	assert(t.freight == hub and t.goods < before, "load did not move goods onto the truck")
	assert(not E.work(t, s, "load", hub, distances, 11, 0, 1), "second shipment loaded while one is out")
	assert(not E.work(t, s, "sell", hub, distances, 11, hub % 4 + 1), "sold at the wrong buyer")
	assert(not E.work(t, s, "sell", hub, distances, 12, hub), "sold from someone else's truck")
	local sold, line = E.work(t, s, "sell", hub, distances, 11, hub)
	assert(sold and t.caps > 0 and t.freight == 0, "hub " .. hub .. " delivery did not pay: " .. tostring(line))
	local paid = t.caps
	assert(not E.work(t, s, "sell", hub, distances, 11, hub) and t.caps == paid, "paid twice for one load")
end

-- Siege closes the garage: no kit work while a wave is active.
do
	local t, s = E.new(), Round.new()
	t.caps, s.remaining = 999, 3
	assert(not E.work(t, s, "fitKit", 2) and t.engine == 0 and t.caps == 999, "garage open during siege")
end

-- Trust is earned by clearing a route, caps at three and cannot be overdrawn.
for i = 1, #pacts.list do
	local t, s = E.new(), Round.new()
	assert(E.trust(t, i) == 0, "trust before clearing")
	E.clear(t, i)
	local start = E.trust(t, i)
	assert(start >= 1, "clearing a route earned no trust")
	t.goods = 12
	for _ = 1, 10 do
		E.relations(t, s, i, true)
	end
	assert(E.trust(t, i) <= 3 and t.goods >= 0, "trust or goods out of range")
	s.hull = 40
	for _ = 1, 10 do
		E.relations(t, s, i, false)
	end
	assert(E.trust(t, i) >= 0 and s.hull <= 100, "repair overdrew trust")
end

-- A rival crew earns nothing and cannot be aided during a siege.
do
	local t, s = E.new(), Round.new()
	E.clear(t, 1)
	t.goods, s.hull, s.remaining = 6, 50, 2
	assert(not E.relations(t, s, 1, true) and t.goods == 6, "aid accepted during siege")
	assert(not E.relations(t, s, 1, false) and s.hull == 50, "repair accepted during siege")
end
print("PASS freight hubs 1-4 route, load, deliver once; garage, trust and siege rules hold")
