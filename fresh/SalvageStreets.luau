-- Street furniture sits on the shoulders of the district paths. Keep the
-- crossings, motel driveway, intake bridge and loading bays open.
return function(place, slots)
	local function frontage(id, x, z, yaw, items)
		local site = slots[id]
		local c, s = math.cos(math.rad(yaw)), math.sin(math.rad(yaw))
		for _, p in items do
			place(p[1], site.x + x + c * p[2] + s * p[3], site.z + z - s * p[2] + c * p[3], yaw + p[4])
		end
	end

	-- Wattz north dock. A shift bus stop and an abandoned line of repair vans.
	frontage(3, -120, -311, 0, {
		{ "Stop", 0, 0, 0 },
		{ "NewsRack", -15, 0, -8 },
		{ "Bin", 16, 1, 22 },
		{ "Litter", 20, 4, 43 },
		{ "Bench", 33, 0, 6 },
		{ "Hydrant", 49, 5, 12 },
		{ "Van", 75, 1, 93 },
		{ "Tin", 92, 2, -33 },
		{ "Tires", 102, -3, 9 },
	})
	frontage(3, 102, -314, 0, {
		{ "Van", -38, 1, 84 },
		{ "Van", -9, -1, 106 },
		{ "Toolbox", 7, 0, 22 },
		{ "AirUnit", 14, -9, 0 },
		{ "AirUnit", 23, -9, -6 },
		{ "Tin", 32, -5, 25 },
		{ "Crates", 23, 5, 8 },
		{ "Litter", 42, -1, -11 },
		{ "Locker", 52, -6, -14 },
	})
	-- South warehouse returns piled along the fence.
	frontage(3, -320, 452, 180, {
		{ "Fence", -14, -5, 0 },
		{ "Fence", 2, -5, -3 },
		{ "Fence", 18, -6, 6 },
		{ "AirUnit", 16, 3, 4 },
		{ "Couch", 0, 4, 16 },
		{ "Tin", -14, 3, -18 },
		{ "Van", -37, 1, 78 },
		{ "Crates", 29, 8, 16 },
		{ "Bin", 42, 3, -1 },
	})

	-- Sinkhole west bank. Queues thin toward the toll gate. No traffic
	-- extends onto the steamer, which is suspended above the crater.
	frontage(7, -160, 160, 180, {
		{ "Husk", -41, 0, 89 },
		{ "Husk", -12, 0, 94 },
		{ "Sedan", 20, -1, 72 },
		{ "Litter", 5, -5, -11 },
		{ "NewsRack", 43, 4, 14 },
		{ "Bench", 56, 3, 3 },
		{ "Meter", 67, 2, -4 },
		{ "Bin", 75, 4, 21 },
	})
	frontage(7, -312, 122, 0, {
		{ "Stop", 0, 0, 0 },
		{ "Bench", 21, -2, 3 },
		{ "Litter", 12, 4, 42 },
		{ "StreetSignal", -21, 2, -75 },
		{ "Hydrant", 37, 1, 18 },
		{ "Bin", -13, -3, 12 },
	})
	frontage(7, -396, -68, -86, {
		{ "Sedan", -24, 3, 114 },
		{ "Masonry", 0, 1, 21 },
		{ "Tin", 13, 5, 49 },
		{ "Litter", 19, -3, -26 },
		{ "Couch", 34, 0, 28 },
		{ "Meter", 49, 6, -15 },
	})
	frontage(7, 1215, -114, 90, {
		{ "Husk", -24, 2, 91 },
		{ "Van", 8, 0, 77 },
		{ "Crates", 26, -3, -15 },
		{ "Crates", 37, 1, 2 },
		{ "Bin", -46, 4, -41 },
		{ "Litter", -40, 1, 26 },
	})

	-- Last Exit. The motel's parking strip doubles as spectator seating.
	frontage(8, -341, 123, 180, {
		{ "Sedan", -38, 0, 93 },
		{ "Couch", -12, 0, 5 },
		{ "Chair", -1, 1, -18 },
		{ "Table", 8, -1, -8 },
		{ "Chair", 16, 1, 24 },
		{ "Tires", 31, 2, -6 },
		{ "Bin", 46, 2, -3 },
		{ "Litter", 51, -2, -41 },
	})
	frontage(8, -322, -36, -3, {
		{ "Jeep", -35, 1, -84 },
		{ "Workbench", -11, -5, 3 },
		{ "Tires", 3, -2, 24 },
		{ "Toolbox", 12, 1, 9 },
		{ "Sedan", 32, 0, 69 },
		{ "Tin", 48, -4, -42 },
		{ "Barrels", -54, -4, 22 },
		{ "Litter", -20, 4, -5 },
	})
	frontage(8, -263, -208, -90, {
		{ "Fence", -24, -3, 8 },
		{ "Fence", -8, -4, 0 },
		{ "Bench", -12, 5, 3 },
		{ "Couch", 4, 3, 14 },
		{ "Tires", 19, 1, 41 },
		{ "Tires", 30, 3, -11 },
		{ "Van", 52, -3, 98 },
		{ "Barrels", 72, 1, 13 },
	})
end
