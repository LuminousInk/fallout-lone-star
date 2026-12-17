-- Execute the depot handlers and the dispatch installer using sampled ground and kit anchors.
local Pacing = require("../fresh/Pacing")
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local V, F = rb.Vector3.new, rb.CFrame.new
local env = table.clone(rb)
local yard = rb.deserializeModel(fs.readFile("yard/Boneyard.rbxm"))[1]
env.workspace = { Boneyard = yard }
local seconds = 0
env.workspace.GetServerTimeNow = function()
	return seconds
end
env.os = {
	clock = function()
		return seconds
	end,
}
local function noop() end
-- Several listeners may share a signal, as they do on a live server.
local function signal()
	return {
		Connect = function(self, fn)
			self.listeners = self.listeners or {}
			table.insert(self.listeners, fn)
			self.fire = function(...)
				for _, listener in self.listeners do
					listener(...)
				end
			end
		end,
		Once = noop,
	}
end
local prompts, receipts = {}, {}
local remote, resolutionPayload
local remotes = {}
local function create(kind)
	if kind == "Attachment" or kind == "PointLight" then
		return rb.Instance.new(kind)
	end
	local obj = {
		Triggered = signal(),
		PromptButtonHoldBegan = signal(),
		PromptButtonHoldEnded = signal(),
		Enabled = true,
		MaxActivationDistance = 10,
		OnServerEvent = signal(),
		Destroying = signal(),
	}
	if kind == "ProximityPrompt" then
		local changed = {}
		function obj:SetAttribute(k, v)
			self[k] = v
			if changed[k] then
				changed[k]()
			end
		end
		function obj:GetAttribute(k)
			return self[k]
		end
		function obj:GetAttributeChangedSignal(k)
			return {
				Connect = function(_, fn)
					changed[k] = fn
					return {
						Disconnect = function()
							changed[k] = nil
						end,
					}
				end,
			}
		end
		function obj:IsDescendantOf(model)
			return self.Parent.Parent == model
		end
		table.insert(prompts, obj)
	elseif kind == "BillboardGui" then
		table.insert(receipts, obj)
		function obj:SetAttribute(k, v)
			self[k] = v
		end
	elseif kind == "RemoteEvent" then
		remote = obj
		table.insert(remotes, obj)
		obj.FireAllClients = function(self, payload)
			if self.Name == "DepotResolution" then
				resolutionPayload = payload
			end
		end
		function obj:FireClient(player, message, code, _, backup)
			player.message, player.code, player.backup = message, code, backup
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
local function actor(userId)
	local char = {
		Parent = env.workspace,
		Health = 100,
		Died = signal(),
		WaitForChild = function(self)
			return self
		end,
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
		UserId = userId or #crew + 1,
		Parent = players,
		CharacterAdded = signal(),
		CharacterRemoving = signal(),
		LoadCharacterAsync = function(self)
			char.Position = env.spawnPoint
			self.Character = char
			self.CharacterAdded.fire(char)
		end,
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
local stageChanged = signal()
local root = { AttributeChanged = signal() }
function root:GetAttribute(k)
	return self[k]
end
function root:SetAttribute(k, v)
	self[k] = v
	if k == "GovernorStage" and stageChanged.fire then
		stageChanged.fire()
	end
end
-- Regroup lands at the depot spawn.
function root:FindFirstChildOfClass()
	return { Position = V(0, 0, 0) }
end
function root:GetAttributeChangedSignal(k)
	assert(k == "GovernorStage", "unexpected map signal")
	return stageChanged
end
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local cfg
local noise = require("../strawn-world/WastelandNoise")
local function ground(x, z)
	return V(x, noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height, z)
end
local lastFence
local function put(parent, id, x, z, yaw, scale)
	if id == "Fence" then
		lastFence = ground(x, z)
	end
	local cf = F(ground(x, z)) * rb.CFrame.Angles(0, math.rad(yaw), 0)
	local part = bank[id]:FindFirstChildWhichIsA("BasePart")
	local model = {
		Parent = parent,
		IsDescendantOf = function(self, world)
			return world == env.workspace and self.Parent == root
		end,
		PivotTo = function(_, transform)
			cf = transform
		end,
		GetPivot = function()
			return cf
		end,
		SetAttribute = set,
		Destroy = noop,
		LowerTorso = {},
	}
	function model:GetAttribute() return nil end
	function model:FindFirstChildWhichIsA()
		return { Position = cf * (part.CFrame.Position * scale), Parent = self }
	end
	return model, cf
end
local skip = { install = noop }
local currentEnemies, resolve
local m = {
	Round = require("../fresh/Round"),
	Approach = require("../fresh/Approach"),
	Horde = require("../fresh/Horde"),
	Doctrine = require("../fresh/Doctrine"),
	Abilities = require("../fresh/Abilities"),
	NextStep = require("../fresh/NextStep"),
	Pacing = require("../fresh/Pacing"),
	WaveReport = require("../fresh/WaveReport"),
	Breach = require("../fresh/Breach"),
	Resolution = require("../fresh/Resolution"),
	Pacts = require("../fresh/Pacts"),
	LastExitRun = skip,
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
m.Governor = load(fs.readFile("fresh/Governor.luau"))
local slots = require("../fresh/Slots")(load(fs.readFile("src/shared/WorldBibleCatalog.luau")))
cfg = require("../fresh/Plan")(slots)
env.root, env.ground, env.at, env.V =
	root, { put = put, required = ground }, function(site, x, z)
		return ground(site.x + x, site.z + z)
	end, V
env.home, env.oil = slots[1], slots[5]
local src = fs.readFile("fresh/Start.server.luau")
load(assert(src:match("local dispatch = require.-travel%(oil, home%)"), "dispatch install"))
local paused = false
local onFrame
local cooldowns = {}
local function advance(dt)
	seconds += dt
	for i = #cooldowns, 1, -1 do
		if seconds >= cooldowns[i].ready then
			table.remove(cooldowns, i).finish()
		end
	end
end
env.task = {
	-- The breach timer only matters when a host leaves mid-recovery.
	spawn = noop,
	delay = function(delaySeconds, fn)
		assert(delaySeconds == 30, "expected the crate cooldown")
		table.insert(cooldowns, { ready = seconds + delaySeconds, finish = fn })
	end,
	wait = function()
		advance(0.3)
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
m.SalvageClaim = load(fs.readFile("fresh/SalvageClaim.luau"))
local spawnCrew = load(fs.readFile("fresh/CrewSpawn.luau"))
local joinLoop, roadsideReward = load(fs.readFile("fresh/Loop.luau"))(root, env.ground, slots)
-- Dispatch and recovery have their own remotes. Drive the checkpoint panel's.
for _, candidate in remotes do
	if candidate.Name == "DepotCheckpoint" then
		remote = candidate
	end
end
local hint = env.hud
local openingMarker = hint.Parent
assert(openingMarker.Name == "First defense" and openingMarker.Enabled and hint.Text == "Salvage two crates", "no opening direction")
env.survey = { SetAttribute = set }
load(assert(src:match("(local function syncObjective%(%).-\nsyncObjective%(%))"), "map updates"))
local function join(player)
	joinLoop(player)
	spawnCrew(player, players)
end
local function leave(player)
	table.remove(crew, assert(table.find(crew, player), "missing player"))
	player.Parent = nil
	players.PlayerRemoving.fire(player)
end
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
env.spawnPoint = spawn
local function reach(pos, expected, secondary)
	local nearby = {}
	for _, p in prompts do
		if p.Enabled and (p.Parent.Position - pos).Magnitude <= p.MaxActivationDistance then
			table.insert(nearby, p.ActionText)
		end
	end
	assert(
		#nearby == (if secondary then 2 elseif expected then 1 else 0)
			and (not expected or table.find(nearby, expected))
			and (not secondary or table.find(nearby, secondary)),
		"ambiguous controls " .. table.concat(nearby, ",")
	)
end
local function use(player, p)
	player.Character.Position = p.Parent.Position
	if p.PromptButtonHoldBegan.fire then
		p.PromptButtonHoldBegan.fire(player)
		if p.PromptButtonHoldEnded.fire then
			seconds += p.HoldDuration
		end
	end
	p.Triggered.fire(player)
end
local host = actor()
join(host)
assert(host.Character.Position == spawn, "spawn")
assert(env.hud.Text:find("west yard crates"), "no direction before the first crate comes into view")
reach(spawn, nil)
local save, restore, ride, wave = key("Save camp"), key("Restore camp"), key("Rail dispatch"), key("Start wave")
local fence = key("Workshop 0/4")
local picker = key("Fence site")
assert(picker.Enabled and picker.ActionText == "Next site / SW", "missing fence selection")
assert(
	picker.KeyboardKeyCode == rb.Enum.KeyCode.V
		and picker.GamepadKeyCode == rb.Enum.KeyCode.ButtonR1
		and picker.UIOffset.Y == 86,
	"site controls conflict"
)
assert(fence.FenceBonus == "South -1", "south bonus")
assert(fence.FenceSite == ground(-15, 120), "first surveyed site")
assert(fence.ActionText == "SW fence / 3 scrap short", "missing initial building requirements")
for _, p in { save, restore, ride, wave, fence } do
	local point = p.Parent.Position
	reach(ground(point.X, point.Z + 2) + V(0, 3, 0), p.ActionText, if p == fence then picker.ActionText else nil)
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

-- One continuous game with the camp, dispatch and governor handlers.
-- Lune supplies test doubles for players, transit, combat and services.
local function campaign()
	local opening = host.code
	local partner = actor()
	join(partner)
	local boxes = {}
	for _, p in prompts do
		if p.ActionText == "Salvage / 2 scrap" and (p.Parent.Position - spawn).Magnitude < 100 then
			table.insert(boxes, p)
		end
	end
	assert(#boxes == 3 and boxes[1].ObjectText == "Rail spikes", "home salvage")
	assert(openingMarker.Parent == boxes[3].Parent and (openingMarker.Parent.Position - spawn).Magnitude < openingMarker.MaxDistance, "first crate out of sight")
	local receipt
	for _, tag in receipts do
		if tag.Name == "Salvage receipt" and tag.Parent == boxes[1].Parent then
			receipt = tag
		end
	end
	assert(receipt and not receipt.Enabled, "unclaimed receipt")
	use(host, boxes[3])
	use(partner, boxes[3])
	assert(root.scrap == 2 and not boxes[3].Enabled, "shared claim")
	assert(openingMarker.Parent == boxes[1].Parent and hint.Text == "Salvage one more crate", "guide points to empty crate")
	assert(fence.ActionText == "SW fence / 1 scrap short", "missing salvage shortfall")
	use(partner, boxes[1])
	assert(receipt.Enabled, "missing shared receipt")
	-- The client counts the 30 second restock down from this stamp.
	assert(receipt.Restock == 30, "restock stamp missing while the crate is empty")
	assert(openingMarker.Parent == fence.Parent and hint.Text == "Build defense  /  3 scrap", "missing workshop direction")
	assert(fence.ActionText == "SW fence / 3 scrap", "incorrect ready price")
	use(partner, fence)
	assert(fence.FenceBonus == "East -2", "east bonus")
	assert(fence.FenceSite == ground(122, -15), "stale survey after build")
	assert(fence.ObjectText == "Workshop 1/4" and fence.ActionText == "East fence / 2 scrap short", "stale gate")
	assert(root.scrap == 1 and root.barricades == 1, "shared workshop")
	assert(openingMarker.Parent == boxes[2].Parent and hint.Text == "Scrap for first shift", "missing spare crate")
	assert(root.OpeningScrap and wave.Enabled, "first shift blocked the pump")
	use(host, boxes[2])
	assert(root.scrap == 3 and not root.OpeningScrap, "first shift still short after third crate")
	assert(openingMarker.Parent == wave.Parent and hint.Text == "Pump  /  Start wave 1", "missing pump direction")
	paused = true
	onFrame = function()
		assert(not openingMarker.Enabled, "opening marker survived siege")
		assert(seconds < 90, "stalled opening")
		for bot in currentEnemies do
			resolve(bot)
		end
	end
	use(host, wave)
	paused, onFrame = false, nil
	assert(root.scrap == 7 and root.wave == 1 and root.remaining == 0, "first wave payout")
	assert(not openingMarker.Enabled, "opening marker returned after victory")
	local back = key("Ride to " .. env.home.name)
	local pickup, panel = key("Governor crate"), key("No. 6 control")
	assert(env.survey.GovernorStage == "recover" and not panel.Enabled, "premature governor")
	for _, member in { host, partner } do
		use(member, ride)
		assert(member.Character.Position == env.at(env.oil, 0, 12) + V(0, 4, 0), "wrong refinery landing")
	end
	host.Character.Position = pickup.Parent.Position
	pickup.PromptButtonHoldBegan.fire(host)
	seconds += pickup.HoldDuration - 0.002
	pickup.PromptButtonHoldEnded.fire(host)
	assert(pickup.Enabled, "early release granted the part")
	seconds += 0.01
	pickup.Triggered.fire(host)
	assert(panel.Enabled, "lost same-frame trigger after release")
	use(partner, pickup)
	assert(not pickup.Enabled and panel.Enabled and env.survey.GovernorStage == "deliver", "crew relay")
	leave(host)
	local returning = actor(host.UserId)
	join(returning)
	assert(env.hud.Text:find("SCRAP 7") and env.hud.Text:find("FENCES 1/4"), "late camp")
	assert(env.survey.GovernorStage == "deliver" and panel.Enabled, "carrier loss erased objective")
	use(returning, save)
	assert(returning.message:find("host"), "returning player displaced host")
	use(partner, back)
	assert(partner.Character.Position == spawn + V(0, 1, 0), "wrong depot landing")
	-- A queued click can still reference the old player after the same
	-- user has returned, or a character that is leaving the world.
	use(host, panel)
	assert(panel.Enabled and root.scrap == 7, "departed host powered the depot")
	local originalParent = partner.Character.Parent
	partner.Character.Parent = nil
	use(partner, panel)
	assert(panel.Enabled and root.scrap == 7, "removed character powered the depot")
	partner.Character.Parent = originalParent
	panel.PromptButtonHoldBegan.fire(partner)
	seconds += 1.21
	panel.PromptButtonHoldEnded.fire(partner)
	seconds += 0.25
	panel.Triggered.fire(partner)
	assert(panel.Enabled and root.scrap == 7, "stale trigger consumed an earlier release")
	panel.PromptButtonHoldBegan.fire(partner)
	seconds += 0.45
	panel.PromptButtonHoldEnded.fire(partner)
	seconds += 1
	panel.Triggered.fire(partner)
	assert(panel.Enabled and root.scrap == 7, "short hold powered the depot")
	panel.PromptButtonHoldBegan.fire(partner)
	seconds += 1.5
	partner.Character.Position += V(20, 0, 0)
	panel.PromptButtonHoldEnded.fire(partner)
	assert(panel.Enabled and root.scrap == 7, "remote release powered the depot")
	partner.Character.Position = panel.Parent.Position
	panel.PromptButtonHoldBegan.fire(partner)
	seconds += 1.5
	panel.PromptButtonHoldEnded.fire(partner)
	assert(not panel.Enabled and root.scrap == 15, "full release failed")
	panel.Triggered.fire(partner)
	use(returning, panel)
	assert(root.scrap == 15 and env.survey.GovernorStage == "online" and not panel.Enabled, "duplicate payout")
	local function feeds()
		local count = 0
		for _, part in yard.Locomotive_No_6.Spine:GetChildren() do
			if part.Name == "Governor feed" and part:FindFirstChildOfClass("PointLight") then
				count += 1
			end
		end
		return count
	end
	assert(feeds() == 3, "generator power")
	use(partner, restore)
	assert(partner.code == "STR1-7-1-1-100", "last wave checkpoint")
	use(partner, save)
	local powered = partner.code
	assert(powered == "STR1-15-1-1-100", "save after generator reward")
	-- A code restores shared supplies and defenses. The current server
	-- retains its powered yard and does not pay for the same relay again.
	use(partner, restore)
	remote.OnServerEvent.fire(partner, opening)
	assert(root.wave == 0 and root.barricades == 0 and root.scrap == 0, "old camp")
	use(returning, panel)
	assert(root.scrap == 0 and env.survey.GovernorStage == "online" and feeds() == 3, "objective replay")
	advance(1)
	remote.OnServerEvent.fire(partner, powered)
	assert(root.wave == 1 and root.barricades == 1 and root.scrap == 15, "manual checkpoint")
	leave(partner)
	host = returning
	use(host, restore)
	assert(host.code == powered, "rejoined player did not inherit checkpoint")
	remote.OnServerEvent.fire(host, opening)
	advance(30)
	assert(root.scrap == 0 and boxes[1].Enabled and boxes[2].Enabled, "ready for next sortie")
	assert(not receipt.Enabled, "stale receipt")
	assert(receipt.Restock == nil, "restock stamp survived the restock")
	assert(openingMarker.Enabled and openingMarker.Parent == boxes[3].Parent, "no solo route on restore")
	local duration = 0
	for i, stock in { "Pipe clamps", "Valve stems", "Pump housing" } do
		local p = key(stock)
		assert(p.ActionText == "Salvage / " .. (i + 2) .. " scrap" and p.HoldDuration > duration, "refinery offer")
		duration = p.HoldDuration
		local before = root.scrap
		use(host, p)
		use(host, p)
		assert(root.scrap == before + i + 2 and not p.Enabled, "refinery payout")
	end
	assert(root.scrap == 12, "refinery sweep")
	advance(1)
	use(host, restore)
	remote.OnServerEvent.fire(host, opening)
	use(host, key("Pump housing"))
	assert(root.scrap == 0, "restore bypassed cooldown")
	print(
		"PASS shared campaign, salvage, fence, wave, both dispatches, carrier rejoin, two host changes, one 8-scrap relay and manual restore"
	)
end
campaign()
use(host, ride)
assert((host.Character.Position - spawn).Magnitude > 100, "dispatch")
host.Character.Position = wave.Parent.Position
wave.PromptButtonHoldBegan.fire(host)
seconds += 0.10
wave.PromptButtonHoldEnded.fire(host)
seconds += 0.30
wave.Triggered.fire(host)
assert(wave.Enabled and root.remaining == 0 and root.wave == 0, "cancelled pump started siege")
local siege = coroutine.create(function()
	wave.PromptButtonHoldBegan.fire(host)
	seconds += wave.HoldDuration + 0.01
	wave.PromptButtonHoldEnded.fire(host)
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
assert(root.OpeningScrap and openingMarker.Enabled and hint.Text == "Scrap for first shift", "no salvage after breaches")
assert(wave.Enabled and root.remaining == 0, "wave reset")
wave.Triggered.fire(host)
assert(wave.Enabled and root.wave == 1 and root.remaining == 0, "duplicate pump event started another siege")
-- A second wave without interference overruns the camp. Nothing may leak
-- into the fresh first wave, even if reinforcements are still due.
use(host, wave)
assert(
	root.wave == 0 and root.hull == 100 and root.remaining == 0 and root.Incoming == 0 and next(currentEnemies) == nil,
	"overrun cleanup"
)
-- The yard waits for the host: no pump, no codes until Retry or Rebuild.
assert(root.RecoveryPending == true and root.RecoveryWave == 2 and not wave.Enabled, "recovery hold")
use(host, restore)
assert(host.code == nil and host.message:find("Retry or Rebuild"), "codes leaked while breached")
local stranger = actor()
for _, candidate in remotes do
	if candidate.Name == "DepotRecovery" then
		candidate.OnServerEvent.fire(stranger, "Rebuild")
		assert(root.RecoveryPending == true, "guest chose recovery")
		candidate.OnServerEvent.fire(host, "Rebuild")
	end
end
assert(root.RecoveryPending == nil and wave.Enabled and root.wave == 0, "rebuild from wave one")
-- Regroup: far, unseated, inside the 15 second window, once per recovery.
local function regroupFrom(player, x)
	player.Character.Position = V(x, 0, 0)
	for _, candidate in remotes do
		if candidate.Name == "DepotRecovery" then
			candidate.OnServerEvent.fire(player, "Regroup")
		end
	end
	return player.Character.Position
end
local function walker()
	return {
		Parent = env.workspace,
		Health = 100,
		Position = V(0, 0, 0),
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
end
stranger.Character = walker()
root.RegroupUntil = seconds + 15
assert(regroupFrom(stranger, 40) == V(40, 0, 0), "near the camp stays put")
stranger.Character.Sit = true
assert(regroupFrom(stranger, 400) == V(400, 0, 0), "seated players stay put")
stranger.Character.Sit = nil
assert(regroupFrom(stranger, 400) == V(0, 4, 0), "far player regroups")
assert(regroupFrom(stranger, 400) == V(400, 0, 0), "one regroup per recovery")
root.RegroupUntil = seconds - 1
local late = actor()
late.Character = walker()
assert(regroupFrom(late, 400) == V(400, 0, 0), "window closed")
use(host, restore)
assert(host.code == "STR1-0-1-0-46", "automatic checkpoint lost")
-- Exercise actual timing, cleanup, prompts and saves. Ground clearance is
-- covered by horde-lanes, so skip the noise lookup on each simulated tick.
env.ground.required = function(x, z)
	return V(x, 0, z)
end
local shop = key("Emergency repair")

assert(
	shop.KeyboardKeyCode == rb.Enum.KeyCode.F and shop.GamepadKeyCode == rb.Enum.KeyCode.ButtonB and not shop.Enabled,
	"workshop conflict"
)

local function loadCamp(code)
	advance(1)
	use(host, restore)
	remote.OnServerEvent.fire(host, code)
	assert(host.message == "Camp restored" and root.WaveDamage == 0 and root.Horn == "", "stale wave after restore")
end
-- Drive actual input hooks with the same prompt the server updates.
local shown, hidden, marker = signal(), signal(), nil
local drive = {}
function drive:FireServer(gas, turn)
	self.gas, self.turn = gas, turn
end
local services = {
	RunService = { Heartbeat = signal() },
	UserInputService = {},
	Players = { LocalPlayer = host },
	ReplicatedStorage = { WaitForChild = function() return drive end },
	ProximityPromptService = { PromptShown = shown, PromptHidden = hidden },
}
local ui = table.clone(rb)
ui.workspace = {
	FindFirstChild = function(_, name)
		return if name == "Strawn" then root else nil
	end,
}
ui.game = {
	GetService = function(_, name)
		return services[name]
	end,
}
ui.Instance = {
	new = function(kind)
		local obj = {
			Destroy = function(self)
				self.destroyed = true
			end,
		}
		if kind == "BillboardGui" then
			marker = obj
		end
		return obj
	end,
}
luau.load(fs.readFile("cab/Input.client.luau"), { environment = ui })()
do
	local panel = { Visible = false }
	local county = { FindFirstChild = function()
		return panel
	end }
	local gui = { FindFirstChild = function(_, name)
		return if name == "CountyMap" then county else nil
	end }
	local old = host.FindFirstChild
	host.FindFirstChild = function()
		return gui
	end
	services.UserInputService.GetFocusedTextBox = noop
	host.Character.SeatPart = {
		Name = "Cab", IsA = function(_, kind) return kind == "VehicleSeat" end,
		ThrottleFloat = 1, SteerFloat = -1,
	}
	for _, visible in { false, true, false } do
		panel.Visible = visible
		services.RunService.Heartbeat.fire(0.1)
		local expected = if visible then 0 else 1
		assert(drive.gas == expected and drive.turn == -expected, "map intercepted vehicle control incorrectly")
	end
	host.Character.SeatPart, host.FindFirstChild = nil, old
end
shown.fire(shop)
assert(not marker, "unrelated prompt showed fence")
for _, input in { "Touch", "Gamepad", "Keyboard" } do
	shown.fire(fence, input)
	assert(marker.Enabled and not marker.destroyed, "missing " .. input .. " preview")
	hidden.fire(fence)
	assert(marker.destroyed, "out of range preview")
end
shown.fire(fence)
local function previewAt(x, z)
	assert(
		marker.Enabled
			and not marker.destroyed
			and (marker.StudsOffsetWorldSpace + fence.Parent.Position - V(x, 4, z)).Magnitude < 0.001,
		"preview mismatch"
	)
end
loadCamp("STR1-12-0-0-100")
guest.Character.Position = picker.Parent.Position + V(60, 0, 0)
picker.Triggered.fire(guest)
assert(picker.ActionText == "Next site / SW", "remote player moved the survey")
for _, site in { { 122, -15, "East" }, { -122, 15, "West" }, { 15, 120, "SE" }, { -15, 120, "SW" } } do
	use(guest, picker)
	previewAt(site[1], site[2])
	assert(fence.ActionText == site[3] .. " fence / 3 scrap", "stale shared build label")
end
assert(root.scrap == 12 and root.barricades == 0, "charged for a survey")
host.Character.Position = fence.Parent.Position
fence.PromptButtonHoldBegan.fire(host)
use(guest, picker)
fence.Triggered.fire(host)
assert(root.scrap == 12 and root.barricades == 0, "stale hold bought a different site")
previewAt(122, -15)
fence.PromptButtonHoldBegan.fire(guest)
use(host, fence)
fence.Triggered.fire(guest)
assert(lastFence == ground(122, -15) and root.scrap == 9 and root.barricades == 1, "guest survey ignored")
previewAt(-15, 120)
use(host, picker)
previewAt(-122, 15)
use(guest, fence)
assert(root.scrap == 6 and root.barricades == 2 and picker.Enabled, "second shared build")
previewAt(-15, 120)
use(host, picker)
previewAt(15, 120)
loadCamp("STR1-6-49-2-90")
previewAt(-122, 15)
assert(fence.ActionText == "West fence / 3 scrap" and fence.ObjectText == "Workshop 2/4", "restore gate")
use(host, fence)
previewAt(15, 120)
assert(fence.ActionText == "SE fence / 3 scrap" and root.scrap == 3, "last gate")
assert(not picker.Enabled, "single remaining site still offers a choice")
use(guest, picker)
previewAt(15, 120)
use(guest, fence)
assert(marker.destroyed and not fence.FenceSite, "completed preview persisted")
assert(not fence.Enabled and fence.ObjectText == "Workshop 4/4" and root.scrap == 0, "completed fence")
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
		leave(crew[#crew])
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
		-- Lone Star Watch adds one gate armor for the rest of the session.
		local armor = if root.BullhornDefeated then 1 else 0
		assert(root.wave == stage and root.hull == 16 + armor and root.WaveDamage == 14 - armor and shop.Enabled, "colossus breach")
		use(host, restore)
		assert(host.code == "STR1-" .. root.scrap .. "-" .. stage .. "-4-" .. (16 + armor), "damaged checkpoint")
		loadCamp(host.code)
		use(host, shop)
		assert(root.hull == 25 and not shop.Enabled, "colossus recovery")
	end
	print("PASS waves 5 and 25", party, "players, Colossus breach, checkpoint and workshop recovery")
	local start = "STR1-7-49-4-1"
	-- A guest can start the next wave after the crew builds, without
	-- asking the host to return to the mailbox and replace a manual save.
	local manual = "STR1-10-49-3-1"
	loadCamp(manual)
	use(host, fence)
	assert(root.barricades == 4 and root.scrap == 7, "pre-wave fence missing")
	local peak, elapsed = 0, 0
	onFrame = function()
		elapsed += 0.3
		assert(elapsed < 90 and not shop.Enabled, "stalled wave or mid-wave patch")
		peak = math.max(peak, root.EastActive + root.SouthActive + root.WestActive)
	end
	use(host, wave)
	assert(root.wave == 0 and root.hull == 100 and root.barricades == 0 and root.WaveDamage == 1, "breach")
	assert(root.RecoveryPending == true and not wave.Enabled, "breach waits for the host")
	for _, candidate in remotes do
		if candidate.Name == "DepotRecovery" then
			candidate.OnServerEvent.fire(host, "Rebuild")
		end
	end
	assert(wave.Enabled and root.remaining == 0 and root.Incoming == 0 and not next(currentEnemies), "leaked boss")
	use(host, restore)
	assert(host.code == manual and host.backup == start, "lost unsaved work between save and pump")
	-- Another player can start a fresh wave immediately after the loss.
	-- Even if it clears before the host reaches the depot, retain the retry.
	local starter = crew[#crew]
	onFrame = function()
		for bot in currentEnemies do
			resolve(bot)
		end
	end
	use(starter, wave)
	assert(root.wave == 1 and root.remaining == 0, "fresh start after loss")
	if party > 1 then
		use(starter, restore)
		assert(starter.message:find("host") and not starter.backup, "guest received recovery control")
		local previous = host
		leave(previous)
		host = crew[1]
		join(actor(previous.UserId))
	end
	use(host, save)
	local recent = host.code
	use(host, restore)
	assert(host.code == recent and host.backup == start, "boss retry lost on fresh save or host change")
	loadCamp(host.backup)
	use(host, restore)
	assert(host.code == start and not host.backup and root.barricades == 4, "stale recovery option")
	assert(shop.Enabled and shop.ActionText:find("6 scrap"), "missing workshop patch")
	use(host, shop)
	use(host, shop)
	assert(root.hull == 25 and root.scrap == 1 and not shop.Enabled, "workshop recovery or duplicate charge")
	local calls, banners = {}, {}
	local awarded, total, frames, most, credited = 0, 0, 0, 0, 0
	host.Name = "Marta"
	onFrame = function()
		frames += 1
		assert(frames < 600, "stalled wave")
		local live = 0
		for _ in currentEnemies do
			live += 1
		end
		most = math.max(most, live)
		if root.Horn ~= "" then
			calls[root.Horn] = true
			if banners[#banners] ~= root.Horn then
				table.insert(banners, root.Horn)
			end
		end
		for bot, stats in currentEnemies do
			if bot.Role == "Bullhorn" and stats.hp > 4 then
				stats.hp -= 4
			else
				local before = root.scrap
				-- Credit the first three kills to a named finisher; the rest are sentry-style.
				if credited < 3 then
					stats.finisher = host
					credited += 1
				end
				resolve(bot)
				resolve(bot)
				total += 1
				awarded += root.scrap - before
			end
		end
	end
	use(host, wave)
	-- Tank Rats at 75%, then Stampede and Dog Boys together at 40%, once each.
	assert(#banners == 2 and banners[1] == "Tank Rats" and banners[2] == "Stampede + Dog Boys", "boss horns " .. table.concat(banners, " | "))
	-- Pacing sizes the finale; the field never holds more than the rig cap.
	assert(total == Pacing.budget(50, party) and most <= Pacing.maxActive, "boss completion")
	assert(root.wave == 50 and root.remaining == 0 and root.hull == 25, "boss completion")
	assert(root.BullhornDefeated == true and root.EndlessWatch == true, "finale flags")
	assert(
		root.scrap == 1 + awarded and awarded > 12 and next(currentEnemies) == nil and wave.Enabled,
		"cleanup and rewards"
	)
	use(host, restore)
	assert(host.code == "STR1-" .. (1 + awarded) .. "-50-4-25", "boss checkpoint")
	-- The victory code needs a held wave fifty, the host and a cooldown.
	assert(root.ResolutionSent == true, "resolution sent once")
	-- The victory card names only credited finishers, and only what was tracked.
	if party == 1 then
		assert(resolutionPayload and resolutionPayload.standout == "Top Watch this server: Marta (3 repelled)", resolutionPayload and resolutionPayload.standout)
	end
	local archive
	for _, candidate in remotes do
		if candidate.Name == "DepotResolution" then
			archive = candidate
		end
	end
	local victoryCode = "STR1-" .. (1 + awarded) .. "-50-4-25"
	host.code = nil
	archive.OnServerEvent.fire(host, "Code")
	assert(host.code == victoryCode and host.message == "Victory code. Copy and keep it.", "host victory code")
	host.code = nil
	archive.OnServerEvent.fire(host, "Code")
	assert(host.code == nil, "victory code cooldown")
	if party > 1 then
		local guest = crew[#crew]
		guest.code = nil
		advance(10)
		archive.OnServerEvent.fire(guest, "Code")
		assert(guest.code == nil, "guest cannot take the victory code")
	end
	advance(10)
	archive.OnServerEvent.fire(host, "Code")
	assert(host.code == victoryCode, "code returns after the cooldown")
	-- A restore below fifty re-arms the card and closes the code.
	loadCamp("STR1-5-10-4-60")
	assert(root.ResolutionSent == nil and root.wave == 10, "restore re-arms resolution")
	host.code = nil
	advance(10)
	archive.OnServerEvent.fire(host, "Code")
	assert(host.code == nil, "no victory code below wave fifty")
	loadCamp(victoryCode)
	print(
		"PASS wave 50",
		party,
		"players, restart, pre-loss restore, peak attackers before breach",
		peak,
		"first breach seconds",
		math.round(elapsed),
		"salvage",
		awarded
	)
end
print("PASS opening controls, seated guards, dispatch, late join, overrun, patch, victory and checkpoint")

-- A seated driver cannot operate the west road press. Trigger twice on foot.
local valve = put(root, "Valve", -1216, -551, 0, 1)
local changes, reset = {}, nil
env.task.delay = function(duration, callback)
	assert(duration == 90 and not reset, "duplicate claim")
	reset = callback
end
roadsideReward(valve, "Deadweight", "Run crusher / 4 scrap", function(active)
	table.insert(changes, active)
end)
local press = key("Deadweight")
local beforePress = root.scrap
host.Character.Sit = true
use(host, press)
assert(root.scrap == beforePress and #changes == 0, "used press from seat")
host.Character.Sit = false
use(host, press)
use(host, press)
assert(root.scrap == beforePress + 4 and #changes == 1 and changes[1] and not press.Enabled, "press reward")
reset()
assert(#changes == 2 and changes[2] == false and press.Enabled, "no restock")
print("PASS roadside crusher prompt, seated guard, single payout and visual reset")
