local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local bible =
	require("@lune/luau").load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
local slots = require("../fresh/Slots")(bible)
local cfg = require("../fresh/Plan")(slots)
local data = { districts = slots, roads = cfg.roads, exchange = { x = 2752, z = 1242 } }
local route = require("../cab/Route")
local function at(x, z, target)
	return route.next(data, rb.Vector3.new(x, 0, z), target)
end
local home, loop, oil = slots[1], slots[8], slots[5]
local goal = { key = "governor", x = oil.x + 56, z = oil.z - 21 }
local panel = { key = "return", x = 25, z = -56 }
local function drive(x, z, target)
	for _ = 1, 150 do
		local v = at(x, z, target)
		if not v then
			assert(
				(x - target.x) ^ 2 + (z - target.z) ^ 2 < 155 ^ 2,
				"Lost route toward " .. target.x .. " at " .. x .. "," .. z
			)
			return
		end
		x, z = v.x, v.z
	end
	error("Route cycle")
end
for _ = 1, 2 do
	for _, target in { oil, goal, data.exchange, loop } do
		assert(at(0, 275, target).x == 0 and at(310, 0, target).z == 0, "Wrong exit")
		drive(0, 70, target)
		drive(70, 0, target)
	end
	for _, target in { panel, home, loop, data.exchange } do
		drive(goal.x, goal.z, target)
	end
	drive(1672, 1496, home)
	drive(1672, 1496, oil)
	drive(2752, 1242, home)
	drive(2752, 1242, goal)
	assert(at(0, 200, panel).z < 200 and at(300, 0, panel).x < 300, "Home gate")
	assert(at(1620, 1440, goal).x > 1620 and at(1620, 1440, panel).x < 1620, "Crossing")
	assert(
		at(1620, 1440, loop) == nil and at(300, 0, slots[9]) == nil and at(-5000, 1000, goal) == nil,
		"Direct bearing"
	)
	local reverse = {}
	for j = #data.roads, 1, -1 do
		table.insert(reverse, data.roads[j])
	end
	data.roads = reverse
end
print("Route: both gates, market, exchange, refinery, governor pickup and delivery")
