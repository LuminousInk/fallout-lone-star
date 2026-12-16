local rb = require("@lune/roblox")
local F = rb.CFrame
local function signal()
	local s = {}
	function s:Connect(fn)
		s.fire = fn
		return {
			Disconnect = function()
				s.fire = nil
			end,
		}
	end
	s.Once = s.Connect
	return s
end
local added, removed = signal(), signal()
local world, root, players = {}, { Destroying = signal() }, {}
local function npc(role, index, position)
	local model =
		{ DistrictRole = role, DistrictFaction = index, at = position or F.new(), parent = root, tagged = true }
	function model:GetAttribute(key)
		return self[key]
	end
	function model:IsA(class)
		return class == "Model"
	end
	function model:IsDescendantOf(ancestor)
		return self.parent == ancestor or (self.parent and ancestor == world)
	end
	function model:GetPivot()
		return self.at
	end
	function model:HasTag(name)
		return self.tagged and name == "DistrictStaff"
	end
	return model
end
local first = npc("Recorder examiner", 1)
local services = {
	Players = players,
	CollectionService = {
		GetInstanceAddedSignal = function()
			return added
		end,
		GetInstanceRemovedSignal = function()
			return removed
		end,
		GetTagged = function()
			return { first, npc("Evacuee 1", 1), npc("Ward medic", 1) }
		end,
	},
}
local factory = require("@lune/luau").load(require("@lune/fs").readFile("fresh/DistrictRelief.luau"), {
	environment = {
		game = {
			GetService = function(_, name)
				return services[name]
			end,
		},
		Enum = rb.Enum,
		workspace = world,
	},
})()
local h, char = { Health = 100 }, { Parent = world, at = F.new() }
function char:FindFirstChildOfClass()
	return h
end
function char:GetPivot()
	return self.at
end
local player = { Parent = players, Character = char }
local count, opens = 0, 0
local function prompt(model, title, action, callback, range)
	assert(title == model.DistrictRole and action == "District relief" and range == 10, "wrong interaction")
	count += 1
	local key = { Enabled = true, use = callback }
	function key:IsDescendantOf(target)
		return target == model and not self.dead
	end
	function key:Destroy()
		assert(not self.dead, "double cleanup")
		count -= 1
		self.dead = true
	end
	model.key = key
	return key
end
local factions = require("../fresh/Pacts").list
local event = { Destroying = signal() }
function event:SetAttribute(k,v)
	self[k] = v
end
function event:FireClient(who, msg, show, page, index)
	assert(who == player and msg == "" and show and page == 3 and index == 1, "wrong relief row")
	opens += 1
end
local check = factory(root, prompt, event, factions)
added.fire(first)
local other = npc("Courier", 2)
other.parent = {}
added.fire(other)
assert(count == 1 and check(player, 1) and not check(player, 2), "invalid role, duplicate or foreign root")
assert(first.key.KeyboardKeyCode == rb.Enum.KeyCode.K and first.key.GamepadKeyCode == rb.Enum.KeyCode.DPadLeft, "keys")
char.at = F.new(6, 8, 0)
first.key.use(player)
char.at = F.new(6, 8.1, 0)
first.key.use(player)
assert(opens == 1 and not check(player, 1), "server range")
char.at = F.new()
for field, value in { Health = 0, Sit = true, SeatPart = {} } do
	local old = h[field]
	h[field] = value
	first.key.use(player)
	assert(not check(player, 1), "unavailable visitor")
	h[field] = old
end
first.tagged = false
assert(not check(player, 1), "tag removal")
removed.fire(first)
assert(count == 0, "prompt retained")
for index, names in
	{
		{ "Fleet mechanic" },
		{ "Courier", "Radio operator" },
		{ "Ward medic" },
		{ "Dock operator" },
		{ "Sorter", "Tank operator" },
		{ "Dispatcher", "Tire hand" },
		{ "Shipping clerk", "Attendant" },
	}
do
	for _, name in names do
		local model = npc(name, index)
		added.fire(model)
		assert(check(player, index), name)
		local suffix = factions[index].key
		assert(event["ReliefRole_" .. suffix] == name and event["ReliefPoint_" .. suffix] == model.at.Position, "post pin")
		first.key.use(player)
		model.parent = nil
		assert(not check(player, index), "detached visitor")
		removed.fire(model)
		assert(not event["ReliefPoint_" .. suffix] and not event["ReliefRole_" .. suffix], "stale post pin")
	end
end
assert(opens == 1, "stale callback")
local old = npc("Dispatcher", 6)
added.fire(old)
added.fire(npc("Tire hand", 6))
removed.fire(old)
assert(event.ReliefRole_loop == "Tire hand", "late removal cleared the new crew")
event.Destroying.fire()
assert(count == 0 and not added.fire and not removed.fire and not root.Destroying.fire, "event leak")
factory(root, prompt, event, factions)
root.Destroying.fire()
assert(count == 0 and not event.Destroying.fire, "root leak")
print("PASS district relief / 12 staff roles, range, health, stale prompts, cleanup")
