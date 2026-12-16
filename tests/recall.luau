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
local function seconds()
	return body:GetAttribute("RecallSeconds")
end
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
assert(not recall.poll(car, players, 0) and seconds() == 60, "missing unattended countdown")
assert(not recall.recover(car, player, players, 1), "obstructed parking spot")
assert(seconds() == 60, "failed rollback erased countdown")
blocked = false
dry = false
assert(not recall.recover(car, player, players, 3), "missing terrain")
dry = true
assert(recall.recover(car, player, players, 5), "nearby rollback")
assert(seconds() == nil, "manual recovery retained timer")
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
assert(not recall.poll(car, players, 10) and seconds() == 60, "delay")
local moved, notice = recall.poll(car, players, 11.25)
assert(not moved and seconds() == 59 and notice == "Return in 59s if clear", "countdown rounded down")
assert(not recall.poll(car, players, 69.99) and seconds() == 1, "premature waiting state")
moved, notice = recall.poll(car, players, 70)
assert(not moved and seconds() == 0 and body:GetAttribute("RecallState") == "near" and notice == "Crew near vehicle", "nearby party")
assert(not recall.poll(car, players, 71) and seconds() == 0, "waiting timer went negative")
position = F(108, 0, 0)
car.seats[4].Occupant = humanoid
assert(not recall.poll(car, {}, 72) and seconds() == nil and body:GetAttribute("RecallState") == "occupied", "passenger after driver disconnect")
car.seats[4].Occupant = nil
assert(not recall.poll(car, {}, 73) and seconds() == 60, "fresh delay")
charPos = home.cf
moved, notice = recall.poll(car, players, 133)
assert(not moved and seconds() == 0 and body:GetAttribute("RecallState") == "blocked" and notice == "Keep bay clear", "crew standing at destination")
assert(not recall.poll(car, {}, 134) and seconds() == 0, "retry throttle")
blocked = true
assert(not recall.poll(car, {}, 139) and seconds() == 0, "blocked home bay")
blocked = false
moved, notice = recall.poll(car, {}, 144)
assert(moved and seconds() == nil and body:GetAttribute("RecallState") == "home" and notice == nil, "abandoned vehicle")
assert(position == home.cf and car.yaw == 0 and cancels == 2, "returned home")
assert(not recall.poll(car, {}, 205), "looped return")
position = F(108, 0, 0)
assert(not recall.poll(car, {}, 206) and seconds() == 60 and not body:GetAttribute("RecallState"), "new departure")
position = F(1, 0, 0)
assert(not recall.poll(car, {}, 207) and seconds() == nil, "timer inside home bay")
print(
	"PASS vehicle recovery, 4 seats, disconnected driver, occupied destination, nearby party, missing ground and obstacles"
)
