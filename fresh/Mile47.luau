-- Telegraph stop on the north shoulder of the eastbound main, before the refinery.
-- All support samples fit inside tile (26, 2). No change to the save-slot catalog.
local stop = { x = 3392, z = 294 }
function stop.reserved(x, z, r)
	return (math.abs(x - stop.x) < 56 + r and math.abs(z - stop.z) < 33 + r)
		or (x > 3200 - r and x < 3560 + r and z > 175 - r and z < 245 + r)
end

function stop.build(root, g, reward)
	local place = Instance.new("Model")
	place.Name = "Mile 47"
	local function put(kind, x, z, yaw, scale, mode)
		return g.put(place, kind, stop.x + x, stop.z + z, yaw, scale, mode)
	end
	require(script.Parent.RelayHut)(place, g, stop.x, stop.z)
	require(script.Parent.WindPump)(place, g, stop.x - 40, stop.z - 6)
	-- An old service truck pulled out of the way of the porch steps.
	put("Pickup", 34, 11, -32, 0.8, "solid")
	put("Drum", 21, 3, 22, 0.95, "solid")
	put("Drum", 22, -1, -9, 0.86, "solid")
	put("Pole", 46, -13, 4, 1, "scatter")
	local box = put("Crate", 15, 16, 11, 1.15, "solid")
	box.Name = "Line crew supplies"
	reward(box, "Mile 47", "Salvage wire · 4 scrap")
	-- Scour along the trough and windblown pockets against the walls.
	for _, p in
		{
			{ -47, 12, 1.6 },
			{ -45, 15, 0.9 },
			{ -39, 14, 1.25 },
			{ -26, -16, 1.9 },
			{ -23, -14, 0.83 },
			{ -19, 8, 1.3 },
			{ -18, 11, 0.92 },
			{ 18, -6, 1.1 },
			{ 24, -4, 1.65 },
			{ 41, 16, 1.3 },
			{ 43, 18, 0.9 },
			{ 42, 22, 0.72 },
		}
	do
		put("Brush", p[1], p[2], p[1] * 13, p[3], "scatter")
	end
	put("Shale", -32, 17, 51, 0.16, "scatter")
	put("Shale", -28, 20, -4, 0.12, "scatter")
	put("Outcrop", -48, -24, 21, 0.32, "scatter")
	put("Shale", -33, -22, -17, 0.28, "scatter")
	put("Outcrop", 29, -23, 129, 0.24, "scatter")
	put("Rock", 42, -21, -29, 0.19, "scatter")
	put("Fence", -23, 14, 23, 0.79, "solid")
	put("Fence", 27, -8, -12, 0.86, "solid")
	put("Branch", -23, 18, 38, 1.21, "scatter")
	put("Gravel", 19, 11, 60, 0.85, "scatter")
	put("Scree", 21, 14, 45, 0.71, "scatter")
	put("Gravel", -10, 13, -26, 0.82, "scatter")
	put("Shale", 47, 22, -18, 0.19, "scatter")
	place.Parent = root
end
return stop
