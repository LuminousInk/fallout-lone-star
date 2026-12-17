-- Surveyed offsets from district origins, never new terrain pads. The caller
-- owns slope, streaming, rail and road checks. Keep call order independent of
-- which nearby meshes have loaded, including when a large prop is rejected.
return function(place, slots, infill)
	local function group(index, x, z, props)
		local site = slots[index]
		for _, p in props do
			place(p[1], site.x + x + p[2], site.z + z + p[3], p[4])
		end
	end

	-- Strawn. A stripped truck by the garage, off the west attack lane.
	group(1, -150, -60, {
		{ "Flatbed", -6, 0, -4 },
		{ "Workbench", 10, -10, 176 },
		{ "Toolbox", 11, -2, 33 },
		{ "Tires", 9, 9, 15 },
		{ "Lamp", 4, -19, 66 },
	})
	-- Off-shift meals between the sidings. Leave the south apron clear.
	group(1, 140, 35, {
		{ "Table", 1, 3, -12 },
		{ "Chair", 5, -5, 160 },
		{ "Chair", -9, 8, -74 },
		{ "Lamp", -9, -4, -25 },
		{ "Locker", 11, 9, 84 },
	})
	group(1, -157, 175, {
		{ "Trailer", 6, 0, 8 },
		{ "Crates", -8, 7, -18 },
		{ "Barrels", -10, -5, 30 },
		{ "Fence", -11, -16, 4 },
	})

	-- San Saba. Two waiting places outside the ward and a supply intake
	-- below the processional road, away from the clinic vote.
	group(2, 274, 124, {
		{ "Fence", -9, 10, -7 },
		{ "Fence", 4, 12, -11 },
		{ "Chair", 3, 4, -18 },
		{ "Chair", -5, 3, 12 },
		{ "Lamp", -12, 0, 108 },
		{ "Table", 11, -6, 74 },
	})
	group(2, -316, 181, {
		{ "Trailer", 1, -6, 86 },
		{ "Locker", -13, 9, -105 },
		{ "Crates", 0, 9, -7 },
		{ "Table", 13, 10, 17 },
	})

	-- Wattz. Damaged deliveries are broken down at the north dock. Keep
	-- the southern distributor clear of the night market and freight bay.
	group(3, -338, -210, {
		{ "Flatbed", 7, -2, 173 },
		{ "Crates", -8, -10, -6 },
		{ "Crates", -10, 3, 24 },
		{ "Toolbox", -7, 13, -53 },
	})
	group(3, 90, 313, {
		{ "Billboard", 0, -14, 175 },
		{ "Workbench", 8, -3, 169 },
		{ "Generator", -8, -4, 34 },
		{ "Crates", 10, 9, 6 },
		{ "Lamp", -14, 4, 31 },
	})

	-- Webb. Crew lockers behind flight school and a mobile power cart
	-- on the inland side of the weather station, well off the runway.
	group(4, -173, -378, {
		{ "Locker", -10, 7, 0 },
		{ "Locker", -2, 7, 3 },
		{ "Locker", 6, 7, 0 },
		{ "Chair", 10, -5, 84 },
		{ "Table", -3, -7, 10 },
	})
	group(4, 130, -316, {
		{ "Jeep", -7, 1, -9 },
		{ "Generator", 8, 7, 83 },
		{ "Toolbox", 4, -3, 13 },
		{ "Lamp", 13, -8, 43 },
	})

	-- Perdido. Two generations of repair equipment flank the process
	-- plant. A crooked fence contains the abandoned drum collection.
	group(5, -326, -248, {
		{ "Generator", -9, -5, 81 },
		{ "Workbench", 5, -9, 179 },
		{ "Barrels", -10, 7, 11 },
		{ "Toolbox", 11, -1, -27 },
	})
	group(5, 252, 73, {
		{ "Fence", -8, -14, 5 },
		{ "Fence", 5, -14, -8 },
		{ "Fence", 14, -5, 80 },
		{ "Barrels", 3, -4, 8 },
		{ "Barrels", -10, -2, -29 },
		{ "Barrels", -3, 10, 37 },
	})
	group(5, -80, -206, {
		{ "Trailer", 8, 1, -6 },
		{ "Generator", -8, -9, -91 },
		{ "Crates", -11, 5, 22 },
		{ "Lamp", -3, 12, 33 },
	})

	-- Phantom. Field repair in the motor pool and a listening desk under
	-- the relay, with a gap between the receiver and the generator.
	group(6, -325, -94, {
		{ "Jeep", -7, -2, 184 },
		{ "Tires", 8, 8, -7 },
		{ "Toolbox", 10, -2, 13 },
		{ "Crates", 9, -12, 14 },
	})
	group(6, 301, -168, {
		{ "Generator", -11, 10, -70 },
		{ "Table", 4, -7, 15 },
		{ "Chair", 6, 1, 21 },
		{ "Lamp", 14, -7, 77 },
		{ "Locker", -6, -12, -28 },
	})

	-- Sinkhole. High west bank only. The bridge, storm survey and valet
	-- bay stay open. Two empty seats face the drop from the old overlook.
	group(7, -192, -198, {
		{ "Fence", 10, -7, 90 },
		{ "Fence", 12, 6, 72 },
		{ "Chair", 1, -8, -78 },
		{ "Chair", 0, 6, -94 },
		{ "Lamp", -6, 0, -6 },
		{ "Table", -15, 8, 39 },
	})
	group(7, -344, 212, {
		{ "Billboard", -6, -12, 172 },
		{ "Locker", 11, -7, 91 },
		{ "Crates", 8, 6, -13 },
		{ "Table", -7, 1, 26 },
		{ "Chair", -10, -6, 172 },
	})

	-- Last Exit. A tire exchange above the launch lane. Across the ramps
	-- a tow crew scavenges parts and stores wrecks behind the billboard.
	group(8, -211, 25, {
		{ "Workbench", 1, 10, 2 },
		{ "Tires", 13, 6, -17 },
		{ "Tires", -12, 8, 27 },
		{ "Toolbox", -8, -2, 80 },
		{ "Lamp", 8, -2, 8 },
	})
	group(8, 157, -151, {
		{ "Flatbed", -6, 0, 9 },
		{ "Tires", 10, -7, 21 },
		{ "Generator", 9, 8, -15 },
		{ "Toolbox", 13, 0, -13 },
	})
	group(8, 174, 220, {
		{ "Billboard", 4, 19, 11 },
		{ "Jeep", -13, 0, 16 },
		{ "Trailer", 9, -3, -7 },
		{ "Barrels", -4, -13, 75 },
	})

	-- Strawn. South of the bunk row, an old brake shop doubles as the
	-- night shift's mess. The east side opens toward the apron's lights.
	group(1, -79, 177, {
		{ "Fence", -17, -10, 88 },
		{ "Fence", -18, 4, 99 },
		{ "Workbench", -8, -10, -87 },
		{ "Toolbox", 0, -14, 25 },
		{ "Tires", -6, 3, 14 },
		{ "Generator", -14, 17, -43 },
		{ "Locker", 9, -16, 177 },
		{ "Locker", 15, -16, 175 },
		{ "Table", 9, 4, -8 },
		{ "BenchSeat", 10, -4, 174 },
		{ "BenchSeat", 5, 13, -26 },
	})

	-- San Saba. Evacuation transport, with a line of seats facing the bed.
	group(2, -202, 104, {
		{ "Flatbed", -7, -3, 77 },
		{ "BenchSeat", -10, 12, 9 },
		{ "BenchSeat", -1, 10, -17 },
		{ "Crates", 16, -6, 19 },
		{ "Locker", 16, 5, 82 },
	})

	-- Wattz. One end of the returns cage has been pried open.
	group(3, 338, 184, {
		{ "Fence", -12, -6, 89 },
		{ "Fence", -12, 7, 94 },
		{ "Fence", -2, 16, 8 },
		{ "Fence", 12, 9, 49 },
		{ "Crates", 0, 4, -4 },
		{ "Toolbox", 11, -5, 49 },
	})

	-- Webb. The billeting office has moved outside the back of the stores.
	group(4, -256, 230, {
		{ "Table", -9, -6, 178 },
		{ "BenchSeat", -10, -14, 184 },
		{ "Crates", 5, -7, -15 },
		{ "BenchSeat", -5, 9, 3 },
		{ "BenchSeat", 7, 11, -18 },
		{ "BenchSeat", -8, 18, 16 },
	})

	-- Perdido. A stranded service truck and a trail of discarded drums.
	group(5, 80, 203, {
		{ "Flatbed", -6, 0, -11 },
		{ "Barrels", 9, 10, 47 },
		{ "Barrels", 14, -4, -9 },
		{ "Toolbox", 6, -12, 3 },
	})

	-- Phantom. Spare power set on the quiet side of the south relay.
	group(6, -54, 244, {
		{ "Generator", 8, 4, 3 },
		{ "Generator", -6, 2, 7 },
		{ "Locker", -15, -9, -130 },
		{ "Toolbox", -1, -10, -46 },
	})

	-- Sinkhole. The baggage desk left behind by the toll road.
	group(7, -91, -112, {
		{ "Locker", 12, -11, 71 },
		{ "Locker", 14, -5, 69 },
		{ "Locker", 15, 1, 86 },
		{ "Table", 2, -4, 79 },
		{ "Crates", -7, 10, 11 },
	})

	-- Last Exit. Spectators sit behind the discarded tires on the bend.
	group(8, -93, -186, {
		{ "Tires", -10, 9, -5 },
		{ "Tires", 2, 13, -18 },
		{ "Tires", 15, 7, 42 },
		{ "BenchSeat", -6, -2, 156 },
		{ "BenchSeat", 6, -3, -163 },
		{ "Barrels", -13, -12, 31 },
	})
	if not infill then
		return
	end
	-- Work areas follow the district's industry. Offset the far side of
	-- each scene so the open edge still faces the arrival road.
	local function annex(id, x, z, angle, items)
		local c, s = math.cos(math.rad(angle)), math.sin(math.rad(angle))
		for _, p in items do
			infill(p[1], slots[id].x + x + c * p[2] + s * p[3], slots[id].z + z - s * p[2] + c * p[3], angle + p[4])
		end
	end
	local depot = {
		{ "Trailer", 0, 0, 90 },
		{ "Flatbed", 36, 8, 32 },
		{ "Crates", -12, 16, 8 },
		{ "Crates", -2, 14, -7 },
		{ "Barrels", 17, 17, 31 },
		{ "Lamp", -26, 9, 64 },
		{ "Fence", -31, -6, 86 },
	}
	local repair = {
		{ "Jeep", 0, 0, 16 },
		{ "Workbench", 15, -3, 92 },
		{ "Generator", 16, 13, 8 },
		{ "Tires", -12, 7, 24 },
		{ "Toolbox", -9, -8, -17 },
		{ "Locker", 12, -13, 80 },
		{ "Lamp", -14, -13, 6 },
	}
	local shelter = {
		{ "BenchSeat", -9, 0, 8 },
		{ "BenchSeat", 5, 2, -13 },
		{ "Table", -8, 10, 3 },
		{ "Chair", -1, 14, -71 },
		{ "Lamp", 15, 7, 27 },
		{ "Fence", -9, -8, 2 },
		{ "Fence", 6, -9, 7 },
		{ "Locker", -21, 4, 98 },
	}
	annex(1, -207, 125, 43, repair)
	annex(2, 242, 171, -61, shelter)
	annex(3, -283, -255, -19, depot)
	annex(3, 306, 229, 124, repair)
	annex(4, -229, -365, 5, depot)
	annex(4, -288, 186, 81, repair)
	annex(5, 306, 103, 131, depot)
	annex(6, -279, -137, 37, repair)
	annex(7, -310, -201, 51, shelter)
	annex(8, 337, 116, -73, repair)
	annex(9, 182, 119, 126, depot)
	annex(9, -197, 102, 28, shelter)
	-- Working edges. Queue these last so a small detail can never
	-- displace a vehicle or the furniture at an arrival point.
	annex(1, -207, 125, 43, {
		{ "Husk", -30, 2, 19 },
		{ "Tire", -21, 10, -14 },
		{ "Drum", -25, -11, 20 },
	})
	annex(2, 242, 171, -61, {
		{ "Van", 32, 1, 5 },
		{ "Footlocker", 17, -8, 89 },
		{ "Crates", 22, 14, 10 },
	})
	annex(3, -283, -255, -19, {
		{ "Shelving", -18, -16, 0 },
		{ "AirUnit", -7, -17, 7 },
		{ "AirUnit", 4, -16, -4 },
		{ "Toolbox", -10, -10, 31 },
	})
	annex(4, -229, -365, 5, {
		{ "Generator", -19, -16, 86 },
		{ "Cargo", -4, -16, -7 },
		{ "Cargo", 7, -17, 3 },
	})
	annex(5, 306, 103, 131, {
		{ "HeaderTank", -21, -22, 92 },
		{ "Valve", -9, -22, 7 },
		{ "Drum", -3, -19, 19 },
		{ "Drum", 2, -20, -8 },
	})
	annex(6, -279, -137, 37, {
		{ "AirUnit", 28, 14, -9 },
		{ "Shelving", 29, 0, 90 },
		{ "Crate", 24, -7, 5 },
	})
	annex(7, -310, -201, 51, {
		{ "Husk", 31, 1, 28 },
		{ "NewsRack", 19, -8, 24 },
		{ "Litter", 22, 10, 62 },
		{ "Husk", 45, 21, 46 },
		{ "Tire", 30, 16, -13 },
		{ "StreetBarrel", 39, -7, 23 },
		{ "Fence", 51, 2, 87 },
		{ "Fence", 53, 11, 77 },
		{ "Toolbox", 41, 12, -27 },
	})
	annex(8, 337, 116, -73, {
		{ "Stripped", -31, 1, -11 },
		{ "Tires", -23, -10, 9 },
		{ "Tire", -21, 6, 32 },
		{ "Tire", -24, 9, 8 },
	})
	annex(9, -197, 102, 28, {
		{ "Meter", 19, -8, 92 },
		{ "Bench", 25, 4, 82 },
		{ "Bin", 23, 13, -9 },
	})
end
