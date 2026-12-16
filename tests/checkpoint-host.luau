local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local round = require("../fresh/Round")
local now = 0
local env = {
	script = { Parent = { Round = round } },
	require = function(module)
		return module
	end,
	os = {
		clock = function()
			return now
		end,
	},
}
local install = require("@lune/luau").load(fs.readFile("fresh/CampCheckpoint.luau"), { environment = env })()
local function signal()
	return {
		Connect = function(self, fn)
			self.fire = fn
		end,
	}
end
local players = { PlayerRemoving = signal() }
local remote = { OnServerEvent = signal() }
function remote:FireClient(player, message, value, _, backup)
	player.message, player.code, player.backup = message, value, backup
end
local function prompt(target, _, _, fn)
	target.use = fn
end
local function actor()
	local char = { Health = 100, x = 0 }
	function char:GetPivot()
		return rb.CFrame.new(self.x, 0, 0)
	end
	function char:FindFirstChildOfClass()
		return self
	end
	return { Character = char }
end
local state = round.new()
local refreshes = 0
local save, restore = {}, actor().Character
local join, saveWave, protect = install(players, state, remote, prompt, save, restore, function()
	refreshes += 1
end)
local a, b, c = actor(), actor(), actor()
join(a)
join(a)
join(b)
join(c)
state.scrap = 25
save.use(a)
state.scrap = 14
save.use(b)
assert(a.code == "STR1-25-0-0-100" and not b.code, "guest overwrote save")
local send = remote.OnServerEvent.fire
send(a, "invalid")
assert(a.message == "Invalid camp code", "invalid restore feedback")
players.PlayerRemoving.fire(a)
join(a)
restore.use(b)
assert(b.code == "STR1-25-0-0-100", "host did not inherit checkpoint")
send(b, b.code)
for _, member in { a, b, c } do
	assert(member.message == "Camp restored" and not member.code, "restore notification or private code leak")
end
send(b, "STR1-1-0-0-100")
assert(refreshes == 1 and state.scrap == 25, "host inherited throttle or double restore")
local code = "STR1-8-1-2-90"
now += 1
send(a, code)
send(c, code)
assert(refreshes == 1, "returning host or guest overwrote state")
b.Character.Health = 0
send(b, code)
now += 1
b.Character.Health = 100
b.Character.x = 20
send(b, code)
now += 1
b.Character.x = 0
state.remaining = 2
send(b, code)
save.use(b)
assert(refreshes == 1 and state.remaining == 2 and b.message == "Finish the wave first", "restore bypass")
state.remaining = 0
players.PlayerRemoving.fire(b)
send(c, code)
assert(refreshes == 2 and round.save(state) == code, "second host migration")
state.wave = 5
saveWave()
state.wave = 0
restore.use(c)
assert(c.code == "STR1-8-5-2-90", "wave autosave did not survive defeat")
print("PASS host succession, save ownership, reconnect, rate limit, life, distance and wave gates")

-- Multiple overruns and a second host must not evict the best pre-loss camp.
local retry = c.code
protect()
save.use(c)
state.wave = 1
saveWave()
state.wave = 0
protect()
save.use(c)
restore.use(c)
assert(c.backup == retry and c.code == round.save(state), "lower overrun replaced backup")
players.PlayerRemoving.fire(c)
restore.use(a)
assert(a.backup == retry, "recovery lost with host")
now += 1
send(c, retry)
assert(state.wave == 0, "old host could recover")
send(a, retry)
restore.use(a)
assert(state.wave == 5 and a.code == retry and not a.backup, "retry did not retire after recovery")
print("PASS best pre-loss checkpoint retained across repeated overruns and host succession")
