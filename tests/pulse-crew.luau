-- Exercise actual Tool callbacks and the two interception lanes of yard-siege-qa.
-- Lune supplies the vectors. Signal delivery, the clock and visibility are controlled.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local round = require("../fresh/Round")
local approach = require("../fresh/Approach")
local V = rb.Vector3.new
local now, blocked, flashes = 0, false, 0
local env = table.clone(rb)
local function signal()
	local s = {}
	function s:Connect(fn)
		self.fire = fn
	end
	return s
end
env.os = {
	clock = function()
		return now
	end,
}
env.TweenInfo = {
	new = function()
		return {}
	end,
}
env.RaycastParams = {
	new = function()
		return {}
	end,
}
env.task = {
	spawn = function(fn, ...)
		fn(...)
	end,
}
env.Instance = {
	new = function(class)
		return if class == "Tool" then { Activated = signal() } else {}
	end,
}
env.game = {
	GetService = function()
		return {
			Create = function()
				return {
					Play = function()
						flashes += 1
					end,
				}
			end,
			AddItem = function(_, ring)
				assert(not ring.CanCollide and not ring.CanQuery and not ring.CanTouch, "visual blocks next pulse")
			end,
		}
	end,
}
env.workspace = {
	Raycast = function(_, eye, delta, params)
		local char, bot = table.unpack(params.FilterDescendantsInstances)
		assert(eye == char.Head.Position and delta == bot.UpperTorso.Position - eye, "wrong ray")
		return if blocked then {} else nil
	end,
}
local pulse = luau.load(fs.readFile("fresh/Pulse.luau"), { environment = env })()
local enemies = {}
local state = round.new()
assert(round.begin(state, 2) and state.remaining == 4, "two-player first wave")
local function defeat(bot)
	assert(enemies[bot], "duplicate kill")
	enemies[bot] = nil
	round.resolve(state, false)
end
local function player()
	local p = { CharacterAdded = signal() }
	local pack = {}
	function p:WaitForChild()
		return pack
	end
	pulse.equip(p, enemies, defeat)
	function p:spawn(pos, facing)
		local hum = {
			Health = 100,
			TakeDamage = function(actor, n)
				actor.Health -= n
			end,
		}
		local char = {
			Head = { Position = pos },
			HumanoidRootPart = { CFrame = rb.CFrame.lookAt(pos, pos + facing) },
			Humanoid = hum,
		}
		function char.FindFirstChild(actor, name)
			return actor[name]
		end
		char.FindFirstChildOfClass = char.FindFirstChild
		self.Character = char
		local last = env.Instance.new
		local tool
		env.Instance.new = function(kind)
			local obj = last(kind)
			if kind == "Tool" then
				tool = obj
			end
			return obj
		end
		self.CharacterAdded.fire(char)
		env.Instance.new = last
		assert(tool and tool.Parent == pack and tool.Name == "Echo Pulse", "missing respawn tool")
		tool.Parent = char
		return tool.Activated.fire, hum
	end
	return p
end
local a, b = player(), player()
local south = V(0, 4, 150)
local fire, h = a:spawn(south, V(0, 0, 1))
local east = b:spawn(V(150, 4, 0), V(1, 0, 0))
local function mutant(pos)
	local bot = {
		UpperTorso = { Position = pos },
		SetAttribute = function(self, k, v)
			self[k] = v
		end,
	}
	enemies[bot] = { hp = 2, swipe = 0, stun = 0, ready = 0 }
	return bot
end
local runners = {}
for i = 1, 4 do
	local lane = approach.lanes[(i - 1) % 3 + 1]
	local rank = math.floor((i - 1) / 3)
	local x, z =
		approach.point(lane, lane.range + rank * 5 - 21.5 * 6.85 * (1 - rank * 0.052), if rank == 0 then 0 else -6)
	runners[i] = mutant(V(x, 4, z))
end
blocked = true
fire()
assert(flashes == 0, "pulse through wall")
blocked = false
now = 21.5
fire()
east()
fire()
assert(flashes == 2 and state.scrap == 0 and enemies[runners[1]].stun > now, "cooldown or stun")
now += 0.7
fire()
east()
assert(state.scrap == 2 and state.remaining == 2 and not enemies[runners[2]], "interception lanes")
local close = runners[4]
close.UpperTorso.Position = south + V(0, 0, 4)
blocked = true
pulse.attack(close, enemies[close], { a, b }, now)
assert(h.Health == 100, "contact through wall")
blocked = false
for _ = 1, 6 do
	now += 1.5
	pulse.attack(close, enemies[close], { a, b }, now)
end
assert(h.Health <= 0, "no contact damage")
fire()
assert(enemies[close], "dead character activated pulse")
local respawn = a:spawn(south, V(0, 0, 1))
fire()
assert(enemies[close], "old character activated pulse")
respawn()
assert(not enemies[close] and state.remaining == 1 and state.scrap == 3, "respawn could not defend active wave")
now += 0.6
round.resolve(state, true)
assert(state.hull == 82 and state.remaining == 0, "wrong breach result")
table.clear(enemies)
assert(round.begin(state, 2), "next wave")
local nextBot = mutant(south + V(0, 0, 5))
respawn()
assert(not enemies[nextBot] and state.scrap == 4, "respawn failed")
print("PASS two player interception, one breach, blocked casts, contact, death and respawn")
