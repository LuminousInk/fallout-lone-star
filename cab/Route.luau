-- A driver follows either Boneyard approach to I-20, then the shared
-- refinery road. Read the survey, including its short curved segments.
local Route = {}
local function project(r, x, z)
	local dx, dz = r.bx - r.ax, r.bz - r.az
	local len = math.sqrt(dx * dx + dz * dz)
	local t = math.clamp(((x - r.ax) * dx + (z - r.az) * dz) / (len * len), 0, 1)
	local miss = (x - r.ax - t * dx) ^ 2 + (z - r.az - t * dz) ^ 2
	return t, len, miss
end

function Route.next(data, p, target)
	local home, loop, oil = data.districts[1], data.districts[8], data.districts[5]
	local key = target.key
	local back = key == "roundhouse" or key == "return"
	local mail = target == data.exchange or key == "exchange"
	local market = key == "loop"
	if not (back or mail or market or key == "perdido" or key == "governor") then
		return nil
	end
	local x, z = p.X, p.Z
	if (x - target.x) ^ 2 + (z - target.z) ^ 2 < 80 ^ 2 then
		return nil
	end

	-- Road segments on this corridor point away from Strawn.
	local function onRoute(r)
		local approach = r.ax >= home.x and r.az >= home.z and r.bx <= loop.x and r.bz <= loop.z and r.bz >= r.az
		local east = r.ax >= loop.x and r.bx <= oil.x and r.az > home.z and r.bz > home.z
		return (approach or east) and r.bx >= r.ax and (r.bx > r.ax or r.bz > r.az)
	end
	local current, t, len
	local best = 240 ^ 2
	for _, r in data.roads do
		if onRoute(r) then
			local u, length, dist = project(r, x, z)
			if dist < best then
				current, t, len, best = r, u, length, dist
			end
		end
	end
	if not current then
		return nil
	end
	local reverse = back or (market and current.ax >= loop.x) or (mail and x > data.exchange.x)
	-- Stop at the mouth of sharp turns until the driver is close enough to
	-- see the next road. Look farther ahead on the straight parts.
	local remaining = if reverse then t * len else (1 - t) * len
	if remaining < 18 then
		-- At I-20 favor the east gate on the return trip. Both coordinates
		-- matter because the south gate has two segments sharing X.
		local following
		for _, r in data.roads do
			if onRoute(r) then
				local joins = if reverse
					then r.bx == current.ax and r.bz == current.az
					else r.ax == current.bx and r.az == current.bz
				if joins and (not following or r.ax > following.ax) then
					following = r
				end
			end
		end
		current = following
		if not current then
			return nil
		end
		t = if reverse then 1 else 0
		len = math.sqrt((current.bx - current.ax) ^ 2 + (current.bz - current.az) ^ 2)
	end
	local ahead = math.clamp(t + (if reverse then -86 else 86) / len, 0, 1)
	return { x = current.ax + ahead * (current.bx - current.ax), z = current.az + ahead * (current.bz - current.az) }
end
return Route
