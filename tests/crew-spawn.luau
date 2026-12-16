-- Drive the manual spawn callback on a controlled clock without Roblox services.
local luau = require("@lune/luau")
local fs = require("@lune/fs")
local queue = {}
local retries = 0
local players = { RespawnTime = 5 }
local env = {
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
	local humanoid = { Health = health, Died = {} }
	function humanoid.Died:Once(fn)
		self.fire = fn
	end
	local char = {}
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
