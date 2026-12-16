local fs = require("@lune/fs")
local load = require("@lune/luau").load
local rb = require("@lune/roblox")
local F = rb.CFrame
local clip, at, freed, removed = nil, nil, 0, 0
local deferred, fail, builds = false, false, 0
local thread, playTime
local function build(data, height)
	assert(data == "farmer" or data == "male" or data == "female" or (data == "drone" and height == 1.8), "unrecognized model")
	builds += 1
	if deferred then
		coroutine.yield()
	end
	return {
		clone = function()
			return {
				PivotTo = function(_, cf)
					at = cf
				end,
				Destroy = function()
					removed += 1
				end,
			}
		end,
		frame = function(_, idx, seconds)
			playTime = seconds
			assert(not fail, "simulated device failure")
			clip = idx
		end,
		destroy = function()
			freed += 1
		end,
	}
end
local env = {
	CFrame = F,
	script = { Parent = { WorkerMesh = build, DriverFarmer = "farmer", WorkerMale = "male", WorkerFemale = "female", FactoryDroneData = "drone" } },
	require = function(mod)
		return mod
	end,
	task = {
		spawn = function(fn, ...)
			thread = coroutine.create(fn)
			local ok, err = coroutine.resume(thread, ...)
			assert(ok, tostring(err))
		end,
	},
}
local display = load(fs.readFile("cab/WorkerDisplay.luau"), { environment = env })()
local limb = {
	IsA = function(_, kind)
		return kind == "BasePart"
	end,
	LocalTransparencyModifier = 0.32,
}
local attrs = { WorkerSkin = "WorkerFemale", Working = false }
local model = {
	GetAttribute = function(_, k)
		return attrs[k]
	end,
	GetDescendants = function()
		return { limb }
	end,
}
local home = F.new(-35, 8, 84) * F.Angles(0, math.rad(-12), 0)
local rest = F.new(0, 3, 0) * F.Angles(0, math.pi, 0)
local r = { model = model, rest = rest, root = { CFrame = home * rest }, seed = 0 }
local function tick(t, d)
	display.update(r, d or 20, t)
end
tick(0, 98)
assert(builds == 0, "loaded outside range")
tick(1)
tick(1.1)
assert(r.workerVisible and limb.LocalTransparencyModifier == 1 and clip == 1, "idle display")
assert(
	(at.Position - home.Position).Magnitude < 0.001 and at.LookVector:Dot(home.LookVector) > 0.999,
	"feet offset or reversed"
)
attrs.Working = true
tick(2)
assert(clip == 3, "press pickup")
tick(3.3)
assert(clip == 1, "intermittent idle")
r.points = {}
r.root.CFrame = F.new(32, 6, 28) * rest
tick(4)
assert(clip == 2 and at.X == 32, "walking display")
r.points = nil
r.root.CFrame = home * rest
attrs.Working = false
tick(5, 105)
assert(clip == 1 and builds == 1 and math.abs(at.X + 35) < 0.001, "arrival and distance hysteresis")
tick(6, 123)
assert(removed == 1 and freed == 1 and limb.LocalTransparencyModifier == 0.32, "range cleanup")
attrs.WorkerSkin = "WorkerMale"
deferred = true
tick(7)
display.release(r)
assert(coroutine.resume(thread), "late import")
assert(freed == 2 and removed == 1 and not r.workerVisible, "streamed-out import")
deferred = false
r.drone, r.home, r.root = true, home, nil
attrs.WorkerSkin, attrs.ShiftMode = "FactoryDroneData", 1
tick(8)
tick(8.1)
assert(clip == 1 and at.Y > home.Y + 2 and at.Y < home.Y + 3, "hover height")
attrs.ShiftMode = 2
tick(8.2)
assert(clip == 2, "sort")
attrs.ShiftMode = 3
tick(8.3)
tick(10.3)
assert(clip == 3, "packing interrupted by human pickup pause")
fail = true
tick(11)
tick(12)
assert(
	not r.workerVisible and freed == 3 and removed == 2 and builds == 3 and limb.LocalTransparencyModifier == 0.32,
	"device fallback"
)
-- A drone failure must not block a different skin. The path can also fail
-- after the driver's mesh loads while still waiting for waypoints.
attrs.WorkerSkin = "DriverFarmer"
r.drone, r.root, fail = nil, { CFrame = F.new(12, 0, 10) * rest }, false
tick(13)
assert(r.workerVisible and at.X == 12, "driver blocked by drone cooldown")
r.root.CFrame = home * rest
tick(13.1)
assert(clip == 1 and at.Position:FuzzyEq(home.Position, 0.001), "driver stranded after path failure")
r.points = {}
r.root.CFrame = F.new(1, 2, 3) * rest
r.walked = 1.825
tick(14)
assert(clip == 2 and at.X == 1 and math.abs(playTime - 0.625) < 0.001, "driver ignored transfer")
tick(14.5)
assert(math.abs(playTime - 0.625) < 0.001, "feet moving during path stall")
attrs.WorkerSkin = nil
tick(15)
assert(not r.workerVisible and freed == 4 and limb.LocalTransparencyModifier == 0.32, "driver removal")
print("PASS worker feet, idle, loading, walk, arrival, range, late completion and device fallback")
