-- East of Last Exit on the low shelf south of the Perdido road.
-- Keep the northern approach and the lane between the huts open.
return function(place, slots)
	local loop = slots[8]
	local function set(name, dx, dz, yaw)
		place(name, loop.x + 500 + dx, loop.z + 72 + dz, yaw)
	end

	-- Communal kitchen and sleeping quarters behind the breaker's yard.
	set("Cookfire", 0, 8, -8)
	set("PatchHut", -26, 23, -48)
	set("PatchHut", 24, 26, 35)
	set("Bench", -11, 9, 85)
	set("Crates", 12, 11, -14)
	set("Barrels", -9, 32, 21)
	set("Lamp", 3, 31, 177)
	set("Fence", -9, 43, 6)
	set("Fence", 10, 43, -5)

	-- Two work areas flank a clear drive-in aisle.
	set("ViceBench", -18, -11, 76)
	set("Toolbox", -19, -21, 32)
	set("Husk", -37, -14, -28)
	set("Tires", -32, 2, 11)
	set("Locker", -37, -32, 80)
	set("Lamp", -13, -34, 12)
	set("Pickup", 22, -24, -15)
	set("ViceBench", 21, -6, -97)
	set("Barrels", 36, -9, 18)
	set("Crates", 39, -23, 6)
	set("Tires", 14, -40, -23)
end
