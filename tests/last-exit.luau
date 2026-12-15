local run = require("../fresh/LastExitRun")
local points = { { -145, 72 }, { -36, 72 }, { 112, 72 }, { 214, 132 }, { 152, 192 }, { 48, 192 } }
local function mock()
	return {
		FindFirstChild = function()
			return true
		end,
		SetAttribute = function(self, k, v)
			self[k] = v
		end,
		GetPivot = function()
			return { LookVector = { X = 1 } }
		end,
	}
end
local root = mock()
local car = { body = mock(), speed = 25 }
local reward = 0
run.install(root, { x = 0, z = 0 }, function(amount)
	reward += amount
end)
local function lap(start, seconds)
	run.cancel(car)
	for i, p in points do
		run.step(car, { X = p[1], Z = p[2] }, true, start + seconds * (i - 1) / 5)
	end
end
lap(100, 7)
assert(reward == 0, "Impossible lap paid out")
lap(150, 26)
assert(reward == 5 and root.LastExitBest == 26, "Valid drive missed")
lap(190, 21)
assert(reward == 5 and root.LastExitBest == 21, "Cooldown or timing failed")
lap(270, 29)
assert(reward == 10 and root.LastExitBest == 21, "Repeat drive failed")
run.cancel(car)
run.step(car, { X = -145, Z = 72 }, true, 400)
run.step(car, { X = 0, Z = 72 }, false, 409)
assert(not car.run and not car.body.RunText, "Leaving deck kept timer alive")
print("Last Exit run, best, cooldown, abort and payout verified")
