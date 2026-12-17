-- Plain-text freight facts for the map and HUD. Reads only what the server
-- already replicates, so it can never promise a price or a recovery the
-- ledger has not locked in. No timers of its own.
local Manifest = {}
Manifest.buyers = { "Last Exit", "Wattz", "Sinkhole", "Dead Letter" }
Manifest.products = { "Goods", "Water", "Ore" }

-- A hauler pickup carries two crates of goods when loaded by hand.
function Manifest.units(cargo, engine, manual)
	return if manual and cargo == 1 and engine == 2 then 2 else 1
end

-- "Goods x2 / Wattz / +36 Caps on delivery", or nil when nothing is loaded.
-- `get` reads a ledger attribute by name.
function Manifest.line(get)
	local hub, cargo, payout, truck = get("freight"), get("cargo"), get("payout"), get("truck") or 0
	local buyer, product = Manifest.buyers[hub or 0], Manifest.products[cargo or 0]
	if not buyer or not product or type(payout) ~= "number" or payout <= 0 then
		return nil
	end
	if truck > 0 then
		local units = Manifest.units(cargo, get("engine"), true)
		local driver = get("loadedDriver")
		-- The contract belongs to the truck. It stays aboard if the driver leaves.
		return string.format(
			"%s x%d / %s / +%d Caps on delivery%s",
			product,
			units,
			buyer,
			payout,
			if driver and driver ~= "" then "" else " / Cargo stays on the truck"
		)
	end
	return string.format("%s / %s / +%d Caps at Strawn", product, buyer, payout)
end

-- Ledger line for the dispatch crew's freight bonus. Percent comes from the server.
function Manifest.dispatch(drivers, percent, spare)
	-- A lone driver at the cap is plain caravan staffing. Say nothing.
	if (drivers or 0) < 1 or ((percent or 0) == 0 and (spare or 0) == 0) then
		return nil
	end
	local text = string.format("Dispatch crew / %d driver%s / +%d%% freight", drivers, if drivers == 1 then "" else "s", percent or 0)
	if (percent or 0) < 30 and (spare or 0) > 0 then
		text ..= " / Next driver +10%"
	end
	return text
end

return Manifest
