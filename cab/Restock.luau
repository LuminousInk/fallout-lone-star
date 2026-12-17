-- Crate restock readout. The server stamps a crate's receipt with its restock
-- length; the client counts down from the moment it sees the stamp. The first
-- seconds keep the stripped receipt readable.
local Restock = {}
Restock.hold = 2

-- Returns the label text (nil while the receipt shows) and whether it is done.
function Restock.text(total, elapsed)
	local left = math.ceil(total - elapsed)
	if left <= 0 then
		return nil, true
	end
	if elapsed <= Restock.hold then
		return nil, false
	end
	return string.format("Restocking · %ds", left), false
end

return Restock
