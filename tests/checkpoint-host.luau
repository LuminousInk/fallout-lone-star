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
assert(b.message == "You now manage camp saves. Your online slot is separate." and not b.code and not c.message,
	"successor notice missing, misdirected or carrying a private code")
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

-- An autosave with different workers must supersede the original host's
-- manual checkpoint, even if the three assignment counts never changed.
local enterprise = require("../fresh/Enterprise")(require("../fresh/Pacts"))
local town, camp = enterprise.new(), round.new()
local codec = enterprise.codec(town, round)
local host, successor, guest = actor(), actor(), actor()
local party = { PlayerRemoving = signal() }
local channel = { OnServerEvent = signal(), FireClient = remote.FireClient }
local desk, mailbox = {}, actor().Character
local restored = 0
local register, autosave = install(party, camp, channel, prompt, desk, mailbox, function()
	restored += 1
end, codec)
register(host)
register(successor)
register(guest)
desk.use(host)
local original = host.code
camp.wave, town.roster = 2, 801
autosave()
local latest = codec.save(camp)
assert(latest:match("^STR15%-") and latest:match("%-801$"), "roster missing from checkpoint")
camp.wave, town.roster = 0, 0
party.PlayerRemoving.fire(host)
register(host)
mailbox.use(successor)
assert(successor.code == latest and not guest.code, "successor lost private roster checkpoint")
channel.OnServerEvent.fire(host, original)
assert(restored == 0, "rejoined host replaced the roster")
channel.OnServerEvent.fire(successor, successor.code)
assert(restored == 1 and town.roster == 801 and camp.wave == 2, "successor failed to restore roster")
party.PlayerRemoving.fire(successor)
mailbox.use(guest)
assert(guest.code == latest, "restored roster changed on second handover")
print("PASS STR15 resident order and latest autosave across two host handovers")

-- The first siege can destroy defenses and cost workers before a crew
-- has ever earned a wave autosave. Wave zero is a real checkpoint.
local first, relief = actor(), actor()
local crew = { PlayerRemoving = signal() }
local inbox = { OnServerEvent = signal(), FireClient = remote.FireClient }
local board, box = {}, actor().Character
local base, residents = round.new(), enterprise.new()
local archive = enterprise.codec(residents, round)
local enter, _, defend = install(crew, base, inbox, prompt, board, box, function() end, archive)
enter(first)
enter(relief)
base.scrap, residents.roster = 8, 801
assert(round.build(base))
board.use(first)
local before = first.code
assert(round.begin(base, 4))
while base.remaining > 0 do
	round.resolve(base, true, "Bullhorn")
end
assert(base.wave == 0 and base.barricades == 0, "expected a first-wave overrun")
residents.roster = 0
defend()
board.use(first)
local after = first.code
crew.PlayerRemoving.fire(first)
box.use(relief)
assert(relief.code == after and relief.backup == before, "lost pre-siege camp at wave zero")
inbox.OnServerEvent.fire(relief, before)
box.use(relief)
assert(base.barricades == 1 and residents.roster == 801 and not relief.backup, "first siege recovery failed")
print("PASS first-wave loss, manual save, host migration and pre-siege STR15 recovery")
