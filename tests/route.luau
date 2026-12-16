local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local bible = luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
local slots = require("../fresh/Slots")(bible)
local cfg = require("../fresh/Plan")(slots)
local data = { districts = slots, roads = cfg.roads, exchange = { x = 2752, z = 1242 } }
local route = require("../cab/Route")
local function at(x, z, target)
	return route.next(data, rb.Vector3.new(x, 0, z), target)
end
local home, loop, oil = slots[1], slots[8], slots[5]
local parking = route.marketArrival(rb.Vector3.new(loop.x, 0, loop.z), loop, true)
assert(parking and parking.park and parking.x == 1665 and parking.z == 1472, "Last Exit parking")
assert(not route.marketArrival(rb.Vector3.new(loop.x, 0, loop.z), loop, false), "walking route lost the taxi")
assert(not route.marketArrival(rb.Vector3.new(1000, 0, 950), loop, true), "premature parking")
assert(not at(-22, 190, home).lane, "outbound directions on return")
local goal = { key = "governor", x = oil.x + 56, z = oil.z - 21 }
local panel = { key = "return", x = 25, z = -56 }
local function drive(x, z, target)
	for _ = 1, 90 do
		local v = at(x, z, target)
		if not v then
			assert(
				(x - target.x) ^ 2 + (z - target.z) ^ 2 < 155 ^ 2,
				"Lost route toward " .. target.x .. " at " .. x .. "," .. z
			)
			return
		end
		assert((v.x - x) ^ 2 + (v.z - z) ^ 2 > 0.32 ^ 2, "Map trace stalled")
		x, z = v.x, v.z
	end
	error("Route too long toward " .. target.x .. "," .. target.z .. " at " .. x .. "," .. z)
end
local env = table.clone(rb)
env.script = { Parent = { Signs = {} } }
env.require = function(m)
	return m
end
local function site(path)
	return luau.load(fs.readFile("fresh/" .. path .. ".luau"), { environment = env })()
end
local stops = {
	site("WestMail"),
	site("BrineWorks"),
	site("DryJack"),
	site("Ranch"),
	site("Highway"),
	site("PhantomBend"),
	data.exchange,
	goal,
	panel,
}
for i = 1, #slots do
	table.insert(stops, slots[i])
end
for _ = 1, 2 do
	for _, start in stops do
		for _, target in stops do
			drive(start.x, start.z, target)
		end
	end
	for _, target in stops do
		for _, road in data.roads do
			drive((road.ax + road.bx) / 2, (road.az + road.bz) / 2, target)
		end
	end
	assert(at(0, 0, slots[2]).x < 0, "Mission must exit west")
	assert(at(0, 0, slots[4]).x < 0, "Webb must exit west")
	assert(at(0, 0, slots[3]).x > 0, "Wattz must exit east")
	assert(at(0, 0, slots[7]).x > 0, "Sinkhole must exit east")
	assert(at(0, 0, { x = -8100, z = -8100 }) == nil, "Off-road destination")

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
		at(1620, 1440, loop) == nil and at(slots[9].x, slots[9].z, slots[9]) == nil and at(-5000, 1000, goal) == nil,
		"Direct bearing"
	)
	local reverse = {}
	for j = #data.roads, 1, -1 do
		table.insert(reverse, data.roads[j])
	end
	data.roads = reverse
end
print(
	"PASS all county stops both ways, including Rust-Maw and three gates, governor, ranch, split highway and Dry Jack"
)
