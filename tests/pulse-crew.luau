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
		if class == "Tool" then
			return {
				Activated = signal(),
				SetAttribute = function(self, name, value)
					self[name] = value
				end,
				Destroy = function(self)
					self.Parent = nil
				end,
			}
		elseif class == "UnreliableRemoteEvent" then
			return {
				FireAllClients = function(_, position, down, melee)
					assert(
						typeof(position) == "Vector3" and type(down) == "boolean" and type(melee) == "boolean",
						"impact payload"
					)
					flashes += 1
				end,
			}
		elseif class == "RemoteEvent" then
			return {
				OnServerEvent = signal(),
				FireClient = function(self, owner, result, hp, count)
					self.owner, self.result, self.hp, self.count = owner, result, hp, count
				end,
			}
		end
		return {}
	end,
}
env.game = {
	GetService = function(_, service)
		if service == "ReplicatedStorage" then
			return {}
		end
		assert(service == "TweenService", "unexpected service")
		return {
			Create = function(_, item, _, goal)
				assert(item.Name == "Flux Glove" and goal.Grip == rb.CFrame.identity, "unexpected swing")
				return {
					Play = function()
						item.Grip = goal.Grip
					end,
				}
			end,
		}
	end,
}
env.workspace = {
	GetServerTimeNow = env.os.clock,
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
-- Who the server would credit for each defeated mutant.
local credit = {}
local function defeat(bot)
	assert(enemies[bot], "duplicate kill")
	credit[bot] = enemies[bot].finisher
	enemies[bot] = nil
	round.resolve(state, false, bot.role)
end
local function player(boost, store)
	local p = { CharacterAdded = signal(), CharacterRemoving = signal(), ChildAdded = signal() }
	local pack = {}
	function p:FindFirstChildOfClass()
		return pack
	end
	pulse.equip(p, enemies, defeat, function()
		p.boostCalls = (p.boostCalls or 0) + 1
		return if boost then boost() else false
	end, store)
	function p:spawn(pos, facing)
		local hum = {
			Health = 100,
			TakeDamage = function(actor, n)
				actor.Health -= n
			end,
			-- Iron Brace grit lives in attributes; a plain crew has none.
			GetAttribute = function() end,
			SetAttribute = function() end,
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
		local tool, glove
		env.Instance.new = function(kind)
			local obj = last(kind)
			if kind == "Tool" then
				if tool then
					glove = obj
				else
					tool = obj
				end
			elseif kind == "RemoteEvent" then
				if glove then
					self.sweep = obj
				else
					self.channel = obj
				end
			end
			return obj
		end
		self.CharacterAdded.fire(char)
		env.Instance.new = last
		assert(tool and tool.Parent == pack and tool.Name == "Echo Pulse", "missing respawn tool")
		assert(self.channel.Parent == tool and tool.ManualActivationOnly and tool.Interval > 0, "client binding")
		assert(
			glove and glove.Name == "Flux Glove" and glove.Parent == pack and self.sweep.Parent == glove,
			"missing melee equipment"
		)
		self.glove = glove
		self.tool = tool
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
local roster = require("../fresh/Horde").plan(approach, state.wave, 2, state.remaining)
local intercept = 25
for _, entry in roster do
	local x, z = approach.point(entry.lane, entry.distance - (intercept - entry.at) * entry.speed, entry.offset)
	runners[entry.index] = mutant(V(x, 4, z))
end
blocked = true
fire()
assert(flashes == 0, "pulse through wall")
blocked = false
now = intercept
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

now += 1
local aligned = mutant(south + V(42, 0, 0))
local near = mutant(south + V(0, 0, 10))
local request = a.channel.OnServerEvent.fire
local aim = V(1, 0, 0)
a.channel.result = nil
request(b, aim)
request(a, nil)
request(a, aligned)
request(a, V(0 / 0, 0, 0))
request(a, V(math.huge, 0, 0))
request(a, V(0, 0, 0))
request(a, aim * 2)
assert(not a.channel.result and enemies[aligned].hp == 2, "untrusted input accepted")
blocked = true
request(a, aim)
assert(a.channel.result == "Miss" and enemies[aligned].hp == 2, "occluded aimed pulse")
blocked = false
request(a, aim)
assert(enemies[aligned].hp == 2, "miss bypassed cooldown")
now += 1
request(a, aim)
request(a, aim)
assert(enemies[aligned].hp == 1 and enemies[near].hp == 2, "aim or cadence")
assert(a.channel.owner == a and a.channel.result == "Hit" and a.channel.hp == 1, "incorrect hit response")
b.Character.Head.Position = south + V(0, 0, 2)
b.channel.OnServerEvent.fire(b, (aligned.UpperTorso.Position - b.Character.Head.Position).Unit)
assert(not enemies[aligned] and b.channel.result == "Down" and b.channel.hp == 0, "simultaneous team finish")
-- The last-point hit takes the credit, not the earlier one.
assert(credit[aligned] == b, "kill credited to the finisher")
-- A kill by the watch or a sentry (hp already zero) has no finisher.
local sentried = mutant(south + V(30, 0, 30))
enemies[sentried].hp = 0
defeat(sentried)
assert(credit[sentried] == nil, "sentry kill is not credited to a player")
now += 1
a.tool.Parent = nil
request(a, V(0, 0, 1))
assert(enemies[near].hp == 2, "unequipped pulse")
a.tool.Parent = a.Character
a.CharacterRemoving.fire(a.Character)
assert(not a.tool.Parent, "old tool retained after removal")
request(a, V(0, 0, 1))
assert(enemies[near].hp == 2, "removed character still active")
print("PASS aim, malformed directions, teammate finish, ownership, cooldown, confirmation and cleanup")

table.clear(enemies)
state = round.new()
assert(round.begin(state, 4) and state.remaining == 6, "four defenders")
now += 1
a:spawn(south, V(0, 0, 1))
local gauntlet = a.glove
local use = a.sweep.OnServerEvent.fire
local axis = V(0, 0, 1)
local primary = mutant(south + axis * 4)
local side = mutant(south + V(3, 0, 5))
local third = mutant(south + V(-4, 0, 6))
local behind = mutant(south - axis * 3)
local distant = mutant(south + axis * 10)
enemies[primary].hp = 4
local calls = a.boostCalls
use(a, axis)
a.tool.Parent = nil
gauntlet.Parent = a.Character
use(b, axis)
use(a, V(0 / 0, 0, 0))
assert(not a.sweep.result, "unauthorized sweep")
blocked = true
use(a, axis)
assert(a.sweep.result == "Miss" and enemies[primary].hp == 4, "through wall")
blocked = false
now += 1
use(a, axis)
assert(enemies[primary].hp == 1 and enemies[side].hp == 1 and enemies[side].stun > now, "no sweep")
assert(enemies[third].hp == 2 and enemies[behind].hp == 2 and enemies[distant].hp == 2, "out of arc or extra contact")
assert(a.sweep.count == 2 and a.boostCalls == calls, "glove used shared pulse ammo")
gauntlet.Parent = nil
a.tool.Parent = a.Character
now += 0.5
a.channel.OnServerEvent.fire(a, axis)
assert(enemies[primary].hp == 1, "swap bypassed glove cooldown")
a.tool.Parent = nil
gauntlet.Parent = a.Character
now += 0.4
use(a, axis)
assert(
	not enemies[primary] and not enemies[side] and state.scrap == 2 and state.remaining == 4,
	"double payout or lost contact"
)
assert(a.sweep.result == "Down" and a.sweep.count == 2 and enemies[third].hp == 2, "sweep finish")
a.CharacterRemoving.fire(a.Character)
assert(not gauntlet.Parent, "glove retained on character removal")
print("PASS glove sweep, occlusion, stagger, range, effect cap, cooldown, shared rewards and cleanup")

-- Combine two glove players and two Pulse players in one boss tick. The last
-- reserve charge belongs to the team and the boss pays out just once.
table.clear(enemies)
state = round.new()
state.wave = 49
assert(round.begin(state, 4), "boss wave unavailable")
local boss = mutant(south + axis * 6)
local bossStats = require("../fresh/Horde").plan(approach, 50, 4, state.remaining)[1]
assert(bossStats.role == "Bullhorn", "boss not at the front")
boss.role = bossStats.role
enemies[boss].hp = bossStats.hp
local shared = 1
local function boost()
	if shared == 0 then
		return false
	end
	shared -= 1
	return true
end
local crew = {}
for i = 1, 4 do
	local member = player(boost)
	member:spawn(south + V(i - 2, 0, 0), axis)
	if i <= 2 then
		member.tool.Parent = nil
		member.glove.Parent = member.Character
	end
	crew[i] = member
end
local function combined()
	now += 1
	for i, member in crew do
		local skill = if i <= 2 then member.sweep else member.channel
		skill.OnServerEvent.fire(member, (boss.UpperTorso.Position - member.Character.Head.Position).Unit)
	end
end
local before = state.remaining
combined()
assert(enemies[boss].hp == bossStats.hp - 11 and shared == 0, "last boost spent twice or hits suppressed")
assert(not crew[1].boostCalls and not crew[2].boostCalls and crew[4].channel.hp == 5, "wrong reserve or result")
combined()
assert(not enemies[boss] and state.remaining == before - 1 and state.scrap == 8, "boss resolved more than once")
assert(crew[2].sweep.result == "Down" and crew[3].channel.result == "Miss", "stale contact")
print("PASS four simulated defenders, both tools, one shared boost and one Bullhorn payout")

local unit = { role = "Bullhorn", hp = 16, swipe = 0 }
local chief = {
	UpperTorso = { Position = V(0, 0, 0) },
	GetPivot = function()
		return rb.CFrame.identity
	end,
}
local target = crew[1].Character
local group = { crew[1] }
target.Head.Position = V(0, 0, 36)
local hp = target.Humanoid.Health
local original = env.Instance.new
env.Instance.new = function(class)
	if class == "Part" then
		return {
			Destroy = function(self)
				self.Parent = nil
			end,
		}
	end
	return original(class)
end
blocked = true
assert(not pulse.attack(chief, unit, group, 1), "target behind cover")
blocked = false
assert(pulse.attack(chief, unit, group, 2), "missing warning")
assert(pulse.attack(chief, unit, group, 3.2) and hp == target.Humanoid.Health, "early pulse")
target.Head.Position = V(8, 0, 36)
assert(pulse.attack(chief, unit, group, 3.26) and hp == target.Humanoid.Health, "dodge missed")
target.Head.Position = unit.mark
blocked = true
assert(pulse.attack(chief, unit, group, 3.5) and hp == target.Humanoid.Health, "cover ignored")
blocked = false
assert(pulse.attack(chief, unit, group, 3.75) and hp - 6 == target.Humanoid.Health, "incorrect damage")
assert(not pulse.attack(chief, unit, group, 4) and not unit.warning, "warning leaked")
assert(not pulse.attack(chief, unit, group, 5), "cooldown ignored")
assert(pulse.attack(chief, unit, group, 8), "failed to restart")
pulse.cancelBurst(unit, 8.1)
assert(
	not pulse.attack(chief, unit, group, 9.5) and not unit.warning and hp - 6 == target.Humanoid.Health,
	"interrupt ignored"
)
print("PASS Bullhorn warning, dodge, cover, damage, cooldown and interrupt")

-- Exercise the same callbacks used when the counter issues each new tool.
for _, item in require("../fresh/CounterRules").items do
	table.clear(enemies)
	blocked = false
	now += 5
	local issue, channel
	local rounds = 1
	local holder = player(nil, {
		bind = function(_, fn) issue = fn end,
		skin = function(_, spec) assert(spec == item) end,
		spend = function(_, spec)
			assert(spec == item)
			if rounds == 0 then return false end
			rounds -= 1
			return true
		end,
	})
	holder:spawn(V(0, 4, 0), V(0, 0, 1))
	local new = env.Instance.new
	env.Instance.new = function(kind)
		local obj = new(kind)
		if kind == "RemoteEvent" then channel = obj end
		return obj
	end
	issue(false, item)
	env.Instance.new = new
	local tool = channel.Parent
	assert(tool.Damage == item.damage and tool.AmmoType == item.ammo and tool.Reach == item.reach)
	tool.Parent = holder.Character
	local target = mutant(V(0, 4, 20))
	local side = mutant(V(5, 4, 20))
	enemies[target].hp, enemies[side].hp = 20, 20
	local function shoot() channel.OnServerEvent.fire(holder, V(0, 0, 1)) end
	shoot()
	assert(rounds == 0 and enemies[target].hp == 20 - item.damage, item.name)
	assert(enemies[side].hp == (if item.splash then 16 else 20))
	now += 3
	shoot()
	assert(channel.result == "Empty" and enemies[target].hp == 20 - item.damage)
	rounds = 1
	now += 3
	blocked = true
	shoot()
	assert(channel.result == "Miss" and enemies[target].hp == 20 - item.damage)
end
print("PASS eight counter tools, server damage, splash, empty reserves and blocked shots")
do
	-- Echo Pulse, Flux Glove and counter tools all credit their finishing hit.
	local credited = 0
	for _ in credit do
		credited += 1
	end
	assert(credited >= 4, "tracked kills " .. credited)
end
