-- Run from the project root with Lune. Exercise the server callback and timer.
local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local bible = luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
local slots = require("../fresh/Slots")(bible)
local roads = require("../fresh/Plan")(slots).roads
local Route = require("../cab/Route")
local Round = require("../fresh/Round")
local Freight = require("../fresh/TruckFreight")
local Enterprise = require("../fresh/Enterprise")
local Pacts = require("../fresh/Pacts")
local E = Enterprise(Pacts)

local function signal()
	local s = {}
	function s:Connect(callback)
		self.fire = callback
		return {
			Disconnect = function()
				self.fire = nil
			end,
		}
	end
	s.Once = s.Connect
	return s
end
local crew, attributes, boards = {}, {}, {}
local players = {
	PlayerRemoving = signal(),
	GetPlayers = function()
		return table.clone(crew)
	end,
}
local event = {
	OnServerEvent = signal(),
	Destroying = signal(),
	GetAttribute = function(_, k)
		return attributes[k]
	end,
	SetAttribute = function(_, k, v)
		attributes[k] = v
	end,
	FireClient = function() end,
	FireAllClients = function() end,
}
local services = {
	Players = players,
	ReplicatedStorage = {},
	StarterPlayer = { StarterPlayerScripts = { Cab = { Route = Route } } },
}
local function noop() end
local blockedSite
local modules = {
	BuildSites = {
		sample = function(_, i)
			return rb.CFrame.new(i, 0, 0), rb.Vector3.new(6, 8, 7)
		end,
		clear = function(_, _, i)
			return i ~= blockedSite
		end,
	},
	Caravan = noop,
	DistrictRelief = function()
		return noop
	end,
	Round = Round,
	Enterprise = Enterprise,
	Pacts = Pacts,
	FrameBay = function(_, town, state, prompt, update, event)
		assert(town.caps ~= nil and state.scrap ~= nil and prompt and update and event)
	end,
	TruckFreight = {
		zone = Freight.zone,
		stalls = function()
			return function(hub, offer, _, notice)
				boards[hub] = if offer then notice else nil
			end
		end,
		install = function()
			return noop
		end,
		near = noop,
	},
	Workforce = function()
		return noop
	end,
}
local now, timer = 0, nil
local function resume()
	local ok, delay = coroutine.resume(timer)
	assert(ok, tostring(delay))
	assert(delay == 1, "Expected one-second ledger tick")
end
local function advance(seconds)
	for _ = 1, seconds or 1 do
		now += 1
		resume()
	end
end
local env = {
	workspace = {GetServerTimeNow = function() return 12345 end},
	script = { Parent = modules },
	require = function(m)
		return assert(m, "missing mock module")
	end,
	game = {
		GetService = function(_, name)
			return assert(services[name], name)
		end,
	},
	Vector3 = rb.Vector3,
	Vector2 = rb.Vector2,
	Enum = rb.Enum,
	Instance = {
		new = function(class)
			assert(class == "RemoteEvent", "ledger type")
			return event
		end,
	},
	os = {
		clock = function()
			return now
		end,
	},
	task = {
		spawn = function(fn)
			timer = coroutine.create(fn)
			resume()
		end,
		wait = coroutine.yield,
	},
}
local Commerce = luau.load(fs.readFile("fresh/Commerce.luau"), { environment = env })()
local root = { Parent = {}, FindFirstChild = noop }
local desk = rb.CFrame.new(-41, 10, 74)
local function join()
	local h = { Health = 100 }
	local char = { Parent = root, frame = desk }
	function char:GetPivot()
		return self.frame
	end
	function char:FindFirstChildOfClass(kind)
		assert(kind == "Humanoid", "unexpected class")
		return h
	end
	local p = { Parent = players, Character = char }
	table.insert(crew, p)
	return p, h
end
local a, h = join()
local g = {
	put = function()
		return {
			GetPivot = function()
				return desk
			end,
		}
	end,
}
local state = Round.new()
state.scrap = 20
local ledger
local function prompt(_, title)
	if title == "Gate watch" then
		return {}
	end
end
ledger = Commerce(root, g, slots, state, prompt, function()
	ledger.sync()
end, roads)
assert(event.Parent == services.ReplicatedStorage and event.Name == "CampLedger", "ledger registration")
local pump = {}
local Horde, Approach = require("../fresh/Horde"), require("../fresh/Approach")
ledger.trackPump(pump, function(party, warning)
	return Horde.briefing(Approach, Round, state, party, warning)
end, g.put())
local function away(n)
	advance()
	assert(attributes.away == n, "Wrong absent crew count")
	assert(pump.ObjectText == (if n == 0 then "Defense  /  South first" else "Defense  /  " .. n .. " away"), "pump attendance")
end
away(0)
local b = join()
local avatar = b.Character
b.Character = nil
away(1)
b.Character = avatar
avatar.frame = desk + rb.Vector3.new(301, 0, 0)
h.Health = 0
away(2)
avatar.frame = desk
away(1)
h.Health = 100
away(0)

local request = event.OnServerEvent.fire
local function send(...)
	advance()
	request(...)
end
for _, bad in { "1", {}, 1.5, 0 / 0, math.huge, -2, 8 } do
	send(a, "housing", bad)
end
send(a, {})
send(a, "grant", 1)
send({ Character = a.Character }, "housing")
h.Sit = true
send(a, "housing")
h.Sit = false
h.Health = 0
send(a, "housing")
h.Health = 100
a.Character.frame = desk + rb.Vector3.new(17, 0, 0)
send(a, "housing")
assert(state.scrap == 20 and attributes.housing == 3, "Invalid desk request accepted")
a.Character.frame = desk
send(a, "housing")
request(a, "water")
assert(state.scrap == 16 and attributes.housing == 6 and attributes.water == 3, "Desk purchase or cooldown failed")

local x, z = Freight.zone(slots, 1)
local _, distance = Route.itinerary({ districts = slots, roads = roads }, { kind = "wilderness", x = x, z = z })
local price, duration = E.quote(E.new(), distance, false)
assert(attributes.auto1_1 == price and attributes.duration1 == duration and price > 0, "route quote")
send(a, "refine")
advance(attributes.shift)
assert(attributes.goods == 1 and attributes.ammoPerGood == 6, "refinery shift")
a.Character.frame = desk + rb.Vector3.new(17, 0, 0)
send(a, "munitions")
a.Character.frame = desk
assert(attributes.goods == 1 and attributes.ammo == 3, "remote conversion bypassed desk")
send(a, "dispatch", 1, attributes.freightRevision)
assert(attributes.freight == 0 and attributes.goods == 1, "Locked route dispatched")
ledger.clear("loop")
send(a, "dispatch", 1, attributes.freightRevision, 999999)
assert(attributes.payout == price and attributes.eta == duration and attributes.goods == 0, "caravan bill")
advance(math.floor(duration / 2))
assert((attributes.caravan - attributes.buyer1).Magnitude < 30, "Caravan missed buyer")
advance(attributes.eta - 1)
assert(attributes.caps == 0 and attributes.eta == 1, "early payout")
advance(2)
assert(attributes.caps == price and attributes.freight == 0 and attributes.caravan == nil, "Return settlement failed")

local balance = attributes.caps
send(a, "oreRun", 1, attributes.freightRevision)
assert(attributes.freight == 0, "dispatched without ore")
ledger.mine()
ledger.sync()
send(a, "oreRun", 1)
assert(attributes.ore > 0 and attributes.freight == 0, "unquoted ore spent")
send(a, "oreRun", 1, attributes.freightRevision)
assert(attributes.ore == 0 and attributes.cargo == 3 and attributes.payout == attributes.auto3_1, "ore quote mismatch")
advance(attributes.eta)
assert(attributes.caps == balance + attributes.auto3_1, "mine contract did not pay")
send(a, "waterRun", 1, attributes.freightRevision)
assert(attributes.freight == 0, "camp water exported")
send(a, "water")
send(a, "waterRun", 1)
assert(attributes.freight == 0, "unquoted water spent")
send(a, "waterRun", 1, attributes.freightRevision)
assert(attributes.cargo == 2 and attributes.payout == attributes.auto2_1, "drum price")
advance(attributes.eta)
state.remaining = 3
ledger.start()
local funds = attributes.caps
send(a, "support")
send(a, "support")
assert(
	attributes.caps == funds - 15 and attributes.support == 0 and attributes.onWatch == 1,
	"emergency support double spend"
)
local bot = { SetAttribute = noop }
local unit = { hp = 3, distance = 78 }
local kills = 0
local function down()
	kills += 1
end
ledger.watch({ [bot] = unit }, 1, down)
assert(unit.hp == 1 and attributes.ammo == 2, "watch and support")
assert(not attributes.WestWatchAt and not attributes.SouthWatchAt and not attributes.EastWatchAt, "unnamed lane cue")
ledger.watch({ [bot] = unit }, 1.1, down)
assert(unit.hp == 1, "watch cooldown")
ledger.watch({ [bot] = unit }, 10, down)
assert(kills == 1 and unit.hp == 0 and attributes.stops == 1, "watch resolution")
state.remaining = 0
local previousClient, previousCrew = event.FireClient, event.FireAllClients
local requirement, ballotNotice
event.FireClient = function(_, recipient, message)
	if recipient == a then
		requirement = message
	end
end
send(a, "propose", 6)
assert(attributes.ballot == 0, "premature ballot")
event.FireClient = previousClient
assert(requirement == "Reach day 3, earn 7 XP and clear the district", "wrong pact requirement")
for wave = 1, 3 do
	state.wave = wave
	ledger.won()
end
send(a, "propose", 1)
assert(attributes.ballot == 0, "Uncleared faction proposed")
event.FireAllClients = function(_, message)
	ballotNotice = message
end
send(a, "propose", 6)
event.FireAllClients = previousCrew
assert(ballotNotice:find("Desk / Allies within 60s", 1, true), "missing cross-device voting directions")
assert(attributes.ballotSeconds == 60, "missing vote timer")
send(a, "vote", 6)
assert(attributes.ballotSeconds == 59, "duplicate vote extended ballot")
assert(attributes.votes == 1 and attributes.needed == 2 and attributes.allies == 0, "Duplicate vote counted")
advance(59)
assert(attributes.ballotSeconds == 0, "expired timer")
send(b, "vote", 6)
assert(attributes.ballot == 0 and attributes.votes == 0 and attributes.allies == 0, "Expired ballot accepted")
send(a, "propose", 6)
local c = join()
local d = join()
send(b, "vote", 6)
players.PlayerRemoving.fire(a)
table.remove(crew, table.find(crew, a))
assert(attributes.ballot == 0 and attributes.votes == 0 and attributes.needed == 2, "orphaned minority ballot")
table.insert(crew, a)
send(a, "propose", 6)
avatar.frame = desk + rb.Vector3.new(500, 0, 0)
send(b, "vote", 6)
assert(attributes.votes == 2 and attributes.needed == 3 and attributes.allies == 0, "Late joins missing from majority")
send(c, "vote", 1)
assert(attributes.votes == 2, "wrong ballot accepted")
send(c, "vote", 6)
assert(attributes.allies == 6 and attributes.ballot == 0 and attributes.votes == 0, "failed majority")
state.wave, state.remaining, state.hull = 4, 2, 84
ledger.start()
ledger.sync()
assert(attributes.stops == 0 and attributes.onWatch == 0 and attributes.repair == 0, "previous watch carried over")
local raw = 25
local hit = ledger.breach(raw)
assert(attributes.watchLossAt == nil and attributes.districtOutcome == nil, "ordinary breach announced a loss")
state.hull -= hit
ledger.sync()
assert(attributes.savedHull == raw - hit and hit < raw and attributes.injured == 1, "missing protection or injury")
advance(74)
assert(attributes.recovery == 1 and attributes.injured == 1, "early recovery")
advance()
assert(attributes.recovery == 0 and attributes.injured == 0, "resident did not recover")
state.remaining = 0
local before = state.hull
ledger.won()
ledger.sync()
assert(attributes.repair == state.hull - before and attributes.repair > 0, "incorrect watch repairs")
ledger.restored()
ledger.sync()
assert(attributes.repair == 0 and attributes.savedHull == 0, "stale report after restore")
-- Restore a coalition through the shared codec, then use the actual desk.
local function coalition(order, militia)
	local t = E.new()
	for i = 1, 8 do
		E.clear(t, i)
	end
	t.allies, t.goods, t.militia = order, 2, militia
	state.wave, state.remaining = 2, 0
	local code = E.codec(t, Round).save(state)
	ledger.codec.restore(state, assert(ledger.codec.load(code)))
	ledger.restored()
	ledger.sync()
end
-- A sponsor can emerge mid-vote. Never commit earlier votes to a
-- newly expensive pact. Unrelated aid must not cancel the same ballot.
coalition(0, 1)
send(a, "propose", 2)
send(a, "sendAid", 3, attributes.freightRevision, attributes.hull)
assert(attributes.ballot == 2 and attributes.votes == 1, "unrelated aid reset ballot")
coalition(0, 1)
assert(attributes.ballot == 0 and attributes.ballotSeconds == 0, "restore kept ballot")
assert(attributes.pactImpact2 == "" and attributes.pactPairs7 == "", "unexpected losses or partners")
send(a, "propose", 2)
assert(attributes.ballot == 2, "missing pact")
send(a, "sendAid", 6, attributes.freightRevision, attributes.hull)
assert(attributes.ballot == 0 and attributes.votes == 0 and attributes.ballotSeconds == 0, "stale pact survived")
assert(attributes.pactImpact2:find("bonus -3 Caps", 1, true), "visitor loss missing")
send(a, "sendAid", 6, attributes.freightRevision, attributes.hull)
assert(attributes.pactImpact2:find("counter +1 Cap", 1, true), "counter loss missing")
assert(attributes.pactImpact2:find("Trust repairs", 1, true), "repair loss missing")
send(a, "propose", 2)
send(c, "vote", 2)
send(d, "vote", 2)
assert(attributes.allies == 2 and attributes.pactImpact2 == "" and attributes.pactImpact6 == "", "stale price")
assert(attributes.pactPairs7 == Pacts.pairs(27, 7) and attributes.pactPairs6 == "", "preview or rival")
coalition(37, 1)
assert(attributes.alliedArrivals == 3, "paired settlers missing from forecast")
coalition(425, 1)
assert(attributes.alliedArrivals == 0, "restored workforce kept prior forecast")
assert(attributes.pactPairs7 == Pacts.pairs(4257, 7) and attributes.pactPairs4 == Pacts.pairs(425, 4), "overlap")
coalition(27, 1)
assert(attributes.pactPairs7 == Pacts.pairs(27, 7) and attributes.pactPairs4 == "", "restored buyout")
assert(
	attributes.jackpot1 and not attributes.jackpot2 and attributes.safety1 == 3 and attributes.safety2 == 4,
	"wrong first jackpot or route rating"
)
assert(attributes.jackpotHub == 1 and attributes.nextJackpotHub == 2, "wrong buyer outlook")
assert(boards[1] == "New loads / +50%" and not boards[2], "missing route premium")
local promised = attributes.auto1_1
send(a, "dispatch", 1, attributes.freightRevision)
assert(attributes.payout == promised, "dispatch quote mismatch")
state.wave = 3
ledger.sync()
assert(
	attributes.jackpot2 and not attributes.jackpot1 and attributes.auto1_1 < promised and attributes.payout == promised,
	"jackpot did not rotate or repriced active caravan"
)
assert(boards[2] == "New loads / +50%" and not boards[1], "stale premium at counter")
assert(attributes.jackpotHub == 2 and attributes.nextJackpotHub == 3, "stale buyer outlook")
advance(attributes.eta)
assert(attributes.caps == promised, "caravan repriced after departure")
for _, order in { 1, 5, 15, 51 } do
	coalition(order, 1)
	send(a, "overdrive")
	assert(attributes.goods == 2, "spent outside siege")
	assert(Round.begin(state, 2))
	ledger.start()
	ledger.sync()
	avatar.frame = desk
	request(a, "overdrive")
	request(b, "overdrive")
	local paired = order == 15 or order == 51
	if not paired then
		assert(attributes.goods == 2 and attributes.charges == 0, "single faction spent fuel")
		continue
	end
	assert(attributes.goods == 1 and attributes.charges == 3 and attributes.ammo == 0, "duplicate fuel spend")
	local lane = { name = "East" }
	local front = { lane = lane, distance = 89, hp = 6, stun = 0 }
	local close = { lane = lane, distance = 124, hp = 3, stun = 0 }
	local far = { lane = lane, distance = 149, hp = 3, stun = 0 }
	local across = { lane = {}, distance = 102, hp = 3, stun = 0 }
	local pack = { [bot] = front, [{}] = close, [{}] = far, [{}] = across }
	ledger.watch({}, 1, down)
	assert(attributes.charges == 3, "empty lane consumed charge")
	local beforeKills = kills
	local impactCount = 0
	ledger.watch(pack, 3, down, function(target, dead, powered)
		assert(target == bot and not dead and powered, "watch impact mismatch")
		impactCount += 1
	end)
	assert(impactCount == 1, "duplicate watch impact")
	assert(attributes.EastWatchAt == 12345, "nonlethal powered hit missing server-time cue")
	assert(
		front.hp == 4 and front.stun == now + 2 and close.stun == front.stun and far.stun == 0 and across.stun == 0,
		"lane bounds"
	)
	close.stun = now + 12
	ledger.watch(pack, 10, down)
	assert(close.stun == now + 12 and attributes.charges == 1, "shortened existing stagger")
	ledger.watch(pack, 20, down)
	ledger.watch(pack, 30, down)
	assert(
		kills == beforeKills + 1 and attributes.stops == 1 and attributes.charges == 0 and across.hp == 3,
		"incorrect powered watch resolution"
	)
	send(a, "overdrive")
	assert(attributes.goods == 1 and attributes.charges == 0, "second batch in same siege")
	state.remaining = 0
	ledger.sync()
	assert(not attributes.fueled, "carryover")
end
coalition(15, 0)
assert(Round.begin(state, 1))
ledger.start()
send(a, "overdrive")
assert(attributes.goods == 2 and attributes.charges == 0, "no guard assigned")
print("PASS coalition desk: rate rollover, simultaneous fueling, watch charges and lane isolation")
local function overrun()
	state.hull = 1
	local lethal = ledger.breach(1)
	assert(not Round.resolve(state, true, nil, lethal) and state.wave == 0, "expected defense loss")
	ledger.sync()
	assert(attributes.watchLossAt == 12345 and attributes.active == 0, "loss did not reach returning crew")
	assert(attributes.districtOutcome == "loss", "missing district loss")
end
-- A fallen yard starts nothing. District cues are exercised across loads, so
-- each new defense begins from a restored, living camp.
local function restoredCamp()
	assert(state.hull == 0 or state.hull == 100, "unexpected hull")
	state.hull = 100
end
local function nextDefense(win)
	restoredCamp()
	assert(Round.begin(state, 1), "defense start")
	ledger.start()
	assert(attributes.watchLossAt == nil and attributes.districtOutcome == nil, "stale cue on new defense")
	if not win then
		overrun()
		return
	end
	while state.remaining > 0 do
		if Round.resolve(state, false) then
			ledger.won()
		end
	end
	ledger.sync()
end
overrun()
ledger.restored()
assert(attributes.watchLossAt == nil and attributes.districtOutcome == nil, "stale loss after restore")
nextDefense(true)
assert(attributes.districtOutcome == nil, "restored loss triggered a recovery")
nextDefense(false)
nextDefense(false)
nextDefense(true)
assert(attributes.districtOutcome == "recovery", "first win after consecutive losses")
nextDefense(true)
assert(attributes.districtOutcome == nil, "replayed recovery")
nextDefense(false)
nextDefense(true)
assert(attributes.districtOutcome == "recovery", "new loss did not rearm recovery")
ledger.restored()
assert(attributes.districtOutcome == nil, "stale recovery after restore")
print("PASS district loss, first win, consecutive losses and restore")
players.PlayerRemoving.fire(d)
assert(attributes.needed == 2, "departure threshold")
event.Destroying.fire()
assert(not players.PlayerRemoving.fire, "leaked departure handler")
print("Commerce passed: pump attendance, desk validation, caravan payment, majority vote and siege reports")
