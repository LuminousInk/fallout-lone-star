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
	if key == "RoadStock" then
		return storage
	end
	if key ~= "Flatbed" and key ~= "Chair" and key ~= "Lamp" and key ~= "Toolbox" and key ~= "Cargo" then
		return nil
	end
	return {
		GetAttribute = function()
			return V(6, 6, 10)
		end,
		Clone = function()
			local copy = {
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
