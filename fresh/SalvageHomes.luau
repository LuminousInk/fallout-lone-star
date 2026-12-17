-- Local offsets keep each grouping attached to its district when a slot moves.
-- The survey owns clearance, terrain fitting and streaming for every item.
return function(place, slots)
	local function scene(id, x, z, items)
		local origin = slots[id]
		for _, item in items do
			place(item[1], origin.x + x + item[2], origin.z + z + item[3], item[4])
		end
	end

	-- Strawn. Reclaimed train seats flank a break table beside the garage.
	scene(1, -174, -92, {
		{ "Table", 0, 0, -6 },
		{ "BenchSeat", -4, -7, 171 },
		{ "BenchSeat", 2, -7, 179 },
		{ "Chair", 5, 6, 27 },
		{ "Locker", -12, -6, 81 },
		{ "Locker", -12, -1, 85 },
		{ "Crate", -8, 7, 23 },
		{ "Litter", 16, -4, 14 },
		{ "Tin", 10, -10, -8 },
	})
	-- A stripped sedan feeds a loose row of sorted parts.
	scene(1, 180, 94, {
		{ "Sedan", 0, 0, 63 },
		{ "Tires", -14, 3, 48 },
		{ "Tires", -19, -1, -12 },
		{ "Workbench", 3, 14, 7 },
		{ "Toolbox", 11, 11, 65 },
		{ "Crates", -6, 13, 6 },
		{ "Bin", 19, -9, 3 },
		{ "Litter", 6, -16, -14 },
		{ "Tin", -15, -10, 26 },
	})
	-- Old freight scale. Leave the open side toward the siding.
	scene(1, -219, 177, {
		{ "Cargo", -6, 0, 11 },
		{ "Crate", 3, 1, -4 },
		{ "Crate", 10, -2, 21 },
		{ "Locker", 15, 6, -72 },
		{ "Lamp", -16, -1, -85 },
		{ "Fence", -6, -11, -4 },
		{ "Fence", 4, -10, -13 },
		{ "Barrels", -15, 9, 18 },
		{ "Crates", -8, 10, 56 },
	})

	-- San Saba. A relay and a broken-down delivery car above the west shrine lane.
	scene(2, -312, -368, {
		{ "Van", 5, 0, 76 },
		{ "Meter", -13, 10, 12 },
		{ "Meter", -18, 11, 4 },
		{ "Bench", 0, 16, 1 },
		{ "Crates", -11, 0, -8 },
		{ "Crate", -17, -5, 38 },
		{ "Lamp", 13, 14, 6 },
		{ "Litter", 22, 0, 43 },
		{ "Fence", -7, -13, 11 },
	})
	-- Recovery seating on the quieter side of the hospital loggia.
	scene(2, -43, -316, {
		{ "Couch", -12, 1, 86 },
		{ "Table", 0, 1, -87 },
		{ "Chair", 7, 0, -81 },
		{ "Bench", -4, -11, 179 },
		{ "Bench", 9, -10, 167 },
		{ "Crate", -17, -9, -25 },
		{ "Lamp", 20, -10, -143 },
		{ "Locker", -12, 12, 19 },
		{ "Locker", -7, 12, 15 },
	})
	-- Water pickup behind the hospice. The line ends at the hydrant.
	scene(2, -404, 212, {
		{ "Hydrant", 0, 0, 11 },
		{ "Barrels", -7, -1, -19 },
		{ "Barrels", -13, 0, 41 },
		{ "Barrels", -10, 6, 0 },
		{ "Bench", 10, 4, 5 },
		{ "Bench", 22, 3, 14 },
		{ "Crates", 7, -6, -13 },
		{ "Fence", -11, -9, -4 },
		{ "Fence", -21, -9, 8 },
		{ "Litter", -26, 2, -18 },
	})

	-- Phantom. Cooling bank behind Band 4 and a cannibalized compressor.
	scene(6, -352, -245, {
		{ "AirUnit", -15, 0, -6 },
		{ "AirUnit", 3, 2, -6 },
		{ "AirUnit", 22, 3, 9 },
		{ "Locker", -25, -3, 78 },
		{ "Generator", 14, -12, 15 },
		{ "Toolbox", 6, -10, -11 },
		{ "Tin", -6, -12, 76 },
		{ "Tin", -11, -17, 67 },
		{ "Crates", -19, -13, 19 },
	})
	-- The Tape Archive loading crew left a van with its cargo unloaded.
	scene(6, 396, -96, {
		{ "Van", 1, 1, -7 },
		{ "Cargo", -12, 10, 20 },
		{ "Crate", -9, 19, 12 },
		{ "Crates", 1, 17, -7 },
		{ "Crates", 8, 16, -12 },
		{ "Lamp", 14, 4, 87 },
		{ "Tires", 13, -6, 17 },
		{ "Barrels", 12, -13, 25 },
		{ "Locker", -11, -8, 81 },
	})
	-- Cole Hall rec room furniture dragged past the south wall.
	scene(6, -86, 445, {
		{ "Couch", 2, -5, 179 },
		{ "Couch", -10, 5, 97 },
		{ "Table", 3, 7, -4 },
		{ "Chair", 5, 14, 7 },
		{ "Chair", 13, 7, -61 },
		{ "Litter", 18, -7, 14 },
		{ "Bin", -24, 0, 79 },
		{ "Crate", -8, -6, -8 },
		{ "Lamp", 26, 5, 109 },
	})
end
