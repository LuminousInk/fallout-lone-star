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
local prompts, seated, recalls = {}, 0, 0
local env = table.clone(rb)
local landings, clearDoor = 0, false
local modules = {
	RescueSite = function(point, ignore, offsets)
		landings += 1
		assert(#ignore == 2 and #offsets == 6 and offsets[1].Magnitude > 6, "unsafe landing request")
		return if clearDoor then point + offsets[1] else nil
	end,
	LastExitRun = run,
	Recall = {
		recover = function()
			recalls += 1
			return true
		end,
		poll = function(c)
			car = c
			return false, "Keep bay clear"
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
	new = function(kind)
		local instance = { Triggered = signal(), GetPropertyChangedSignal = signal, OnServerEvent = input }
		if kind == "RemoteEvent" then
			input.remote = instance
		end
		if kind == "ProximityPrompt" then
			table.insert(prompts, instance)
		end
		return instance
	end,
}
local release
env.task = {
	delay = function(seconds, callback)
		assert(seconds <= 0.5, "slow release")
		release = callback
	end,
}
local cab = luau.load(fs.readFile("fresh/Cab.luau"), { environment = env })()
local function set(self, k, v)
	self[k] = v
end
local tuning, circuit = signal(), signal()
local paint = rb.Color3.fromRGB(89, 81, 75)
local panels = { { Name = "roof", Color = paint }, { Name = "LR_fender", Color = paint }, {
	Name = "RF_wheel_trim",
	Color = paint,
} }
local body = {
	GetAttributeChangedSignal = function(_, name)
		if name == "RaceCircuit" then
			return circuit
		end
		assert(name == "FleetUpgrade", "unexpected tuning attribute")
		return tuning
	end,
	Name = "Truck",
	Destroying = { Once = function() end },
	GetChildren = function()
		return panels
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
assert(car.bay.Enabled and car.status.Text == "Truck  /  Keep bay clear", "missing bay notice")
local driver = car.seats[1]
local function player(seat)
	local h = { SeatPart = seat, Health = 100 }
	return {
		Parent = services.Players,
		Character = {
			Parent = env.workspace,
			GetPivot = function()
				return F.new()
			end,
			FindFirstChildOfClass = function()
				return h
			end,
		},
	},
		h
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
-- SeatPart can outlive the corresponding Occupant on a seat change.
input.fire(b, 1, 1)
assert(car.gas == 0 and car.turn == 0, "queued input steered another player's pickup")
a.Parent = nil
input.fire(a, 1, 1)
assert(car.gas == 0, "departed driver")
a.Parent = services.Players
a.Character.Parent = nil
input.fire(a, 1, 1)
assert(car.gas == 0, "removed character")
a.Character.Parent = env.workspace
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
occupant(nil)
hb.SeatPart = nil
driver.Position = V(0, 0, 0)
driver.Sit = function()
	seated += 1
end
car.prompt.Enabled = true
local board
for _, prompt in prompts do
	if prompt.ActionText == "Drive" then
		board = prompt
		assert(prompt.KeyboardKeyCode == rb.Enum.KeyCode.E and prompt.GamepadKeyCode == rb.Enum.KeyCode.ButtonX, "drive binding")
		assert(prompt.UIOffset.Y < 0, "drive prompt above cab")
	elseif prompt.ActionText == "Ride" then
		assert(prompt.KeyboardKeyCode == rb.Enum.KeyCode.F and prompt.GamepadKeyCode == rb.Enum.KeyCode.ButtonB, "passenger binding")
		assert(prompt.UIOffset.Y > 0, "ride prompt below cab")
	end
end
assert(board and board.ObjectText == "Truck / Stock / 45 studs/s" and driver.MaxSpeed == 45, "stock cab")
b.Parent = nil
board.Triggered.fire(b)
car.prompt.Triggered.fire(b)
assert(seated == 0 and recalls == 0 and car.prompt.Enabled, "detached driver boarded or recalled")
b.Parent = services.Players
car.prompt.Triggered.fire(b)
board.Triggered.fire(b)
assert(seated == 1 and recalls == 1 and not car.prompt.Enabled, "returning player cannot use pickup")
print("PASS stale occupant, detached character and queued boarding and recall")
print("PASS driver swap, passenger, disconnect, rejoin, shared payout and stationary expiry")

-- Exercise the same heartbeat on an infinite flat sample with a right-hand
-- retaining wall. The query uses the rotated overlap box, including the rear
-- corners. A narrowing shoulder cannot push the car through a second wall.
local pose, wall, pinch, gully
body.GetPivot = function()
	return pose
end
body.PivotTo = function(_, cf)
	pose = cf
end
body.GetAttribute = function(self, name)
	return self[name]
end
modules.Recall.record = function() end
env.workspace.Raycast = function(self, v)
	if gully and v.X < 0 and math.abs(v.Z) < 4 then
		return nil
	end
	return { Position = V(v.X, 0, v.Z), Instance = self.Terrain }
end
env.workspace.GetPartBoundsInBox = function(_, cf, size)
	local extent = (math.abs(cf.RightVector.X) * size.X + math.abs(cf.LookVector.X) * size.Z) / 2
	if cf.X + extent >= wall.CFrame.X - wall.Size.X / 2 then
		return { wall }
	end
	if pinch and cf.X < 0 then
		return { { Name = "Opposite curb" } }
	end
	return {}
end
local function contact(yaw, speed, x, length)
	car.yaw = math.rad(yaw)
	pose = F.Angles(0, car.yaw, 0)
	car.speed = speed
	wall = { Name = "Wall", CFrame = F.new(x, 3, 0), Size = V(1, 8, length) }
	now += 0.1
	input.fire(a, math.sign(speed), 0)
	heartbeat.fire(0.05)
end
occupant(ha)
contact(-18, 45, 8.1, 88)
assert(pose.X < 0 and pose.Z < -2 and car.speed > 35 and not body.Obstacle, "shallow contact jammed")
contact(18, -45, 8.1, 88)
assert(pose.X < 0 and pose.Z > 2 and car.speed < -35, "reverse failed to slide")
contact(-90, 45, 12, 88)
assert(car.speed == 0 and pose.Position.Magnitude == 0 and body.Obstacle == "Wall", "head-on impact slid")
contact(-18, 45, 8.1, 3)
assert(car.speed == 0 and pose.Position.Magnitude == 0, "post treated as a long wall")
pinch = true
contact(-18, 45, 8.1, 88)
assert(car.speed == 0 and pose.Position.Magnitude == 0, "secondary overlap")
pinch, gully = false, true
contact(-18, 45, 8.1, 88)
assert(car.speed == 0 and pose.Position.Magnitude == 0, "slid off a ledge")
gully = false
local road = env.workspace.Raycast
env.workspace.Raycast = function()
	return nil
end
contact(0, 45, 48, 88)
assert(body.Obstacle == "No ground" and pose.Position.Magnitude == 0, "missing surface mistaken for slope")
env.workspace.Raycast = road
heartbeat.fire(0.05)
assert(car.speed > 0 and not body.Obstacle, "did not resume after missing surface")
body.FleetUpgrade = true
tuning.fire()
assert(
	board.ObjectText == "Truck / Tuned / 51 studs/s" and driver.MaxSpeed == 51 and panels[1].Color ~= paint,
	"fleet tune"
)
contact(0, 45, 48, 88)
assert(car.speed > 45 and not body.Obstacle, "upgrade or obstruction reset")
body.FleetUpgrade = false
tuning.fire()
assert(
	driver.MaxSpeed == 45 and panels[1].Color == paint and board.ObjectText:find("Stock"),
	"checkpoint left a stale upgrade"
)
print("PASS forward and reverse slide, head-on, post, second wall, ledge and fleet upgrade")

-- Run the real dashboard branch without loading the rest of the map.
local client = fs.readFile("cab/County.client.luau")
local branch = assert(client:match("if status.Visible then.-\n\tend\n"), "missing driver dashboard")
local render = luau.load("return function(riding, destinations, status) local vehicle, passenger = riding.Parent, riding.Name == 'Passenger' " .. branch .. "return status.Text end")()
local function dash(seat, selected)
	return render(seat, { selected = selected }, { Visible = true })
end
assert(dash(driver) == "STOCK MAX 45 / Map for route", "stock readout")
body.FleetUpgrade = true
tuning.fire()
assert(dash(driver, true) == "TUNED MAX 51 / Jump to exit", "live tune readout")
body.FleetUpgrade = "Hauler"
tuning.fire()
assert(panels[1].Color == paint and panels[2].Color ~= paint and panels[3].Color == paint, "hauler fenders")
assert(car.speed <= 40 and driver.MaxSpeed == 40 and board.ObjectText == "Truck / Hauler / 40 studs/s", "hauler")
assert(dash(driver) == "HAULER MAX 40 / Map for route", "hauler readout")
contact(0, 40, 48, 88)
assert(car.speed == 40 and math.abs(pose.Z + 2) < 0.001, "hauler speed")
local function camber(slope)
	env.workspace.Raycast = function(self, v)
		return { Position = V(v.X, slope * v.X, v.Z), Instance = self.Terrain }
	end
	contact(0, 40, 48, 88)
	local roll = math.abs(pose.RightVector.Y)
	now += 0.05
	input.fire(a, 1, 1)
	heartbeat.fire(0.05)
	return roll, math.abs(car.yaw)
end
body.FleetUpgrade = false
tuning.fire()
local stockRoll, stockYaw = camber(0.28)
body.FleetUpgrade = "Suspension"
tuning.fire()
assert(panels[2].Color == paint and panels[3].Color ~= paint, "suspension wheel finish")
assert(board.ObjectText == "Truck / Suspension / 45 studs/s" and driver.MaxSpeed == 45, "springs")
assert(dash(driver) == "SUSPENSION MAX 45 / Map for route", "suspension readout")
local damped, yaw = camber(0.28)
assert(damped > 0 and damped < stockRoll and yaw > stockYaw, "rough terrain handling")
camber(0.9)
assert(car.speed == 0 and body.Obstacle == "Cross slope", "springs ignored terrain limit")
env.workspace.Raycast = road
contact(-90, 45, 12, 88)
assert(car.speed == 0 and body.Obstacle == "Wall", "springs bypassed collision")
contact(0, 45, 48, 88)
assert(not body.Obstacle and car.speed == 45, "springs on level road")
body.FleetUpgrade = false
tuning.fire()
assert(not car.suspension and dash(driver):find("STOCK"), "retained spring upgrade")
print("PASS hauler speed, suspension roll, steering, slope and wall checks")
assert(dash(car.seats[2]) == "PASSENGER / Map for route", "passenger got engine control")
body.RaceCircuit = true
circuit.fire()
assert(driver.MaxSpeed == 49.5 and dash(driver):find("STOCK MAX 49.5", 1, true), "stock circuit readout")
for _, pair in { { true, 56.1 }, { "Hauler", 44 }, { "Suspension", 49.5 } } do
	body.FleetUpgrade = pair[1]
	tuning.fire()
	assert(math.abs(driver.MaxSpeed - pair[2]) < 0.001, "circuit kit speed")
	assert(board.ObjectText:find(tostring(pair[2]), 1, true), "circuit boarding speed")
	assert(dash(driver):find(tostring(pair[2]), 1, true), "circuit dash")
end
car.speed = -49.5
body.RaceCircuit = false
circuit.fire()
assert(driver.MaxSpeed == 45 and car.speed == -45 and car.suspension, "circuit rollback")
body.RunText = "Finish"
assert(dash(driver) == "Finish", "engine masked race")
body.Obstacle = "No ground"
assert(dash(driver):find("No ground"), "race masked terrain alert")
assert(dash(car.seats[2]):find("PASSENGER / No ground"), "passenger lost terrain warning")
print("PASS cab tuning, restore, passenger, race and terrain alert priority")
friend.RootPart = { Parent = passenger.Character }
local door = car.seats[2]
local blocked, moved = 0, 0
door.Position = door.CFrame.Position
door.Occupant, friend.Sit = friend, true
door.FindFirstChild = function()
	return nil
end
local landed
input.remote.FireClient = function(_, recipient, reason, current, char, destination)
	if reason == "land" then
		assert(recipient == passenger and current == door and char == passenger.Character, "landing recipient")
		landed = destination
		return
	end
	assert(recipient == passenger and reason == "exitBlocked" and current == door, "blocked exit feedback")
	blocked += 1
end
passenger.Character.PivotTo = function(_, cf)
	assert(not friend.Sit and cf.Position.Magnitude > 5, "bad landing")
	moved += 1
end
input.fire(passenger, "exit", driver)
friend.Health = 0
input.fire(passenger, "exit", door)
friend.Health = 100
assert(landings == 0, "wrong seat or downed rider")
input.fire(passenger, "exit", door)
input.fire(passenger, "exit", door)
assert(blocked == 1 and moved == 0 and friend.Sit and landings == 1, "unsafe exit or unbounded retry")
clearDoor, now, car.gas = true, now + 1, 0.5
input.fire(passenger, "exit", door)
assert(landings == 2 and moved == 1 and car.gas == 0.5, "passenger disrupted driver")
assert(friend.RootPart.Anchored and release and landed and landed.Position.Magnitude > 5, "missing handoff")
release()
assert(not friend.RootPart.Anchored, "rider pinned")
print("PASS seat identity, blocked exit, retry and driver isolation")
