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
local _, claimed = install(root, players, state, function(amount)
	table.insert(grants, amount)
end, workshop, function(site)
	table.insert(built, site)
	return "built"
end, function(group)
	found = group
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
print("PASS charter copy truth, one founding grant, 5 doctrines, trade swaps, ability cooldowns and 4-stack caps")
