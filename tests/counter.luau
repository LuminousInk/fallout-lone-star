local rules = require("../fresh/CounterRules")
local bag, types = {}, {}
for _, r in rules.items do
	assert(r.damage > 0 and r.interval >= 0.12 and r.reach <= 82)
	types[r.ammo] = true
	local s = { scrap = 0 }
	assert(not rules.trade(s, bag, r, "Buy", 0) and not bag[r.key])
	assert(rules.find(bag) == r)
	s.scrap = 50
	assert(not rules.trade(s, bag, r, "Buy", 0))
	local n = rules.trade(s, bag, r, "Repair", 0)
	assert(n == rules.lots[r.ammo] and s.scrap == 50 - math.ceil(0.4 * r.price))
	local old = s.scrap
	assert(not rules.trade(s, bag, r, "Repair", 0) and not rules.trade(s, bag, r, "Restock", 999) and s.scrap == old)
	assert(rules.trade(s, bag, r, "Restock", n) == n * 2 and s.scrap == old - 2)
	local paid = { scrap = r.price }
	assert(rules.trade(paid, {}, r, "Buy", 0) == n and paid.scrap == 0)
end
assert(not rules.find(bag) and #rules.items == 8)
for _, key in { "Pistol", "Rifle", "Explosive", "Energy" } do
	assert(types[key])
	types[key] = nil
end
assert(not next(types))
print("PASS eight listings, four pools, salvage, repair, purchase, restock, full bins and stale requests")
