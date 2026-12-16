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
local economies, defenses = {}, {}
for index = 1, 7 do
	local solo = effects(index)
	local key = string.format("%.2f/%.2f/%.2f", solo.production, solo.price, solo.speed)
	assert(solo.production * solo.price * solo.speed > 1 and not economies[key], "unique economic benefit")
	assert(solo.defense > 1 and not defenses[solo.defense], "unique combat benefit")
	economies[key], defenses[solo.defense] = true, true
end
local fortress, trade = effects(1567), effects(4257)
assert(fortress.defense == 2.16 and fortress.production == 1.4 and fortress.speed == 1.5, "maximum defenses")
assert(trade.price == 1.6 and trade.robots == 2 and trade.escort == 2, "maximum trade")
assert(effects(1).defense > 1 and effects(2).escort > 0 and effects(3).medics > 0, "S/P/E perks")
assert(effects(4).robots > 0 and effects(5).production > 1 and effects(6).speed > 1, "C/I/A perks")
assert(effects(7).arrivals > 0 and effects(7).price > 1, "Luck perks")
assert(effects(47).buyout and effects(4257).buyout and not effects(1237).buyout, "Water buyout")
assert(effects(37).arrivals > effects(7).arrivals, "Rosary and Sinkhole arrivals")
assert(effects(45).robots > effects(4).robots, "Wattz and Ordo staffing")
assert(effects(56).speed > effects(6).speed, "Ordo and Comanche speed")
assert(effects(27).escort > effects(2).escort and effects(27).price > effects(7).price, "Ranger and Sinkhole trade")
assert(effects(15).defense > effects(1).defense, "Hellfighter and Ordo defense")
local bonuses = {
	{ 1, 5, "+30% defense", "3 watch pulses" },
	{ 2, 7, "+25% sales", "+1 escort", "+50% jackpot" },
	{ 3, 7, "+1 arrival", "bed and water" },
	{ 4, 5, "+1 robot worker" },
	{ 4, 7, "+50% water sales" },
	{ 5, 6, "+25% caravan speed" },
}
for _, spec in bonuses do
	local a, b = spec[1], spec[2]
	for _, order in { a * 10 + b, b * 10 + a } do
		for _, index in { a, b } do
			local line = Pacts.pairs(order, index)
			if order == 74 then
				assert(line == "", "reverse buyout")
			else
				local partner = if index == a then b else a
				assert(line:find(Pacts.list[partner].name, 1, true), "missing partner")
				for n = 3, #spec do
					assert(line:find(spec[n], 1, true), "missing benefit " .. spec[n])
				end
			end
		end
	end
end
assert(Pacts.pairs(1, 1) == "" and Pacts.pairs(15, 7) == "" and Pacts.pairs(12, 1) == "", "unearned bonus")
local combined = Pacts.pairs(4257, 7):split("\n")
assert(#combined == 2 and combined[1] == Pacts.pairs(27, 7) and combined[2] == Pacts.pairs(47, 7), "multiple pairs")
local blocked, note = Pacts.preview(25, 4)
assert(not blocked and note:find("Sign Sinkhole later"), "available buyout")
blocked, note = Pacts.preview(25, 7)
assert(not blocked and not note:find("Sign Sinkhole later"), "no Wattz after Sinkhole")
print("Pact ordering, lockouts, save validation and bonuses passed")
