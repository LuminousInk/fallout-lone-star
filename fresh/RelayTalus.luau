-- Keep two open lines through the wash, especially north of the line office.
return function(parent, ground)
	local function set(kind, x, z, yaw, scale)
		ground.put(parent, kind, x, z, yaw, scale, "scatter")
	end

	-- West rockfall. Fragments fan south, breaking up into loose scree.
	set("Outcrop", 3233, 196, -67, 0.37)
	set("Outcrop", 3254, 192, -78, 0.24)
	set("Shale", 3221, 203, -58, 0.18)
	set("Shale", 3248, 207, -64, 0.21)
	set("Talus", 3266, 198, -85, 0.29)
	set("Talus", 3235, 211, -71, 0.24)
	set("Talus", 3257, 216, -96, 0.15)
	set("Scree", 3231, 218, -58, 1.19)
	set("Scree", 3257, 223, -108, 0.86)
	set("Rock", 3216, 210, 74, 0.12)
	set("Gravel", 3226, 222, 17, 0.8)
	set("Brush", 3269, 204, 35, 1.83)
	set("Brush", 3272, 207, 126, 1.09)
	set("Branch", 3266, 211, 6, 1.16)

	-- A snag above a pocket of scrub just west of the wind pump.
	set("Shale", 3334, 208, -102, 0.19)
	set("Snag", 3327, 216, 114, 0.96)
	set("Log", 3336, 222, 29, 0.89)
	set("Brush", 3323, 219, 53, 2.25)
	set("Brush", 3320, 216, -83, 1.28)
	set("Brush", 3333, 218, 12, 1.74)
	set("Brush", 3342, 225, 154, 1.17)
	set("Branch", 3346, 230, -20, 0.82)

	-- Low east shelf, split by a fallen tree at the end of the draw.
	set("Outcrop", 3489, 196, -117, 0.27)
	set("Shale", 3506, 201, -106, 0.18)
	set("Talus", 3475, 199, -135, 0.2)
	set("Scree", 3470, 204, -109, 0.92)
	set("Fall", 3517, 211, -64, 0.83)
	set("Rock", 3536, 215, 9, 0.16)
	set("Rock", 3543, 214, -32, 0.11)
	set("Branch", 3523, 223, 16, 1.08)
	set("Brush", 3534, 220, -25, 1.92)
	set("Brush", 3530, 218, 90, 1.25)
	set("Gravel", 3529, 227, 7, 0.74)
end
