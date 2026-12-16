local Pacts = require("../fresh/Pacts")
local E = require("../fresh/Enterprise")(Pacts)
local Round = require("../fresh/Round")
local function camp(standing)
	local town = E.new()
	town.goods = 20
	for i = 1, 8 do
		E.clear(town, i)
		for _ = 2, standing[i] or 1 do
			assert(E.relations(town, Round.new(), i, true), "aid")
		end
	end
	return town
end

local t = camp({ [6] = 3 })
local snapshot = table.clone(t)
assert(E.reliefImpact(t, 6, 3) == "Call repairs / -1 hull per win, Goods to Last Exit bonus ends", "missing loss")
local almost = camp({ [6] = 2 })
local change = E.reliefImpact(almost, 6, 3)
assert(change:find("Goods to Last Exit +5 Caps", 1, true) and change:find("bonus ends"), "aid and repair previews")
assert(E.trust(almost, 6) == 2 and E.order(almost, 3).premium == 3, "preview changed terms")
almost.allies = 2
assert(E.reliefImpact(almost, 6, 3) == "", "rival benefits")
assert(
	E.pactImpact(t, 2, 3)
		== "Trust repairs -1 hull per win / Last Exit counter +1 Cap / Goods to Last Exit bonus -5 Caps on new loads today",
	"all losses"
)
for key, value in t do
	assert(snapshot[key] == value, "mutated " .. key)
end
for key, value in snapshot do
	assert(t[key] == value, "missing " .. key)
end
assert(E.pactImpact(t, 6, 3) == "", "friendly signing")
t.allies = 2
assert(E.pactImpact(t, 6, 3) == "", "illegal signing")
assert(E.pactImpact(t, 3, 3) == "", "already lost")
assert(E.pactImpact(camp({}), 1, 3) == "", "no earned perks")

local shared = camp({ [4] = 3, [5] = 3 })
assert(E.pactImpact(shared, 3, 4) == "Trust repairs -1 hull per win", "replacement sponsor kept terms")
local reduced = camp({ [4] = 2, [5] = 3 })
assert(
	E.pactImpact(reduced, 3, 4):find("Ore to Wattz bonus -2 Caps", 1, true),
	"same route, smaller premium"
)
local moved = camp({ [5] = 2 })
assert(E.order(moved, 3).hub == 2, "initial destination")
assert(
	E.pactImpact(moved, 1, 3) == "Ore to Wattz bonus -3 Caps on new loads today",
	"rival buyer rerouted order"
)
moved.allies = 1
assert(E.order(moved, 3).hub ~= 2, "buyer did not change")
print("PASS pact tradeoffs, shared sponsors, partial loss, changed destination, no mutation")
