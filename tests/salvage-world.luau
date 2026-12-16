-- Exercise the real tile callback, not just the survey's list of points.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rb = require("@lune/roblox")
local env = table.clone(rb)
local calls, instances = {}, {}
local V = rb.Vector3.new
local function recipe(place)
	place("Toolbox", -330, 35, 0)
	place("Cargo", -460, 35, 0)
	place("Flatbed", 30, 35, 30)
	place("Lamp", 42, 40, -18)
	place("Chair", 78, 40, 15)
	place("Flatbed", 46, 95, 45)
end
local storage = {}
local function lookup(_, key)
	if key == "RoadStock" or key == "BlockStock" then
		return storage
	end
	if
		key ~= "Walkup"
		and key ~= "Pickup"
		and key ~= "Buggy"
		and key ~= "Flatbed"
		and key ~= "Chair"
		and key ~= "Lamp"
		and key ~= "Toolbox"
		and key ~= "Cargo"
	then
		return nil
	end
	return {
		GetAttribute = function()
			return V(6, 6, 10)
		end,
		Clone = function()
			local copy = {
				SetAttribute = function() end,
				GetChildren = function()
					return {}
				end,
				ScaleTo = function(_, s)
					assert(s > 0, "zero scale")
				end,
				PivotTo = function(_, cf)
					calls[key] = cf
				end,
			}
			table.insert(instances, copy)
			return copy
		end,
	}
end
storage.FindFirstChild = lookup
storage.Salvage = storage
env.game = {
	GetService = function()
		return storage
	end,
}
env.OverlapParams = {
	new = function()
		return {}
	end,
}
env.Instance = {
	new = function()
		return { SetAttribute = function() end }
	end,
}
env.task = {
	defer = function(fn)
		fn()
	end,
	wait = function() end,
}
env.script = {
	Parent = {
		BlockRooms = { stock = {}, furnish = function() end },
		WattzMarket = function() end,
		TradeCamp = function() end,
		ScrapHeap = function() end,
		CountyBlocks = require("../fresh/CountyBlocks"),
		RecoveryBays = require("../fresh/RecoveryBays"),
		SalvageRoutes = function() end,
		SalvageDistricts = recipe,
		SalvageStreets = function() end,
		SalvageIndustry = function() end,
		SalvageHomes = function() end,
		SalvageCorridors = function() end,
	},
}
env.require = function(v)
	return v
end
env.workspace = {
	GetPartBoundsInBox = function(_, cf)
		return if cf.X > 65 then { 1 } else {}
	end,
}
local function sample(x, z)
	return V(x, 11 + 0.1 * x + 0.03 * z, z),
		V(-0.1, 1, -0.03).Unit,
		if z > 80 then rb.Enum.Material.Water else rb.Enum.Material.Sand
end
local factory = luau.load(fs.readFile("fresh/SalvageWorld.luau"), { environment = env })()
local visit, protect, connect = factory({}, { sample = sample }, {}, { roads = {} }, function()
	return 400
end, function()
	return false
end)
local clear = protect(0, 0, function()
	return false, 4
end)
assert(clear(30, 35, 1), "tree could grow through truck")
local blocked, edge = clear(114, 105, 1)
assert(not blocked and edge == 4, "lost existing shoulder restrictions")
visit(1, 0)
assert(#instances == 0, "wrong tile")
visit(0, 0)
visit(0, 0)
assert(#instances == 2 and calls.Flatbed and calls.Lamp, "missed, duplicated, wet or blocked placement")
assert(calls.Flatbed.UpVector:Dot(V(-0.1, 1, -0.03).Unit) > 0.999, "grade")
assert(calls.Lamp.UpVector.Y > 0.999, "leaning light")
assert(math.abs(calls.Flatbed.Y - 15.05) < 0.4, "floating or buried truck")
print("PASS tilted ground, upright light, collision, water and once-only streaming")

local bound = {}
local function bind(box, label, action)
	assert(not bound[box.Name] and label and action == "Strip parts / 4 scrap")
	bound[box.Name] = true
end
visit(-3, 0)
assert(not bound.Toolbox)
connect(bind)
assert(bound.Toolbox and not bound.Cargo)
visit(-4, 0)
connect(bind)
assert(bound.Cargo)
print("PASS early and late freight caches bind once")

-- Reject the first parking candidate in each district. Visit the surviving
-- tiles twice, in reverse order, to catch duplicate vehicle registrations.
local slots =
	require("../fresh/Slots")(luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = env })())
local roads = require("../fresh/Plan")(slots).roads
local rail = require("../fresh/Mainline")
local bays = env.script.Parent.RecoveryBays
local coords, blockedFirst, spawned = {}, {}, {}
bays(slots, function(_, x, z, _, id)
	table.insert(coords, { math.floor(x / 128), math.floor(z / 128) })
	blockedFirst[id] = blockedFirst[id] or x
	return true
end, function() end)
env.Instance.new = function()
	return {
		SetAttribute = function() end,
		GetAttribute = function(_, k)
			return if k == "FleetUpgrade" then "Hauler" else true
		end,
	}
end
env.workspace.GetPartBoundsInBox = function()
	return {}
end
local visitBays = factory(
	{},
	{
		sample = function(x, z)
			return V(x, 3, z), V(0, 1, 0), rb.Enum.Material.Sand
		end,
		put = function(_, name)
			return {
				Name = name,
				SetAttribute = function(self, k, v)
					self[k] = v
				end,
			}
		end,
	},
	slots,
	{ roads = roads },
	rail,
	function(x)
		for _, first in blockedFirst do
			if first == x then
				return true
			end
		end
		return false
	end,
	function(body)
		local key = body.RecoveryDistrict
		assert(key and not spawned[key] and body.FleetUpgrade == "Hauler" and body.RaceCircuit)
		spawned[key] = true
	end
)
for i = #coords, 1, -1 do
	visitBays(table.unpack(coords[i]))
	visitBays(table.unpack(coords[i]))
end
for _, i in { 2, 3, 4, 6, 7, 8, 9 } do
	assert(spawned[slots[i].key], slots[i].key)
end
print("PASS seven recovery bays, alternate parking, no duplicates and late fleet tuning")

-- The footprint lies across both tile seams. Do not sample a missing
-- neighbour, and do not create the fallback after the primary is built.
env.script.Parent.CountyBlocks = {
	types = { Walkup = true },
	survey = function(_, add)
		assert(add("Walkup", 127, 127, 0, "test"))
		assert(add("Walkup", 330, 330, 0, "test"))
	end,
}
env.script.Parent.SalvageDistricts = function() end
local blockFactory = luau.load(fs.readFile("fresh/SalvageWorld.luau"), { environment = env })()
local probes = 0
local stream = blockFactory({}, {
	sample = function(x, z)
		probes += 1
		return V(x, 5, z), V(0, 1, 0), rb.Enum.Material.Sand
	end,
}, {}, { roads = {} }, function()
	return 600
end, function()
	return false
end)
stream(0, 0)
stream(0, 1)
stream(1, 1)
assert(probes == 0, "incomplete footprint was sampled")
stream(1, 0)
stream(2, 2)
assert(probes == 9 and calls.Walkup.X == 127, "missing or duplicate building")
print("PASS four-tile foundation and alternate lot suppression")
