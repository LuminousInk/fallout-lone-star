-- Wind-trapped scrub on the leeward side of the six freight barricades.
-- Offsets are surveyed away from the attack lanes and from the switching tracks.
local patches = {
	{ -338, -26, "Branch", 148, 0.78 },
	{ -333, 39, "Log", 26, 0.66 },
	{ 337, -34, "Scree", -25, 1.18 },
	{ 331, 30, "Branch", -73, 0.9 },
	{ -34, 291, "Log", 81, 0.78 },
	{ 25, 301, "Scree", 124, 1.36 },
}

return function(root, g)
	local random = Random.new(3901)
	local check = OverlapParams.new()
	check.MaxParts = 1
	check.FilterType = Enum.RaycastFilterType.Include
	check.FilterDescendantsInstances = { workspace.Boneyard, root }
	local function place(key, x, z, angle, scale, radius)
		local pos, normal, material = g.required(x, z)
		if normal.Y < 0.91 or material == Enum.Material.Asphalt or material == Enum.Material.Water then
			return
		end
		-- A building or parked vehicle may have changed since the initial survey.
		if
			#workspace:GetPartBoundsInBox(
				CFrame.new(pos + Vector3.yAxis * 1.5),
				Vector3.new(radius * 2, 4, radius * 2),
				check
			) > 0
		then
			return
		end
		g.put(root, key, x, z, angle, scale, "scatter")
	end
	for i, patch in patches do
		local x, z, key, angle, scale = table.unpack(patch)
		local side = if i % 2 == 0 then 1 else -1
		place(key, x, z, angle, scale, if key == "Log" then 6 else 4)
		place("Brush", x + 4, z + side * 5, random:NextInteger(0, 359), random:NextNumber(2.2, 3.1), 2)
		place("Brush", x + 6.6, z + side * 3, random:NextInteger(0, 359), random:NextNumber(1.25, 2.1), 1.4)
		place(
			if i % 3 == 0 then "Gravel" else "Scree",
			x - 5,
			z - side * 4,
			angle + 43,
			random:NextNumber(0.6, 0.95),
			3
		)
	end
end
