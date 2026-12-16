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
	FireClient = function(_, p, message, code, _, backup)
		p.message, p.code, p.backup = message, code, backup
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
local bed, destination
local modules = {
	Round = Round,
	Enterprise = require("../fresh/Enterprise"),
	Pacts = require("../fresh/Pacts"),
	Workforce = visual,
	Caravan = visual,
	TruckFreight = {
		zone = require("../fresh/TruckFreight").zone,
		install = function()
			return function(car, hub)
				bed, destination = car, hub
			end
		end,
		near = function(p)
			return p.car, p.zone
		end,
	},
}
local env = {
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
local function station()
	return {
		GetPivot = function()
			return rb.CFrame.new(-41, 10, 74)
		end,
	}
end
local ledger
local function update()
	ledger.sync()
end
ledger = stage("Commerce")(root, { put = station }, slots, state, noop, update, roads)
local save, restore = {}, station()
local function prompt(target, _, _, callback)
	target.use = callback
end
local register, saveWave, protect = stage("CampCheckpoint")(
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
local legacy = "STR1-25-2-1-90"
loadCode(host, legacy)
save.use(host)
assert(host.code == legacy and Round.save(state) == legacy, "legacy camp did not round-trip")

local function verify(code)
	assert(code:match("^STR2%-") and #code > 40 and code == ledger.codec.save(state), "incomplete checkpoint")
	local saved = assert(ledger.codec.load(code), "invalid snapshot")
	assert(Round.save(saved) == Round.save(state), "incorrect round restore")
	for key, value in saved.town do
		assert(attrs[key] == value, key .. " diverged from checkpoint")
	end
end
ledger.clear("loop")
for _, truck in { false, true } do
	ledger.mine()
	advance(1)
	request(host, if truck then "oreLoad" else "oreRun", 1)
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
	assert(state.wave == 0, "loss not simulated")
	protect()
	save.use(host)
	local reset = host.code
	local nextHost = join()
	leave(host)
	restore.use(nextHost)
	assert(nextHost.code == reset and nextHost.backup == auto, "missing pre-loss freight checkpoint")
	loadCode(host, manual)
	assert(state.wave == 0, "former host restored a checkpoint")
	host = nextHost
	verify(reset)
	local function settle()
		if truck then
			assert(bed == 2 and destination == 1 and attrs.truck == 2 and attrs.eta == 0, "truck reset on restore")
			host.zone = 1
			request(host, "sell")
			advance(1)
			request(host, "sell")
			assert(bed == 0 and destination == 0, "cargo left after payment")
		else
			assert(eta > 1 and position and attrs.caravan == position and attrs.eta == eta, "caravan not resumed")
			advance(eta - 1)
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
	assert(not host.backup and host.code == auto, "invalid host backup")
end
advance(1)
loadCode(host, legacy)
assert(
	Round.save(state) == legacy and attrs.caps == 0 and attrs.freight == 0 and attrs.market == 1,
	"legacy reset or local clearance lost"
)
print("PASS host transfer after loss, manual and automatic freight recovery, single payments and legacy camp")
