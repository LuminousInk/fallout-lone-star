-- Broken shop rows. The street planner rejects occupied lots, crossings and rails.
return function(add, roads)
	local placed = 0
	local curb = {}
	for _, road in roads do
		local dx, dz = road.bx - road.ax, road.bz - road.az
		local length = math.sqrt(dx * dx + dz * dz)
		if length < 420 then
			continue
		end
		dx, dz = dx / length, dz / length
		local seed = math.floor(math.abs(road.ax * 7 + road.bz * 11 + road.az))
		local side = if seed % 2 == 0 then 1 else -1
		for d = 190 + seed % 101, length - 155, 1030 do
			local angle = math.deg(math.atan2(side * dz, -side * dx))
			local variant = (seed + math.floor(d / 31)) % 12
			for index = -1, 1 do
				local i = (variant + index * 5) % 12 + 1
				local setback = road.halfWidth + if i == 7 or i == 9 or i == 10 then 54 else 42
				for _, extra in { 0, 21 } do
					local along = d + index * 58
					local x = road.ax + dx * along - dz * side * (setback + extra)
					local z = road.az + dz * (d + index * 58) + dx * side * (setback + extra)
					if add("BrickShop" .. i, x, z, angle, true) then
						placed += 1
						local objects = { "NewsRack", "Litter", "Bench", "Bin", "Hydrant", "Lamp" }
						local a = (variant + i) % #objects + 1
						local distance = side * (road.halfWidth + 9)
						table.insert(
							curb,
							{
								objects[a],
								road.ax + dx * along - dz * distance,
								road.az + dz * along + dx * distance,
								angle,
							}
						)
						if i % 2 == 1 then
							table.insert(
								curb,
								{
									if i % 4 == 1 then "Husk" else "Oxide",
									road.ax + dx * (along + 16) - dz * distance,
									road.az + dz * (along + 16) + dx * distance,
									angle + 83,
								}
							)
						end
						break
					end
				end
			end
			side = -side
		end
	end
	for _, p in curb do
		add(p[1], p[2], p[3], p[4], true)
	end
	return placed
end
