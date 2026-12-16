local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local F = rb.CFrame
local world = rb.Instance.new("Workspace")
local rig = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1].Scrapper
rig.Parent = world
local prop = rb.Instance.new("Part")
prop.Name = "Parcel"
prop.Parent = rig
for _, part in rig:GetChildren() do
	part.LocalTransparencyModifier = 0.25
end
local function hidden(expect)
	for _, limb in rig:GetChildren() do
		local value = if expect and limb ~= prop then 1 else 0.25
		assert(limb.LocalTransparencyModifier == value, "bad visibility " .. limb.Name)
	end
end
local builds, freed, removed = 0, 0, 0
local pause, fail, thread, pivot, age, at
local function build(data)
	assert(data == "worker", "wrong stock")
	builds += 1
	if pause then
		coroutine.yield()
	end
	return {
		clone = function()
			return {
				PivotTo = function(_, cf)
					pivot = cf
				end,
				Destroy = function()
					removed += 1
				end,
			}
		end,
		frame = function(_, elapsed, greeting)
			assert(not fail, "simulated device failure")
			age, at = greeting, elapsed
		end,
		destroy = function()
			freed += 1
		end,
	}
end
local env = {
	workspace = world,
	CFrame = F,
	script = { Parent = { Worker = "worker", WorkshopMesh = build } },
	require = function(module)
		return module
	end,
	task = {
		spawn = function(fn, ...)
			thread = coroutine.create(fn)
			assert(coroutine.resume(thread, ...), "spawn")
		end,
	},
}
local Look = require("@lune/luau").load(fs.readFile("cab/DistrictLook.luau"), { environment = env })()
local actor = { basis = F.new(12, 14, 26) * F.Angles(0, 0.8, 0) }
local function step(time, distance, greeting)
	Look.update(actor, rig, "Worker", time, distance, -0.4, greeting)
end
step(0, 76)
assert(builds == 0, "built out of range")
step(1, 75)
hidden(true)
assert(pivot.Position == actor.basis.Position and pivot.LookVector:Dot(F.Angles(0, 0.4, 0).LookVector) > 0.999, "pose")
step(1.1, 80, 0.1)
assert(age == nil, "far frame budget")
step(1.25, 95, 0.25)
assert(age == 0.25 and at == 0.25 and builds == 1, "greeting")
step(1.5, 96)
Look.release(actor)
hidden(false)
assert(freed == 1 and removed == 1, "release")
pause = true
step(2, 20)
local pending = thread
Look.release(actor)
step(3, 20)
assert(coroutine.resume(pending), "stale load")
hidden(false)
step(3.3, 19, 0.3)
assert(coroutine.resume(thread), "second load")
assert(age == 0.3 and builds == 3 and freed == 2, "lost greeting")
hidden(true)
rig.Parent = nil
step(4, 10)
hidden(false)
rig.Parent = world
step(5, 10)
rig.Parent = nil
assert(coroutine.resume(thread), "stream out while loading")
assert(not actor.look and freed == 4 and removed == 2, "load leaked")
rig.Parent = world
pause = false
step(6, 10)
fail = true
step(7, 10)
hidden(false)
step(8, 10)
assert(not actor.look and builds == 5 and freed == builds, "retry flood")
step(68, 10)
assert(builds == 6 and freed == builds and removed == 4, "failed first frame leaked")
hidden(false)
print("PASS district mesh, stock limbs, range, facing, greeting, streaming, delayed load and device failure")
