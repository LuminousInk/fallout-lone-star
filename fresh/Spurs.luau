-- Parameters are shared by the offline builder, world atlas, HUD and scatter clearance.
return function(slots, mainline)
	local lines = {}
	for _, i in { 3, 5 } do
		local site = slots[i]
		local north = i == 3
		local start = site.x - (if north then 1232 else 1088)
		local dest = site.z + (if north then 472 else -418)
		local line = { name = if north then "Wattz" else "Perdido", main = if north then 233 else 254, points = {} }
		for x = start, site.x + 208, 16 do
			local t = math.clamp((x - start) / 800, 0, 1)
			local base = mainline(x) + line.main - 254
			table.insert(
				line.points,
				{ x, base + (dest - base) * t * t * (3 - 2 * t) + (if north then -1 else 1) * 154 * t * (1 - t) ^ 3 }
			)
		end
		table.insert(lines, line)
	end
	return lines
end
