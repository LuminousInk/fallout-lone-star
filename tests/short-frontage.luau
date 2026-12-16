-- A deep roadside shed must not claim the only available alternate first.
local blocks = require("../fresh/CountyBlocks")
local roads = {
	{ ax = -4500, az = 2500, bx = -3700, bz = 2500 },
	{ ax = 1000, az = 0, bx = 1800, bz = 0 },
}
local attempts, deferred = {}, {}
blocks.survey(roads, function(name, x, z, yaw, id)
	local road = if x < 0 then 1 else 2
	if id then
		assert(not deferred[road])
		assert(name == (if road == 1 then "Warehouse" else "Walkup"))
		assert(math.abs(z - roads[road].az) >= 94)
		attempts[id] = (attempts[id] or 0) + 1
		return attempts[id] > 1
	elseif name == "LeanTo" then
		deferred[road] = true
	end
	return true
end)
assert(deferred[1] and deferred[2])
for _, id in { "block/-1/1/0", "block/-2/1/0", "block/-2/1/-67" } do
	assert(attempts[id] == 4, id)
end
print("PASS short bends reserve three accepted lots per building before deep sheds")

local count = 0
blocks.survey(roads, function()
	return true
end, function(_, x, z)
	local offset = if x < 0 then z - 2500 else -z
	assert(offset >= 32, "return lane props crossed the road")
	count += 1
end)
assert(count == 26)
print("PASS opposite shoulders on two short bends")
