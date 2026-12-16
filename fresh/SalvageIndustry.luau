-- All offsets are measured from the original district origins. Each group
-- leaves an open working face toward the nearby building or approach.
return function(place, slots)
	local function scene(index, x, z, props)
		local origin = slots[index]
		for _, p in props do
			place(p[1], origin.x + x + p[2], origin.z + z + p[3], p[4])
		end
	end

	-- Webb. Unloaded pallets line the backs of the alert sheds. The
	-- interrupted transfer runs across the gap, away from the taxiway.
	for _, x in { -453, -397, -298, -234 } do
		scene(4, x, 90, {
			{ "Cargo", -6, 0, 90 },
			{ "Crate", 4, 1, 2 },
			{ "Crate", 10, 1, -6 },
			{ "Litter", 0, 6, x % 90 },
		})
	end
	scene(4, -171, 18, {
		{ "Van", 0, 0, 176 },
		{ "AirUnit", 16, -5, -4 },
		{ "AirUnit", 31, -4, 5 },
		{ "Generator", 14, 7, 85 },
		{ "Toolbox", 7, 9, 34 },
		{ "Tires", 28, 14, 27 },
		{ "Crates", -9, -6, 3 },
		{ "Crates", -11, -12, -14 },
	})
	scene(4, -362, 194, {
		{ "Workbench", -22, 0, 179 },
		{ "Toolbox", -13, 2, 38 },
		{ "Crates", -5, 0, 7 },
		{ "AirUnit", 11, 1, 0 },
		{ "Barrels", 26, 0, 15 },
		{ "Locker", -31, 1, 180 },
	})
	scene(4, -119, -303, {
		{ "BenchSeat", -31, 3, 5 },
		{ "Table", -17, 1, 6 },
		{ "Chair", -18, -6, 165 },
		{ "Chair", -10, 4, 53 },
		{ "Litter", 1, 2, 22 },
		{ "Locker", 17, 4, 4 },
		{ "Generator", 28, 2, 13 },
		{ "Crate", 36, 3, -8 },
	})

	-- Perdido. Retired pressure vessels, stripped fittings and a pump
	-- refurbishment line on the machine-shop side of the pipe rack.
	scene(5, -369, -216, {
		{ "Boiler", 0, 0, -4 },
		{ "Valve", 6, 19, 37 },
		{ "Valve", -2, 20, 58 },
		{ "Crate", 19, 7, 12 },
		{ "Crate", 21, -1, -5 },
		{ "Litter", -11, 18, 35 },
	})
	scene(5, -252, -117, {
		{ "HeaderTank", -24, -3, 0 },
		{ "HeaderTank", -11, -3, 0 },
		{ "HeaderTank", 2, -3, 6 },
		{ "AirUnit", 20, -2, 5 },
		{ "AirUnit", 37, -2, -4 },
		{ "Generator", 14, 10, 3 },
		{ "Barrels", -19, 11, 8 },
		{ "Valve", -8, 9, 32 },
		{ "Valve", -4, 10, -18 },
	})
	scene(5, -239, 102, {
		{ "Workbench", -23, 0, -12 },
		{ "Toolbox", -15, 1, 22 },
		{ "Valve", -10, 1, 38 },
		{ "Valve", -7, 0, 41 },
		{ "Crates", 0, -4, 9 },
		{ "Barrels", 12, 0, 18 },
		{ "Generator", 25, 4, 32 },
		{ "Tin", 36, 8, 90 },
		{ "Tin", 43, 8, 90 },
	})
	scene(5, -370, 244, {
		{ "Van", 0, 0, 82 },
		{ "Barrels", -19, 3, 9 },
		{ "Barrels", -27, 4, 27 },
		{ "AirUnit", 24, 0, -7 },
		{ "Generator", 36, 4, 70 },
		{ "Litter", 11, 8, 6 },
	})

	-- Rust Maw. Follow the old mill's transfer line toward the gate.
	-- Broken masonry precedes the sorting pens and the shift desk.
	scene(9, -497, -446, {
		{ "Masonry", 0, 0, 29 },
		{ "Tin", 24, -10, 40 },
		{ "Tin", 19, -16, 39 },
		{ "Litter", 3, 20, 8 },
		{ "Crate", 17, 15, 38 },
		{ "Barrels", 26, 10, 54 },
	})
	scene(9, -615, -351, {
		{ "Boiler", -8, 0, 17 },
		{ "HeaderTank", 14, -9, 17 },
		{ "Valve", 12, 1, 56 },
		{ "Generator", 20, 12, 37 },
		{ "Barrels", 5, 21, 14 },
		{ "Crates", -4, 25, 24 },
		{ "Masonry", -43, 17, -23 },
	})
	for i = 0, 2 do
		scene(9, -226 + i * 22, -126 - i * 18, {
			{ "Tin", 0, 0, 41 },
			{ "Tin", 5.5, -4.8, 41 },
			{ "Tin", 11, -9.6, 41 },
			{ "Crate", 9, 6, 40 + i * 7 },
			{ "Litter", 16, 9, 24 },
			{ "Barrels", 21, -1, 11 + i * 19 },
		})
	end
	scene(9, -90, 48, {
		{ "Van", -8, 4, -38 },
		{ "Table", 9, -3, 42 },
		{ "Chair", 16, -1, 67 },
		{ "Locker", 5, -13, 43 },
		{ "Lamp", 16, -16, 27 },
		{ "Crates", 21, -9, -25 },
		{ "Toolbox", 3, 5, 14 },
		{ "Fence", -13, -14, 38 },
	})
end
