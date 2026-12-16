-- Strawn barter shelter. Keep the center of the approach open for customers.
return function(place, slots)
	local x, z = slots[1].x + 217, slots[1].z - 171
	place("TradeCamp", x, z, 0)
	place("Table", x + 3, z - 19, 0, "barter")
	place("Crates", x - 12, z - 19, -8)
	place("Locker", x + 18, z - 8, -82)
	place("Chair", x + 13, z - 20, -30)
end
