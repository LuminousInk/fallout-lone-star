-- Charter truth, founding doctrine, trade swaps and role abilities. Runs the
-- shipping Founders.install against stand-ins for the services it touches.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rb = require("@lune/roblox")
local Founders = require("../fresh/Founders")
local Doctrine = require("../fresh/Doctrine")
local Abilities = require("../fresh/Abilities")
local Pacts = require("../fresh/Pacts")
local Copy = require("../cab/CharterCopy")
local Round = require("../fresh/Round")

-- Client copy must name exactly what the server grants.
assert(Copy.trades[Copy.defaultTrade] == "Mechanic" and Copy.groups[Copy.defaultGroup] == "Settlers")
for i, ability in { "Line Flare", "Iron Brace", "Hot Patch" } do
	assert(Copy.perks[i]:find("Q " .. ability, 1, true))
end
local order = Copy.groups
assert(#order == 5 and table.concat(order, ",") == table.concat(Doctrine.order, ","), "group order")
for _, group in order do
	local choose, stats = Founders.new()
	local _, grant = choose(1, "Mechanic", group)
	assert(grant == Copy.grant[group], group .. " grant copy")
	local speed, hp = stats(1)
	local perk = Copy.crew[group]
	assert((tonumber(perk:match("^%+(%d+) speed")) or 0) == speed, group .. " speed copy")
	assert((tonumber(perk:match("^%+(%d+) health")) or 0) == hp, group .. " health copy")
	assert(Copy.doctrine[group] == Doctrine.copy(group), group .. " doctrine copy")
	-- A late joiner never reads about starting scrap.
	local late = Copy.details(group, true)
	assert(not late:lower():find("scrap") and not late:find("grant"), group .. " late joiner copy")
	local first = Copy.details(group, false)
	assert((first:find("Founding grant") ~= nil) == (Copy.grant[group] > 0), group .. " founding copy")
	assert(#Copy.note(true, group) <= 160 and Copy.note(true, group):find(group, 1, true), "late note")
end
assert(Copy.header(true, "Settlers") == "CHARTER ON FILE: SETTLERS", "header")
assert(Copy.header(false):find("FIRST TO CONFIRM"), "unfounded header")

-- Double confirm on a fresh server: first signature founds, second keeps its trade only.
local seconds = 0
local env = table.clone(rb)
env.os = {
	clock = function()
		return seconds
	end,
}
env.task = {
	spawn = function(fn, ...)
		fn(...)
	end,
}
local function signal()
	return {
		Connect = function(self, fn)
			self.fire = fn
		end,
	}
end
local remote
env.Instance = {
	new = function()
		remote = { OnServerEvent = signal(), notes = {} }
		function remote:FireClient(player, message)
			table.insert(self.notes, { player = player, message = message })
		end
		return remote
	end,
}
env.game = {
	GetService = function()
		return {
			FindFirstChild = function() end,
		}
	end,
}
env.script = { Parent = { Doctrine = Doctrine, Pacts = Pacts } }
env.require = function(module)
	return module
end
local install = luau.load(fs.readFile("fresh/Founders.luau"), { environment = env })().install
local attributes = {}
local root = {
	SetAttribute = function(_, key, value)
		attributes[key] = value
	end,
}
local playerSignal = signal()
local function humanoid()
	local h = { WalkSpeed = 16, MaxHealth = 100, Health = 100, Sit = false, attrs = {} }
	function h:GetAttribute(key)
		return self.attrs[key]
	end
	function h:SetAttribute(key, value)
		self.attrs[key] = value
	end
	return h
end
local crew = {}
local players = { PlayerAdded = playerSignal }
function players:GetPlayers()
	return crew
end
local function actor(id)
	local h = humanoid()
	local char = { pos = rb.Vector3.new(0, 0, 0) }
	function char:FindFirstChildOfClass()
		return h
	end
	function char:WaitForChild()
		return h
	end
	function char:GetPivot()
		return rb.CFrame.new(self.pos)
	end
	local p = { UserId = id, Parent = players, Character = char, attrs = {}, hum = h }
	function p:SetAttribute(key, value)
		self.attrs[key] = value
	end
	p.CharacterAdded = signal()
	table.insert(crew, p)
	return p
end
local state = Round.new()
local grants = {}
local workshop = { Enabled = true, MaxActivationDistance = 6, Parent = { Position = rb.Vector3.new(0, 0, 0) } }
local built = {}
local api
local found
local fell = false
local _, claimed = install(root, players, state, function(amount)
	table.insert(grants, amount)
end, workshop, function(site)
	table.insert(built, site)
	return "built"
end, function(group)
	found = group
end, function()
	return fell
end)
api = claimed
assert(attributes.CampFounded == false and attributes.FoundingGroup == nil, "fresh camp flag")
local one, two = actor(1), actor(2)
local fire = remote.OnServerEvent.fire
fire(one, "Join", "Scout", "Settlers")
fire(two, "Join", "Guard", "Raiders")
assert(attributes.CampFounded == true and attributes.FoundingGroup == "Settlers", "founding flag")
assert(#grants == 1 and grants[1] == 2, "founding scrap granted once")
assert(api.group() == "Settlers" and api.trade(one) == "Scout" and api.trade(two) == "Guard", "second packet kept trade only")
assert(one.attrs.Trade == "Scout" and two.attrs.Trade == "Guard", "trade attributes")
assert(Pacts.effects(0).hands == 1 and Pacts.effects(0).price == 1, "settlers doctrine hands")
local notes = remote.notes
assert(notes[1].message == "Charter filed: Settlers" and notes[2].message == "Charter on file: Settlers", "ratified notice")
-- Group bonus is per crew: Settlers have no flat bonus, Scout +3 speed, Guard +25 health.
assert(one.hum.WalkSpeed == 19 and two.hum.MaxHealth == 125, "trade passives")
-- Repeat joins change nothing.
fire(two, "Join", "Scout", "Pilgrims")
assert(api.trade(two) == "Guard" and #grants == 1, "repeat join")

-- Role swap only between waves, near the workshop, never the group.
state.remaining = 3
fire(two, "Role", "Mechanic")
assert(api.trade(two) == "Guard", "swap mid-wave")
state.remaining = 0
two.Character.pos = rb.Vector3.new(80, 0, 0)
fire(two, "Role", "Mechanic")
assert(api.trade(two) == "Guard", "swap away from the workshop")
two.Character.pos = rb.Vector3.new(2, 0, 0)
seconds += 1
fire(two, "Role", "Mechanic")
assert(api.trade(two) == "Mechanic" and two.attrs.Trade == "Mechanic", "swap between waves")
assert(two.hum.MaxHealth == 100 and two.hum.WalkSpeed == 16, "old passive removed")
seconds += 1
fire(two, "Role", "Nonsense")
assert(api.trade(two) == "Mechanic" and api.group() == "Settlers", "invalid swap")
-- A fallen yard takes no new trade, swap or build, and changes nothing.
do
	fell = true
	local tradeBefore, builtBefore, speedBefore = api.trade(two), #built, two.hum.WalkSpeed
	seconds += 1
	fire(two, "Role", "Scout")
	local newcomer = actor(3)
	fire(newcomer, "Join", "Scout", "Raiders")
	two.Character.pos = rb.Vector3.new(2, 0, 0)
	seconds += 1
	fire(one, "Build", 1, 0)
	assert(api.trade(two) == tradeBefore and two.hum.WalkSpeed == speedBefore, "no swap after the fall")
	assert(api.trade(newcomer) == nil and newcomer.attrs.Trade == nil, "no new trade after the fall")
	assert(#built == builtBefore, "no build after the fall")
	assert(attributes.FoundingGroup == "Settlers" and #grants == 1, "the charter on file is untouched")
	fell = false
end
local _, _, extra = (function()
	local choose, stats = Founders.new()
	choose(1, "Mechanic", "Settlers")
	return stats(1)
end)()
assert(extra == 1 and api.group() == "Settlers", "mechanic salvage bonus")
Pacts.setCharter(nil)

-- Doctrine numbers, one group at a time.
local function tracker(group)
	return Doctrine.tracker(function()
		return group
	end)
end
local raiders = tracker("Raiders")
local streak = 0
for _ = 1, 9 do
	streak += raiders.kill()
end
assert(streak == 3 and raiders.job(8) == 10, "raider streak and field jobs")
local pilgrims = tracker("Pilgrims")
assert(pilgrims.breach(14) == 7 and pilgrims.breach(14) == 14, "first breach halved once")
pilgrims.waveStart()
assert(pilgrims.breach(9) == 5, "first breach each wave")
local _, _, patch = pilgrims.cleared(50)
assert(patch == 20, "pilgrim patch")
local settlers = tracker("Settlers")
assert(select(1, settlers.cleared(97)) == 100 and select(2, settlers.cleared(50)) == 6, "settler dawn mend")
local traders = tracker("Traders")
assert(traders.repair(4) == 4 and (traders.repaired() or true) and traders.repair(4) == 3, "every second repair")
assert(traders.repair(1) == 1, "repair floor")
local soldiers = tracker("Soldiers")
assert(soldiers.protection(14) == 18 and soldiers.protection(3) == 4 and soldiers.warning() == 4, "soldier armor")
local none = tracker(nil)
assert(none.kill() == 0 and none.breach(11) == 11 and none.protection(9) == 9 and none.job(8) == 8, "no charter")
assert(Round.damage(Round.new(), "Wrecker", "South", 4) >= 1, "armor never erases a breach")
local full = Round.new()
full.barricades = 4
assert(Round.damage(full, "Scrapper", nil, 4) == 2 and Round.damage(full, "Scrapper", "South", 8) == 1, "damage floor")
assert(Round.damage(full, "Scrapper") == 6, "legacy math")

-- Traders margin reaches the quote through the pact effects.
Pacts.setCharter(Doctrine.effects("Traders"))
assert(math.abs(Pacts.effects(0).price - 1.2) < 1e-9, "trader price")
Pacts.setCharter(nil)
assert(Pacts.effects(0).price == 1 and Pacts.effects(0).hands == 0, "charter reset")
-- Settlers' extra hand lets a one-worker shop run a two-hand batch.
local Enterprise = require("../fresh/Enterprise")(Pacts)
local town = Enterprise.new()
town.workers = 1
local camp = Round.new()
camp.scrap = 40
local _, base = Enterprise.previewShift(town, camp, Pacts.effects(0))
Pacts.setCharter(Doctrine.effects("Settlers"))
local _, boosted = Enterprise.previewShift(town, camp, Pacts.effects(0))
Pacts.setCharter(nil)
assert(boosted > base, "settler hand raises shift output")

-- Ability rules: cooldown, grit cap, patch cap, role swaps.
local clock = 0
local core = Abilities.core(function()
	return clock
end)
assert(core.check(1, "Scout", true, false), "ready")
assert(not core.check(1, "Scout", false, false) and not core.check(1, "Scout", true, true), "dead or seated")
assert(not core.check(1, "Nobody", true, false), "no trade")
local ready = core.start(1, "Scout")
assert(ready == 22 and not core.check(1, "Scout", true, false), "cooldown")
clock = 21.9
assert(not core.check(1, "Scout", true, false), "early")
clock = 22
assert(core.check(1, "Scout", true, false), "recharged")
assert(core.start(2, "Guard") == 22 + 24 and core.start(3, "Mechanic") == 22 + 26, "role cooldowns")
local grit = 0
for _ = 1, 4 do
	grit = core.grit(grit, Abilities.brace.self)
end
assert(grit == 30, "four guards do not stack")
assert(core.grit(30, Abilities.brace.mate) == 30 and core.grit(0, Abilities.brace.mate) == 15, "teammate share")
for wave = 5, 6 do
	assert(core.canPatch(3, wave))
	core.patched(3, wave)
	assert(core.canPatch(3, wave))
	core.patched(3, wave)
	assert(not core.canPatch(3, wave), "per-wave patch cap")
end
for id = 10, 13 do
	core.patched(id, 7)
	core.patched(id, 7)
end
assert(not core.canPatch(10, 7) and not core.canPatch(13, 7), "four mechanics, eight patches total")
core.grantBonus(3)
assert(core.takeBonus(3) == 2 and core.takeBonus(3) == 0, "one-shot field bonus")
core.grantBonus(3)
clock += 21
assert(core.takeBonus(3) == 0, "bonus expires")
assert(core.canSwitch(0) and not core.canSwitch(4), "swap rule")
core.leave(3)
assert(core.canPatch(3, 7) and core.check(3, "Mechanic", true, false), "cleanup on leave")
-- Role inputs: what the client may press, and what the server does with it.
local RoleInput = require("../cab/RoleInput")
local function press(role, key, over)
	local ctx = { role = role, onFoot = true, typing = false, key = key, watching = false }
	for k, v in over or {} do
		ctx[k] = v
	end
	return RoleInput.decide(ctx)
end
for _, role in { "Scout", "Guard", "Mechanic" } do
	assert(press(role, "Q") == "use" and press(role, "ButtonL1") == "use", role .. " presses")
	assert(press(role, "Q", { onFoot = false }) == "pass", role .. " seated")
	assert(press(role, "Q", { typing = true }) == "pass", role .. " typing")
end
assert(press(nil, "Q") == "pass" and press("Nobody", "Q") == "pass", "no trade leaves Q alone")
assert(press("Guard", "ButtonL1", { watching = true }) == "pass" and press("Guard", "Q", { watching = true }) == "use", "Gate watch keeps L1")
assert(press("Guard", "E") == "pass" and press("Guard", "ButtonB") == "pass", "other keys pass")
assert(RoleInput.showButton("Scout", true, true, false) and RoleInput.showButton("Guard", true, false, true), "button for touch and gamepad")
assert(not RoleInput.showButton("Scout", false, true, false) and not RoleInput.showButton(nil, true, true, true) and not RoleInput.showButton("Mechanic", true, false, false), "button hides seated, trade-less and keyboard")

assert(press("Guard", "Q", { over = true }) == "pass" and press("Scout", "ButtonL1", { over = true }) == "pass", "no press after the fall")
assert(not RoleInput.showButton("Scout", true, true, true, true), "no button after the fall")
-- The server end of the same inputs, with the real Abilities.install.
do
	local serverNow = 100
	local aenv = table.clone(rb)
	aenv.os = { clock = function() return serverNow end }
	aenv.workspace = { GetServerTimeNow = function() return serverNow end }
	local delayed = {}
	aenv.task = { delay = function(seconds, fn) table.insert(delayed, { at = serverNow + seconds, fn = fn }) end }
	local abilityRemote
	aenv.Instance = { new = function()
		abilityRemote = { OnServerEvent = signal(), notes = {} }
		function abilityRemote:FireClient(player, message) table.insert(self.notes, { player = player, message = message }) end
		return abilityRemote
	end }
	aenv.game = { GetService = function() return {} end }
	local A = luau.load(fs.readFile("fresh/Abilities.luau"), { environment = aenv })()
	local crowd = { PlayerRemoving = signal() }
	function crowd:GetPlayers() return self.list end
	crowd.list = {}
	local function body(id, role, x)
		local hum = { Health = 100, WalkSpeed = 16, Sit = false, attrs = {} }
		function hum:GetAttribute(key) return self.attrs[key] end
		function hum:SetAttribute(key, value) self.attrs[key] = value end
		local char = { pos = rb.Vector3.new(x, 0, 0), Parent = true }
		hum.Parent = char
		function char:FindFirstChildOfClass() return hum end
		function char:FindFirstChild(name) return if name == "HumanoidRootPart" then {} else nil end
		function char:GetPivot() return rb.CFrame.new(self.pos) end
		local p = { UserId = id, Parent = crowd, Character = char, hum = hum, role = role, attrs = {} }
		function p:SetAttribute(key, value) self.attrs[key] = value end
		table.insert(crowd.list, p)
		return p
	end
	local camp = Round.new()
	camp.hull, camp.wave = 50, 7
	local foes = {}
	local function foe(x)
		local bot = { FindFirstChild = function() return { Position = rb.Vector3.new(x, 0, 0) } end }
		foes[bot] = { hp = 2, distance = 100 }
		return bot
	end
	local ended = false
	local near, mid, far = foe(6), foe(30), foe(80)
	local refills, repaints = {}, 0
	local installed = A.install({}, crowd, {
		state = camp,
		enemies = foes,
		trade = function(player) return player.role end,
		depot = rb.Vector3.new(0, 0, 0),
		over = function() return ended end,
		update = function() repaints += 1 end,
		store = { refill = function(player, floor) table.insert(refills, { player, floor }) end },
		target = function() return rb.Vector3.new(5, 0, 5) end,
	})
	local use = abilityRemote.OnServerEvent.fire
	local function last() return abilityRemote.notes[#abilityRemote.notes].message end
	-- Four Guards together: grit never exceeds 30 and never stacks across casters.
	local guards = { body(1, "Guard", 0), body(2, "Guard", 5), body(3, "Guard", 8), body(4, "Guard", 12) }
	local outsider = body(9, "Guard", 200)
	for _, guard in guards do
		use(guard, "Use")
	end
	for _, guard in guards do
		assert(guard.hum.attrs.Grit == 30 and guard.attrs.AbilityReadyAt == 100 + 24, "four guards: grit 30, ready at 124")
	end
	assert(outsider.hum.attrs.Grit == nil, "out of range gets nothing")
	-- Each of the four braces pushes the near mutant 3 studs back; the mid one is out of reach.
assert(foes[near].slow == 102.5 and foes[near].distance == 112 and foes[mid].slow == nil and foes[mid].distance == 100, "slow and push inside 9 studs only")
	use(guards[1], "Use")
	assert(last() == "Recharging", "cooldown message")
	use(guards[1], "Dance")
	assert(last() == "Recharging", "unknown action ignored")
	-- Dead and seated casters are refused without starting a cooldown.
	local scout = body(5, "Scout", 0)
	scout.hum.Health = 0
	use(scout, "Use")
	assert(last() == "Down" and scout.attrs.AbilityReadyAt == nil, "dead caster")
	scout.hum.Health, scout.hum.Sit = 100, true
	use(scout, "Use")
	assert(last() == "Leave the seat first" and scout.attrs.AbilityReadyAt == nil, "seated caster")
	scout.hum.Sit = false
	use(scout, "Use")
	assert(last() == "Line Flare" and scout.hum.WalkSpeed == 20, "flare speed")
	assert(foes[near].exposed == serverNow + 6 and foes[mid].exposed == serverNow + 6 and foes[far].exposed == nil, "flare marks inside 45 studs")
	assert(scout.attrs.FlarePoint == rb.Vector3.new(5, 0, 5) and scout.attrs.FlareUntil == serverNow + 6, "flare beacon")
	for _, entry in delayed do
		serverNow = math.max(serverNow, entry.at)
		entry.fn()
	end
	assert(scout.hum.WalkSpeed == 16, "flare speed ends")
	serverNow = 100
	-- Mechanic: hull mend near the depot, two a wave, then the field patch.
	local mechanic = body(6, "Mechanic", 3)
	use(mechanic, "Use")
	assert(last() == "Hot Patch" and camp.hull == 58 and repaints == 1, "first mend")
	serverNow += 27
	use(mechanic, "Use")
	assert(camp.hull == 66, "second mend")
	serverNow += 27
	use(mechanic, "Use")
	assert(last() == "Hull patches spent this wave" and camp.hull == 66, "third mend refused")
	camp.wave = 8
	serverNow += 1
	use(mechanic, "Use")
	assert(camp.hull == 74, "a new wave resets the cap")
	camp.hull = 100
	serverNow += 27
	use(mechanic, "Use")
	assert(last() == "Camp hull is sound", "nothing to mend")
	-- In the field: a small ammo floor and one +2 scrap claim inside 20 seconds.
	mechanic.Character.pos = rb.Vector3.new(500, 0, 0)
	serverNow += 1
	use(mechanic, "Use")
	assert(#refills == 1 and refills[1][1] == mechanic and refills[1][2] == 2, "field refill")
	assert(installed.takeBonus(6) == 2 and installed.takeBonus(6) == 0, "one bonus claim")
	serverNow += 27
	use(mechanic, "Use")
	serverNow += 21
	assert(installed.takeBonus(6) == 0, "bonus expired")
	-- No power works once the yard has fallen: not one effect, whatever the trade.
	ended = true
	local hullBefore, repaintsBefore, refillsBefore = camp.hull, repaints, #refills
	camp.hull = 50
	for _, caster in { guards[1], scout, mechanic } do
		serverNow += 30
		local count = #abilityRemote.notes
		local gritBefore = caster.hum.attrs.Grit
		local speedBefore = caster.hum.WalkSpeed
		use(caster, "Use")
		assert(#abilityRemote.notes == count + 1 and last() == "Game over", caster.role .. " power after the fall")
		assert(caster.hum.attrs.Grit == gritBefore and caster.hum.WalkSpeed == speedBefore, "no effect after the fall")
	end
	assert(camp.hull == 50 and repaints == repaintsBefore and #refills == refillsBefore, "no mend or refill after the fall")
	camp.hull = hullBefore
	ended = false
	crowd.PlayerRemoving.fire(mechanic)
	assert(installed.core.canPatch(6, 8), "removed player's counters cleared")
	use(body(7, "Nobody", 0), "Use")
	assert(last() == "No trade", "no trade")
	local gone = body(8, "Guard", 0)
	gone.Parent = nil
	local count = #abilityRemote.notes
	use(gone, "Use")
	assert(#abilityRemote.notes == count, "players who left are ignored")
end
print("PASS charter copy truth, one founding grant, 5 doctrines, trade swaps, ability cooldowns and 4-stack caps")
