-- Decimal digits record signing order in SPECIAL order, independent of Slots.
local Pacts = {}
Pacts.list = {
	{ key = "webb", name = "Apron Hands Local 9", charter = "312th Hellfighters", district = "Webb Field", stat = "S" },
	{
		key = "phantom",
		name = "Wire Law",
		charter = "Texas Republic Rangers",
		district = "Phantom Crossing",
		stat = "P",
	},
	{
		key = "mission",
		name = "Gauze Sisters",
		charter = "Order of the Lead Rosary",
		district = "San Saba Flats",
		stat = "E",
	},
	{ key = "wattz", name = "Wattz Winders", charter = "Wattz Region 6", district = "Wattz Quarter", stat = "C" },
	{ key = "perdido", name = "Tarcoat Guild", charter = "Ordo Machina", district = "Perdido Burn Row", stat = "I" },
	{ key = "loop", name = "Shoulder Runners", charter = "Asphalt Comanches", district = "Last Exit", stat = "A" },
	{
		key = "sinkhole",
		name = "Wet Line",
		charter = "Devil's Sinkhole Syndicate",
		district = "Sinkhole Ward",
		stat = "L",
	},
}

local rival = { 4, 6, 5, 1, 3, 2 }

local function blocker(signed, index)
	if not Pacts.list[index] then
		return "Unknown faction"
	elseif signed[index] then
		return "Already allied"
	elseif signed[rival[index]] then
		return "Locked by " .. Pacts.list[rival[index]].name
	elseif index == 4 and signed[7] then
		return "Locked by " .. Pacts.list[7].name
	end
	return nil
end

-- Replay oldest first so an invalid save cannot grant perks or reverse a buyout.
local function decode(order)
	if type(order) ~= "number" or order < 0 or order >= 10000 or order % 1 ~= 0 then
		return nil
	end
	local signed = {}
	local place = 1000
	while place >= 1 do
		if order >= place then
			local index = math.floor(order / place) % 10
			if blocker(signed, index) then
				return nil
			end
			signed[index] = true
		end
		place /= 10
	end
	return signed
end

function Pacts.valid(order)
	return decode(order) ~= nil
end

function Pacts.has(order, index)
	local signed = decode(order)
	return signed ~= nil and signed[index] == true
end

function Pacts.can(order, index)
	local signed = decode(order)
	if not signed then
		return false, "Invalid pact order"
	elseif order >= 1000 then
		return false, "Four allies signed"
	end
	local reason = blocker(signed, index)
	return reason == nil, reason
end

-- Percentage points in SPECIAL order. Add before dividing to keep shift and
-- breach rounding independent of the order in which the crew signed.
local defense = { 40, 15, 12, 10, 18, 20, 8 }
-- The founding group adds a flat hand and sales margin on top of the pacts.
-- Set by the charter. Empty until a group is founded, so saves never change.
local charter = { hands = 0, price = 0 }
function Pacts.setCharter(effects)
	charter = { hands = effects and effects.hands or 0, price = effects and effects.price or 0 }
end
function Pacts.effects(order)
	local signed = decode(order) or {}
	local s, p, e, c, i, a, l = table.unpack(signed, 1, 7)
	local armor = 100 + (s and i and 30 or 0)
	for index in signed do
		armor += defense[index]
	end
	return {
		production = (100 + (s and 10 or 0) + (e and 20 or 0) + (i and 30 or 0)) / 100,
		price = (100 + (c and 10 or 0) + (l and 25 or 0) + (p and l and 25 or 0)) / 100 + charter.price,
		speed = (100 + (p and 10 or 0) + (a and 25 or 0) + (i and a and 25 or 0)) / 100,
		defense = armor / 100,
		arrivals = (l and 2 or 0) + (e and l and 1 or 0),
		robots = (c and 1 or 0) + (c and i and 1 or 0),
		hands = charter.hands,
		escort = (p and 1 or 0) + (p and l and 1 or 0),
		medics = e and 1 or 0,
		buyout = c == true and l == true,
		jackpot = p == true and l == true,
		overdrive = s == true and i == true,
	}
end

-- Only the extra benefit beyond the two crews' individual perks.
local pairBonuses = {
	{ 1, 5, "+30% defense, 1 good for 3 watch pulses once per siege" },
	{ 2, 7, "+25% sales, +1 escort, +50% jackpot at the daily open buyer from day 3 with safety 3+" },
	{ 3, 7, "+1 arrival per win with a bed and water" },
	{ 4, 5, "+1 robot worker" },
	{ 4, 7, "+50% water sales" },
	{ 5, 6, "+25% caravan speed" },
}

function Pacts.pairs(order, index)
	local signed = decode(order)
	if not signed or not signed[index] then
		return ""
	end
	local lines = {}
	for _, pair in pairBonuses do
		local a, b, bonus = table.unpack(pair)
		if (index == a or index == b) and signed[a] and signed[b] then
			local partner = if index == a then b else a
			table.insert(lines, "With " .. Pacts.list[partner].name .. " / " .. bonus)
		end
	end
	return table.concat(lines, "\n")
end

-- Compare legal signings before and after the proposed vote. This also
-- catches the asymmetric water contract and a fourth signature filling camp.
function Pacts.preview(order, index)
	local allowed, reason = Pacts.can(order, index)
	if not allowed then
		return reason, nil
	end
	local nextOrder = order * 10 + index
	local losses = {}
	for other, faction in Pacts.list do
		if other ~= index and Pacts.can(order, other) and not Pacts.can(nextOrder, other) then
			table.insert(losses, faction.name)
		end
	end
	local notes = {}
	if #losses > 0 then
		table.insert(notes, "Locks out " .. table.concat(losses, ", "))
	end
	if nextOrder >= 1000 then
		table.insert(notes, "Last ally slot")
	end
	if index == 4 and Pacts.can(nextOrder, 7) then
		table.insert(notes, "Sign Sinkhole later for +50% water sales")
	elseif index == 7 and Pacts.effects(nextOrder).buyout then
		table.insert(notes, "Water buyout · +50% water sales")
	end
	return nil, table.concat(notes, " · ")
end

-- What one more signature changes, read from the same effects the game uses.
local function gains(before, after)
	local lines = {}
	local function pct(name, label, key)
		local delta = math.round((after[key] - before[key]) * 100)
		if delta ~= 0 then
			table.insert(lines, string.format("%+d%% %s", delta, label))
		end
	end
	pct("defense", "gate defense", "defense")
	pct("production", "workshop output", "production")
	pct("price", "sales", "price")
	pct("speed", "caravan speed", "speed")
	for _, row in { { "robots", "robot worker" }, { "escort", "escort" }, { "medics", "medic" }, { "arrivals", "arrival per win" } } do
		local delta = after[row[1]] - before[row[1]]
		if delta ~= 0 then
			table.insert(lines, string.format("%+d %s", delta, row[2]))
		end
	end
	return table.concat(lines, ", ")
end
-- Which founding doctrines a pact's gains stack with.
local synergy = {
	Settlers = { key = "production", text = "an extra hand multiplies the output gain" },
	Raiders = { key = "speed", text = "salvage runs and field jobs finish sooner" },
	Pilgrims = { key = "escort", text = "escorts and patched crews hold the line" },
	Traders = { key = "price", text = "the +20% margin stacks on freight and sales" },
	Soldiers = { key = "defense", text = "gate armor and early warnings stack" },
}
-- Three lines for the confirmation card: GAIN, COMBO and COST. Pure and
-- computed from the current order, so it cannot disagree with the vote.
function Pacts.card(order, index, group)
	local allowed, reason = Pacts.can(order, index)
	local faction = Pacts.list[index]
	if not allowed or not faction then
		return { blocked = reason or "Unknown faction", gain = "", combo = "", cost = "" }
	end
	local nextOrder = order * 10 + index
	local before, after = Pacts.effects(order), Pacts.effects(nextOrder)
	local gain = gains(before, after)
	local combos = {}
	local pair = Pacts.pairs(nextOrder, index)
	if pair ~= "" then
		table.insert(combos, (string.gsub(pair, "\n", "; ")))
	end
	local doctrine = synergy[group or ""]
	if doctrine then
		if after[doctrine.key] ~= before[doctrine.key] then
			table.insert(combos, string.format("With %s charter: %s.", group, doctrine.text))
		end
	end
	local _, notes = Pacts.preview(order, index)
	return {
		blocked = nil,
		gain = if gain ~= "" then gain else "Faction goodwill",
		combo = if #combos > 0 then table.concat(combos, " ") else "No active combo yet",
		cost = "Crew vote within 60s, no Caps. " .. (if notes and notes ~= "" then notes else "No rival locked out"),
	}
end
function Pacts.cardText(order, index, group)
	local card = Pacts.card(order, index, group)
	if card.blocked then
		return ""
	end
	return string.format("GAIN: %s\nCOMBO: %s\nCOST / CONSEQUENCE: %s", card.gain, card.combo, card.cost)
end

-- A full camp alone is not a feud. Only a conflicting signature changes the greeting.
function Pacts.standing(order, key)
	local signed = decode(order)
	if signed then
		for i, faction in Pacts.list do
			if faction.key == key then
				if signed[i] then
					return "ally"
				elseif blocker(signed, i) then
					return "rival"
				end
				break
			end
		end
	end
	return "neutral"
end

return Pacts
