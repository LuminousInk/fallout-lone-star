local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local env = table.clone(rb)
local function load(name)
	return luau.load(fs.readFile("cab/" .. name .. ".luau"), { environment = env })
end
local v = rb.Vector3.new
local anchor = { Position = v(100, 2, 0), Size = v(3, 3, 3) }
local root = { Position = v(60, 1, 0) }
local spent, streamed = true, true
local crate = {
	FindFirstChildWhichIsA = function()
		return anchor
	end,
	GetAttribute = function(_, name)
		assert(name == "Spent", "wrong attribute")
		return spent
	end,
	IsDescendantOf = function()
		return streamed
	end,
}
local services = {
	Players = { LocalPlayer = { Character = {
		FindFirstChild = function()
			return root
		end,
	} } },
	CollectionService = {
		GetTagged = function(_, tag)
			assert(tag == "WildernessCache", "wrong collection")
			return { crate }
		end,
	},
}
env.game = {
	GetService = function(_, name)
		return services[name]
	end,
}
env.workspace = { Terrain = {} }
function env.workspace:Raycast(p)
	return { Position = v(p.X, 0, p.Z), Normal = v(0, 1, 0), Instance = self.Terrain }
end
local built, released, removed = 0, 0, 0
local clip, pose
local function build(data, height)
	assert(data == "rat" and height == 0.76, "wrong mesh or scale")
	built += 1
	return {
		clone = function()
			return {
				PivotTo = function(_, cf)
					pose = cf
				end,
				GetPivot = function()
					return pose
				end,
				Destroy = function()
					removed += 1
				end,
			}
		end,
		frame = function(_, c)
			clip = c
		end,
		destroy = function()
			released += 1
		end,
	}
end
local cleanup
env.script = {
	Parent = { WorkerMesh = build, CacheTrail = load("CacheTrail")(), CacheRatData = "rat" },
	Destroying = {
		Connect = function(_, fn)
			cleanup = fn
		end,
	},
}
env.require = function(module)
	return module
end
env.task = { wait = coroutine.yield }
local run = coroutine.create(load("CacheWildlife.client"))
local function advance(count)
	for _ = 1, count do
		local ok, delay = coroutine.resume(run, 0.1)
		assert(ok and delay ~= 30, tostring(delay))
	end
end
advance(3)
assert(built == 0, "empty crate spawned wildlife")
spent = false
advance(3)
assert(built == 1 and clip == 2, "missing approach")
advance(40)
assert(clip == 1 and pose.Position.Y == 0, "failed to forage")
spent = true
advance(1)
assert(clip == 3, "depletion did not trigger retreat")
advance(15)
assert(released == 1 and removed == 1, "animal did not release")
spent = false
advance(3)
assert(built == 1, "rat respawned underfoot")
root.Position = v(0, 0, 0)
advance(1)
root.Position = v(60, 1, 0)
advance(2)
assert(built == 2, "return visit failed")
streamed = false
advance(1)
cleanup()
assert(removed == 2 and released == 2, "stream cleanup failed")
print("PASS stocked cache approach, shared depletion, departure, re-entry and stream cleanup")
