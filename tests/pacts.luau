local Pacts = require("../fresh/Pacts")
local keys = { "webb", "phantom", "mission", "wattz", "perdido", "loop", "sinkhole" }
assert(#Pacts.list == 7, "Faction count")
for index, pact in Pacts.list do
	assert(pact.key == keys[index] and pact.stat == string.sub("SPECIAL", index, index), "SPECIAL mapping")
end

-- Independent matrix check for every representable signing history.
local function expected(digits)
	if digits:find("[089]") or digits:find("(%d).*%1") or digits:find("7.*4") then
		return false
	end
	for _, pair in { "14", "26", "35" } do
		if digits:find(pair:sub(1, 1)) and digits:find(pair:sub(2)) then
			return false
		end
	end
	return true
end

for order = 0, 9999 do
	local digits = order == 0 and "" or tostring(order)
	local valid = expected(digits)
	assert(Pacts.valid(order) == valid, digits)
	if valid then
		for index = 1, 7 do
			local digit = tostring(index)
			assert(Pacts.has(order, index) == (digits:find(digit) ~= nil), digits)
			local can, reason = Pacts.can(order, index)
			assert(can == (#digits < 4 and expected(digits .. digit)), digits .. digit)
			assert(can or reason, "Missing rejection reason")
		end
	end
end

local base = Pacts.effects(0)
assert(base.production == 1 and base.price == 1 and base.speed == 1 and base.defense == 1, "Default multipliers")
assert(
	base.arrivals == 0 and base.robots == 0 and base.escort == 0 and base.medics == 0 and base.buyout == false,
	"Default staffing and buyout"
)
assert(not Pacts.valid(nil), "Missing order")
for _, bad in { "47", false, -1, 1.5, math.huge, 0 / 0, 74, 114, 42751 } do
	assert(not Pacts.valid(bad) and not Pacts.can(bad, 1) and not Pacts.has(bad, 4), "Invalid order accepted")
	local effects = Pacts.effects(bad)
	for key, value in base do
		assert(effects[key] == value, key)
	end
end
for _, index in { -1, 0, 8, 2.5, "1" } do
	assert(not Pacts.can(0, index) and not Pacts.has(0, index), "Invalid index accepted")
end

local effects = Pacts.effects
assert(effects(1).defense > 1 and effects(2).escort > 0 and effects(3).medics > 0, "S/P/E perks")
assert(effects(4).robots > 0 and effects(5).production > 1 and effects(6).speed > 1, "C/I/A perks")
assert(effects(7).arrivals > 0 and effects(7).price > 1, "Luck perks")
assert(effects(47).buyout and effects(4257).buyout and not effects(1237).buyout, "Water buyout")
assert(effects(37).arrivals > effects(7).arrivals, "Rosary and Sinkhole arrivals")
assert(effects(45).robots > effects(4).robots, "Wattz and Ordo staffing")
assert(effects(56).speed > effects(6).speed, "Ordo and Comanche speed")
assert(effects(27).escort > effects(2).escort and effects(27).price > effects(7).price, "Ranger and Sinkhole trade")
assert(effects(15).defense > effects(1).defense, "Hellfighter and Ordo defense")
print("Pact ordering, lockouts, save validation and bonuses passed")
