-- The market faces the road between the county highway and Wattz spur.
return function(place, slots)
	local site = slots[3]
	for _, offset in { -788, -834, -744, -704, -880, -648, -950, -1030 } do
		local x, z = site.x + offset, site.z + 598
		if place("MartHall", x, z, 0, "grocer") then
			for _, side in { -1, 1 } do
				for i, key in { "Husk", "Oxide", "Stripped", "Husk", "Van" } do
					place(key, x + side * (9 + i * 14), z + 61, if i == 3 then side * 17 else 180 + i * 2)
				end
				place("Lamp", x + side * 85, z + 54, 180)
				place("Bin", x + side * 68, z + 47, 15)
				place("Bench", x + side * 24, z + 46, 0)
				place("NewsRack", x + side * 34, z + 46, -9)
				place("Litter", x + side * 47, z + 49, 39)
			end
			return true
		end
	end
	return false
end
