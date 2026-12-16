local fs = require("@lune/fs")
local load = require("@lune/luau").load
local E = require("../fresh/Enterprise")(require("../fresh/Pacts"))
local town, state = E.new(), require("../fresh/Round").new()
state.scrap = 0
local scene = {
	GetServerTimeNow = function()
		return 100
	end,
}
local box = {
	GetAttribute = function() return nil end,
	IsDescendantOf = function(_, parent)
		return parent == scene
	end,
}
local prompts, pending = {}, {}
local function prompt(_, _, label, callback)
	local key = {
		Enabled = true,
		ActionText = label,
		trigger = callback,
		IsDescendantOf = function(_, parent)
			return parent == box
		end,
	}
	table.insert(prompts, key)
	return key
end
local env = {
	workspace = scene,
	task = {
		delay = function(seconds, callback)
			assert(seconds == 90, "cooldown length")
			table.insert(pending, callback)
		end,
	},
	Enum = { KeyCode = { F = "F", ButtonB = "B" } },
	Vector2 = {
		new = function(_, y)
			return y
		end,
	},
	prompt = prompt,
	grant = function(amount)
		state.scrap += amount
	end,
}
env.salvageClaim = load(fs.readFile("fresh/SalvageClaim.luau"), { environment = env })()
local api, updates, denied, paid = {}, 0, nil, 0
local methods = assert(
	fs.readFile("fresh/Commerce.luau"):match("(function api.mine%(%).-function api.recoverFind.-\n\tend)"),
	"commerce methods"
)
load(
	methods,
	{
		environment = {
			api = api,
			E = E,
			town = town,
			state = state,
			update = function()
				updates += 1
			end,
			event = {
				FireClient = function(_, player)
					denied = player
				end,
				FireAllClients = function()
					paid += 1
				end,
			},
		},
	}
)()
env.commerce = api
local callback = assert(
	fs.readFile("fresh/Loop.luau"):match("(function%(box, location, action, onCycle.-\n\tend), function%(zone"),
	"crate callback"
)
local reward = load("return " .. callback, { environment = env })()
local spent, deadline
reward(box, "Ranch", "4 scrap", function(empty, untilTime)
	spent, deadline = empty, untilTime
end, "palo_pinto_ranch", "6 reserve")
local first, other = prompts[1], prompts[2]
assert(other.KeyboardKeyCode == "F" and other.UIOffset == -86, "distinct prompt")
other.trigger("guest", other)
assert(denied == "guest" and not spent and #pending == 0 and first.Enabled and other.Enabled, "denial spent claim")
town.plots = E.layout(town) + 1024
other.trigger("host", other)
assert(town.reserve == 6 and updates == 1 and paid == 1 and state.scrap == 0, "alternate payout")
assert(spent and deadline == 190 and not first.Enabled and not other.Enabled, "shared cooldown")
first.Enabled = true
first.trigger("guest", first)
assert(state.scrap == 0 and #pending == 1, "duplicate claim")
table.remove(pending)()
assert(spent == false and not deadline and first.Enabled and other.Enabled, "reset")
state.scrap = 999996
first.trigger("guest", first)
assert(state.scrap == 999996 and not spent and #pending == 0 and other.Enabled, "partial scrap consumed the cache")
state.scrap = 0
first.trigger("guest", first)
assert(state.scrap == 4 and town.reserve == 6 and not other.Enabled, "default payout")
reward(box, "Rust-Maw Mill")
assert(#prompts == 3, "mine has one action")
prompts[3].trigger("host", prompts[3])
assert(state.scrap == 8 and town.ore == 1, "mine payout")
print("PASS salvage choice / denial, shared cooldown, alternate, scrap, mine")

local V = require("@lune/roblox").Vector3.new
box.GetAttribute = function(_, key)
	return key == "Indoor"
end
env.RaycastParams = {
	new = function()
		return {}
	end,
}
env.Enum.RaycastFilterType = { Exclude = "Exclude" }
local wall = true
scene.Raycast = function()
	return wall
end
load("return " .. callback, { environment = env })()(box, "Freight salvage", "Strip parts")
local indoor = prompts[4]
indoor.Parent = { Position = V(0, 0, 0) }
local head = { Position = V(0, 0, 3) }
local actor = { Character = {
	FindFirstChild = function()
		return head
	end,
} }
assert(indoor.RequiresLineOfSight == false and indoor.MaxActivationDistance == 6)
indoor.trigger(actor, indoor)
assert(indoor.Enabled and state.scrap == 8, "claim through wall")
wall = false
head.Position = V(0, 0, 11)
indoor.trigger(actor, indoor)
assert(indoor.Enabled and state.scrap == 8, "claim out of range")
head.Position = V(0, 0, 3)
indoor.trigger(actor, indoor)
assert(not indoor.Enabled and state.scrap == 12, "accessible cache denied")
print("PASS indoor cache wall, range, payout and cooldown")
