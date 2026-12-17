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
	-- Only the online-backup read schedules a timeout.
	task = { delay = function() end },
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
function remote:FireClient(player, message, value, _, reserved)
	-- The fourth slot is reserved. It must never carry an alternate checkpoint.
	assert(reserved == nil, "reserved checkpoint slot used")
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
assert(c.code == "STR1-8-5-2-90", "the last wave autosave is the checkpoint")
print("PASS host succession, save ownership, reconnect, rate limit, life, distance and wave gates")

-- Terminal rule: regular saves and wins work until the yard falls. After that
-- no host, old or new, can save, restore or back up, and no alternate
-- pre-loss camp exists to offer.
local fallen = false
local pitHosts = { PlayerRemoving = signal() }
local pitMail = { OnServerEvent = signal(), FireClient = remote.FireClient }
local pit, pitDesk, pitBox = round.new(), {}, actor().Character
local pitRestores, pitReads, pitWrites = 0, 0, 0
local pitArchive = {
	read = function()
		pitReads += 1
		return 1, nil
	end,
	write = function()
		pitWrites += 1
		return "saved"
	end,
}
local enlist, win, capture = install(pitHosts, pit, pitMail, prompt, pitDesk, pitBox, function()
	pitRestores += 1
end, nil, pitArchive, function()
	return if fallen then "Game over. This watch has fallen." else nil
end)
local first1, first2, first3 = actor(), actor(), actor()
enlist(first1)
enlist(first2)
pit.scrap, pit.wave = 12, 3
win()
pitDesk.use(first1)
local kept = first1.code
assert(kept == "STR1-12-3-0-100", "a win is saved while the yard stands")
pitBox.use(first1)
assert(first1.code == kept, "restore box shows the last checkpoint")
now += 1
pit.scrap = 4
pitMail.OnServerEvent.fire(first1, kept)
assert(pitRestores == 1 and pit.scrap == 12, "a regular restore works while the yard stands")
-- A wave offer is voided when the next wave starts, as before.
assert(type(capture()) == "string", "capture still returns the pre-wave code")
fallen = true
local readsBefore = pitReads
local function closed(member, what)
	assert(member.message == "Game over. This watch has fallen." and member.code == nil, what)
end
pitDesk.use(first1)
closed(first1, "save closed for the host")
pitBox.use(first1)
closed(first1, "restore box closed for the host")
now += 1
pitMail.OnServerEvent.fire(first1, kept)
assert(pitRestores == 1 and pit.scrap == 12, "pasted code refused")
closed(first1, "pasted code message")
pitMail.OnServerEvent.fire(first1, nil, 1)
assert(pitWrites == 0, "no online backup after the loss")
assert(pitReads == readsBefore, "the online slot is not read after the loss")
-- Host migration and late joins meet the same wall.
local late = actor()
enlist(late)
pitDesk.use(late)
assert(late.message == "Only the host can manage checkpoints" and late.code == nil, "late joiner")
pitHosts.PlayerRemoving.fire(first1)
pitDesk.use(first2)
closed(first2, "new host cannot save")
pitBox.use(first2)
closed(first2, "new host cannot open the restore box")
now += 1
pitMail.OnServerEvent.fire(first2, kept)
assert(pitRestores == 1 and pitWrites == 0, "new host cannot restore")
pitHosts.PlayerRemoving.fire(first2)
pitDesk.use(late)
closed(late, "a late joiner who becomes host is held too")
-- The autosave on a win is not a prompt: it neither sends nor reads anything.
local sent = late.message
win()
assert(late.message == sent and pitReads == readsBefore, "win autosave is silent")

print("PASS terminal rule: regular saves and wins, then closed codes for every host, late join and backup")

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

-- A manual save made before the first wave carries the roster and fences, and
-- a regular restore brings them back.
local first = actor()
local crew = { PlayerRemoving = signal() }
local inbox = { OnServerEvent = signal(), FireClient = remote.FireClient }
local board, box = {}, actor().Character
local base, residents = round.new(), enterprise.new()
local archive = enterprise.codec(residents, round)
local enter = install(crew, base, inbox, prompt, board, box, function() end, archive)
enter(first)
base.scrap, residents.roster = 8, 801
assert(round.build(base))
board.use(first)
local early = first.code
assert(early:match("^STR15%-") and early:match("%-801$"), "roster missing from the pre-wave save")
residents.roster, base.barricades, base.fenceMask = 0, 0, nil
now += 1
inbox.OnServerEvent.fire(first, early)
assert(base.barricades == 1 and residents.roster == 801 and first.message == "Camp restored", "manual restore failed")
print("PASS manual save before the first wave restores the STR15 roster and fences")
