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
	local centers, seen = {}, {}
	local function add(p)
		local key = math.floor(p.X / 128) .. "/" .. math.floor(p.Z / 128)
		if not seen[key] then
			seen[key] = true
			table.insert(centers, p)
		end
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

local function fill(tile, p, first, last, distant, quota)
	local x, z = math.floor(p.X / 128), math.floor(p.Z / 128)
	local function visit(i, j)
		if tile(x + i, z + j, distant) then
			quota -= 1
		end
		return quota == 0
	end
	for r = first, last do
		for j = -r, r - 1 do
			if visit(j, -r) or visit(r, j) or visit(-j, r) or visit(-r, -j) then
				return true
			end
		end
	end
	return false
end

function StreamPass.step(centers, tile, districts)
	for _, p in centers do
		tile(math.floor(p.X / 128), math.floor(p.Z / 128), false)
	end
	for _, p in centers do
		fill(tile, p, 1, 1, false, 8)
	end
	local pending = districts(centers)
	local horizons = {}
	for _, p in centers do
		if fill(tile, p, 2, 5, false, 4) then
			pending = true
		else
			table.insert(horizons, p)
		end
	end
	-- A distant driver must not starve a settled player's horizon.
	for _, p in horizons do
		pending = fill(tile, p, 6, 9, true, 6) or pending
	end
	return pending
end
return StreamPass
