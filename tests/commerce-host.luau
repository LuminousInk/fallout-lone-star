-- Run with Lune from the project root. Only the scene, players and clock are staged.
local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local bible = luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
local slots = require("../fresh/Slots")(bible)
local roads = require("../fresh/Plan")(slots).roads
local Round = require("../fresh/Round")
local function noop() end
local function signal()
	local listeners = {}
	local function connect(_, callback)
		table.insert(listeners, callback)
		return { Disconnect = noop }
	end
	return {
		Connect = connect,
		Once = connect,
		fire = function(...)
			for _, callback in listeners do
				callback(...)
			end
		end,
	}
end
local crew, attrs = {}, {}
local players = {
	PlayerRemoving = signal(),
	GetPlayers = function()
		return table.clone(crew)
	end,
}
local services = {
	Players = players,
	ReplicatedStorage = {},
	StarterPlayer = { StarterPlayerScripts = { Cab = { Route = require("../cab/Route") } } },
}
local event = {
	OnServerEvent = signal(),
	Destroying = signal(),
	FireClient = noop,
	FireAllClients = noop,
	GetAttribute = function(_, key)
		return attrs[key]
	end,
	SetAttribute = function(_, key, value)
		attrs[key] = value
	end,
}
local checkpoint = {
	OnServerEvent = signal(),
	FireClient = function(_, p, message, code, _, reserved)
		-- The fourth slot is reserved; no alternate checkpoint is ever offered.
		assert(reserved == nil, "reserved checkpoint slot used")
		p.message, p.code = message, code
	end,
}
local now, timer = 0, nil
local function tick()
	local ok, delay = coroutine.resume(timer)
	assert(ok, tostring(delay))
	assert(delay == 1, "expected one-second tick")
end
local function advance(seconds)
	for _ = 1, seconds do
		now += 1
		tick()
	end
end
local function visual()
	return noop
end
local truckPoint, truckDriver, secondsLeft = rb.Vector3.new(26, 7, 12), "Ana", nil
local bed, destination, product
local buyLocal, stalls = nil, {}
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
	Round = Round,
	Enterprise = require("../fresh/Enterprise"),
	Pacts = require("../fresh/Pacts"),
	Workforce = visual,
	DistrictRelief = function()
		return function(player, index)
			return player.post ~= nil and player.post == index
		end
	end,
	Caravan = visual,
	FrameBay = function(_, town, state, prompt, update, event)
		assert(town.caps ~= nil and state.scrap ~= nil and prompt and update and event)
	end,
	TruckFreight = {
		zone = require("../fresh/TruckFreight").zone,
		stalls = function(_, _, _, _, buy)
			buyLocal = buy
			return function(hub, offer, remaining)
				stalls[hub] = if offer then { price = offer.price, left = remaining } else nil
			end
		end,
		install = function()
			return function(car, hub, _, kind)
				bed, destination, product = car, hub, kind
			end
		end,
		locate = function(_, _, truck)
			assert(truck == bed and truck > 0, "tracking wrong pickup")
			return truckPoint, truckDriver, secondsLeft, if truckDriver then "occupied" else nil
		end,
		near = function(p)
			return p.car, p.zone
		end,
	},
}
local env = {
	workspace = { GetServerTimeNow = function() return now end },
	Enum = rb.Enum,
	Vector2 = rb.Vector2,
	script = { Parent = modules },
	require = function(m)
		return assert(m, "missing module")
	end,
	game = {
		GetService = function(_, name)
			return assert(services[name], name)
		end,
	},
	Instance = {
		new = function()
			return event
		end,
	},
	Vector3 = rb.Vector3,
	os = {
		clock = function()
			return now
		end,
	},
	task = {
		spawn = function(fn)
			timer = coroutine.create(fn)
			tick()
		end,
		wait = coroutine.yield,
	},
}
local function stage(name)
	return luau.load(fs.readFile("fresh/" .. name .. ".luau"), { environment = env })()
end
local state = Round.new()
local root = { Parent = {}, FindFirstChild = noop }
local function station(_, _, x, z)
	return {
		GetPivot = function()
			return rb.CFrame.new(x or -41, 10, z or 74)
		end,
	}
end
local ledger
local function update()
	ledger.sync()
end
local garage, garageKey
local workstations = {}
local transferResets = 0
local buyerModel, buyerKey, sponsor, patchHands
local returnWalks, patientModel, recoveryKey = 0, nil, nil
local locker
modules.Workforce = function(_, _, _, layout, registerStation)
	for i, name in { "Sorting", "Processing", "Packing" } do
		local model = station(nil, nil, -38, 90 - i * 3)
		registerStation(model, name)
		workstations[name] = model
	end
	return function(town, _, _, _, visitor, returning, _, hands)
		patchHands = hands
		if returning then
			returnWalks += 1
		end
		patientModel = if town.injured > 0 then patientModel or {} else nil
		if sponsor ~= visitor then
			sponsor = visitor
			buyerModel = if visitor then { Parent = root } else nil
		end
		local site
		for i = 11, 13 do
			if bit32.btest(layout(town), 2 ^ (i - 1)) then
				site = i
			end
		end
		if (locker and locker.site) ~= site then
			if locker then
				locker.Parent = nil
			end
			locker = nil
			if site then
				local x, z = table.unpack(require("../fresh/BuildSites")[site])
				locker = station(nil, nil, x, z)
				locker.Parent, locker.site, locker.keys = root, site, {}
			end
		end
		return patientModel, buyerModel, locker
	end, function()
		transferResets += 1
	end
end
local console = station(nil, nil, -13, 71)
local function shop(target, title, action, callback, radius)
	if title == "Gate watch" then
		assert(target == console and radius == 6, "missing watch post")
		console.use = callback
		return {}
	end
	if title == "Camp ledger" then
		return { Parent = target, ActionText = action }
	end
	if title == "Reserve locker" then
		assert(target == locker and radius == 7, "wrong locker or reach")
		local key = { use = callback, Enabled = true, ActionText = action }
		table.insert(locker.keys, key)
		return key
	end
	if action == "View freight order" then
		assert(target == buyerModel and radius == 5, "wrong buyer or reach")
		buyerKey = { use = callback }
		return buyerKey
	end
	if title == "Recovery" then
		assert(target == patientModel, "wrong patient")
		recoveryKey = { use = callback }
		return recoveryKey
	end
	if workstations[title] then
		assert(target == workstations[title], "wrong station")
		target.use, target.key = callback, {}
		return target.key
	end
	if title == "Maintenance garage" then
		garage, garageKey = target, {}
		garage.use = callback
		return garageKey
	end
end
ledger = stage("Commerce")(root, { put = station }, slots, state, shop, update, roads)
local save, restore = {}, station()
local function prompt(target, _, _, callback)
	target.use = callback
end
local register, saveWave = stage("CampCheckpoint")(
	players,
	state,
	checkpoint,
	prompt,
	save,
	restore,
	function()
		ledger.restored()
		update()
	end,
	ledger.codec
)
local function join()
	local char = station()
	char.Parent = root
	char.FindFirstChildOfClass = function()
		return { Health = 100 }
	end
	local p = { Parent = players, Character = char, car = 2, zone = 0 }
	table.insert(crew, p)
	register(p)
	return p
end
local function leave(p)
	players.PlayerRemoving.fire(p)
	table.remove(crew, table.find(crew, p))
	p.Parent = nil
end
local loadCode = checkpoint.OnServerEvent.fire
local request = event.OnServerEvent.fire
local host = join()
local pump, surveys = {}, 0
do
	local Horde = require("../fresh/Horde")
	local Approach = require("../fresh/Approach")
	ledger.trackPump(pump, function(party, warning)
		surveys += 1
		return Horde.briefing(Approach, Round, state, party, warning)
	end, console)
	local priorClient, opened = event.FireClient, false
	event.FireClient = function(_, player, _, open, page, focus)
		opened = player == host and open and page == 1 and focus == "watch"
	end
	console.use(host)
	event.FireClient = priorClient
	assert(opened, "gate watch opened wrong page")
	assert(pump.ActionText == "Start wave 1  /  3 incoming" and attrs.nextAttackers == 3, "solo threat")
	assert(attrs.siegeBrief:find("South ×1  /  Scrapper", 1, true) == 1, "opening report out of order")
	assert(pump.ObjectText == "Defense  /  South first", "opening bearing missing")
	local extra = join()
	advance(1)
	assert(attrs.nextAttackers == 4 and surveys == 2, "late join ignored")
	leave(extra)
	advance(2)
	assert(attrs.nextAttackers == 3 and surveys == 3, "departed player or redundant forecast")
end
assert(not ledger.tradeGuide(), "first defense displaced")
local function checkSalvageHint()
	local before = state.scrap
	state.scrap = 1
	local _, short = ledger.tradeGuide()
	state.scrap = 2
	local _, enough = ledger.tradeGuide()
	state.scrap = before
	assert(short and enough == false, "opening shift cost ignored")
end
checkSalvageHint()
local legacy = "STR1-25-2-1-90"
loadCode(host, legacy)
assert(attrs.siegeBrief:match("^West ") and pump.ObjectText == "Defense  /  West first", "stale bearing on restore")
assert(attrs.nextWave == 3 and attrs.siegeBrief:match("South [^\n]+cover %+1"), "restored gate not scouted")
save.use(host)
assert(host.code == legacy and Round.save(state) == legacy, "legacy camp did not round-trip")
assert(ledger.tradeGuide().ActionText == "Work, trade and allies", "no first shipment after wave two")

checkSalvageHint()
local diner, ranch = { Parent = root }, { Parent = root }
local primary = { Parent = root, ActionText = "Counter fittings / 4 scrap" }
ledger.bindFind("brazos_diner", primary, diner)
ledger.bindFind("palo_pinto_ranch", { Parent = root, ActionText = "Fence wire" }, ranch)
assert(diner.ActionText == "No settlers recovering" and attrs.find_brazos_diner == "4 scrap / " .. diner.ActionText, "idle care quote")
assert(ranch.ActionText == "Build a reserve locker first", "ranch without locker")
assert(attrs.find_copper_adit == "4 scrap or 1 ore" and attrs.find_phantom_diversion == "4 scrap or 6 ammo", "missing alternate quote")
local function verify(code)
	assert(code:match("^STR2%-") and #code > 40 and code == ledger.codec.save(state), "incomplete checkpoint")
	local saved = assert(ledger.codec.load(code), "invalid snapshot")
	assert(Round.save(saved) == Round.save(state), "incorrect round restore")
	for key, value in saved.town do
		if key == "roster" then
			assert(value == 0 and attrs.roster == nil, "STR2 roster leaked to client")
		else
			assert(attrs[key] == value, key .. " diverged from checkpoint")
		end
	end
end
ledger.clear("loop")
for _, truck in { false, true } do
	ledger.mine()
	ledger.sync()
	advance(1)
	if truck then
		request(host, "oreLoad", 1)
		assert(attrs.freight == 0 and attrs.ore == 1, "unquoted pickup spent ore")
		advance(1)
	end
	request(host, if truck then "oreLoad" else "oreRun", 1, attrs.freightRevision)
	advance(3)
	assert(attrs.freight == 1 and attrs.cargo == 3 and attrs.ore == 0, "ore contract not loaded")
	local price, balance = attrs.payout, attrs.caps
	assert(price > 0, "no offer")
	save.use(host)
	local manual = host.code
	verify(manual)

	Round.begin(state, 1)
	ledger.start()
	while state.remaining > 0 do
		Round.resolve(state, false)
	end
	ledger.won()
	update()
	saveWave()
	restore.use(host)
	local auto = host.code
	assert(auto ~= manual, "automatic save did not advance")
	verify(auto)
	local eta, position = attrs.eta, attrs.caravan
	Round.begin(state, 1)
	ledger.start()
	Round.resolve(state, true, nil, state.hull)
	assert(state.wave == 0 and state.hull == 0, "loss not simulated")
	-- The fallen yard keeps no hull. The ledger's job here is freight and host
	-- continuity, so continue as a fresh server that loaded a living camp.
	state.hull = 100
	save.use(host)
	local reset = host.code
	local nextHost = join()
	leave(host)
	restore.use(nextHost)
	assert(nextHost.code == reset, "next host sees the latest checkpoint")
	loadCode(host, manual)
	assert(state.wave == 0, "former host restored a checkpoint")
	host = nextHost
	verify(reset)
	local priorManifest
	local function settle()
		if truck then
			assert(bed == 2 and destination == 1 and product == 3 and attrs.truck == 2 and attrs.eta == 0, "truck reset on restore")
			host.zone = 1
			local manifest = attrs.manifestRevision
			assert(attrs.loadedPoint == truckPoint and manifest ~= priorManifest, "stale tracking after restore")
			request(host, "sell", nil, priorManifest)
			advance(1)
			assert(attrs.truck == 2 and attrs.caps == balance, "stale or unquoted sale")
			truckDriver, secondsLeft = nil, 57
			advance(1)
			assert(not attrs.loadedDriver and attrs.recallSeconds == 57, "driver departure")
			truckPoint, truckDriver, secondsLeft = rb.Vector3.new(405, 3, -270), "Bea", nil
			advance(1)
			assert(attrs.recallState == "occupied" and attrs.loadedPoint == truckPoint and attrs.loadedDriver == "Bea" and not attrs.recallSeconds, "driver handoff")
			assert(attrs.manifestRevision == manifest, "moving vehicle invalidated the load")
			request(host, "sell", nil, manifest)
			advance(1)
			request(host, "sell", nil, manifest)
			assert(not attrs.recallState and not attrs.loadedPoint and not attrs.loadedDriver and not attrs.recallSeconds, "truck marker after sale")
			priorManifest = manifest
			assert(bed == 0 and destination == 0, "cargo left after payment")
		else
			assert(eta > 1 and position and attrs.caravan == position and attrs.eta == eta, "caravan not resumed")
			local before = event.FireAllClients
			local unloaded = 0
			event.FireAllClients = function(_, text)
				if text:find("Caravan unloaded", 1, true) then
					unloaded += 1
					assert(attrs.eta == math.floor(attrs.trip / 2) and attrs.payout == price, "wrong handoff tick")
				end
			end
			advance(eta - 1)
			event.FireAllClients = before
			assert(unloaded == 1, "missing or repeated handoff")
			assert(attrs.caps == balance, "paid before return")
			advance(2)
			assert(attrs.caravan == nil, "marker left after return")
		end
		assert(attrs.caps == balance + price and attrs.freight == 0 and attrs.payout == 0, "incorrect settlement")
	end
	settle()
	for _, code in { manual, auto } do
		advance(1)
		loadCode(host, code)
		verify(code)
		assert(attrs.caps == balance, "load retained later payment")
		settle()
	end
	restore.use(host)
	assert(host.code == auto, "restore box shows the latest valid checkpoint")
end
advance(1)
loadCode(host, legacy)
assert(
	Round.save(state) == legacy and attrs.caps == 0 and attrs.freight == 0 and attrs.market == 1,
	"legacy reset or local clearance lost"
)
print("PASS host transfer after loss, manual and automatic freight recovery, single payments and legacy camp")

-- A code imported from another server can arrive before its district has
-- assembled. This server has Last Exit open already, independent of that code.
local e = require("../fresh/Enterprise")(require("../fresh/Pacts"))
local foreign = e.new()
local source = e.codec(foreign, Round)
local original = Round.new()
original.scrap = 94
e.beginJob(foreign, 5)
e.beginJob(foreign, 4)
e.clear(foreign, 3)
local pending = source.save(original)
local governor, mission, outlet
ledger.bindJob("perdido", function(value)
	governor = value
end)
advance(1)
loadCode(host, pending)
assert(governor == 2 and attrs.Resume_wattz and not attrs.Resume_perdido, "wrong handoff before streaming")
ledger.bindJob("mission", function(value)
	mission = value
end)
ledger.bindJob("wattz", function(value)
	outlet = value
end)
assert(mission == 3 and outlet == 2 and attrs.market == 1 and state.scrap == 94, "late job applied or paid incorrectly")
restore.use(host)
assert(host.code == ledger.codec.save(state) and host.code ~= pending, "pre-reconciliation snapshot returned")
assert(ledger.clear("perdido") and not ledger.clear("perdido"), "replayed governor")
assert(not ledger.clear("loop"), "spent market paid again")
ledger.beginJob("phantom")
ledger.sync()
save.use(host)
local before = host.code
assert(before:match("^STR3%-") and attrs.Resume_phantom, "new progress not recorded")
local follower = join()
leave(host)
advance(1)
loadCode(follower, legacy)
assert(governor == 3 and mission == 3 and outlet == 2 and attrs.Resume_phantom, "legacy regressed world")
advance(1)
loadCode(follower, before)
restore.use(follower)
assert(follower.code == before and attrs.Resume_wattz and not attrs.Resume_perdido, "migration changed outstanding job")
assert(ledger.clear("wattz") and ledger.clear("phantom"), "pending jobs not completable")
ledger.sync()
assert(not attrs.Resume_phantom and not attrs.Resume_wattz and attrs.activeJobs == 0, "stale GPS")
assert(ledger.codec.save(state):match("^STR2%-"), "jobs still pending")
print("PASS imported jobs before and after streaming, host migration, stale rewards and reconciled checkpoints")

-- Replay the same checkpoint with competing desk requests in opposite order.
-- Restoring rewinds both inventory and payment, never just the good.
local partner = join()
advance(1)
loadCode(follower, legacy)
assert(
	bit32.btest(attrs.market, 1) and attrs.goods == 0 and attrs.ammo == 0 and attrs.caps == 0,
	"unexpected starting inventory"
)
request(follower, "refine")
assert(attrs.shift > 0, "workshop failed to start")
advance(attrs.shift)
assert(attrs.goods == 1 and attrs.ammo == 3 and state.scrap == 23, "expected one finished good")
save.use(follower)
local stock = follower.code
verify(stock)

local function reload(code)
	follower.message, partner.message = nil, nil
	advance(1)
	loadCode(follower, code)
	assert(follower.message == "Camp restored" and partner.message == "Camp restored", "crew missed reload")
	verify(code)
end

do
	local beforeRestore = attrs.freightRevision
	assert(type(beforeRestore) == "number", "initial freight quote missing")
	reload(stock)
	assert(attrs.freightRevision ~= beforeRestore, "restore kept an old quote for identical stock")
	request(follower, "dispatch", 1)
	request(partner, "load", 1)
	assert(attrs.goods == 1 and attrs.freight == 0, "unquoted goods spent")
	advance(1)
	request(partner, "dispatch", 1, beforeRestore)
	request(follower, "load", 1, beforeRestore)
	assert(attrs.goods == 1 and attrs.freight == 0, "pre-restore quote spent new camp stock")
	advance(1)
	request(partner, "water")
	local scrap = state.scrap
	assert(attrs.water > attrs.population and scrap > 0, "missing surplus water")
	request(follower, "waterLoad", 1)
	assert(attrs.freight == 0 and state.scrap == scrap, "unquoted water pickup spent scrap")
	advance(1)
	request(follower, "waterLoad", 1, attrs.freightRevision)
	assert(attrs.cargo == 2 and state.scrap == scrap - 1, "fresh water pickup rejected")
end
reload(stock)
do
	local deskPivot = partner.Character.GetPivot
	partner.Character.GetPivot = station(nil, nil, 740, 920).GetPivot
	partner.post = 2
	request(partner, "sendAid", 6, attrs.freightRevision, attrs.hull)
	assert(attrs.goods == 1 and attrs.trust6 == 1, "wrong district accepted relief")
	partner.post = 6
	advance(1)
	request(partner, "munitions")
	assert(attrs.goods == 1 and attrs.ammo == 3, "field post unlocked workshop")
	advance(1)
	request(partner, "sendAid", 6, attrs.freightRevision, attrs.hull)
	assert(attrs.goods == 0 and attrs.trust6 == 2, "field contribution")
	partner.post = nil
	advance(1)
	request(partner, "callAid", 6, attrs.freightRevision, attrs.hull)
	assert(attrs.trust6 == 2 and state.hull == 90, "repair from stale post")
	partner.post = 6
	advance(1)
	request(partner, "callAid", 6, attrs.freightRevision, 80)
	assert(attrs.trust6 == 2 and state.hull == 90, "stale hull spent trust")
	advance(1)
	request(partner, "callAid", 6, attrs.freightRevision - 1, 90)
	assert(attrs.trust6 == 2 and state.hull == 90, "stale standing spent trust")
	advance(1)
	request(partner, "callAid", 6, attrs.freightRevision, attrs.hull)
	request(follower, "callAid", 6, attrs.freightRevision, attrs.hull)
	assert(attrs.trust6 == 0 and state.hull == 100, "field repair or shared balance")
	partner.post, partner.Character.GetPivot = nil, deskPivot
	reload(stock)
	print("PASS local relief, district mismatch, camp permissions, stale post and concurrent request")
end
local regular, truckPrice = attrs.auto1_1, attrs.manual1_1
request(partner, "sendAid", 6, attrs.freightRevision, attrs.hull)
assert(
	attrs.visitor == 6 and attrs.orderHub == 1 and attrs.orderCargo == 1 and attrs.orderPremium == 3,
	"buyer missing"
)
assert(attrs.auto1_1 == regular + 3 and attrs.manual1_1 == truckPrice + 3, "stale buyer quotes")
assert(attrs.nextVisitor == 6 and attrs.nextOrderHub == 1 and attrs.nextOrderCargo == 1 and attrs.nextOrderPremium == 3,
	"only eligible buyer not forecast")
local firstOrder, previousFire, orderOpens = buyerKey, event.FireClient, 0
event.FireClient = function(_, player, _, visible, page, orderSponsor)
	if visible then
		assert(player == follower and page == 2 and orderSponsor == 6, "buyer missed freight page")
		orderOpens += 1
	end
end
assert(firstOrder.ActionText == "View Goods / +3 caps", "buyer missing premium")
firstOrder.use(follower)
assert(orderOpens == 1 and attrs.freight == 0 and attrs.goods == 0, "buyer booked shipment or failed to open")
local previousPivot = follower.Character.GetPivot
follower.Character.GetPivot = station(nil, nil, -58, 74).GetPivot
firstOrder.use(follower)
follower.Character.GetPivot = previousPivot
assert(orderOpens == 1, "buyer accepted remote request")
request(follower, "dispatch", 1, attrs.freightRevision)
assert(attrs.goods == 0 and attrs.trust6 == 2 and attrs.freight == 0, "aid and shipment spent the same good")
save.use(follower)
local trusted = follower.code
assert(trusted:match("^STR4%-"), "missing standing")
advance(1)
request(follower, "callAid", 6, attrs.freightRevision, attrs.hull)
request(partner, "callAid", 6, attrs.freightRevision, attrs.hull)
assert(state.hull == 100 and attrs.trust6 == 0, "duplicated immediate repairs")
assert(not attrs.nextVisitor and not attrs.nextOrderHub and not attrs.nextOrderCargo and not attrs.nextOrderPremium, "stale order forecast")
assert(not attrs.visitor and not attrs.orderPremium and attrs.auto1_1 == regular, "departed order still quoted")
advance(1)
loadCode(follower, trusted)
assert(attrs.trust6 == 2 and state.hull == 90 and attrs.goods == 0, "repair rolled back without standing")
assert(attrs.visitor == 6 and attrs.manual1_1 == truckPrice + 3, "restored trust missing visitor")
firstOrder.use(follower)
assert(orderOpens == 1 and firstOrder ~= buyerKey, "stale buyer opened restored order")
buyerKey.use(follower)
assert(orderOpens == 2, "restored buyer failed to open")
event.FireClient = previousFire
print("PASS visiting buyer freight access, range, stale prompt and restored order")
reload(stock)
assert(attrs.trust6 == 1, "legacy crew inherited another save's standing")
request(partner, "munitions")
request(follower, "dispatch", 1, attrs.freightRevision)
assert(attrs.ammo == 9 and attrs.goods == 0 and attrs.freight == 0 and attrs.caps == 0, "converted good exported")
save.use(follower)
local converted = follower.code
reload(converted)
request(follower, "munitions")
request(partner, "dispatch", 1, attrs.freightRevision)
verify(converted)

reload(stock)
do
	local char = follower.Character
	local previous, car, zone = char.FindFirstChildOfClass, follower.car, follower.zone
	follower.car, follower.zone = nil, nil
	char.FindFirstChildOfClass = function()
		return { Health = 100, Sit = true, SeatPart = {} }
	end
	advance(1)
	request(follower, "dispatch", 1, attrs.freightRevision)
	assert(attrs.goods == 1 and attrs.freight == 0, "unverified driver dispatched")
	follower.car, follower.zone = 1, 2
	advance(1)
	request(follower, "dispatch", 1, attrs.freightRevision)
	assert(attrs.goods == 1 and attrs.freight == 0, "remote pickup dispatched")
	follower.zone = 0
	advance(1)
	request(follower, "dispatch", 1, attrs.freightRevision - 1)
	assert(attrs.goods == 1 and attrs.freight == 0, "parked driver used stale quote")
	advance(1)
	request(follower, "dispatch", 1, attrs.freightRevision)
	assert(attrs.truck == 0 and attrs.eta > 0, "parked escort did not send caravan")
	char.FindFirstChildOfClass = previous
	follower.car, follower.zone = car, zone
end
request(partner, "munitions")
local price = attrs.payout
assert(attrs.ammo == 3 and attrs.goods == 0 and attrs.eta > 0 and price > 0, "dispatched good converted")
save.use(follower)
local dispatched = follower.code
reload(dispatched)
request(partner, "munitions")
request(follower, "dispatch", 1, attrs.freightRevision)
advance(attrs.eta + 1)
assert(attrs.caps == price and attrs.goods == 0 and attrs.ammo == 3 and attrs.freight == 0, "incorrect settlement")
save.use(follower)
local settled = follower.code
reload(settled)
request(follower, "dispatch", 1, attrs.freightRevision)
request(partner, "munitions")
advance(2)
verify(settled)
print("PASS one finished good across two players, both action orders, restored stock, shipment and settlement")

-- The first pass pays the team once even with two escorts. The second
-- point lies on a different part of the same route, on the return leg.
do
	reload(dispatched)
	local function move(player, target, dx)
		player.Character.GetPivot = station(nil, nil, target.X + dx, target.Z).GetPivot
	end
	local initialPivot, second = follower.Character.GetPivot, partner.Character.GetPivot
	local farPoint = attrs.escortPoint
	assert(attrs.escortReward == 2 and attrs.escortLeg == 1, "missing normal escort quote")
	assert(farPoint and attrs.escortSeconds > 1 and attrs.eta - attrs.escortSeconds < attrs.trip / 2, "first return deadline")
	advance(attrs.escortSeconds - 1)
	move(follower, farPoint, 100)
	move(partner, farPoint, -20)
	assert(attrs.caps == 0 and attrs.escortSeconds == 1, "paid before crossing")
	advance(1)
	local back = attrs.escortPoint
	assert(attrs.caravan == farPoint and attrs.caps == 2 and attrs.payout == price, "escort changed contract")
	assert(attrs.escortLeg == 2 and back and (back - farPoint).Magnitude > 200 and attrs.eta - attrs.escortSeconds < attrs.trip / 2, "inbound deadline")
	follower.Character.GetPivot, partner.Character.GetPivot = initialPivot, second
	save.use(follower)
	local midway = follower.code
	reload(midway)
	assert(attrs.caps == 2 and attrs.escortPoint == back, "checkpoint replayed first escort")
	move(follower, back, 100)
	advance(attrs.escortSeconds)
	assert(attrs.caps == 4 and not attrs.escortPoint and not attrs.escortSeconds and not attrs.escortLeg, "return escort")
	follower.Character.GetPivot = initialPivot
	advance(attrs.eta)
	assert(attrs.caps == price + 4 and attrs.freight == 0, "lost base pay")
	reload(midway)
	move(follower, back, 101)
	move(partner, back, 0)
	local healthy = partner.Character.FindFirstChildOfClass
	partner.Character.FindFirstChildOfClass = function()
		return { Health = 0 }
	end
	advance(attrs.escortSeconds)
	assert(attrs.caps == 2 and not attrs.escortPoint, "missed or dead escort paid")
	partner.Character.FindFirstChildOfClass = healthy
	follower.Character.GetPivot, partner.Character.GetPivot = initialPivot, second
	-- A partially full wallet must not turn escort bonuses into a hidden
	-- deduction from the shipment receipt, even after a mid-trip reload.
	local town, round = e.new(), Round.new()
	local codec = e.codec(town, Round)
	codec.restore(round, assert(codec.load(stock)))
	town.caps = 999999 - price - 1
	reload(codec.save(round))
	local receipts, previous = {}, event.FireAllClients
	event.FireAllClients = function(_, message)
		table.insert(receipts, message)
	end
	request(follower, "dispatch", 1, attrs.freightRevision)
	assert(attrs.escortReward == 1 and attrs.payout == price, "partial bonus quote")
	assert(table.find(receipts, "Caravan dispatched / M for escort GPS / Room for 1 bonus Cap"), "misleading dispatch offer")
	move(follower, attrs.escortPoint, 0)
	advance(attrs.escortSeconds)
	assert(attrs.caps == 999999 - price and attrs.escortReward == 0, "escort consumed shipment capacity")
	follower.Character.GetPivot = initialPivot
	save.use(follower)
	reload(follower.code)
	assert(attrs.escortReward == 0, "restore offered unavailable bonus")
	move(follower, attrs.escortPoint, 0)
	advance(attrs.escortSeconds)
	assert(attrs.caps == 999999 - price and attrs.escortReward == nil, "second meeting exceeded capacity")
	follower.Character.GetPivot = initialPivot
	advance(attrs.eta)
	event.FireAllClients = previous
	assert(attrs.caps == 999999 and table.find(receipts, "Caravan home  /  +" .. price .. " caps"), "short base pay")
	assert(table.find(receipts, "Caravan escort / +1 Cap") and not table.find(receipts, "Caravan escort / +0 Caps"), "bonus notices")
	print("PASS escort passes, co-op cap, range, health, restore and original contract")
end

-- A pending repeat has no inventory effect until its own shift begins.
reload(stock)
local limit = attrs.shiftCost / 2
request(follower, "queue3")
request(partner, "queue4", limit)
verify(stock)
advance(1)
request(follower, "queue3", limit)
request(partner, "queue2", limit)
local period = attrs.shift
assert(attrs.shiftQueued == 2 and attrs.shiftLimit == 2 and state.scrap == 21, "overlap or upfront repeat charge")
save.use(follower)
local paidShift = follower.code
assert(attrs.shiftStage == "Sorting" and attrs.shiftHands == 1, "sorting labor")
advance(period - 6)
assert(attrs.shiftStage == "Processing", "processing stage")
advance(5)
assert(attrs.shiftStage == "Packing" and attrs.shift == 1, "packing timer")
request(partner, "workers", -1, attrs.crewRevision)
advance(3)
assert(
	attrs.shiftPause and attrs.shift == 1 and attrs.shiftQueued == 2 and attrs.goods == 1 and state.scrap == 21,
	"paused batch charged"
)
save.use(follower)
reload(follower.code)
advance(2)
assert(attrs.shiftPause and attrs.shift == 1 and attrs.shiftQueued == 0, "paused restore")
request(follower, "workers", 1, attrs.crewRevision)
advance(2)
assert(attrs.goods == 2 and not attrs.shiftPause and state.scrap == 21, "duplicate payment")
print("PASS sorting, processing, paused packing, restored labor and single payment")

-- A breach pulls the only worker. Preserve the paid batch, including its
-- exact remaining time, until the team knowingly gives up another post.
reload(paidShift)
ledger.start()
ledger.breach(8)
ledger.breach(8)
update()
assert(attrs.shiftShort == 1 and attrs.injured == 1 and attrs.workers == 0, "breach did not pause workshop")
advance(2)
assert(attrs.shift == period and state.scrap == 21, "injury drained paid time")
save.use(follower)
local pausedCode = follower.code
reload(pausedCode)
assert(attrs.shiftShort == 1 and attrs.shift == period, "failed to restore vacancy")
advance(1)
request(follower, "coverShift", 1, attrs.crewRevision)
assert(attrs.workers == 0 and attrs.shiftShort == 1, "injured treated as available")
advance(1)
request(follower, "coverShift", 3, attrs.crewRevision)
request(partner, "coverShift", 2, attrs.crewRevision)
assert(attrs.shiftShort == 0 and attrs.workers == 1 and attrs.drivers == 0 and attrs.militia == 1, "double transfer")
assert(attrs.injured == 1 and attrs.shift == period and state.scrap == 21, "transfer cleared injury or charged again")
advance(period + 1)
assert(attrs.goods == 2 and attrs.shift == 0 and state.scrap == 21, "paid batch did not settle exactly once")
print("PASS breach, paused reload, racing transfers and one paid output")

local function assist(player, name)
	local post = workstations[name]
	assert(
		post.key.KeyboardKeyCode == rb.Enum.KeyCode.G and post.key.GamepadKeyCode == rb.Enum.KeyCode.ButtonY,
		"assist controls conflict"
	)
	local previous = player.Character.GetPivot
	player.Character.GetPivot = post.GetPivot
	post.use(player)
	player.Character.GetPivot = previous
end
reload(stock)
assert(not attrs.shiftAssist and not workstations.Sorting.key.Enabled, "idle station")
request(follower, "queue2", limit)
assert(
	attrs.shiftAssist == "Sorting" and attrs.shiftAssistPoint == workstations.Sorting.GetPivot().Position,
	"sort location"
)
workstations.Sorting.use(partner)
assert(attrs.shift == period, "assisted from the desk")
assist(partner, "Packing")
assert(attrs.shift == period, "skipped processing")
assist(partner, "Sorting")
assert(attrs.shift == 6 and attrs.shiftAssist == "Processing" and workstations.Processing.key.Enabled, "manual sorting")
advance(1)
assist(follower, "Processing")
assist(partner, "Processing")
assert(attrs.shift == 2 and attrs.shiftAssist == "Packing" and workstations.Packing.key.Enabled, "simultaneous assist")
request(partner, "workers", -1, attrs.crewRevision)
local packingKey = workstations.Packing.key
assert(not attrs.shiftAssist and not attrs.shiftAssistPoint and packingKey.Enabled and packingKey.ActionText == "Cover shift", "paused station")
advance(1)
local savedFire, visits = event.FireClient, 0
event.FireClient = function(_, recipient, _, open, page, focus)
	assert(recipient == follower and open and page == 1 and focus == "cover", "wrong staffing screen")
	visits += 1
end
assist(follower, "Packing")
event.FireClient = savedFire
assert(visits == 1 and attrs.shift == 2 and attrs.goods == 1, "assist bypassed labor")
request(partner, "workers", 1, attrs.crewRevision)
advance(1)
local priorAmmo = attrs.ammo
assist(follower, "Packing")
assist(partner, "Packing")
assert(
	attrs.shift == period
		and attrs.goods == 2
		and attrs.ammo == priorAmmo + 3
		and attrs.shiftQueued == 0
		and state.scrap == 19,
	"duplicate pack or repeat"
)
advance(period)
assert(not attrs.shiftAssist and attrs.goods == 3 and state.scrap == 19, "repeat settlement")
reload(paidShift)
assist(partner, "Sorting")
advance(1)
save.use(follower)
local compressed = follower.code
reload(compressed)
assert(attrs.shift == 5 and attrs.shiftAssist == "Processing" and attrs.shiftQueued == 0, "restore replayed assist")
print("PASS hands-on line, range, paused labor, racing packers, repeat charge and resume")

reload(stock)
request(follower, "queue3", limit)
advance(period)
assert(attrs.goods == 2 and attrs.shiftQueued == 1 and state.scrap == 19, "second shift not charged exactly once")
advance(period * 3)
assert(attrs.goods == 4 and attrs.shiftQueued == 0 and state.scrap == 17 and attrs.shift == 0, "three-batch limit")

reload(stock)
request(partner, "queue2", limit)
advance(1)
request(follower, "stopQueue")
assert(attrs.shiftQueued == 0 and attrs.shift > 0 and state.scrap == 21, "canceled paid shift")
advance(period * 2)
assert(attrs.goods == 2 and state.scrap == 21, "canceled repeat still charged")
request(follower, "queue3", limit)
assert(attrs.shiftQueued == 2, "missing pending repeats")
reload(paidShift)
assert(attrs.shiftQueued == 0 and attrs.shift == period and attrs.shiftLimit == 0, "repeats survived restore")
advance(period * 2)
assert(attrs.goods == 2 and state.scrap == 21 and attrs.shift == 0, "paid batch did not resume exactly once")

advance(1)
loadCode(follower, "STR1-2-2-1-90")
request(partner, "queue2", limit)
advance(period)
assert(attrs.goods == 1 and attrs.shiftQueued == 0 and state.scrap == 0, "failed repeat did not stop")
advance(1)
loadCode(follower, legacy)
request(follower, "militia", -1, attrs.crewRevision)
request(partner, "workers", 1, attrs.crewRevision)
advance(1)
request(follower, "queue3", 1)
assert(attrs.shift == 0 and state.scrap == 25 and attrs.shiftQueued == 0, "exceeded displayed cap")
print("PASS two and three workshop batches, cancellation, restore, depletion and stale spending limit")

-- Only the fleet controls work away from the desk at the maintenance counter.
local shopTown = e.new()
shopTown.caps, shopTown.goods = 36, 2
e.clear(shopTown, 6)
local shopCode = e.codec(shopTown, Round).save(Round.new())
do
	local casualty = e.new()
	casualty.injured, casualty.recovery, casualty.medkits, casualty.workers = 1, 70, 2, 0
	local code = e.codec(casualty, Round).save(Round.new())
	advance(1)
	loadCode(follower, code)
	advance(1)
	local page, prior = nil, event.FireClient
	event.FireClient = function(_, _, _, visible, index)
		page = visible and index
	end
	assert(diner.ActionText == "30s care" and attrs.find_brazos_diner == "4 scrap or 30s care", "care quote after injury")
	local first = recoveryKey
	assert(
		first.KeyboardKeyCode == rb.Enum.KeyCode.H and first.GamepadKeyCode == rb.Enum.KeyCode.ButtonR3,
		"recovery must leave the nearby ledger's E and ButtonX free"
	)
	first.use(follower)
	assert(page == 1 and attrs.medkits == 2, "treatment prompt spent kit or missed Work")
	local pivot = follower.Character.GetPivot
	follower.Character.GetPivot = function()
		return rb.CFrame.new(1500, 0, 0)
	end
	request(follower, "recoverTo", 1, attrs.crewRevision)
	assert(attrs.injured == 1 and attrs.medkits == 2 and returnWalks == 0, "remote treatment")
	follower.Character.GetPivot = pivot
	advance(1)
	request(follower, "recoverTo", 1, attrs.crewRevision)
	request(partner, "recoverTo", 2, attrs.crewRevision)
	assert(attrs.injured == 0 and attrs.medkits == 1 and attrs.recovery == 0, "double treatment")
	assert(diner.ActionText == "No settlers recovering", "obsolete care prompt")
	assert(attrs.workers == 1 and attrs.militia == 1 and returnWalks == 1, "extra worker or walk")
	advance(1)
	local beforeRestore = transferResets
	loadCode(follower, code)
	assert(transferResets == beforeRestore + 1, "restore kept pending crew transfers")
	assert(attrs.injured == 1 and attrs.workers == 0 and returnWalks == 1, "restore replayed treatment")
	page = nil
	first.use(follower)
	assert(not page and recoveryKey ~= first, "old treatment prompt still live")
	event.FireClient = prior
	-- The second patient remains eligible, so ordinary count checks alone
	-- would let two visitors spend both kits against one displayed patient.
	casualty.injured, casualty.militia = 2, 0
	local pair = e.codec(casualty, Round).save(Round.new())
	advance(1)
	loadCode(follower, pair)
	local shown = attrs.crewRevision
	advance(1)
	assert(attrs.crewRevision == shown, "timer changed the roster")
	request(follower, "recoverTo", 1, shown)
	request(partner, "recover", nil, shown)
	assert(attrs.medkits == 1 and attrs.injured == 1 and attrs.crewRevision ~= shown, "stale treatment spent a second kit")
	advance(1)
	local beforeReload = attrs.crewRevision
	loadCode(follower, pair)
	advance(1)
	request(partner, "recover", nil, beforeReload)
	request(follower, "recover", nil)
	assert(attrs.injured == 2 and attrs.medkits == 2, "reload accepted expired or missing crew quote")
	advance(1)
	request(partner, "recover", nil, attrs.crewRevision)
	assert(attrs.injured == 1 and attrs.medkits == 1, "fresh treatment denied")
	local staffed = e.new()
	staffed.workers, staffed.militia = 2, 0
	advance(1)
	loadCode(follower, e.codec(staffed, Round).save(Round.new()))
	advance(1)
	local release = attrs.crewRevision
	request(follower, "workers", -1, release)
	request(partner, "workers", -1, release)
	assert(attrs.workers == 1, "second release removed another worker")
	advance(1)
	request(partner, "militia", 1, attrs.crewRevision)
	assert(attrs.militia == 1, "released worker not available")
	print("PASS named staffing rejects stale partner, restore and missing quotes")
	print("PASS remote treatment denied, two players competing for last patient, one debit and one walk")
end
do
	-- Two patients and two kits on the shelf make duplicate purchases observable.
	local ward = e.new()
	ward.workers, ward.militia, ward.injured, ward.recovery, ward.caps = 0, 0, 2, 70, 18
	local walks = returnWalks
	local function admit(code)
		advance(1)
		loadCode(follower, code or e.codec(ward, Round).save(Round.new()))
		advance(1)
	end
	local function checkCare(patients, caps, shelf, kits, count)
		assert(attrs.injured == patients and attrs.caps == caps, "wrong patient count or care bill")
		assert(attrs.medStock == shelf and attrs.medkits == kits, "wrong counter or camp kit balance")
		assert(returnWalks == walks + count, "missing or repeated return to post")
	end
	admit()
	local shown = attrs.crewRevision
	local desk = follower.Character.GetPivot
	follower.Character.GetPivot = station(nil, nil, -58, 74).GetPivot
	request(follower, "buyCare", 1, shown, 6)
	follower.Character.GetPivot = desk
	request(partner, "buyCare", nil, shown, 5)
	checkCare(2, 18, 2, 0, 0)
	advance(1)
	request(follower, "buyCare", 1, shown)
	request(partner, "buyCare", nil, nil, 6)
	checkCare(2, 18, 2, 0, 0)
	advance(1)
	request(follower, "buyCare", 4, shown, 6)
	checkCare(2, 18, 2, 0, 0)
	advance(1)
	local receipts, priorBroadcast = {}, event.FireAllClients
	event.FireAllClients = function(_, text)
		table.insert(receipts, text)
	end
	attrs.crewPatient = "Marisol"
	request(follower, "buyCare", 1, shown, 6)
	request(partner, "buyCare", 2, shown, 6)
	event.FireAllClients = priorBroadcast
	assert(#receipts == 1 and receipts[1]:find("Marisol / Workshop / Treated / 6 Caps spent / 12 left", 1, true), "shared receipt")
	checkCare(1, 12, 1, 0, 1)
	assert(attrs.workers == 1 and attrs.militia == 0 and attrs.crewRevision ~= shown, "wrong paid assignment")
	local careRevision = attrs.crewRevision
	save.use(follower)
	admit(follower.code)
	request(partner, "buyCare", 3, careRevision, 6)
	checkCare(1, 12, 1, 0, 1)
	assert(attrs.crewRevision ~= careRevision and attrs.workers == 1, "restore retained treatment request")
	state.remaining = 1
	update()
	advance(1)
	request(follower, "buyCare", 2, attrs.crewRevision, 6)
	checkCare(1, 12, 1, 0, 1)
	request(partner, "buyCare", nil, attrs.crewRevision, 6)
	checkCare(0, 6, 0, 0, 1)
	assert(attrs.recovery == 0 and attrs.militia == 0 and attrs.drivers == 1, "siege treatment assigned a post")
	state.remaining = 0
	update()
	ward.caps = 5
	admit()
	request(follower, "buyCare", 1, attrs.crewRevision, 6)
	checkCare(2, 5, 2, 0, 1)
	ward.caps, ward.medkits = 18, 1
	admit()
	request(follower, "buyCare", nil, attrs.crewRevision, 6)
	checkCare(2, 18, 2, 1, 1)
	ward.medkits, ward.sold = 0, bit32.replace(0, 2, 8, 2)
	admit()
	request(follower, "buyCare", 3, attrs.crewRevision, 6)
	checkCare(2, 18, 0, 0, 1)
	assert(attrs.drivers == 1 and attrs.workers == 0, "failed purchase changed the roster")
	ward.sold = 0
	admit()
	request(follower, "buyCare", 2, attrs.crewRevision, 6)
	checkCare(1, 12, 1, 0, 2)
	assert(attrs.militia == 1, "patient did not join watch")
	advance(1)
	request(partner, "buyCare", 3, attrs.crewRevision, 6)
	checkCare(0, 6, 0, 0, 3)
	assert(attrs.drivers == 2 and attrs.militia == 1, "patient did not join caravan crew")
	ward.injured, ward.recovery = 0, 0
	admit()
	request(follower, "buyCare", nil, attrs.crewRevision, 6)
	checkCare(0, 18, 2, 0, 3)
	print("PASS desk care, stale price and roster, concurrent buyers, checkpoint replay, siege and failed purchases")
end
advance(1)
loadCode(follower, shopCode)
assert(garage and garageKey.ObjectText == "Maintenance / Stock", "maintenance counter")
local open
event.FireClient = function(_, _, _, visible, page)
	open = visible and page
end
garage.use(follower)
assert(open == 2, "garage prompt did not open fleet")
local oldPivot = follower.Character.GetPivot
follower.Character.GetPivot = function()
	return rb.CFrame.new(0, 10, -350)
end
request(follower, "fitKit", 2, 0, 24)
assert(attrs.engine == 0 and attrs.caps == 36, "remote purchase")
follower.Character.GetPivot = garage.GetPivot
advance(1)
request(follower, "medkits")
assert(attrs.medkits == 0 and attrs.caps == 36, "garage granted desk authority")
local singlePrice = attrs.manual1_1
local singleQuote = attrs.freightRevision
advance(1)
request(follower, "fitKit", 2, 0, 24)
assert(attrs.find_caliche_salvage == "4 scrap or 7 camp scrap", "missing hauler quote")
assert(attrs.engine == 2 and attrs.caps == 12 and garageKey.ObjectText == "Maintenance / Hauler", "garage purchase")
assert(attrs.manual1_1 == singlePrice * 2, "cached price")
request(partner, "fitKit", 3, 0, 24)
assert(attrs.caps == 12 and attrs.engine == 2, "stale concurrent installation became a paid swap")
advance(1)
request(partner, "fitKit", 3, 2, 3)
assert(attrs.caps == 12 and attrs.engine == 2, "stale discount accepted")
advance(1)
request(partner, "fitKit", 3, 1, 6)
assert(attrs.caps == 12 and attrs.engine == 2, "stale same-price kit accepted")
advance(1)
follower.car, follower.zone = 1, 0
request(follower, "load", 1, singleQuote)
assert(attrs.goods == 2 and attrs.freight == 0, "old single-crate offer spent two goods")
advance(1)
request(follower, "load", 1, attrs.freightRevision)
assert(attrs.goods == 0 and attrs.payout == singlePrice * 2, "double pickup")
request(partner, "fitKit", 3, 2, 6)
assert(attrs.caps == 12 and attrs.engine == 2, "second player changed loaded kit")
advance(1)
request(follower, "cancel")
assert(attrs.goods == 0 and attrs.freight == 1, "unquoted unload")
advance(1)
request(follower, "cancel", nil, attrs.manifestRevision)
assert(not attrs.loadedPoint and not attrs.loadedDriver, "truck marker after cancellation")
assert(attrs.goods == 2 and attrs.freight == 0, "unload lost inventory")
advance(1)
request(follower, "fitKit", 3, 2, 6)
assert(attrs.engine == 3 and attrs.caps == 6 and attrs.manual1_1 == singlePrice, "swap and quote reset")
follower.Character.GetPivot = oldPivot
print("PASS garage location, access, shared load lock, refund and swap")

advance(1)
loadCode(follower, shopCode)
assert(stalls[1].left == 2 and attrs.goodsPrice1 == 4 and attrs.medStock == 2, "initial market")
request(partner, "buyLocal", 1)
assert(attrs.caps == 36, "regional purchase via remote")
advance(1)
request(follower, "sendAid", 6, attrs.freightRevision, attrs.hull)
assert(attrs.goodsPrice1 == 4 and attrs.goodsDiscount1 == 0, "discount before full trust")
advance(1)
request(follower, "sendAid", 6, attrs.freightRevision, attrs.hull)
assert(attrs.trust6 == 3 and attrs.goodsDiscount1 == 1 and attrs.goodsSponsor1 == "Shoulder Runners", "missing trust sponsor")
assert(stalls[1].price == 3 and attrs.goodsPrice1 == 3, "display and physical quote disagree")
advance(1)
buyLocal(partner, 1)
assert(attrs.caps == 33 and attrs.goodsLeft1 == 1, "incorrect discounted payment")
advance(1)
loadCode(follower, shopCode)
assert(attrs.goodsSponsor1 == nil and attrs.goodsPrice1 == 4 and stalls[1].price == 4, "stale sponsor after restore")
advance(1)
buyLocal(follower, 1)
buyLocal(follower, 1)
assert(attrs.goodsLeft1 == 1 and attrs.ammo == 6, "duplicate prompt")
save.use(follower)
local lastBox = follower.code
assert(lastBox:match("^STR5%-"), "missing market stock")
advance(1)
buyLocal(partner, 1)
buyLocal(follower, 1)
assert(
	stalls[1].left == 0 and attrs.goodsLeft1 == 0 and attrs.ammo == 12 and attrs.caps == 28,
	"two buyers spent last box"
)
advance(1)
loadCode(follower, lastBox)
assert(stalls[1].left == 1 and attrs.ammo == 6 and attrs.caps == 32, "checkpoint desynced counter")
advance(1)
request(partner, "medkits")
request(follower, "medkits")
assert(attrs.medStock == 0 and attrs.caps == 20 and attrs.medkits == 2, "shared medicine shelf")
advance(1)
request(partner, "medkits")
assert(attrs.caps == 20 and attrs.medkits == 2, "sold out charge")
request(follower, "dispatch", 1, attrs.freightRevision)
advance(attrs.eta)
assert(attrs.goodsLeft1 == 2 and attrs.medStock == 1 and stalls[1].left == 2, "delivery failed to restock")
print("PASS last box across two players, remote rejection, STR5 restore and delivery restock")

advance(1)
loadCode(follower, legacy)
assert(attrs.plot4 and attrs.size4 and not attrs.occupied4, "missing site survey")
blockedSite = 4
request(follower, "housing", 4)
assert(state.scrap == 25 and attrs.housing == 3, "blocked site charged")
blockedSite = nil
advance(1)
request(follower, "housing", 4)
request(partner, "housing", 4)
assert(state.scrap == 21 and attrs.housing == 6 and attrs.occupied4, "double charge on same lot")
advance(1)
request(partner, "water", 10)
assert(state.scrap == 18 and attrs.occupied10 and attrs.water == 6, "upper site index")
save.use(follower)
local built = follower.code
assert(built:match("^STR6%-"), "site checkpoint")
advance(1)
request(follower, "moveSite", 4 * 16 + 5)
request(partner, "moveSite", 4 * 16 + 3)
assert(not attrs.occupied4 and attrs.occupied5 and not attrs.occupied3 and state.scrap == 18, "racing moves")
blockedSite = 4
advance(1)
loadCode(follower, built)
assert(attrs.occupied5 and not attrs.occupied4 and follower.message:find("Clear site"), "unsafe restore")
blockedSite = nil
advance(1)
loadCode(follower, built)
assert(attrs.occupied4 and attrs.occupied10 and not attrs.occupied5 and state.scrap == 18, "layout restore")
print("PASS site survey, clearance, competing players, relocation and protected restore")

local stocked
do
	local function lockerKeys(site)
		assert(locker and locker.site == site and #locker.keys == 2, "missing or duplicate locker prompts")
		local deposit, withdraw = table.unpack(locker.keys)
		if withdraw.ActionText == "Deposit 5 scrap" then
			deposit, withdraw = withdraw, deposit
		end
		assert(deposit.KeyboardKeyCode ~= withdraw.KeyboardKeyCode, "shared locker key")
		assert(deposit.GamepadKeyCode ~= withdraw.GamepadKeyCode, "shared locker button")
		assert(deposit.Enabled and deposit.ActionText == "Deposit 5 scrap", "deposit quote")
		return deposit, withdraw
	end
	advance(1)
	request(follower, "locker", 13)
	request(partner, "locker", 11)
	assert(attrs.locker == 13 and attrs.occupied13 and not attrs.occupied11 and state.scrap == 15, "one locker per camp")
	local first = locker
	local store, take = lockerKeys(13)
	assert(not take.Enabled, "empty locker offered withdrawal")
	advance(1)
	request(follower, "deposit")
	request(partner, "deposit")
	assert(state.scrap == 5 and attrs.reserve == 10, "shared reserve")
	assert(take.Enabled and take.ActionText == "Withdraw 5 scrap", "desk deposits did not refresh locker")
	assert(ranch.ActionText == "6 reserve scrap" and attrs.find_palo_pinto_ranch == "4 scrap or 6 reserve scrap", "locker quote")
	advance(1)
	request(follower, "moveSite", 13 * 16 + 12)
	assert(attrs.locker == 12 and attrs.reserve == 10 and not attrs.occupied13 and attrs.occupied12, "locker move")
	local moved = locker
	local movedStore = lockerKeys(12)
	local char = follower.Character
	local pivot, humanoid = char.GetPivot, char.FindFirstChildOfClass
	advance(1)
	char.GetPivot = first.GetPivot
	store.use(follower)
	assert(state.scrap == 5 and attrs.reserve == 10, "old site still accepted scrap")
	char.GetPivot = pivot
	advance(1)
	save.use(follower)
	stocked = follower.code
	assert(stocked:match("^STR7%-"), "locker checkpoint version")
	advance(1)
	loadCode(follower, built)
	assert(not locker and attrs.locker == 0 and attrs.reserve == 0 and state.scrap == 18, "old checkpoint kept reserve")
	advance(1)
	loadCode(follower, stocked)
	assert(attrs.locker == 12 and attrs.reserve == 10 and state.scrap == 5, "locker restore")
	assert(locker ~= moved, "restore reused removed locker")
	local deposit, withdraw = lockerKeys(12)
	char.GetPivot = locker.GetPivot
	advance(1)
	movedStore.use(follower)
	assert(state.scrap == 5 and attrs.reserve == 10, "stale prompt worked at same restored site")
	local point = locker:GetPivot().Position
	char.GetPivot = station(nil, nil, point.X + 9.1, point.Z).GetPivot
	advance(1)
	withdraw.use(follower)
	assert(state.scrap == 5 and attrs.reserve == 10, "remote withdrawal")
	char.GetPivot = station(nil, nil, point.X + 8.9, point.Z).GetPivot
	for _, h in { { Health = 0 }, { Health = 100, Sit = true }, { Health = 100, SeatPart = {} } } do
		char.FindFirstChildOfClass = function()
			return h
		end
		advance(1)
		deposit.use(follower)
		assert(state.scrap == 5 and attrs.reserve == 10, "dead or seated deposit")
	end
	char.FindFirstChildOfClass = humanoid
	state.remaining = 1
	advance(1)
	deposit.use(follower)
	withdraw.use(follower)
	assert(state.scrap == 0 and attrs.reserve == 15 and not deposit.Enabled, "siege deposit or shared cooldown")
	advance(1)
	withdraw.use(follower)
	withdraw.use(follower)
	assert(state.scrap == 5 and attrs.reserve == 10 and deposit.Enabled, "duplicate withdrawal or stale deposit prompt")
	advance(1)
	withdraw.use(follower)
	request(partner, "moveSite", 12 * 16 + 11)
	assert(attrs.locker == 12 and attrs.reserve == 5 and state.scrap == 10, "siege reserve")
	advance(1)
	withdraw.use(follower)
	request(partner, "withdraw")
	assert(state.scrap == 15 and attrs.reserve == 0 and not withdraw.Enabled, "double withdrawal")
	local beforePartial = state.scrap
	state.scrap = 3
	update()
	assert(deposit.ActionText == "Deposit 3 scrap", "partial deposit quote")
	advance(1)
	deposit.use(follower)
	assert(state.scrap == 0 and attrs.reserve == 3 and withdraw.ActionText == "Withdraw 3 scrap", "partial reserve")
	advance(1)
	withdraw.use(follower)
	assert(state.scrap == 3 and attrs.reserve == 0, "partial withdrawal")
	state.scrap = beforePartial
	update()
	char.GetPivot = pivot
	print("PASS shared reserve, physical locker range, siege transfers, relocation and rollback")
end

state.remaining = 0
local plan
ledger.bindDressings(function(choice)
	plan = choice
end)
assert(plan == 0 and attrs.dressingPlan == 0, "unexpected clinic commitment")
advance(1)
request(partner, "dressings", 3)
request(follower, "dressings", 1)
assert(attrs.dressingVotes == 1 and attrs.dressingVote == 1 and plan == 0, "minority selected camp")
advance(1)
request(follower, "dressings", 1)
request(partner, "dressings", 2)
assert(attrs.dressingVote == 0 and attrs.dressingVotes == 1 and plan == 0, "tie settled or duplicate vote")
advance(60)
assert(attrs.dressingVotes == 0 and plan == 0, "expired ballot")
local oldPosition = partner.Character.GetPivot
partner.Character.GetPivot = garage.GetPivot
request(partner, "dressings", 1)
partner.Character.GetPivot = oldPosition
assert(attrs.dressingVotes == 0, "voted remotely")
request(follower, "dressings", 2)
advance(1)
request(partner, "dressings", 1)
advance(1)
request(follower, "dressings", 1)
assert(plan == 1 and attrs.dressingPlan == 1 and attrs.dressingVotes == 0, "switching sides")
save.use(follower)
local campCode = follower.code
assert(campCode:match("^STR8%-"), "clinic checkpoint")
advance(1)
request(partner, "dressings", 2)
assert(plan == 1 and ledger.codec.save(state) == campCode, "reversed committed plan")
advance(1)
loadCode(follower, stocked)
assert(plan == 0 and attrs.reserve == 10 and attrs.dressingPlan == 0, "prior locker save did not reset plan")
advance(1)
request(follower, "dressings", 2)
advance(1)
loadCode(follower, campCode)
assert(
	plan == 1 and attrs.dressingVotes == 0 and attrs.locker == 12 and attrs.reserve == 0,
	"restore kept vote or lost locker"
)
advance(1)
loadCode(follower, stocked)
advance(1)
request(partner, "dressings", 2)
leave(follower)
assert(attrs.dressingPlan == 2 and attrs.needed == 1 and plan == 2, "surviving majority")
ledger.bindDressings(function(choice)
	assert(choice == 2, "late clinic missed ward")
end)
print("PASS medical majority, tie, timeout, switch, desk range, restore, departure and late clinic")

ledger.bindDressings(function(value)
	plan = value
end)
local outletPlan, remaining
ledger.bindWattz(function(value, count)
	outletPlan, remaining = value, count
end)
local other = join()
local outletTown = e.new()
e.clear(outletTown, 4)
e.clear(outletTown, 3)
outletTown.goods = 5
local start = Round.new()
start.scrap = 20
local outletCode = e.codec(outletTown, Round).save(start)
advance(1)
loadCode(partner, outletCode)
assert(outletPlan == 0 and remaining == 0 and attrs.wattzVotes == 0, "initial dock")
local rate = attrs.auto1_2
local ordinaryQuote = attrs.freightRevision
advance(1)
request(partner, "wattzPlan", 2)
request(other, "dressings", 1)
assert(attrs.wattzVotes == 1 and attrs.dressingVotes == 1 and plan == 0 and outletPlan == 0, "ballot interference")
advance(1)
request(other, "wattzPlan", 2)
request(partner, "dressings", 1)
assert(
	plan == 1 and outletPlan == 2 and remaining == 3 and attrs.auto1_2 == rate + 8,
	"independent votes or stale quote"
)
assert(ordinaryQuote ~= attrs.freightRevision, "dock change kept the ordinary quote")
advance(1)
request(other, "dispatch", 2, ordinaryQuote)
assert(attrs.freight == 0 and attrs.goods == 5 and remaining == 3, "old quote consumed a priority order")
for n = 2, 0, -1 do
	advance(1)
	local offered = attrs.freightRevision
	request(other, "dispatch", 2, offered)
	assert(attrs.eta > 0 and attrs.payout == rate + 8, "priority dispatch")
	local activeQuote = attrs.freightRevision
	assert(activeQuote ~= offered, "start retained the dispatch quote")
	advance(attrs.eta)
	assert(attrs.freightRevision ~= activeQuote, "settlement retained the active quote")
	local balance = attrs.caps
	request(partner, "dispatch", 2, offered)
	assert(attrs.goods == n + 2 and attrs.freight == 0 and attrs.caps == balance, "replayed delivery spent another good")
	assert(
		remaining == n and attrs.wattzOrders == n and attrs.auto1_2 == rate + (if n > 0 then 8 else 0),
		"stale dock or price"
	)
end
advance(1)
loadCode(partner, outletCode)
assert(outletPlan == 0 and remaining == 0 and plan == 0, "dock rollback")
advance(1)
request(partner, "wattzPlan", 1)
request(other, "wattzPlan", 1)
assert(outletPlan == 1 and attrs.shiftTime == 10, "repair quote")
advance(1)
request(other, "queue2", 1)
advance(10)
assert(attrs.shift == 10 and attrs.shiftQueued == 0 and state.scrap == 16, "repaired queue")
print("PASS parallel district votes, refreshed dock orders and prices, rollback and repaired repeat")

local hangar, waiting
ledger.bindWebb(function(value, count)
	hangar, waiting = value, count
end)
local webb = e.new()
webb.caps = 17
e.clear(webb, 1)
local webbCode = e.codec(webb, Round).save(start)
advance(1)
loadCode(partner, webbCode)
assert(hangar == 0 and waiting == 0 and attrs.kitCost == 24, "early Webb discount")
advance(1)
request(partner, "webbPlan", 1)
request(other, "webbPlan", 2)
assert(attrs.webbVotes == 1 and attrs.webbVote == 0 and hangar == 0, "Webb tie")
advance(1)
request(other, "webbPlan", 1)
assert(hangar == 1 and waiting == 2 and attrs.population == 3, "rescue approval")
advance(1)
request(partner, "housing", 1)
assert(waiting == 2 and attrs.population == 3, "unwatered beds")
save.use(partner)
local rescueCode = partner.code
assert(rescueCode:match("^STR10%-"), "Webb state not saved")
advance(1)
request(other, "water", 6)
assert(waiting == 0 and attrs.population == 5, "camp admissions")
advance(1)
loadCode(partner, rescueCode)
assert(hangar == 1 and waiting == 2 and attrs.population == 3, "rescued crew rollback")
advance(1)
loadCode(partner, webbCode)
advance(1)
request(partner, "webbPlan", 2)
request(other, "webbPlan", 2)
assert(hangar == 2 and waiting == 0 and attrs.kitCost == 14, "garage plan")
advance(1)
request(other, "fitKit", 2, 0, 14)
assert(attrs.caps == 3 and attrs.engine == 2 and attrs.kitCost == 3, "discounted installation")
advance(1)
request(partner, "fitKit", 3, 2, 3)
assert(attrs.caps == 0 and attrs.engine == 3 and attrs.population == 3, "discounted swap")
print("PASS Webb crew voting, clinic-independent restore, admissions and garage receipts")

local relay
ledger.bindPhantom(function(channel)
	relay = channel
end)
local radio = e.new()
radio.militia = 0
e.clear(radio, 2)
local deadAir = e.codec(radio, Round).save(start)
advance(1)
loadCode(partner, deadAir)
local baseSafety = attrs.safety1
assert(relay == 0 and baseSafety < 4, "initial relay")
advance(1)
request(partner, "phantomPlan", 2)
request(other, "phantomPlan", 1)
assert(relay == 0 and attrs.phantomVote == 0, "split relay vote")
advance(1)
request(partner, "phantomPlan", 1)
assert(relay == 1 and attrs.safety1 == baseSafety + 1, "relay must reprice immediately")
save.use(partner)
local convoyCode = partner.code
assert(convoyCode:match("^STR11%-"), "no relay suffix")
advance(1)
loadCode(partner, deadAir)
assert(relay == 0 and attrs.safety1 == baseSafety, "relay reset")
advance(1)
request(other, "phantomPlan", 2)
request(partner, "phantomPlan", 2)
assert(attrs.siegeBrief:match("%d+s  /  cover"), "relay intelligence missing")
assert(relay == 2 and attrs.safety1 == baseSafety and ledger.start() == 8, "siege lead")
advance(1)
loadCode(partner, convoyCode)
assert(not attrs.siegeBrief:match("%d+s  /  cover"), "convoy retained scouting")
assert(relay == 1 and attrs.safety1 == baseSafety + 1 and ledger.start() == 0, "convoy restore")
print("PASS Phantom vote tie, immediate route repricing, warning lead and restore")

local allocation
ledger.bindPerdido(function(channel)
	allocation = channel
end)
local oil = e.new()
e.clear(oil, 5)
local onlineCode = e.codec(oil, Round).save(start)
advance(1)
loadCode(partner, onlineCode)
assert(allocation == 0 and attrs.shiftCost == 2, "initial refinery")
advance(1)
request(partner, "perdidoPlan", 1)
request(other, "perdidoPlan", 2)
assert(allocation == 0 and attrs.perdidoVote == 0, "split Governor vote")
advance(1)
request(other, "perdidoPlan", 1)
assert(allocation == 1 and attrs.shiftCost == 1, "refinery allocation")
advance(1)
request(partner, "queue3", 1)
assert(attrs.shiftQueued == 2 and attrs.shiftLimit == 1 and state.scrap == 19, "discounted queue")
advance(3 * attrs.shift)
assert(attrs.shiftQueued == 0 and attrs.goods == 3 and state.scrap == 17, "repeat order settlement")
save.use(partner)
local works = partner.code
assert(works:match("^STR12%-"), "Governor save version")
advance(1)
loadCode(partner, onlineCode)
local normal = ledger.breach(8)
advance(1)
request(partner, "perdidoPlan", 2)
request(other, "perdidoPlan", 2)
assert(allocation == 2 and attrs.shiftCost == 2 and ledger.breach(8) == normal - 1, "reserve benefit")
advance(1)
loadCode(partner, works)
assert(allocation == 1 and attrs.shiftCost == 1 and attrs.goods == 3, "restored works")
print("PASS Governor vote, discounted repeat orders, reserve and restored allocation")

local lane
ledger.bindLoop(function(value)
	lane = value
end)
local fleet = {}
for _, index in { 1, 5 } do
	local function vehicle(name)
		return { Name = name, SetAttribute = function(self, key, value)
			self[key] = value
		end }
	end
	local cars = { vehicle("Pickup"), vehicle("Buggy"), vehicle("Wreck") }
	fleet[slots[index].key] = { GetChildren = function()
		return cars
	end }
end
root.FindFirstChild = function(_, name)
	return fleet[name]
end
local marketTown = e.new()
e.clear(marketTown, 6)
local marketCode = e.codec(marketTown, Round).save(start)
advance(1)
loadCode(partner, marketCode)
local duration = attrs.duration1
advance(1)
request(partner, "loopPlan", 1)
request(other, "loopPlan", 2)
assert(lane == 0 and attrs.duration1 == duration, "split Last Exit ballot")
advance(1)
request(other, "loopPlan", 1)
assert(lane == 1 and attrs.duration1 < duration, "stale lane quote")
save.use(partner)
local roadCode = partner.code
assert(roadCode:match("^STR13%-"), "freight lane checkpoint")
advance(1)
loadCode(partner, marketCode)
advance(1)
request(partner, "loopPlan", 2)
request(other, "loopPlan", 2)
assert(lane == 2 and attrs.duration1 == duration, "race changed caravan quote")
local function checkCircuit(enabled)
	for _, zone in fleet do
		local cars = zone:GetChildren()
		assert(cars[1].RaceCircuit == enabled and cars[2].RaceCircuit == enabled, "fleet routing")
		assert(cars[3].RaceCircuit == nil, "wreck tuned")
	end
end
checkCircuit(true)
advance(1)
loadCode(partner, roadCode)
checkCircuit(false)
assert(lane == 1 and attrs.duration1 < duration, "lane rollback")
print("PASS Last Exit votes, immediate quotes, four fleet upgrades and rollback")

local cistern
ledger.bindSinkhole(function(value)
	cistern = value
end)
local fare = e.new()
e.clear(fare, 7)
fare.water, fare.housing = 6, 6
local fareCode = e.codec(fare, Round).save(start)
advance(1)
loadCode(partner, fareCode)
local drum, pickup, goods = attrs.auto2_3, attrs.manual2_3, attrs.auto1_3
advance(1)
request(partner, "sinkholePlan", 1)
request(other, "sinkholePlan", 2)
assert(cistern == 0 and attrs.sinkholeVote == 0, "split water vote")
advance(1)
request(other, "sinkholePlan", 1)
assert(cistern == 1 and attrs.auto2_3 == drum + 4 and attrs.manual2_3 == pickup + 4, "water contracts")
assert(attrs.auto1_3 == goods, "contract leaked to goods")
save.use(partner)
local contractCode = partner.code
assert(contractCode:match("^STR14%-"), "water checkpoint")
advance(1)
loadCode(partner, fareCode)
advance(1)
request(partner, "sinkholePlan", 2)
request(other, "sinkholePlan", 2)
assert(cistern == 2 and attrs.auto2_3 == drum, "open cistern retained premium")
ledger.won()
update()
assert(attrs.arrivals == 1 and attrs.population == 4, "cistern resident missing")
advance(1)
loadCode(partner, contractCode)
assert(cistern == 1 and attrs.population == 3 and attrs.auto2_3 == drum + 4, "contract restore")
print("PASS Last Fare tie, caravan and truck quotes, arrivals and rollback")

-- A posted watch order is shared, temporary and subordinate to an imminent breach.
do
	local town = e.new()
	town.ammo = 12
	local code = e.codec(town, Round).save(Round.new())
	local function checkCues(expected)
		for _, side in { "West", "South", "East" } do
			assert(attrs[side .. "WatchAt"] == expected[side], side .. " watch cue stale or misdirected")
		end
	end
	local function restoreWatch(watchCode)
		advance(1)
		loadCode(partner, watchCode)
		advance(1)
		assert(attrs.watchLane == 0 and type(attrs.watchRevision) == "number", "stale watch order")
		checkCues({})
	end
	town.militia = 0
	restoreWatch(e.codec(town, Round).save(Round.new()))
	request(partner, "watchLane", 1, attrs.watchRevision)
	assert(attrs.watchLane == 0, "unstaffed order")
	assert(attrs.siegeBrief:find("West ×", 1, true) == 1 and not attrs.siegeBrief:find("Scrapper"), "unstaffed scouts")
	assert(not pump.ObjectText:find("first"), "unstaffed bearing leak")
	restoreWatch(code)
	local revision = attrs.watchRevision
	local pivot = other.Character.GetPivot
	other.Character.GetPivot = station(nil, nil, 740, 920).GetPivot
	request(other, "watchLane", 3, revision)
	other.Character.GetPivot = pivot
	assert(attrs.watchLane == 0, "remote order")
	local deskPivot = partner.Character.GetPivot
	partner.Character.GetPivot = console.GetPivot
	request(partner, "watchLane", 1, revision)
	advance(1)
	request(partner, "militia", -1, attrs.crewRevision)
	assert(attrs.militia == 1, "pump allowed staffing")
	partner.Character.GetPivot = deskPivot
	assert(attrs.watchLane == 1 and attrs.watchRevision ~= revision, "west order missing")
	advance(1)
	local west = attrs.watchRevision
	request(other, "watchLane", 3, revision)
	request(partner, "watchLane", 1, west)
	assert(attrs.watchLane == 1 and attrs.watchRevision == west, "stale or duplicate order")
	restoreWatch(code)
	request(other, "watchLane", 3, west)
	assert(attrs.watchLane == 0, "old order survived restore")
	request(partner, "watchLane", 2, attrs.watchRevision)
	assert(Round.begin(state, 2))
	ledger.start()
	update()
	assert(not attrs.nextWave and not attrs.nextAttackers and not attrs.siegeBrief, "stale report during attack")
	assert(attrs.watchLane == 2, "opening reset south order")
	local clock = 0
	local cues = {}
	local function check(w, s, east, expected)
		advance(1)
		local enemies = {}
		for side, distance in { West = w, South = s, East = east } do
			enemies[side] = { hp = 1, distance = distance, lane = { name = side } }
		end
		local ammoBefore, hit = attrs.ammo, nil
		clock += 8
		ledger.watch(enemies, clock, function(target)
			assert(not hit, "watch double hit")
			hit = target
		end)
		assert(hit == expected, "watch expected " .. tostring(expected) .. " got " .. tostring(hit))
		assert(attrs.ammo == ammoBefore - (if hit then 1 else 0), "wrong watch cost")
		if expected then
			cues[expected] = now
		end
		checkCues(cues)
	end
	check(91, 154, 113, "South")
	check(90, 145, 111, "West")
	check(103, 190, 127, "West")
	check(200, 210, 180, nil)
	check(nil, nil, nil, nil)
	advance(1)
	request(other, "watchLane", 3, attrs.watchRevision)
	check(99, 107, 129, "East")
	advance(1)
	request(partner, "watchLane", 0, attrs.watchRevision)
	check(120, 97, 111, "South")
	advance(1)
	request(other, "watchLane", 1, attrs.watchRevision)
	check(146, 112, 95, "West")
	assert(attrs.WestStops == 3 and attrs.SouthStops == 2 and attrs.EastStops == 1, "wrong approach credited")
	local hit = ledger.breach(18, "South")
	Round.resolve(state, true, nil, hit)
	assert(attrs.SouthDamage == hit and attrs.WestDamage == 0, "wrong lane damage")
	while state.remaining > 0 do
		Round.resolve(state, false)
	end
	ledger.won()
	update()
	assert(attrs.watchLane == 0, "watch order survived victory")
	checkCues({})
	assert(attrs.SouthDamage == hit and attrs.WestStops == 3, "missing post-siege report")
	restoreWatch(code)
	assert(attrs.SouthDamage == 0 and attrs.WestStops == 0, "stale lane results after restore")
	print("PASS shared watch orders, desk range, restore, stale partner, priority, breach override, cues and ammunition")
end

-- Repairs share the wave clock, even without targets or ammunition.
do
	local camp, guardTown = Round.new(), e.new()
	camp.barricades, camp.hull = 2, 55
	guardTown.workers, guardTown.militia, guardTown.ammo = 0, 2, 0
	local code = e.codec(guardTown, Round).save(camp)
	local function begin()
		advance(1)
		loadCode(partner, code)
		assert(state.hull == 55 and attrs.patchReady == 4 and attrs.patchHull == 0, "restore patch budget")
		assert(Round.begin(state, 4))
		ledger.start()
		ledger.watch({}, 1)
	end
	local function breach(raw)
		local hit = ledger.breach(raw)
		Round.resolve(state, true, nil, hit)
		update()
	end
	begin()
	breach(7)
	assert(state.hull == 50 and attrs.patchSeconds == 5 and patchHands == 2, "threshold")
	ledger.watch({}, 3)
	breach(6)
	assert(attrs.patchSeconds == 3 and patchHands == 1, "second breach restarted timer or counted injury")
	ledger.watch({}, 5.99)
	assert(state.hull == 46 and attrs.patchSeconds == 1, "early repair")
	ledger.watch({}, 6)
	assert(state.hull == 48 and attrs.patchHull == 2 and patchHands == 0 and attrs.patchReady == 0, "wrong payout")
	breach(4)
	ledger.watch({}, 15)
	assert(state.hull == 45 and attrs.patchSeconds == 0, "duplicate repair")
	while state.remaining > 0 do
		Round.resolve(state, false)
	end
	ledger.won()
	begin()
	advance(1)
	request(partner, "watchLane", 2, attrs.watchRevision)
	assert(attrs.watchLane == 2, "failed to order watch during siege")
	breach(7)
	state.hull = 1
	breach(Round.damage(state))
	assert(attrs.watchLane == 0, "watch order survived loss")
	ledger.watch({}, 9)
	assert(state.remaining == 0 and state.hull == 0 and attrs.patchHull == 0 and patchHands == 0, "loss carried patch")
	-- A fallen yard starts no wave; continue as a fresh server with a living camp.
	state.hull = 100
	begin()
	breach(7)
	while state.remaining > 0 do
		Round.resolve(state, false)
	end
	ledger.won()
	update()
	local wonHull = state.hull
	ledger.watch({}, 10)
	assert(state.hull == wonHull and attrs.patchSeconds == 0 and patchHands == 0, "late repair after victory")
	print("PASS automatic militia patch, injury, countdown, loss, victory and checkpoint")
end

-- Follow the actual marker coordinates with the driving GPS from Strawn.
do
	local routes = services.StarterPlayer.StarterPlayerScripts.Cab.Route
	local data = { roads = roads, districts = slots }
	local depotX, depotZ = require("../fresh/TruckFreight").zone(slots, 0)
	for hub, district in { 6, 4, 7, 8 } do
		local trading = e.new()
		e.clear(trading, district)
		trading.goods = 1
		advance(1)
		loadCode(partner, e.codec(trading, Round).save(Round.new()))
		advance(1)
		request(partner, "dispatch", hub, attrs.freightRevision)
		local tripTicks = attrs.trip
		for leg = 1, 2 do
			local point = assert(attrs.escortPoint, "missing pass")
			local goal = { kind = "wilderness", x = point.X, z = point.Z }
			local pos = rb.Vector3.new(depotX, 0, depotZ)
			local length = 0
			while (point - pos).Magnitude > 100 do
				local nextTurn = assert(routes.next(data, pos, goal), "GPS dropped escort")
				local delta = rb.Vector3.new(nextTurn.x, 0, nextTurn.z) - pos
				local stride = math.min(8, delta.Magnitude)
				assert(stride > 0.01 and length < 16000, "GPS loop " .. hub .. "/" .. leg)
				pos += delta.Unit * stride
				length += stride
			end
			local deadline = tripTicks - attrs.eta + attrs.escortSeconds
			print(string.format("Escort %d/%d ideal drive %.1fs / pass %ds", hub, leg, length / 45, deadline))
			assert(length / 45 + 15 < deadline, "insufficient time to board stock pickup")
			advance(attrs.escortSeconds)
			assert(attrs.caravan == point, "caravan missed escort point")
		end
		advance(attrs.eta)
	end
end

-- A fallen yard takes no more orders: purchases, shifts, votes and freight all
-- answer with the game-over notice and change nothing.
do
	advance(1)
	local caps, goods, population = attrs.caps, attrs.goods, attrs.population
	local notes, prior = {}, event.FireClient
	event.FireClient = function(_, player, message)
		table.insert(notes, { player = player, message = message })
	end
	ledger.close()
	for _, action in { "buyLocal", "workers", "refine", "dispatch", "sinkholePlan", "propose" } do
		advance(1)
		local count = #notes
		request(partner, action, 1)
		assert(#notes == count + 1 and notes[#notes].message == "Game over. This watch has fallen.", "order accepted after the fall: " .. action)
	end
	event.FireClient = prior
	assert(attrs.caps == caps and attrs.goods == goods and attrs.population == population, "a closed ledger changed the camp")
	print("PASS closed ledger after the yard falls")
end
