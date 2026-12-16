local Freight = require("../fresh/TruckFreight")
local Round = require("../fresh/Round")
local E = require("../fresh/Enterprise")(require("../fresh/Pacts"))
local t, state = E.new(), Round.new()
local codec = E.codec(t, Round)
local slots = { [8] = { x = 0, z = 0 } }
local ready, created, removed = false, 0, 0
local g = {
	sample = function(x)
		if ready then
			return {}, { Y = 1 }, { Name = if x < 45 then "Water" else "Sand" }
		end
	end,
	put = function(_, _, x, z)
		assert(x == 60 and z == 32, "marker outside dry shoulder")
		created += 1
		return {
			Destroy = function()
				removed += 1
			end,
		}
	end,
}
local press
local function prompt(_, _, _, callback)
	press = callback
	return {}
end
local refresh = Freight.detour({}, slots, g, prompt)
E.clear(t, 6)
state.wave, t.goods = 1, 2
local function repair(hub, day)
	assert(E.terms(t, hub, day).delay == 20, "stale bypass callback")
	t.detourDay = day
	refresh(0, day)
end
refresh(1, 2, repair)
assert(created == 0, "spawn before terrain")
ready = true
refresh(1, 2, repair)
refresh(1, 2, repair)
assert(created == 1, "duplicate marker")
assert(E.work(t, state, "dispatch", 1, { 2800 }), "dispatch blocked")
local before = codec.save(state)
local original = t.trip
press()
press()
assert(removed == 1 and t.trip == original and t.eta == original, "delivered early")
local terms = E.terms(t, 1, 2)
local _, trip = E.quote(t, 2800, false, 1, terms)
assert(not terms.dust and terms.delay == 0 and trip == original - 20, "delay not removed")
assert(before == codec.save(state), "checkpoint mutated")
assert(E.terms(t, 1, 6).delay == 20, "detour carried across days")
codec.restore(state, assert(codec.load(before), "save rejected"))
assert(E.terms(t, 1, 2).delay == 20, "detour leaked on restore")
local stale = press
refresh(1, 2, repair)
stale()
assert(removed == 1, "old prompt cleared new marker")
refresh(0, 3)
assert(removed == 2, "marker retained after storm")
print("PASS detour terrain retry, dry shoulder, duplicate and stale prompts, trip pricing and restore")
