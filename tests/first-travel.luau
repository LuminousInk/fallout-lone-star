-- Ideal horizontal guidance trace, not a Studio lap. No loading, acceleration,
-- collision, grade, steering or time outside the truck is included.
local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local E = require("../fresh/Enterprise")(require("../fresh/Pacts"))
local Round = require("../fresh/Round")
local Freight = require("../fresh/TruckFreight")
local Route = require("../cab/Route")
local bible = luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
local slots = require("../fresh/Slots")(bible)
local data = { districts = slots, roads = require("../fresh/Plan")(slots).roads }
local cab = fs.readFile("fresh/Cab.luau")
local speed = assert(tonumber(cab:match("local kitSpeed = [^\n]+ else (%d+)")), "missing stock speed")
local sx, sz = Freight.zone(slots, 0)
local function gap(x, z, point)
	return math.sqrt((point.x - x) ^ 2 + (point.z - z) ^ 2)
end
local function drive(target, radius, interval, limit)
	local x, z, length = sx, sz, 0
	for _ = 1, 5000 do
		if gap(x, z, target) <= radius then
			return length
		end
		local step = Route.next(data, rb.Vector3.new(x, 0, z), target)
		assert(step, "lost directions for " .. target.hub)
		local distance = gap(x, z, step)
		assert(distance > 0.01, "stalled at " .. x .. "," .. z)
		local stride = math.min(interval, distance)
		x += (step.x - x) * stride / distance
		z += (step.z - z) * stride / distance
		length += stride
		assert(length <= limit, "GPS detour at hub " .. target.hub .. " near " .. x .. "," .. z)
	end
	error("GPS loop at hub " .. target.hub)
end

local distances = {}
local names = { "Last Exit", "Wattz", "Sinkhole", "Dead Letter" }
for hub, district in { 6, 4, 7, 8 } do
	local x, z, radius = Freight.zone(slots, hub)
	local target = { x = x, z = z, hub = hub, kind = "wilderness" }
	local path, length = Route.itinerary(data, target)
	assert(path and #path > 2 and gap(x, z, path[#path]) < 0.01, "missing buyer approach")
	local sum = 0
	for i = 2, #path do
		local prev = path[i - 1]
		sum += gap(prev.x, prev.z, path[i])
		assert(math.abs(path[i].at - sum) < 0.01 and path[i].at > prev.at, "broken itinerary")
	end
	assert(math.abs(sum - length) < 0.01, "wrong charging distance")
	distances[hub] = length
	-- The player's pickup starts west of the yard. Caravans start at a gate.
	local limit = length + 500
	local driven = drive(target, radius, 8, limit)
	drive(target, radius, 3, limit)
	drive(target, radius, 16, limit)
	local state, town = Round.new(), E.new()
	E.clear(town, district)
	town.goods = 1
	assert(E.work(town, state, "dispatch", hub, distances), "dispatch")
	local ticks, payout = town.eta, town.payout
	for _ = 1, ticks do
		E.step(town)
	end
	assert(town.caps == payout and town.freight == 0, "caravan settlement")
	town.goods = 1
	assert(E.work(town, state, "load", hub, distances, 1, 0), "load")
	local price = town.payout
	assert(E.work(town, state, "sell", hub, distances, 1, hub), "sell")
	assert(town.caps == payout + price and price > payout, "manual settlement")
	print(
		string.format(
			"%s | road %.0f | pickup %.0f studs, ideal %.1fs +%d | caravan %d ticks +%d",
			names[hub],
			length,
			driven,
			driven / speed,
			price,
			ticks,
			payout
		)
	)
end
local market = fs.readFile("fresh/Market.luau")
local pin = slots[8]
local function location(pattern)
	local dx, dz = market:match(pattern .. ", (%d+), (%d+),")
	return rb.Vector3.new(pin.x + tonumber(dx), 0, pin.z + tonumber(dz))
end
local wreck = location('local wreck = put%("Husk"')
local sign = location('local board = put%("Sign"')
local mx, mz = Freight.zone(slots, 1)
local bay = rb.Vector3.new(mx, 0, mz)
local markers = rb.Instance.new("Folder")
markers:SetAttribute("Job_loop", wreck)
assert(Route.job(markers, bay, pin) == wreck and not Route.job(markers, rb.Vector3.new(sx, 0, sz), pin), "Wreck approach")
markers:SetAttribute("Job_loop", sign)
assert(Route.job(markers, wreck, pin) == sign, "Market sign approach")
local ledger = rb.Instance.new("Folder")
ledger:SetAttribute("ReliefPoint_loop", bay)
ledger:SetAttribute("ReliefRole_loop", "Dispatcher")
assert(Route.job(markers, wreck, pin, ledger) == sign, "relief hid the field job")
markers:SetAttribute("Job_loop", nil)
local point, role = Route.job(markers, wreck, pin, ledger)
assert(point == bay and role == "Dispatcher", "missing last leg to relief")
assert(not Route.job(markers, wreck, pin), "driver directed to pedestrian post")
ledger:SetAttribute("Resume_loop", true)
assert(not Route.job(markers, wreck, pin, ledger), "post overrode a restored job")
print(
	string.format(
		"Last Exit straight-line walk from bay to wreck %.1f studs, wreck to sign %.1f studs",
		(bay - wreck).Magnitude,
		(wreck - sign).Magnitude
	)
)
print("PASS four buyer traces at 3, 8 and 16 studs per update, driver and caravan payouts, market approach markers")
