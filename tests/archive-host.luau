-- Exercise both relay panels and the shared remote against a yielding, revisioned store.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local round = require("../fresh/Round")
local enterprise = require("../fresh/Enterprise")(require("../fresh/Pacts"))
local now, timeout = 0, nil
local install = require("@lune/luau").load(fs.readFile("fresh/CampCheckpoint.luau"), {
	environment = {
		task = { delay = function(seconds, callback)
			assert(seconds == 3, "mailbox timeout changed")
			timeout = callback
		end },
		script = { Parent = { Round = round } },
		require = function(module)
			return module
		end,
		os = { clock = function()
			return now
		end },
	},
})()
local function signal()
	return {
		Connect = function(self, fn)
			self.fire = fn
		end,
	}
end
local players = { PlayerRemoving = signal() }
local remote = { OnServerEvent = signal() }
function remote:FireClient(player, message, code, editable, reserved, cloud)
	assert(reserved == nil, "reserved checkpoint slot used")
	player.message, player.code, player.editable, player.cloud = message, code, editable, cloud
	player.replies += 1
end
local function prompt(target, _, _, fn)
	target.use = fn
end
local function actor(id, x)
	local char = { Health = 100, x = x }
	function char:GetPivot()
		return rb.CFrame.new(self.x, 0, 0)
	end
	function char:FindFirstChildOfClass()
		return self
	end
	return { UserId = id, Character = char, replies = 0, Parent = players }
end
local host, guest = actor(101, 0), actor(202, 0)
local save, restore = actor(0, 0).Character, actor(0, 40).Character
local camp, town = round.new(), enterprise.new()
local codec = enterprise.codec(town, round)
local archive, records = {}, {}
local reads, writes, restored = 0, 0, 0
local offline, delayRead, failWrite = false, false, false
function archive.read(id)
	reads += 1
	local slot = records[id]
	if delayRead then
		coroutine.yield("reading")
	end
	if offline then
		return nil
	end
	return if slot then slot.rev else 0, if slot then slot.code else nil
end
function archive.write(id, rev, code)
	writes += 1
	if failWrite then
		return "failed"
	end
	if (if records[id] then records[id].rev else 0) ~= rev then
		return "conflict"
	end
	records[id] = { rev = rev + 1, code = code }
	return "saved"
end
local join = install(players, camp, remote, prompt, save, restore, function()
	restored += 1
end, codec, archive)
join(host)
join(guest)
local function visit(player, box)
	now += 1
	player.Character.x = box.x
	player.cloud, player.code = nil, nil
	box.use(player)
	return player.cloud
end
local function send(player, code, token)
	now += 1
	remote.OnServerEvent.fire(player, code, token)
end
local function offer()
	local item = visit(host, save)
	assert(item and item.mode == "save" and type(item.token) == "number" and not item.code, "missing private offer")
	return item.token
end
local function status(token)
	local item = host.cloud
	assert(item and item.mode == "status" and item.token == token and type(item.text) == "string" and #item.text > 0,
		"missing write result")
	return item.text
end

visit(guest, save)
visit(guest, restore)
assert(reads == 0 and not guest.cloud and not guest.code, "guest read the archive")
assert(not visit(host, restore) and host.editable and host.code, "empty archive disabled local restore")
camp.wave, camp.scrap, town.roster = 7, 12, 801
assert(round.build(camp, 3), "custom fence")
local original = codec.save(camp)
local token = offer()
assert(host.code == original and not host.cloud.wave and writes == 0, "save wrote without consent")
send(guest, nil, token)
assert(writes == 0, "guest spent the host token")
send(host, "STR1-999-1-0-100", token)
assert(writes == 0 and restored == 0, "client supplied the backup snapshot")
camp.scrap, town.roster = 70, 0
send(host, nil, token)
local success = status(token)
assert(writes == 1 and records[101].code == original and not records[202], "wrong user or mutable snapshot")
send(host, nil, token)
assert(writes == 1, "replayed archive write")
local load = visit(host, restore)
assert(load and load.mode == "load" and load.wave == 7 and load.code == original, "load offer")
assert(camp.scrap == 70 and restored == 0, "reading applied a save")
send(host, nil, load.token)
assert(writes == 1, "load token permitted writing")
send(host, load.code)
assert(restored == 1 and codec.save(camp) == original and not guest.cloud and not guest.code, "restore or privacy")

for _, gate in { "distance", "dead", "seated", "siege" } do
	local ticket = offer()
	if gate == "distance" then
		host.Character.x = restore.x
	elseif gate == "dead" then
		host.Character.Health = 0
	elseif gate == "seated" then
		host.Character.Sit = true
	else
		camp.remaining = 1
	end
	send(host, nil, ticket)
	assert(writes == 1, gate .. " bypass")
	host.Character.Health, host.Character.Sit, camp.remaining = 100, false, 0
end
local stale = offer()
token = offer()
send(host, nil, stale)
assert(writes == 1, "superseded offer")
records[101] = { rev = 2, code = "STR1-5-8-0-100" }
send(host, nil, token)
assert(writes == 2 and status(token) ~= success and records[101].rev == 2, "overwrote newer archive")
failWrite = true
token = offer()
assert(host.cloud.wave == 8, "missing replacement warning")
send(host, nil, token)
assert(writes == 3 and status(token) ~= success and records[101].rev == 2, "failed write claimed success")
failWrite = false
for _, fault in { "offline", "invalid" } do
	offline = fault == "offline"
	records[101] = { rev = 3, code = "invalid" }
	assert(not visit(host, save) and host.code == original, fault .. " broke local save")
	assert(not visit(host, restore) and host.code == original and host.editable, fault .. " broke local restore")
end
send(host, "invalid")
assert(restored == 1 and codec.save(camp) == original, "bad archive changed camp")

records[101] = { rev = 4, code = original }
delayRead = true
local pending = coroutine.create(function()
	visit(host, restore)
end)
local ok, phase = coroutine.resume(pending)
assert(ok and phase == "reading", "expected an in-flight read")
delayRead = false
local requests = reads
timeout()
assert(not host.cloud and host.editable and host.code == original, "timeout blocked local restore")
assert(not visit(host, save) and reads == requests and host.code == original, "overlapping read")
local before = host.replies
assert(coroutine.resume(pending) and coroutine.status(pending) == "dead", "superseded read did not finish")
assert(host.replies == before and not host.cloud, "earlier read replaced the current dialog")
token = offer()
timeout()
assert(host.cloud and host.cloud.token == token, "completed read timed out")
players.PlayerRemoving.fire(host)
join(host)
assert(not visit(guest, restore) and guest.code == original, "personal archive followed the camp")
guest.Character.x = save.x
send(guest, nil, token)
host.Character.x = save.x
send(host, nil, token)
assert(writes == 3 and not records[202], "host migration retained write authority")
local nextOffer = visit(guest, save)
send(guest, nil, nextOffer.token)
assert(writes == 4 and records[202].code == original and records[101].rev == 4, "successor backup")
delayRead = true
pending = coroutine.create(function()
	visit(guest, restore)
end)
ok, phase = coroutine.resume(pending)
assert(ok and phase == "reading", "successor read did not yield")
before = guest.replies
players.PlayerRemoving.fire(guest)
assert(coroutine.resume(pending) and coroutine.status(pending) == "dead", "read did not finish")
assert(guest.replies == before and not guest.cloud, "archive leaked to former host")
print("PASS private backups, explicit snapshots, replay, write gates, conflicts, local fallback and host change during read")

-- Two independent camps connected only by the storage interface. Use the
-- shipped archive transform, mailbox, codec and economy clock throughout.
do
	local store = {}
	function store:GetAsync(key)
		return self[key]
	end
	function store:UpdateAsync(key, change)
		local nextRecord = change(self[key])
		if nextRecord then
			self[key] = nextRecord
		end
		return nextRecord
	end
	local function server()
		local party = { PlayerRemoving = signal() }
		local state, economy = round.new(), enterprise.new()
		local add = install(party, state, remote, prompt, save, restore, function() end,
			enterprise.codec(economy, round), require("../fresh/CampArchive")(store))
		add(host)
		add(guest)
		return state, economy, party
	end
	local first, beforeTrip = server()
	first.scrap, first.wave = 9, 3
	assert(round.build(first, 3), "custom west fence")
	beforeTrip.cleared, beforeTrip.goods, beforeTrip.roster = 255, 2, 801
	assert(enterprise.work(beforeTrip, first, "dispatch", 1, { 2100 }), "initial caravan")
	for _ = 1, 7 do
		enterprise.step(beforeTrip)
	end
	local eta, quote = beforeTrip.eta, beforeTrip.payout
	assert(eta > 1 and quote > 0, "missing trip")
	local ticket = offer()
	send(host, nil, ticket)
	assert(status(ticket) == success, "first server backup")
	local second, resumed, party = server()
	local slot = visit(host, restore)
	assert(slot and slot.code and second.wave == 0 and resumed.freight == 0, "read mutated camp")
	send(host, slot.code)
	assert(resumed.eta == eta and resumed.payout == quote and resumed.roster == 801, "lost freight or roster")
	assert(second.wave == 3 and round.hasFence(second, 3) and not round.hasFence(second, 1), "lost layout")
	party.PlayerRemoving.fire(host)
	assert(not visit(guest, restore) and guest.code == slot.code, "successor inherited online access or lost local save")
	for _ = 1, eta - 1 do
		assert(not enterprise.step(resumed) and resumed.caps == 0, "paid early")
	end
	assert(enterprise.step(resumed) == quote and resumed.freight == 0, "missed settlement")
	for _ = 1, eta + 1 do
		assert(not enterprise.step(resumed) and resumed.caps == quote, "repeat settlement")
	end
	print("PASS simulated server transfer, fence, roster, successor privacy and single caravan payment", eta, quote)
end
