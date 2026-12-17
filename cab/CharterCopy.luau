-- Charter register wording. Pure strings so the late-joiner text can be
-- tested against what Founders actually grants. The server owns the numbers.
local Copy = {}
Copy.groups = { "Settlers", "Raiders", "Pilgrims", "Traders", "Soldiers" }
Copy.trades = { "Scout", "Guard", "Mechanic" }
Copy.defaultTrade, Copy.defaultGroup = 3, 1
Copy.perks = { "+3 speed   Q Line Flare", "+25 health   Q Iron Brace", "+1 yard/oil scrap   Q Hot Patch" }
-- Founding scrap, once, by the first signature on an empty camp.
Copy.grant = { Settlers = 2, Raiders = 0, Pilgrims = 0, Traders = 1, Soldiers = 1 }
-- Flat bonus every crew member keeps for the session.
Copy.crew = {
	Settlers = "",
	Raiders = "+2 speed",
	Pilgrims = "+15 health",
	Traders = "+1 speed",
	Soldiers = "+8 health",
}
-- Ongoing doctrine, matched to Doctrine.groups in the server.
Copy.doctrine = {
	Settlers = "Extra hands on the benches; yard mends 6% hull every dawn.",
	Raiders = "Strip what falls. Bonus salvage on wave streaks and field jobs.",
	Pilgrims = "Steady at the wire. First breach blunted; crew patched after watch.",
	Traders = "Better paper at every dock. +20% freight and counter margins.",
	Soldiers = "Hardened firing lines. Gates soak heavier hits; early lane warnings.",
}
Copy.first = "Skip chooses Mechanic and Settlers. Swap trades at the workshop between waves."
Copy.rest = "Join the existing camp. Your trade lasts for this server."

function Copy.header(founded, group)
	if founded and group then
		return "CHARTER ON FILE: " .. string.upper(group)
	end
	return "02   FIRST TO CONFIRM SETS THE CREW GROUP"
end

-- Card text under the group row. Never mentions starting scrap once a charter
-- is on file: the founding grant went to the first signature only.
function Copy.details(group, founded)
	local name = group
	if type(name) ~= "string" or not Copy.doctrine[name] then
		return ""
	end
	if founded then
		local perk = Copy.crew[name]
		return Copy.doctrine[name] .. (if perk ~= "" then "  " .. perk else "")
	end
	local grant = Copy.grant[name]
	local lead = if grant > 0 then string.format("Founding grant: +%d scrap (first charter)", grant) else "No founding scrap"
	local perk = Copy.crew[name]
	return string.format("%s%s  ·  %s", lead, if perk ~= "" then "  ·  " .. perk else "", Copy.doctrine[name])
end

-- One sentence for the note area.
function Copy.note(founded, group, fresh)
	if founded and group then
		return string.format("Charter's already nailed to the post — %s rules this siding. Pick your billet and grab a wrench.", group)
	end
	return Copy.first
end

function Copy.enter(founded, trade)
	return (if founded then "JOIN AS " else "FOUND CAMP   /   ") .. string.upper(trade)
end

return Copy
