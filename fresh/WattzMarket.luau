-- County Grocer. Both lots face the Wattz approach and select the four-shelf
-- warehouse interior. Leave its through aisle (local x = 0.6 to 6.4) open.
local lots = {
	{ -788, 592, 0 },
	{ -816, 800, 180 },
}
local forecourt = {
	-- Two outdoor display racks and the crate return.
	{ "Shelving", -14, 38, 0 },
	{ "Shelving", -14, 47, 0 },
	{ "Crate", -22, 39, 9 },
	{ "Crate", -22, 45, -16 },
	{ "NewsRack", 11, 39, -7 },
	{ "Bench", 21, 39, 0 },
	{ "Lamp", 30, 46, 180 },
	{ "Litter", 17, 49, 17 },
	-- Leave a pedestrian gap between the two banks of parked cars.
	{ "Husk", -18, 64, 6 },
	{ "Husk", -6, 64, -3 },
	{ "Oxide", 16, 64, 79 },
	{ "Husk", 29, 62, -15 },
	{ "Tire", 34, 70, 41 },
}
return function(place, slots)
	local site = slots[3]
	for _, lot in lots do
		local x, z, yaw = site.x + lot[1], site.z + lot[2], lot[3]
		if place("Warehouse", x, z, yaw, "grocer") then
			local side = if yaw == 0 then 1 else -1
			for _, item in forecourt do
				place(item[1], x + side * item[2], z + side * item[3], yaw + item[4])
			end
			return true
		end
	end
	return false
end
