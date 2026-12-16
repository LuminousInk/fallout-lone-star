-- Drive the manual spawn callback on a controlled clock without Roblox services.
local luau = require("@lune/luau")
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local queue = {}
local retries = 0
local players = { RespawnTime = 5 }
local env = {
	Vector3 = rb.Vector3,
	CFrame = rb.CFrame,
	task = {
		delay = function(seconds, fn, ...)
			assert(seconds == players.RespawnTime or seconds == 30, "unexpected timer")
			local args = { ... }
			table.insert(queue, function()
				fn(table.unpack(args))
			end)
		end,
		wait = function(seconds)
			assert(seconds == 2 or seconds == 4, "retry backoff")
			retries += 1
		end,
	},
	warn = function(_, _, reason)
		assert(string.find(reason, "unavailable"), "unexpected error")
	end,
}
local setup = luau.load(fs.readFile("fresh/CrewSpawn.luau"), { environment = env })()
local player = { Parent = players, CharacterAdded = {}, CharacterRemoving = {}, loads = 0 }
function player.CharacterAdded:Connect(fn)
	self.fire = fn
end
player.CharacterRemoving.Connect = player.CharacterAdded.Connect
local function avatar(health)
	local humanoid = { Health = health, MaxHealth = 120, Died = {} }
	function humanoid.Died:Once(fn)
		self.fire = fn
	end
	local char = { Parent = {}, root = { AssemblyLinearVelocity = rb.Vector3.one, AssemblyAngularVelocity = rb.Vector3.one } }
	function char.root:IsA(kind)
		return kind == "BasePart"
	end
	function char:PivotTo(cf)
		self.frame = cf
	end
	function char:FindFirstChild(name)
		return if name == "HumanoidRootPart" then self.root else nil
	end
	function char:FindFirstChildOfClass(kind)
		return if kind == "Humanoid" then humanoid else nil
	end
	function char:WaitForChild(name)
		assert(name == "Humanoid", "wrong child")
		return humanoid
	end
	player.Character = char
	player.CharacterAdded.fire(char)
	return humanoid
end
local active
function player:LoadCharacterAsync()
	self.loads += 1
	if self.loads == 1 then
		error("unavailable")
	end
	active = avatar(100)
end
local function tickRespawn()
	assert(#queue == 1, "expected exactly one respawn")
	table.remove(queue, 1)()
end
setup(player, players)
assert(retries == 1 and player.loads == 2, "first join did not recover")
active.Died.fire()
player.Character = nil
tickRespawn()
assert(player.loads == 3, "normal respawn missing")
active.Died.fire()
local replacement = avatar(100)
tickRespawn()
assert(player.loads == 3, "old timer replaced the new character")
avatar(0)
tickRespawn()
assert(player.loads == 4, "missed early death")
replacement.Died.fire()
assert(#queue == 0, "stale death left a timer")
assert(player.loads == 4, "superseded avatar respawned")
active.Died.fire()
player.Parent = nil
tickRespawn()
assert(player.loads == 4 and #queue == 0, "left player reloaded")
print("PASS load retry, normal and early death, replacement and disconnect")

-- Three consecutive failures used to leave this player without an avatar forever.
local failures = 3
player.Parent, player.Character, player.loads = players, nil, 0
function player:LoadCharacterAsync()
	self.loads += 1
	if self.loads <= failures then
		error("unavailable")
	end
	active = avatar(100)
end
setup(player, players)
assert(player.loads == 3 and #queue == 1, "exhausted initial retries with no recovery")
tickRespawn()
assert(player.loads == 4 and player.Character, "outage stranded new arrival")
player.CharacterRemoving.fire(player.Character)
player.Character = nil
tickRespawn()
assert(player.loads == 5 and player.Character, "removal without death stranded player")
active.Died.fire()
player.CharacterRemoving.fire(player.Character)
player.Character = nil
tickRespawn()
assert(player.loads == 6 and #queue == 0, "death and removal scheduled duplicate loads")
failures = 12
active.Died.fire()
tickRespawn()
assert(player.loads == 9 and #queue == 1, "outage stranded respawn")
player.Parent = nil
tickRespawn()
assert(player.loads == 9 and #queue == 0, "retry continued after disconnect")
print("PASS outage recovery, removal without death, single respawn and retry cancellation")

local site, ground = rb.Vector3.new(24, 5, -10), rb.Vector3.new(24, 8, -10)
local beginCount, landCount, finish = 0, 0, nil
local accept, safe = true, true
local rescue = {}
function rescue.begin(member, char, callback)
	assert(member == player and char == member.Character, "wrong casualty")
	beginCount += 1
	finish = callback
	return accept
end
function rescue.land(member, point)
	assert(member == player and point == site, "wrong rescue destination")
	landCount += 1
	return if safe then ground else nil
end
local function remove()
	local char = player.Character
	player.CharacterRemoving.fire(char)
	char.Parent, player.Character = nil, nil
end
local function die()
	active.Health = 0
	local before = beginCount
	active.Died.fire()
	assert(beginCount == before + 1, "missing rescue")
	return finish
end
local function checkLanding()
	local char = player.Character
	assert(char.frame and char.frame.Position == ground and active.Health == 60, "missed resampled landing or health")
	assert(char.root.AssemblyLinearVelocity == rb.Vector3.zero and char.root.AssemblyAngularVelocity == rb.Vector3.zero,
		"retained launch velocity")
end
player.Parent, player.Character, player.loads, failures = players, nil, 0, 0
setup(player, players, rescue)
local complete = die()
remove()
assert(#queue == 0 and player.loads == 1, "removal bypassed pending rescue")
complete(site)
checkLanding()
complete(site)
assert(player.loads == 2 and landCount == 1 and #queue == 0, "rescue replay")
die()(nil)
assert(player.loads == 3 and not player.Character.frame and active.Health == 100 and landCount == 1, "camp fallback")
safe = false
die()(site)
assert(player.loads == 4 and not player.Character.frame and active.Health == 100 and landCount == 2, "unsafe landing")
accept, safe = false, true
local declined = die()
declined(site)
assert(player.loads == 4, "declined offer replaced timer")
tickRespawn()
assert(player.loads == 5 and not player.Character.frame, "ordinary timer missing")
accept = true
local stale = die()
active = avatar(100)
stale(site)
assert(player.loads == 5 and not player.Character.frame and #queue == 0, "old callback replaced new avatar")
failures = player.loads + 3
die()(site)
tickRespawn()
checkLanding()
assert(player.loads == 9 and #queue == 0, "outage lost recovery site")

local originalBegin = rescue.begin
function rescue.begin(member, char, callback)
	originalBegin(member, char, callback)
	remove()
	callback(site)
	return true
end
die()
checkLanding()
assert(player.loads == 10 and #queue == 0, "synchronous rescue scheduled a second spawn")
rescue.begin = originalBegin
local originalLoad = player.LoadCharacterAsync
function player:LoadCharacterAsync()
	originalLoad(self)
	active = avatar(100)
end
local previous = landCount
die()(site)
assert(not player.Character.frame and active.Health == 100 and landCount == previous, "replacement during load moved")
player.LoadCharacterAsync = originalLoad
function rescue.land()
	active = avatar(100)
	return ground
end
die()(site)
assert(not player.Character.frame and active.Health == 100, "replacement during ground check moved")
local dismissed = die()
player.Parent = nil
local count = player.loads
dismissed(site)
assert(player.loads == count and #queue == 0, "rescue continued after disconnect")
print("PASS rescue authority, placement, duplicate suppression, camp fallback, replacement, retry and disconnect")
