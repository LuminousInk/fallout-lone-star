local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local fs = require("@lune/fs")
local env = table.clone(rb)
local blocked = false
local dry = true
env.workspace = {
	GetPartBoundsInBox = function()
		return if blocked then { true } else {}
	end,
}
local recall = luau.load(fs.readFile("fresh/Recall.luau"), { environment = env })()
local F, V = rb.CFrame.new, rb.Vector3.new
local body = rb.Instance.new("Model")
local position = F(0, 0, 0)
local home = { cf = position, yaw = 0 }
local cancels = 0
local car = {
	home = home,
	last = home,
	span = V(10, 8, 24),
	radius = 17,
	axle = 7,
	retry = 0,
	prompt = {},
	seats = { {}, {}, {}, {} },
	body = {
		GetPivot = function()
			return position
		end,
		PivotTo = function(_, cf)
			position = cf
		end,
		SetAttribute = function(_, key, value)
			body:SetAttribute(key, value)
		end,
	},
	road = function(x, z)
		return if dry then V(x, 0, z) else nil
	end,
	cancel = function()
		cancels += 1
	end,
}
local charPos = F(0, 0, 0)
local humanoid = { Health = 100 }
local player = {
	Character = {
		GetPivot = function()
			return charPos
		end,
		FindFirstChildOfClass = function()
			return humanoid
		end,
	},
}
local players = { player }
for x = 0, 70, 1 do
	position = F(x, 0, 0)
	recall.record(car, position, 1.2)
end
car.speed, car.turn, car.gas = 30, 0.5, 1
body:SetAttribute("Obstacle", "Slope")
assert(not recall.recover(car, player, players, 0), "remote recovery")
charPos = F(70, 0, 7)
for i = 1, 4 do
	car.seats[i].Occupant = humanoid
	assert(not recall.recover(car, player, players, 0), "occupied seat")
	car.seats[i].Occupant = nil
end
blocked = true
assert(not recall.recover(car, player, players, 1), "obstructed parking spot")
blocked = false
dry = false
assert(not recall.recover(car, player, players, 3), "missing terrain")
dry = true
assert(recall.recover(car, player, players, 5), "nearby rollback")
assert(
	position.X == 44
		and car.yaw == 1.2
		and car.speed == 0
		and car.gas == 0
		and car.turn == 0
		and not body:GetAttribute("Obstacle"),
	"reset"
)
assert(not recall.recover(car, player, players, 6), "double recovery")
assert(not recall.poll(car, players, 10), "delay")
assert(not recall.poll(car, players, 71), "nearby party")
position = F(108, 0, 0)
car.seats[4].Occupant = humanoid
assert(not recall.poll(car, {}, 72), "passenger after driver disconnect")
car.seats[4].Occupant = nil
assert(not recall.poll(car, {}, 73), "fresh delay")
charPos = home.cf
assert(not recall.poll(car, players, 133), "crew standing at destination")
assert(not recall.poll(car, {}, 134), "retry throttle")
assert(recall.poll(car, {}, 139), "abandoned vehicle")
assert(position == home.cf and car.yaw == 0 and cancels == 2, "returned home")
assert(not recall.poll(car, {}, 205), "looped return")
print(
	"PASS vehicle recovery, 4 seats, disconnected driver, occupied destination, nearby party, missing ground and obstacles"
)
