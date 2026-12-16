-- Exercise the real client with an independent camera, player and clock.
local source = require("@lune/fs").readFile("cab/WorkshopActor.client.luau")
local load = require("@lune/luau").load
local F = require("@lune/roblox").CFrame
local now, freed, removed, frames = 0, 0, 0, 0
local wave, step, remove, thread, facing
local studio, slow, fail = false, false, false
local pivot = F.new(-28, 6, 81) * F.Angles(0, math.pi, 0)
local limb = {
	LocalTransparencyModifier = 0.25,
	IsA = function(_, kind)
		return kind == "BasePart"
	end,
}
local model = {
	IsDescendantOf = function()
		return true
	end,
	GetPivot = function()
		return pivot
	end,
	GetChildren = function()
		return { limb }
	end,
}
local human = { Health = 100, Sit = false }
local root = { Position = pivot.Position }
local player = {
	Character = {
		FindFirstChild = function(_, name)
			return if name == "HumanoidRootPart" then root else nil
		end,
		FindFirstChildOfClass = function(_, kind)
			return if kind == "Humanoid" then human else nil
		end,
	},
}
local services = {
	Players = { LocalPlayer = player },
	RunService = {
		IsStudio = function()
			return studio
		end,
		Heartbeat = {
			Connect = function(_, fn)
				step = fn
			end,
		},
	},
	CollectionService = {
		GetInstanceRemovedSignal = function(_, tag)
			assert(tag == "WorkshopActor", "wrong removal signal")
			return {
				Connect = function(_, fn)
					remove = fn
				end,
			}
		end,
		GetTagged = function(_, tag)
			assert(tag == "WorkshopActor", "wrong workshop tag")
			return { model }
		end,
	},
}
local function build()
	if slow then
		coroutine.yield()
	end
	return {
		greetingSeconds = 2,
		clone = function()
			return {
				PivotTo = function(_, cf)
					assert(cf.Position == pivot.Position, "lost foot pivot")
					facing = -cf.LookVector
				end,
				Destroy = function()
					removed += 1
				end,
			}
		end,
		frame = function(_, elapsed, greeting)
			assert(not fail and elapsed >= 0, "device failure")
			wave = greeting
			frames += 1
		end,
		destroy = function()
			freed += 1
		end,
	}
end
local camera = { CFrame = pivot }
local env = {
	CFrame = F,
	workspace = { CurrentCamera = camera },
	script = { Parent = { WorkshopMesh = build } },
	game = {
		GetService = function(_, name)
			return services[name]
		end,
	},
	require = function(m)
		return m
	end,
	os = {
		clock = function()
			return now
		end,
	},
	task = {
		spawn = function(fn, ...)
			thread = coroutine.create(fn)
			local ok, err = coroutine.resume(thread, ...)
			assert(ok, tostring(err))
		end,
	},
}
load(source, { environment = env })()
assert(step, "no workshop outside Studio")
local function tickAt(time, distance, expected)
	now = time
	root.Position = pivot.Position + F.new(distance, 0, 0).Position
	local previous = frames
	step(0.1)
	assert(frames == previous + 1 and wave == expected, "unexpected frame at " .. time)
end
local function view(d, expected)
	camera.CFrame = pivot * F.new(d, 0, 0)
	step(0.1)
	assert(limb.LocalTransparencyModifier == expected, "wrong visibility at " .. d)
end
view(91, 0.25)
view(90, 1)
tickAt(1, 15, nil)
human.Sit = true
tickAt(2, 10, nil)
human.Sit, human.SeatPart = false, {}
tickAt(3, 10, nil)
human.SeatPart, human.Health = nil, 0
tickAt(4, 10, nil)
human.Health = 100
tickAt(5, 14, 0)
assert(facing.X > 0 and facing.X < 1, "greeting snapped sideways")
for _ = 1, 5 do
	tickAt(5, 14, 0)
end
assert(facing.X > 0.999, "wrong facing or handedness")
tickAt(6, 12, 1)
tickAt(7, 12, nil)
for _ = 1, 6 do
	tickAt(8, 25, nil)
end
assert(facing.Z < -0.999, "did not return to workshop heading")
tickAt(9, 12, nil)
tickAt(30, 12, nil)
tickAt(31, 24, nil)
tickAt(32, 12, nil)
tickAt(33, 25, nil)
tickAt(34, 14, 0)
human.Sit = true
tickAt(35, 10, nil)
human.Sit = false
view(120, 1)
view(121, 0.25)
assert(freed == 1 and removed == 1, "culled actor still live")
slow = true
view(20, 0.25)
local old = thread
remove(model)
slow = false
view(20, 1)
assert(coroutine.resume(old), "cancelled load failed")
assert(freed == 2 and removed == 1 and limb.LocalTransparencyModifier == 1, "stale build replaced actor")
tickAt(60, 12, nil)
remove(model)
assert(freed == 3 and removed == 2 and limb.LocalTransparencyModifier == 0.25, "stream out failed")
root.Position = pivot.Position + F.new(32, 0, 0).Position
view(125, 0.25)
view(20, 1)
tickAt(61, 13, 0)
fail = true
view(20, 0.25)
view(20, 0.25)
assert(freed == 4 and removed == 3, "frame failure or retry cleanup")
now = 63
view(20, 0.25)
now = 64
view(20, 0.25)
assert(freed == 5 and removed == 4, "failed reload leaked the actor")
fail = false
now = 72
view(20, 0.25)
now = 73
view(20, 1)
remove(model)
assert(freed == 6 and removed == 5, "recovered actor cleanup")
print("PASS workshop outside Studio, backoff, greeting range, seat and health, cooldown, streaming race and cleanup")
