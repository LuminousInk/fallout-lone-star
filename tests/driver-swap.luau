-- Real Cab heartbeat and LastExitRun. Substitute Roblox services and seat occupants.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local run = require("../fresh/LastExitRun")
local V, F = rb.Vector3.new, rb.CFrame
local function signal()
	return {
		Connect = function(self, fn)
			self.fire = fn
		end,
	}
end
local heartbeat = signal()
local input = signal()
local now = 100
local car
local env = table.clone(rb)
local modules = {
	LastExitRun = run,
	Recall = {
		poll = function(c)
			car = c
		end,
	},
}
env.script = { Parent = modules }
env.require = function(mod)
	return mod
end
local services = {
	RunService = { Heartbeat = heartbeat },
	CollectionService = {
		GetTagged = function()
			return {}
		end,
		GetInstanceAddedSignal = signal,
		GetInstanceRemovedSignal = signal,
	},
	Players = {
		GetPlayers = function()
			return {}
		end,
	},
	ReplicatedStorage = {},
}
env.game = {
	GetService = function(_, key)
		return assert(services[key], "service")
	end,
}
env.workspace = {
	Terrain = {},
	GetServerTimeNow = function()
		return now
	end,
}
env.os = {
	clock = function()
		return now
	end,
}
env.RaycastParams = {
	new = function()
		return {}
	end,
}
env.OverlapParams = env.RaycastParams
env.Instance = {
	new = function()
		return { Triggered = signal(), GetPropertyChangedSignal = signal, OnServerEvent = input }
	end,
}
local cab = luau.load(fs.readFile("fresh/Cab.luau"), { environment = env })()
local function set(self, k, v)
	self[k] = v
end
local body = {
	Name = "Truck",
	Destroying = { Once = function() end },
	GetChildren = function()
		return {}
	end,
	GetPivot = function()
		return F.lookAt(V(0, 0, 0), V(1, 0, 0))
	end,
	GetAttribute = function(_, name)
		return if name == "Span" then V(10, 8, 24) else V(0, 0, 0)
	end,
	SetAttribute = set,
}
local reward = 0
local root = {
	FindFirstChild = function()
		return true
	end,
	SetAttribute = set,
}
run.install(root, { x = 0, z = 0 }, function(n)
	reward += n
end)
cab(body, {}, 1, 0)
heartbeat.fire(0.03)
local driver = car.seats[1]
local function player(seat)
	local h = { SeatPart = seat }
	return { Character = {
		FindFirstChildOfClass = function()
			return h
		end,
	} }, h
end
local a, ha = player(driver)
local b, hb = player(driver)
local passenger, friend = player(car.seats[2])
local function occupant(h)
	driver.Occupant = h
	heartbeat.fire(0.03)
	assert(car.driver == h and car.speed == 0 and car.gas == 0 and car.turn == 0, "stale driver controls")
	assert(not car.run and not car.resultUntil and not body.RunStart and not body.RunText, "stale driver race")
end
local points = { { -145, 72 }, { -36, 72 }, { 112, 72 }, { 214, 132 }, { 152, 192 }, { 48, 192 } }
local function drive(first, last)
	car.speed = 28
	for i = first, last do
		now += 4
		run.step(car, V(points[i][1], 0, points[i][2]), true, now)
	end
	car.speed = 0
end
occupant(ha)
car.seats[2].Occupant = friend
input.fire(passenger, 1, 1)
assert(car.gas == 0, "passenger input")
drive(1, 3)
car.seats[2].Occupant = nil
heartbeat.fire(0.03)
assert(car.run and car.run.next == 4, "passenger changed timer")
input.fire(a, 1, -1)
assert(car.gas == 1 and car.turn == -1, "driver input")
ha.SeatPart = nil
occupant(hb)
drive(4, 6)
assert(reward == 0 and not car.run, "inherited lap")
drive(1, 5)
input.fire(b, 1, 1)
hb.SeatPart = nil
occupant(nil)
ha.SeatPart = driver
occupant(ha)
drive(6, 6)
assert(reward == 0, "reconnect claimed a partial lap")
drive(1, 6)
assert(reward == 5 and car.resultUntil and body.RunText, "replacement driver lap")
occupant(nil)
hb.SeatPart = driver
occupant(hb)
drive(1, 6)
assert(reward == 5, "driver change bypassed shared cooldown")
now += 8
heartbeat.fire(0.03)
assert(not body.RunText and not car.resultUntil, "stalled finish message")
drive(1, 2)
now += 76
heartbeat.fire(0.03)
assert(not car.run and not body.RunStart, "stationary timeout")
print("PASS driver swap, passenger, disconnect, rejoin, shared payout and stationary expiry")
