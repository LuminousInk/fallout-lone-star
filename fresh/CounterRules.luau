-- Balance values for the siege simulation. Prices use shared camp scrap.
local rules = {}
rules.lots = { Pistol = 16, Rifle = 10, Explosive = 3, Energy = 8 }
rules.items = {
	{ key = "BB", name = "BB Gun", ammo = "Pistol", damage = 1, reach = 50, interval = 0.22, price = 3 },
	{ key = "Sidearm", name = "10mm Pistol", ammo = "Pistol", damage = 2, reach = 58, interval = 0.34, price = 5 },
	{ key = "Revolver", name = "Revolver", ammo = "Pistol", damage = 3, reach = 68, interval = 0.55, price = 6 },
	{ key = "Carbine", name = "County Carbine", ammo = "Rifle", damage = 2, reach = 78, interval = 0.25, price = 9 },
	{ key = "Hunter", name = "Hunting Shotgun", ammo = "Rifle", damage = 5, reach = 31, interval = 0.81, price = 8 },
	{ key = "Long", name = "Anti-Materiel", ammo = "Rifle", damage = 6, reach = 82, interval = 1.16, price = 12 },
	{ key = "Laser", name = "AER-9", ammo = "Energy", damage = 3, reach = 81, interval = 0.35, price = 10 },
	{ key = "Heavy", name = "Fat Man", ammo = "Explosive", damage = 8, reach = 68, interval = 1.85, price = 18, splash = 12 },
}
function rules.find(bag)
	for _, item in rules.items do
		if not bag[item.key] then
			bag[item.key] = "Damaged"
			return item
		end
	end
end
function rules.quote(item, status)
	if status == "Ready" then
		return "Restock", 2
	end
	if status == "Damaged" then
		return "Repair", math.ceil(item.price * 0.4)
	end
	return "Buy", item.price
end
function rules.trade(state, bag, item, action, count)
	local expected, price = rules.quote(item, bag[item.key])
	if expected ~= action then
		return nil, "Stock changed. Review your choice."
	end
	if state.scrap < price then
		return nil, "Need " .. (price - state.scrap) .. " more scrap"
	end
	local amount = rules.lots[item.ammo]
	if action == "Restock" and count + amount > 999 then
		return nil, "Ammo storage full"
	end
	state.scrap -= price
	bag[item.key] = "Ready"
	return math.min(999, count + amount), item.name .. "  /  +" .. math.min(999 - count, amount) .. " " .. item.ammo
end
return rules
