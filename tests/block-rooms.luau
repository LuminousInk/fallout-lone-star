local rooms = require("../fresh/BlockRooms")
for _, kind in { "Walkup", "Warehouse" } do
	local seen = {}
	for x = 0, 2 do
		local entries = rooms.layout(kind, x, 0)
		assert(not seen[entries], "duplicated room")
		seen[entries] = true
		local loot = 0
		if kind == "Walkup" then
			assert(entries[#entries - 1][1] == "Crate" and entries[#entries][6] > 2, "entry toolbox lacks support")
		end
		for _, p in entries do
			if p[1] == "Crates" or p[1] == "Toolbox" then
				loot += 1
			end
			if kind == "Warehouse" then
				assert(p[2] <= -2 or p[2] >= 9, "center aisle blocked")
				assert(p[3] >= -26 and p[3] <= 13)
			else
				assert(p[2] <= 0 and p[3] >= -3 and p[3] <= 8, "door or collapsed floor")
			end
		end
		assert(loot == 1, "one accessible cache per room")
	end
end
print("PASS six room layouts, aisle clearance and one cache each")
