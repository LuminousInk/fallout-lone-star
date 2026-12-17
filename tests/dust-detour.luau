local Freight = require("../fresh/TruckFreight")
local Round = require("../fresh/Round")
local E = require("../fresh/Enterprise")(require("../fresh/Pacts"))
local t, state = E.new(), Round.new()
local codec = E.codec(t, Round)
local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local slots = require("../fresh/Slots")(
	luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
)
local roads = require("../fresh/Plan")(slots).roads

local ready, created, removed = false, 0, 0
local loading = false
local active = {}
local g = {
	sample = function(x)
		if ready then
			return {}, { Y = 1 }, { Name = if loading or x < 1665 then "Sand" else "Water" }
		end
	end,
	put = function(parent, kind, x, z, yaw, _, mode)
		assert(not active[kind], "duplicate " .. kind)
		local item = { x = x, z = z, yaw = yaw }
		if kind == "StreetBarrel" then
			created += 1
			function item:Destroy()
				removed += 1
				table.clear(active)
			end
		else
			assert(parent == active.StreetBarrel and (mode == "scatter" or kind == "Meter" and mode == "upright"), "freight blocking lane or leaking")
		end
		active[kind] = item
		return item
	end,
}
local press, finish
local function prompt(model, _, _, callback)
	if model == active.StreetBarrel then
		press = callback
	else
		finish = callback
	end
	return {}
end
local refresh = Freight.detour({}, slots, g, prompt)
E.clear(t, 6)
state.wave, t.goods = 1, 2
local function repair(hub, day)
	assert(E.terms(t, hub, day).delay == 20, "stale bypass callback")
	t.detourDay = day
	refresh(0, day, repair, hub)
end
refresh(1, 2, repair)
assert(created == 0, "spawn before terrain")
ready = true
local px, pz = refresh(1, 2, repair)
local againX, againZ = refresh(1, 2, repair)
assert(px == active.StreetBarrel.x and pz == active.StreetBarrel.z and px == againX and pz == againZ, "route marker drift")
assert(active.StreetBarrel.x < 1665 and created == 1, "duplicate marker")
assert(E.work(t, state, "dispatch", 1, { 2800 }), "dispatch blocked")
local before = codec.save(state)
local original = t.trip
finish()
assert(not t.detourDay, "signal skipped the survey")
press()
press()
local x2, z2, step = refresh(1, 2, repair)
assert(step == 2 and x2 == active.Meter.x and z2 == active.Meter.z and not t.detourDay, "missing second stage")
finish()
finish()
assert(removed == 1 and t.trip == original and t.eta == original, "delivered early")
local terms = E.terms(t, 1, 2)
local _, trip = E.quote(t, 2800, false, 1, terms)
assert(not terms.dust and terms.delay == 0 and trip == original - 20, "delay not removed")
assert(before == codec.save(state), "checkpoint mutated")
assert(E.terms(t, 1, 6).delay == 20, "detour carried across days")
codec.restore(state, assert(codec.load(before), "save rejected"))
assert(E.terms(t, 1, 2).delay == 20, "detour leaked on restore")
local stale = press
assert(created == 2 and active.StreetBarrel.Name == "Freight lane open", "repair did not reopen")
refresh(1, 2, repair)
stale()
assert(removed == 2 and not active.Pickup, "old prompt cleared new marker")
refresh(0, 3)
assert(removed == 3, "marker retained after storm")
-- Reproduce the occupied short lanes seen in the loaded Last Exit district.
local originalSample = g.sample
g.sample = function(_, z)
	return {}, { Y = 1 }, { Name = if z < 1430 then "Sand" else "Water" }
end
local northX, northZ = refresh(1, 2, repair)
assert(northX and northZ < 1430 and active.Meter.z < northZ - 45, "no approach north of the flyover")
refresh(0, 3)
g.sample = originalSample
local route = require("../cab/Route")
for hub = 1, 4 do
	local x, z, radius = Freight.zone(slots, hub)
	local path = route.itinerary({ districts = slots, roads = roads }, { x = x, z = z, kind = "wilderness", hub = hub })
	local start = path[#path - 1]
	if hub == 4 then
		start = path[#path - 2]
	end
	local dx, dz = x - start.x, z - start.z
	local length = math.sqrt(dx * dx + dz * dz)
	dx, dz = dx / length, dz / length
	loading = false
	ready = false
	refresh(0, hub + 3, repair, hub)
	assert(not active.StreetBarrel, "early marker")
	loading = true
	ready = true
	refresh(0, hub + 3, repair, hub)
	refresh(0, hub + 3, repair, hub)
	local truck = active.Pickup
	assert(truck and active.Crate, "missing freight")
	local across = math.abs((truck.x - x) * dz - (truck.z - z) * dx)
	assert(across >= radius + 6, "truck in unloading zone")
	local angle = math.rad(truck.yaw)
	assert(math.abs(dx * math.sin(angle) + dz * math.cos(angle)) > 0.99, "truck skewed across lane")
	refresh(0, hub + 4, repair, 0)
	assert(not next(active), "marker or freight retained across days")
end
print("PASS dust detour, frozen manifest, dry placement, restored traffic at four buyers, reset")
