-- Split-level refinery. The old tar pool stays open between the fractionator
-- and the pumping field. Rough ground south of the settling tanks remains wild.
return function(b)
	-- High western machine shops. Break large buildings at the terrace edges.
	b.hall("works", -416, -224, 64, 32, 26, 12)
	b.hall("warehouse", -304, -208, 48, 32, 20, -5)
	b.hall("works", -240, -64, 64, 48, 23, -6)
	b.hall("canopy", -240, 64, 80, 32, 17, 168)
	b.hall("canopy", -342, 128, 64, 32, 13, 180)
	b.tower("stack", -467, -263, 16, 104)
	b.tower("stack", -440, -287, 13, 86)
	b.tower("stack", -369, -142, 18, 81)
	-- Thread the rack supports and pass behind Turbine A to the choir ramp.
	b.path(-450, -165, -320, -174, 12)
	b.path(-320, -174, -185, -182, 12)
	b.path(-185, -182, -104, -183, 8)
	b.path(-104, -183, -104, -154, 8)
	b.path(-104, -154, -88, -154, 8)
	b.path(-320, -174, -328, 88, 13)
	b.path(-328, 88, -295, 88, 11)
	b.path(-295, 88, -295, 38, 11)
	b.path(-295, 38, -146, 7, 11)
	b.wall(-489, -286, -489, -221, 9)
	b.wall(-261, 127, -166, 127, 7)
	-- The highway passes between the last bent and first riser.
	b.hall("custom", -418, -106, 15, 232, 27, 0)
	b.hall("custom", -418, 126, 15, 92, 27, 0)
	b.hall("custom", 185, -56, 180, 16, 37, 0)
	-- A sheltered camp on the low southwest trail.
	b.hall("custom", -410, 197, 148, 44, 36, 0)
	b.hall("works", -384, 288, 96, 48, 20, 167)
	b.tower("tank", -292, 267, 38, 35)
	b.tower("tank", -476, 270, 21, 36)
	-- The shift trail skirts the last settling tank and both canopy aprons.
	b.path(-454, 248, -330, 225, 11)
	b.path(-330, 225, -266, 205, 11)
	b.path(-330, 225, -295, 150, 10)
	b.path(-295, 150, -295, 88, 10)
	b.wall(-478, 311, -396, 333, 7)

	-- The Ordo maintain the oldest gauges in a long clerestory assembly hall.
	b.hall("works", 0, -336, 112, 80, 37, 0)
	b.hall("warehouse", 144, -352, 128, 64, 27, 1)
	b.hall("canopy", 144, -240, 80, 48, 19, 1)
	b.hall("works", 16, -208, 80, 32, 16, 0)
	b.tower("silo", 242, -355, 29, 53)
	b.tower("silo", 246, -316, 29, 47)
	b.path(-93, -269, 66, -269, 18)
	b.path(66, -269, 105, -275, 18)
	b.path(105, -275, 200, -275, 18)
	b.path(200, -275, 258, -269, 18)
	-- The old diagonal clipped the east footing of the gauge works. Keep the
	-- procession east of the plinth and west of Matins on the south approach.
	b.path(66, -269, 72, -235, 14)
	b.path(72, -235, 72, -185, 14)
	b.path(72, -185, 64, -164, 14)
	b.path(64, -164, 50, -111, 14)
	b.path(50, -111, 50, 2, 8)
	b.path(50, 2, 0, 0, 8)
	b.path(0, 0, -65, -6, 6)
	b.path(-65, -6, -65, -84, 6)
	-- Worshippers reach the induction cell from the override or the bell.
	b.path(-65, -84, -54, -84, 6)
	b.path(-54, -84, -30, -98, 6)
	b.path(-30, -98, -30, -130, 5)
	b.path(-30, -98, 50, -111, 6)
	b.wall(-49, -392, 56, -392, 9)
	b.hall("custom", 101, -402, 130, 12, 28, 0)
	b.hall("custom", 68, -361, 18, 70, 9, 0)
	b.wall(105, -394, 256, -394, 9)

	-- Pipe handling yards and compressor houses beyond the east lip.
	b.hall("works", 368, -304, 96, 64, 31, -12)
	b.hall("warehouse", 448, -176, 112, 64, 20, -95)
	b.hall("custom", 309, -132, 64, 198, 138, 0)
	b.hall("works", 448, 0, 128, 64, 24, -92)
	b.tower("stack", 452, -315, 18, 93)
	b.tower("tank", 317, 9, 31, 36)
	b.path(258, -269, 375, -228, 16)
	b.path(375, -228, 367, -103, 20)
	b.path(367, -103, 374, 91, 18)
	b.path(373, 89, 134, 123, 14)
	b.wall(498, -240, 495, -51, 7)

	-- Truck loading and settling tanks follow the shallow drainage back south.
	b.hall("warehouse", 272, 176, 80, 48, 20, 178)
	b.hall("canopy", 400, 176, 96, 64, 21, 183)
	b.hall("works", 432, 336, 80, 64, 26, 175)
	b.hall("canopy", 144, 192, 80, 32, 16, 177)
	b.tower("silo", 495, 311, 30, 51)
	b.path(374, 91, 341, 124, 17)
	b.path(341, 124, 342, 242, 17)
	b.path(342, 242, 370, 216, 14)
	b.path(370, 216, 366, 246, 14)
	b.path(366, 246, 360, 285, 14)
	-- Only the foot trail climbs the notch above the stranded sedan.
	b.path(366, 246, 378, 267, 6)
	b.path(378, 267, 405, 261, 6)
	b.path(405, 261, 402, 270, 6)
	b.path(402, 270, 429, 273, 6)
	b.path(429, 273, 458, 267, 6)
	b.path(371, 118, 89, 156, 17)
	-- Wind-trapped brush and wrecks cluster beside broken service routes.
	for _, p in
		{
			{ "Sedan", 386, -115, 16, 0.95, "solid" },
			{ "Van", 387, -137, -8, 1, "solid" },
			{ "Brush", 394, -181, -12, 1.9, "scatter" },
			{ "Brush", 397, -173, 51, 1.21, "scatter" },
			{ "Brush", 405, -181, 48, 1.43, "scatter" },
			{ "Brush", -419, -196, 0, 1.68, "scatter" },
			{ "Brush", -430, -198, 0, 1.2, "scatter" },
			{ "Brush", -432, -197, 25, 0.93, "scatter" },
			{ "Lamp", -354, -190, 75, 1 },
			{ "Drum", -427, -194, 0, 1 },
			{ "Drum", -422, -193, 0, 1 },
			{ "Bin", -372, -194, 29, 0.7 },
			{ "Sedan", -309, -101, 18, 1, "solid" },
			{ "Pole", -307, -12, 0, 1, "scatter" },
			{ "Crate", -205, 83, -18, 1.3, "solid" },
			{ "Van", -340, 68, -18, 0.89, "solid" },
			{ "Sign", -75, -296, 48, 1.3 },
			{ "Crate", 33, -281, 8, 1.38, "solid" },
			{ "Crate", 26, -282, -18, 1.12 },
			-- Broken delivery load on either shoulder, clear of both road axes.
			{ "Pickup", 90, -245, 17, 0.83, "solid" },
			{ "Brush", 84, -251, 17, 1.48, "scatter" },
			{ "Brush", 81, -248, 89, 0.88, "scatter" },
			{ "Drum", 49, -239, -8, 1 },
			{ "Drum", 45, -241, 16, 0.94 },
			{ "Crate", 51, -246, -19, 1.22, "solid" },
			{ "Brush", 48, -247, 26, 1.5, "scatter" },
			{ "Brush", 53, -241, -32, 0.92, "scatter" },
			{ "Lamp", 101, -279, 56, 0.9 },
			{ "Pole", 203, -228, 0, 1, "scatter" },
			{ "Van", 200, -293, 100, 1, "solid" },
			{ "Fence", 196, -186, 0, 1 },
			{ "Warning", 174, -181, 17, 1.1 },
			{ "Drum", 398, -181, 0, 0.98 },
			{ "Crate", 401, -176, 43, 1.35 },
			{ "Shed", 478, 97, 115, 0.78, "building" },
			{ "Lamp", 415, 120, 9, 1 },
			{ "Drum", 428, 130, 0, 1 },
			{ "Sedan", 404, 285, 111, 1, "solid" },
			{ "Pole", 328, 235, 0, 1, "scatter" },
			{ "Bin", 212, 136, -16, 0.52 },
			{ "Van", 183, 160, -71, 1, "solid" },
			{ "Brush", 203, 200, 52, 2 },
		}
	do
		b.prop(table.unpack(p))
	end

	-- The night shift bus never made it back to Lease 17. Its stop is
	-- opposite the canteen, between the boiler court and the settling tanks.
	b.city()
	b.path(-672, 59, -666, 128, 12)
	b.path(-666, 128, -546, 119, 14)
	b.path(-546, 119, -462, 106, 12)
	b.path(-462, 106, -463, 41, 10)
	b.path(-638, 126, -638, 191, 7)
	-- Leave the highway side of the stop open to the western pipe rack.
	local put = b.prop
	put("Tenement", -695, 104, -6, 0.89, "building")
	put("Tenement", -699, 140, 82, 1.18, "building")
	put("Tenement", -689, 176, 159, 1.1, "building")
	put("Tenement", -657, 166, 178, 0.79, "building")
	put("Tenement", -620, 93, 7, 0.94, "building")
	put("Tenement", -588, 93, 4, 1.22, "building")
	put("Tenement", -519, 82, 6, 0.88, "building")
	put("Tenement", -486, 81, 1, 0.86, "building")
	put("Tenement", -612, 158, 177, 1.3, "building")
	put("Tenement", -578, 153, 182, 0.96, "building")
	put("Tenement", -538, 154, 189, 1.19, "building")
	put("Tenement", -505, 146, 178, 0.83, "building")
	put("Shop", -549, 80, 6, 1.04, "building")
	put("Stop", -559, 135, 185, 0.64, "solid")
	put("Bus", -548, 101, 96, 0.81, "solid")
	put("Pole", -648, 103, 8, 1.05, "upright")
	put("StreetBarrel", -645, 108, 26, 0.91, "solid")
	put("Litter", -650, 112, 13, 0.59, "scatter")
	put("Stripped", -485, 128, 99, 0.81, "solid")
	put("Tire", -504, 127, 13, 0.73, "scatter")
	-- A broken steam plant feeds a pair of water tanks behind the homes.
	put("Boiler", -665, 205, -23, 0.78, "solid")
	put("OilBarrel", -649, 196, 27, 0.86, "solid")
	put("OilBarrel", -655, 189, 6, 0.81, "solid")
	put("Valve", -651, 189, 17, 1.1, "scatter")
	put("HeaderTank", -622, 194, 12, 1.47, "building")
	put("Cistern", -611, 185, -12, 1.06, "solid")
	put("Tin", -629, 188, 14, 0.81, "scatter")
end
