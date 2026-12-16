-- Crew funds pay for individual gear. Never put transient equipment in FLS2.
local rules = {}
function rules.quote(kind, caps, scrap, worn, hp, maxHp)
	if hp <= 0 then
		return nil, "Return to the garage after respawning"
	end
	if kind == "Frame" then
		if worn then
			return nil, "Frame already fitted"
		end
		if caps < 12 then
			return nil, "Need 12 caps / Sell freight at a trade hub"
		end
		return { caps = 12, scrap = 0, bonus = 60, heal = 60 }
	elseif kind == "Service" then
		if not worn then
			return nil, "Fit a frame first"
		end
		if hp >= maxHp then
			return nil, "Frame fully charged"
		end
		if caps < 2 then
			return nil, "Need 2 caps for service"
		end
		if scrap < 3 then
			return nil, "Need 3 scrap / Strip parts from roadside freight"
		end
		return { caps = 2, scrap = 3, bonus = 0, heal = math.min(30, maxHp - hp) }
	end
	return nil, "Unknown station"
end
return rules
