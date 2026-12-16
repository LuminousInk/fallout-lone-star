-- Execute the depot handlers and the dispatch installer using sampled ground and kit anchors.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local V, F = rb.Vector3.new, rb.CFrame.new
local env = table.clone(rb)
local seconds = 0
env.os = {
	clock = function()
		return seconds
	end,
}
local function noop() end
local function signal()
	return {
		Connect = function(self, fn)
			self.fire = fn
		end,
		Once = noop,
	}
end
local prompts = {}
local remote
local function create(kind)
	local obj = {
		Triggered = signal(),
		Enabled = true,
		MaxActivationDistance = 10,
		OnServerEvent = signal(),
		Destroying = signal(),
	}
	if kind == "ProximityPrompt" then
		table.insert(prompts, obj)
	elseif kind == "RemoteEvent" then
		remote = obj
		function obj:FireClient(player, message, code)
			player.message, player.code = message, code
		end
	elseif kind == "TextLabel" then
		env.hud = obj
	end
	return obj
end
env.Instance = { new = create }
local players = { PlayerRemoving = signal() }
local crew = {}
function players:GetPlayers()
	return crew
end
env.game = {
	GetService = function(_, key)
		return if key == "Players" then players else {}
	end,
}
local function actor()
	local char = {
		Health = 100,
		GetPivot = function(self)
			return F(self.Position)
		end,
		FindFirstChildOfClass = function(self)
			return self
		end,
		PivotTo = function(self, cf)
			self.Position = cf.Position
		end,
	}
	local player = {
		Parent = players,
		Character = char,
		WaitForChild = function()
			return {}
		end,
		RequestStreamAroundAsync = noop,
	}
	table.insert(crew, player)
	return player
end
local function set(self, k, v)
	self[k] = v
end
local root = { AttributeChanged = signal(), SetAttribute = set }
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local cfg
local noise = require("../strawn-world/WastelandNoise")
local function ground(x, z)
	return V(x, noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height, z)
end
local function put(_, id, x, z, yaw, scale)
	local cf = F(ground(x, z)) * rb.CFrame.Angles(0, math.rad(yaw), 0)
	local part = bank[id]:FindFirstChildWhichIsA("BasePart")
	local model = {
		GetPivot = function()
			return cf
		end,
		SetAttribute = set,
		Destroy = noop,
		LowerTorso = {},
	}
	function model:FindFirstChildWhichIsA()
		return { Position = cf * (part.CFrame.Position * scale) }
	end
	return model, cf
end
local skip = { install = noop }
local currentEnemies, resolve
local m = {
	Round = require("../fresh/Round"),
	Approach = require("../fresh/Approach"),
	Horde = require("../fresh/Horde"),
	LastExitRun = skip,
	Governor = skip,
	Roadside = skip,
	Market = skip,
	Runner = function()
		return F()
	end,
	Pulse = {
		equip = function(_, e, done)
			currentEnemies, resolve = e, done
		end,
		attack = noop,
	},
	SalvageClaim = function()
		return noop
	end,
}
env.require = function(module)
	return module
end
env.script = { Parent = m }
local function load(src)
	return luau.load(src, { environment = env })()
end
m.CampCheckpoint = load(fs.readFile("fresh/CampCheckpoint.luau"))
m.RailDispatch = load(fs.readFile("fresh/RailDispatch.luau"))
local slots = require("../fresh/Slots")(load(fs.readFile("src/shared/WorldBibleCatalog.luau")))
cfg = require("../fresh/Plan")(slots)
env.root, env.ground, env.at, env.V =
	root, { put = put, required = ground }, function(site, x, z)
		return ground(site.x + x, site.z + z)
	end, V
env.home, env.oil = slots[1], slots[5]
local src = fs.readFile("fresh/Start.server.luau")
load(assert(src:match("local dispatch = require.-travel%(home, oil%)"), "dispatch install"))
local paused = false
local onFrame
env.task = {
	wait = function()
		seconds += 0.3
		if not paused then
			paused = true
			coroutine.yield()
		end
		if onFrame then
			onFrame()
		end
		return 0.3
	end,
}
local join = load(fs.readFile("fresh/Loop.luau"))(root, env.ground, slots)
local function key(name)
	for _, p in prompts do
		if p.ActionText == name or p.ObjectText == name then
			return p
		end
	end
	error(name)
end
local spawnX, spawnZ = src:match("spawnPoint.Position = at%(home, ([-%d]+), ([-%d]+)%)")
local spawn = env.at(env.home, tonumber(spawnX), tonumber(spawnZ)) + V(0, 3, 0)
local function reach(pos, expected)
	local nearby = {}
	for _, p in prompts do
		if p.Enabled and (p.Parent.Position - pos).Magnitude <= p.MaxActivationDistance then
			table.insert(nearby, p.ActionText)
		end
	end
	assert(
		#nearby == (if expected then 1 else 0) and nearby[1] == expected,
		"ambiguous controls " .. table.concat(nearby, ",")
	)
end
local function use(player, p)
	player.Character.Position = p.Parent.Position
	p.Triggered.fire(player)
end
local host = actor()
join(host)
reach(spawn, nil)
local save, restore, ride, wave = key("Save camp"), key("Restore camp"), key("Rail dispatch"), key("Start wave")
for _, p in { save, restore, ride, wave, key("Workshop") } do
	local point = p.Parent.Position
	reach(ground(point.X, point.Z + 2) + V(0, 3, 0), p.ActionText)
end
host.Character.SeatPart = {}
use(host, save)
assert(not host.message, "seated save")
use(host, ride)
assert(host.Character.Position == ride.Parent.Position, "seated travel")
host.Character.SeatPart = nil
use(host, save)
assert(host.code == "STR1-0-0-0-100", "save")
use(host, restore)
assert(host.message:find("Paste"), "restore")
use(host, ride)
assert((host.Character.Position - spawn).Magnitude > 100, "dispatch")
local siege = coroutine.create(function()
	use(host, wave)
end)
assert(coroutine.resume(siege))
assert(not wave.Enabled and root.remaining == 3, "wave prompt")
assert(root.Incoming == 2 and root.SouthActive == 1 and root.EastActive == 0, "solo advance")
local guest = actor()
join(guest)
assert(env.hud.Text:find("MUTANTS 3"), "late HUD")
use(guest, restore)
assert(guest.message:find("host"), "guest restore")
use(host, save)
assert(host.message:find("wave"), "midwave save")
assert(coroutine.resume(siege))
assert(root.Incoming == 0 and root.WaveDamage == 54 and root.hull == 46, "lost queued attackers")
assert(wave.Enabled and root.remaining == 0, "wave reset")
-- A second wave without interference overruns the camp. Nothing may leak
-- into the fresh first wave, even if reinforcements are still due.
use(host, wave)
assert(
	root.wave == 0 and root.hull == 100 and root.remaining == 0 and root.Incoming == 0 and next(currentEnemies) == nil,
	"overrun cleanup"
)
use(host, restore)
assert(host.code == "STR1-0-1-0-46", "automatic checkpoint lost")
-- Exercise actual timing, cleanup, prompts and saves. Ground clearance is
-- covered by horde-lanes, so skip the noise lookup on each simulated tick.
env.ground.required = function(x, z)
	return V(x, 0, z)
end
local shop = key("Emergency repair")
local fence = key("Workshop")
assert(
	shop.KeyboardKeyCode == rb.Enum.KeyCode.F and shop.GamepadKeyCode == rb.Enum.KeyCode.ButtonB and not shop.Enabled,
	"workshop conflict"
)

local function loadCamp(code)
	seconds += 1
	use(host, restore)
	remote.OnServerEvent.fire(host, code)
	assert(host.message == "Camp restored" and root.WaveDamage == 0 and root.Horn == "", "stale wave after restore")
end
loadCamp("STR1-0-49-4-24")
assert(shop.Enabled and shop.ActionText:find("1 scrap"), "overpriced patch")
use(host, shop)
assert(root.hull == 24 and root.scrap == 0, "free repair")
loadCamp("STR1-9-49-1-24")
assert(fence.Enabled and shop.Enabled and shop.UIOffset.Y < 0, "repair hides fence")
use(host, shop)
use(guest, shop)
assert(root.hull == 25 and root.barricades == 1 and root.scrap == 8, "crew bought fence on duplicate repair")
for _, party in { 1, 2, 4 } do
	while #crew > party do
		players.PlayerRemoving.fire(table.remove(crew))
	end
	while #crew < party do
		join(actor())
	end
	-- Let a Colossus through once while the crew clears the rest. The
	-- checkpoint must retain the resulting damage, after the last enemy leaves.
	for _, stage in { 5, 25 } do
		loadCamp("STR1-0-" .. (stage - 1) .. "-4-30")
		local frames = 0
		onFrame = function()
			frames += 1
			assert(frames < 600, "stalled colossus")
			for bot in currentEnemies do
				if bot.Role ~= "Colossus" then
					resolve(bot)
				end
			end
		end
		use(host, wave)
		assert(root.wave == stage and root.hull == 14 and root.WaveDamage == 16 and shop.Enabled, "colossus breach")
		use(host, restore)
		assert(host.code == "STR1-" .. root.scrap .. "-" .. stage .. "-4-14", "damaged checkpoint")
		loadCamp(host.code)
		use(host, shop)
		assert(root.hull == 25 and not shop.Enabled, "colossus recovery")
	end
	print("PASS waves 5 and 25", party, "players, Colossus breach, checkpoint and workshop recovery")
	local start = "STR1-7-49-4-1"
	loadCamp(start)
	local peak, elapsed = 0, 0
	onFrame = function()
		elapsed += 0.3
		assert(elapsed < 90 and not shop.Enabled, "stalled wave or mid-wave patch")
		peak = math.max(peak, root.EastActive + root.SouthActive + root.WestActive)
	end
	use(host, wave)
	assert(root.wave == 0 and root.hull == 100 and root.barricades == 0 and root.WaveDamage == 1, "breach")
	assert(wave.Enabled and root.remaining == 0 and root.Incoming == 0 and not next(currentEnemies), "leaked boss")
	use(host, restore)
	assert(host.code == start, "failed boss replaced checkpoint")
	loadCamp(host.code)
	assert(shop.Enabled and shop.ActionText:find("6 scrap"), "missing workshop patch")
	use(host, shop)
	use(host, shop)
	assert(root.hull == 25 and root.scrap == 1 and not shop.Enabled, "workshop recovery or duplicate charge")
	local calls = {}
	local awarded, total, frames = 0, 0, 0
	onFrame = function()
		frames += 1
		assert(frames < 600, "stalled wave")
		if root.Horn ~= "" then
			calls[root.Horn] = true
		end
		for bot, stats in currentEnemies do
			if bot.Role == "Bullhorn" and stats.hp > 4 then
				stats.hp -= 4
			else
				local before = root.scrap
				resolve(bot)
				resolve(bot)
				total += 1
				awarded += root.scrap - before
			end
		end
	end
	use(host, wave)
	assert(calls["Tank Rats"] and calls.Stampede and calls["Dog Boys"], "missing boss horn")
	assert(total == 12 and root.wave == 50 and root.remaining == 0 and root.hull == 25, "boss completion")
	assert(
		root.scrap == 1 + awarded and awarded > 12 and next(currentEnemies) == nil and wave.Enabled,
		"cleanup and rewards"
	)
	use(host, restore)
	assert(host.code == "STR1-" .. (1 + awarded) .. "-50-4-25", "boss checkpoint")
	print(
		"PASS wave 50",
		party,
		"players, peak attackers before breach",
		peak,
		"first breach seconds",
		math.round(elapsed),
		"salvage",
		awarded
	)
end
print("PASS opening controls, seated guards, dispatch, late join, overrun, patch, victory and checkpoint")
