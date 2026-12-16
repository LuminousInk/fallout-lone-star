-- Keep one writer and give each occupied cell its own quota. Cached
-- tiles cost no quota. Resume on the next sweep using fresh positions.
local StreamPass = {}
function StreamPass.stopAt(stops, site, run, bounds)
	local distance = if site.kind == "wilderness" then 420 else 700
	-- A long crossing can be visible from either rim well before the
	-- player reaches the default distance from its center.
	local rx, rz = distance, distance
	if site.kind == "scenery" and bounds then
		rx = math.max(rx, 420 - bounds[1], 420 + bounds[2])
		rz = math.max(rz, 420 - bounds[3], 420 + bounds[4])
	end
	table.insert(stops, {
		name = site.name,
		x = site.x,
		z = site.z,
		rangeX = rx,
		rangeZ = rz,
		bounds = bounds,
		run = run,
	})
end

function StreamPass.focus(players)
	local centers = {}
	local function add(p)
		-- A doorway can be in range of one visitor but outside another's
		-- range even when they share terrain. Keep distinct world positions.
		for _, other in centers do
			if p.X == other.X and p.Z == other.Z then
				return
			end
		end
		table.insert(centers, p)
	end
	for _, player in players do
		local char = player.Character
		local human = char and char:FindFirstChildOfClass("Humanoid")
		if human and human.Health > 0 then
			add(char:GetPivot().Position)
			local seat = human.SeatPart
			if seat and seat.Occupant == human then
				add((seat.AssemblyRootPart or seat).Position)
			end
		elseif player.ReplicationFocus and player.ReplicationFocus:IsA("BasePart") then
			add(player.ReplicationFocus.Position)
		end
	end
	return centers
end

-- The terrain writer only promotes cells (empty -> terrain -> dressed).
-- Keep a cursor per occupied center, so waiting for a district or a slower
-- teammate never scans the full 19 x 19 square again. Drop departed centers.
local offsets = {}
local limit = {}
for r = 1, 9 do
	for j = -r, r - 1 do
		table.insert(offsets, { j, -r })
		table.insert(offsets, { r, j })
		table.insert(offsets, { -j, r })
		table.insert(offsets, { -r, -j })
	end
	limit[r] = #offsets
end

local function fill(tile, cell, r, distant, quota)
	while cell.next <= limit[r] do
		local delta = offsets[cell.next]
		cell.next += 1
		if tile(cell.x + delta[1], cell.z + delta[2], distant) then
			quota -= 1
			if quota == 0 then
				return true
			end
		end
	end
	return false
end

-- At most two foci per player. Avoid making string keys every sweep.
local function findCell(cells, x, z)
	for _, c in cells do
		if c.x == x and c.z == z then
			return c
		end
	end
	return nil
end
-- Different worlds and disposable writers must never share coverage.
local previous = setmetatable({}, { __mode = "k" })
function StreamPass.step(centers, tile, districts)
	local old = previous[tile]
	local cells = {}
	for _, p in centers do
		local x, z = math.floor(p.X / 128), math.floor(p.Z / 128)
		if findCell(cells, x, z) then
			continue
		end
		local cell = old and findCell(old, x, z)
		if not cell then
			tile(x, z, false)
			cell = { x = x, z = z, next = 1 }
		end
		table.insert(cells, cell)
	end
	previous[tile] = cells
	for _, cell in cells do
		fill(tile, cell, 1, false, 8)
	end
	-- Keep passing the actual player positions. A threshold can lie between
	-- two points in the same 128-stud tile.
	local pending = districts(centers)
	local horizons = {}
	for _, cell in cells do
		if fill(tile, cell, 5, false, 4) then
			pending = true
		elseif cell.next <= limit[9] then
			table.insert(horizons, cell)
		end
	end
	for _, cell in horizons do
		pending = fill(tile, cell, 9, true, 6) or pending
	end
	return pending
end
return StreamPass
