-- Coordinates of the three clear field approaches. Negative Z is the hillside.
local lanes = {
	{ name = "South", x = 0, z = 1, range = 352 },
	{ name = "East", x = 1, z = 0, range = 367 },
	{ name = "West", x = -1, z = 0, range = 367 },
}
local function point(lane, distance, offset)
	return lane.x * distance - lane.z * offset, lane.z * distance + lane.x * offset
end
return { lanes = lanes, point = point, breach = 68 }
