-- Drive the server-side prompt with the same event ordering as a crew hold.
local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local env = table.clone(rb)
local function signal()
	local s = {}
	function s:Connect(fn)
		self.fire = fn
		return {
			Disconnect = function()
				self.fire = nil
			end,
		}
	end
	s.Once = s.Connect
	return s
end
local now, tasks, prompts, markers = 40, {}, {}, {}
local function run(thread, ...)
	local ok, err = coroutine.resume(thread, ...)
	assert(ok, tostring(err))
	if coroutine.status(thread) == "suspended" then
		table.insert(tasks, thread)
	end
end
env.task = {
	wait = coroutine.yield,
	spawn = function(fn, ...)
		run(coroutine.create(fn), ...)
	end,
}
local function tick(seconds)
	now += seconds
	local previous = tasks
	tasks = {}
	for _, thread in previous do
		run(thread)
	end
end
local wall, room = false, true
env.os = {
	clock = function()
		return now
	end,
}
env.workspace = {
	GetServerTimeNow = env.os.clock,
	Raycast = function()
		return wall
	end,
}
env.RaycastParams = {
	new = function()
		return {}
	end,
}
env.Instance = {
	new = function(kind)
		local obj = {}
		if kind == "ProximityPrompt" then
			obj.PromptButtonHoldBegan, obj.PromptButtonHoldEnded, obj.Triggered = signal(), signal(), signal()
			table.insert(prompts, obj)
		elseif kind == "Part" then
			function obj:Destroy()
				assert(not self.gone, "duplicate release")
				self.gone = true
			end
			table.insert(markers, obj)
		end
		return obj
	end,
}
local V = rb.Vector3.new
local crew = {}
local players = {
	PlayerRemoving = signal(),
	GetPlayers = function()
		return crew
	end,
}
local function avatar(name, x, health)
	local h = { Health = health }
	local part = { Position = V(x, 3, 0) }
	local char = {
		Parent = true,
		FindFirstChild = function()
			return part
		end,
		FindFirstChildOfClass = function()
			return h
		end,
	}
	local p = { Parent = players, Character = char, DisplayName = name, body = part, h = h }
	table.insert(crew, p)
	return p
end
local root = { Destroying = signal() }
local remote = { OnServerEvent = signal() }
function remote:FireClient(player, token, deadline)
	player.token, player.deadline = token, deadline
end
local site = V(4, 3, 0)
local service = luau.load(fs.readFile("fresh/CrewRescue.luau"), { environment = env })()(
	players,
	root,
	remote,
	function(_, ignore)
		assert(ignore[1], "missing character exclusion")
		return if room then site else nil
	end
)
local victim = avatar("One", 0, 0)
local count, result = 0, nil
local function callback(pos)
	count += 1
	result = pos
end
local function begin()
	return service.begin(victim, victim.Character, callback)
end
assert(not begin(), "solo player waited")
local friend = avatar("Two", 170, 100)
assert(not begin(), "unreachable rescue")
friend.body.Position = V(6, 3, 0)
room = false
assert(not begin(), "no ground")
room = true
assert(begin() and victim.deadline == now + 15, "offer")
local other = avatar("Three", -4, 100)
local p = prompts[1]
assert(not p.RequiresLineOfSight and p.HoldDuration == 1.5 and not markers[1].CanCollide, "unsafe marker")
local hold, release, use = p.PromptButtonHoldBegan.fire, p.PromptButtonHoldEnded.fire, p.Triggered.fire
remote.OnServerEvent.fire(friend, victim.token)
use(friend)
hold(friend)
tick(0.1)
use(friend)
hold(friend)
tick(1.4)
release(friend)
assert(count == 0, "short release must not complete a rescue")
tick(0.6)
use(friend)
hold(friend)
tick(1.6)
friend.Character = table.clone(friend.Character)
use(friend)
assert(count == 0, "replacement character inherited a rescue hold")
hold(friend)
wall = true
tick(1.6)
wall = false
use(friend)
hold(friend)
tick(1.6)
friend.h.Sit = true
use(friend)
friend.h.Sit = false
hold(friend)
tick(1.6)
friend.body.Position = V(26, 3, 0)
use(friend)
friend.body.Position = V(6, 3, 0)
hold(friend)
tick(1.6)
room = false
use(friend)
room = true
assert(count == 0, "unauthorized rescue")
hold(friend)
hold(other)
tick(1.6)
release(other)
use(other)
use(friend)
tick(1)
assert(count == 1 and result == site and markers[1].gone and victim.deadline == 0, "double rescue")
assert(service.land(victim, site) == site, "safe landing")
room = false
assert(not service.land(victim, site), "blocked landing")
room = true
local stale = victim.token
assert(begin(), "second rescue")
remote.OnServerEvent.fire(victim, stale)
assert(count == 1, "stale skip")
remote.OnServerEvent.fire(victim, victim.token)
assert(count == 2 and not result, "opt out")
assert(begin(), "timeout test")
tick(15.1)
assert(count == 3 and not result, "deadline")
assert(begin(), "wipe test")
friend.h.Health, other.h.Health = 0, 0
tick(0.25)
assert(count == 4 and not result, "last rescuer lost")
friend.h.Health = 100
assert(begin(), "leave test")
players.PlayerRemoving.fire(victim)
tick(1)
assert(count == 4 and markers[#markers].gone, "leaving spawned player")
assert(begin(), "normal trigger test")
local regular = prompts[#prompts]
regular.PromptButtonHoldBegan.fire(friend)
tick(1.55)
regular.Triggered.fire(friend)
regular.PromptButtonHoldEnded.fire(friend)
assert(count == 5 and result == site, "trigger followed by release duplicated rescue")
assert(begin(), "cleanup test")
root.Destroying.fire()
tick(1)
assert(count == 6 and not result and victim.deadline == 0, "world teardown stranded a connected player")
assert(not remote.OnServerEvent.fire and #tasks == 0 and markers[#markers].gone and not begin(), "leaked rescue")
print("PASS crew rescue holds, sightlines, single winner, return, timeout, team wipe and cleanup")
