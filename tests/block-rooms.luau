local rooms = require("../fresh/BlockRooms")
for _, kind in { "Walkup", "Warehouse" } do
	local seen = {}
	for x = 0, 2 do
		local entries = rooms.layout(kind, x, 0)
		assert(not seen[entries], "duplicated room")
		seen[entries] = true
		local loot, devices = 0, 0
		if kind == "Walkup" then
			assert(entries[#entries - 2][1] == "Crate" and entries[#entries - 1][6] > 2, "entry toolbox lacks support")
		end
		for _, p in entries do
			if p[1] == "Radio" or p[1] == "Terminal" then
				local supported = false
				for _, f in entries do
					if
						f[1] == "Table"
						and f[2] == p[2]
						and f[3] == p[3]
						and math.abs(p[6] - 2.2 * (f[5] or 1)) < 0.01
					then
						supported = true
					end
				end
				assert(supported, "device off table")
				devices += 1
			end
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
		assert(devices > 0, "missing scanner")
		assert(loot == 1, "one accessible cache per room")
	end
end
print("PASS six room layouts, aisle clearance and one cache each")
