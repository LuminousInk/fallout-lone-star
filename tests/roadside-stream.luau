-- Feed the actual Copper Breaks registration through the production scheduler.
-- The single builder may be waiting while four players cross chunk boundaries.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local load = require("@lune/luau").load
local env = table.clone(rb)
local slots = require("../fresh/Slots")(load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = env })())
local scheduler = require("../fresh/MovingCrew")
local stream = require("../fresh/StreamPass")
local root = rb.Instance.new("Folder")
local loaded, markers, stepCount = {}, {}, 0
local rewardCount, yields, outstanding = 0, 0, nil
local writes, finished = 0, {}
local function key(x, z)
	return x * 1000 + z
end
local function sample(x, z)
	assert(loaded[key(math.floor(x / 128), math.floor(z / 128))] == 2, "prop queried before near terrain")
	return rb.Vector3.new(x, 25, z), rb.Vector3.yAxis
end
local ground = { required = sample }
function ground.put(_, item, x, z)
	sample(x, z)
	return item
end
env.task = {
	wait = function()
		yields += 1
		coroutine.yield()
	end,
}
env.Random = {
	new = function()
		return {
			NextNumber = function(_, l, h)
				return (l + h) / 2
			end,
		}
	end,
}
local function bridge(_, _, x, z)
	sample(x, z)
end
env.script =
	{ Parent = {
		Signs = { face = function() end },
		OreBridge = bridge,
		OreCamp = bridge,
		OreTram = bridge,
	} }
env.require = function(m)
	return m
end
local copper = load(fs.readFile("fresh/CopperBreaks.luau"), { environment = env })()
copper.register(markers, root, ground, function(item)
	assert(item == "Crate", "wrong reward")
	rewardCount += 1
end)
assert(#markers == 5, "missing ore road stop")
local function write(x, z, far)
	local k = key(x, z)
	local target = if far then 1 else 2
	if (loaded[k] or 0) >= target then
		return false
	end
	loaded[k] = target
	writes += 1
	return true
end
local function defer(fn, index)
	assert(not outstanding, "multiple active builders")
	outstanding = coroutine.create(function()
		fn(index)
	end)
end
local dispatch = scheduler(slots, write, defer, function(i)
	assert(not finished[i], "duplicate district")
	finished[i] = true
end, markers)
local function step(centers)
	stepCount += 1
	local pending = stream.step(centers, write, function(points)
		for _, point in points do
			for i = -1, 1 do
				for j = -1, 1 do
					assert(
						loaded[key(math.floor(point.X / 128) + i, math.floor(point.Z / 128) + j)] == 2,
						"missing driver coverage"
					)
				end
			end
		end
		local before = writes
		local active = dispatch(points)
		assert(writes - before <= 8, "wilderness exceeded shared tile quota")
		return active
	end)
	if outstanding then
		local ok, msg = coroutine.resume(outstanding)
		assert(ok, tostring(msg))
		if coroutine.status(outstanding) == "dead" then
			outstanding = nil
		end
	end
	return pending
end
local function center(i)
	return { X = slots[i].x, Z = slots[i].z }
end
local visitors = { { X = -1430, Z = 760 }, center(7), center(4), center(5) }
assert(step(visitors), "missing background preparation")
assert(not root:FindFirstChild("CopperBreaks"), "whole camp on first tick")
local before = writes
assert(not step({}) and before == writes, "abandoned sites progressed")
for i = 1, 200 do
	if i == 9 then
		visitors[1] = { X = -1120, Z = 526 }
	end
	if not step(visitors) then
		break
	end
end
for i = 1, 4 do
	assert(root:FindFirstChild("OreRoad" .. i), "missing marker " .. i)
end
assert(root.CopperBreaks:GetAttribute("Ready") and yields == 3, "incomplete camp")
assert(finished[7] and finished[4] and finished[5], "district starvation")
assert(not step(visitors) and not outstanding, "duplicate assembly")
assert(rewardCount == 1, "duplicate salvage")
print(
	"PASS Copper Breaks + four markers, 3 district builds, driver priority, pause, shared quota and one reward",
	stepCount
)
