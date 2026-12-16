local E = require("../fresh/Enterprise")(require("../fresh/Pacts"))
local Round = require("../fresh/Round")

local function unchanged(actual, expected)
	for key, value in expected do
		assert(actual[key] == value, "unexpected change to " .. key)
	end
	for key in actual do
		assert(expected[key] ~= nil, "unexpected field " .. key)
	end
end

local function check(remaining, hull, militia, gates, gain)
	local town, state = E.new(), Round.new()
	town.militia = militia
	if remaining == 2 then
		town.ammo, state.scrap = 10, 10
	else
		town.ammo = 0
	end
	state.remaining, state.hull, state.barricades = remaining, hull, gates
	local previous, expected = table.clone(town), table.clone(state)
	expected.hull += gain
	assert(E.fieldPatch(town, state) == gain, "incorrect repair amount")
	unchanged(town, previous)
	unchanged(state, expected)
end

check(0, 20, 4, 4, 0)
check(1, 0, 4, 4, 0)
check(1, 1, 4, 4, 8)
check(1, 50, 1, 4, 2)
check(1, 51, 4, 4, 0)
check(2, 35, 0, 4, 0)
check(2, 35, 4, 0, 0)
check(2, 35, 3, 2, 4)
check(2, 35, 2, 3, 4)
check(2, 35, 5, 5, 8)
print("PASS field patch / live wave, hull thresholds, staffed gates and unchanged inventory")
