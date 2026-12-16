-- Decimal digits record signing order in SPECIAL order, independent of Slots.
local Pacts = {}
Pacts.list = {
	{ key = "webb", name = "312th Hellfighters", stat = "S" },
	{ key = "phantom", name = "Texas Republic Rangers", stat = "P" },
	{ key = "mission", name = "Order of the Lead Rosary", stat = "E" },
	{ key = "wattz", name = "Wattz Region 6", stat = "C" },
	{ key = "perdido", name = "Ordo Machina", stat = "I" },
	{ key = "loop", name = "Asphalt Comanches", stat = "A" },
	{ key = "sinkhole", name = "Devil's Sinkhole Syndicate", stat = "L" },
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

function Pacts.effects(order)
	local s, p, e, c, i, a, l = table.unpack(decode(order) or {}, 1, 7)
	-- Add percentage points to base multipliers. Price scales sales proceeds.
	return {
		production = i and 1.3 or 1,
		price = 1 + (c and 0.1 or 0) + (l and 0.25 or 0) + (p and l and 0.1 or 0),
		speed = 1 + (a and 0.15 or 0) + (i and a and 0.1 or 0),
		defense = 1 + (s and 0.4 or 0) + (p and 0.15 or 0) + (s and i and 0.15 or 0),
		arrivals = (l and 2 or 0) + (e and l and 1 or 0),
		robots = (c and 1 or 0) + (c and i and 1 or 0),
		escort = (p and 1 or 0) + (p and l and 1 or 0),
		medics = e and 1 or 0,
		buyout = c == true and l == true,
	}
end

return Pacts
