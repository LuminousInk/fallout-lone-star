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
function remote:FireClient(player, message, value)
	player.message, player.code = message, value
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
local join, saveWave = install(players, state, remote, prompt, save, restore, function()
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
