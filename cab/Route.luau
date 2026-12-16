-- Build the shortest-path tree once per selected pin. A bend is never skipped
-- by the long straightaway lookahead used for the county map.
local Route = {}
local cached

local function nearest(edges, x, z, limit)
	local best, current, position = limit or 240 ^ 2, nil, nil
	for _, edge in edges do
		local dx, dz = x - edge.a.x, z - edge.a.z
		local s = math.clamp(dx * edge.ux + dz * edge.uz, 0, edge.len)
		local dist = (dx - edge.ux * s) ^ 2 + (dz - edge.uz * s) ^ 2
		if dist < best then
			best, current, position = dist, edge, s
		end
	end
	return current, position, best
end

local function survey(data, target)
	local nodes, edges = {}, {}
	local function node(x, z)
		for _, n in nodes do
			if math.abs(n.x - x) < 0.001 and math.abs(n.z - z) < 0.001 then
				return n
			end
		end
		local n = { x = x, z = z, links = {}, cost = math.huge }
		table.insert(nodes, n)
		return n
	end
	local function link(a, b)
		if a == b then
			return
		end
		local dx, dz = b.x - a.x, b.z - a.z
		local len = math.sqrt(dx * dx + dz * dz)
		a.links[b], b.links[a] = len, len
		table.insert(edges, { a = a, b = b, ux = dx / len, uz = dz / len, len = len })
	end
	for _, road in data.roads do
		link(node(road.ax, road.az), node(road.bx, road.bz))
	end
	-- The three field roads stop at the yard gates; join only these short
	-- gaps. Other crossings such as overpasses remain grade-separated.
	local home = data.districts[1]
	local hub = node(home.x, home.z)
	for _, n in nodes do
		if (n.x - home.x) ^ 2 + (n.z - home.z) ^ 2 <= 70 ^ 2 then
			link(hub, n)
			-- Prefer the old east gate on close calls. The southern exit
			-- crosses both freight tracks and costs one truck length.
			if n.z > home.z then
				hub.links[n] += 24
				n.links[hub] += 24
			end
		end
	end
	local edge, s, gap = nearest(edges, target.x, target.z, if target.kind == "wilderness" then math.huge else nil)
	if not edge then
		return edges
	end
	local goal = node(edge.a.x + s * edge.ux, edge.a.z + s * edge.uz)
	if goal ~= edge.a and goal ~= edge.b then
		-- Roadside stops split their segment so both directions can approach.
		table.remove(edges, table.find(edges, edge))
		edge.a.links[edge.b], edge.b.links[edge.a] = nil, nil
		link(edge.a, goal)
		link(goal, edge.b)
	end
	goal.cost = 0
	while true do
		local best
		for _, n in nodes do
			if not n.visited and n.cost < math.huge and (not best or n.cost < best.cost) then
				best = n
			end
		end
		if not best then
			break
		end
		best.visited = true
		for neighbor, length in best.links do
			local cost = best.cost + length
			if cost < neighbor.cost then
				neighbor.cost, neighbor.toward = cost, best
			end
		end
	end
	return edges, math.sqrt(gap), hub
end

-- One county graph for driver directions, travel time and the caravan marker.
function Route.itinerary(data, target)
	local _, _, head = survey(data, target)
	if not head or head.cost == math.huge then
		return nil
	end
	local points, distance = {}, 0
	local function stop(x, z)
		local prev = points[#points]
		if prev then
			distance += math.sqrt((x - prev.x) ^ 2 + (z - prev.z) ^ 2)
		end
		table.insert(points, { x = x, z = z, at = distance })
	end
	while head do
		stop(head.x, head.z)
		head = head.toward
	end
	stop(target.x, target.z)
	return points, distance
end

-- Objectives can be outside streaming range even after entering a district.
-- Use replicated coordinates for the final leg without requiring the props.
function Route.job(markers, pos, pin)
	if not pin or not pin.key or (pos.X - pin.x) ^ 2 + (pos.Z - pin.z) ^ 2 >= 1050 ^ 2 then
		return nil
	end
	return markers:GetAttribute("Job_" .. pin.key)
end

-- The county survey survives district streaming. A wave offers a detour,
-- never a forced route change. New arrivals can pick up the nearest shared job.
function Route.priority(districts, markers, remaining, position, preferred)
	if remaining > 0 then
		return districts[1], "DEFEND BONEYARD  /  " .. remaining
	end
	local best, caption, distance = nil, nil, math.huge
	for _, district in districts do
		local title = markers:GetAttribute("InProgress_" .. district.key)
		if title and markers:GetAttribute("Job_" .. district.key) then
			local gap = (position.X - district.x) ^ 2 + (position.Z - district.z) ^ 2
			if district == preferred or gap < distance then
				best, caption, distance = district, "RESUME  /  " .. string.upper(title), gap
				if district == preferred then
					break
				end
			end
		end
	end
	return best, caption
end

function Route.next(data, p, target)
	local wild = target.kind == "wilderness"
	local distance = (p.X - target.x) ^ 2 + (p.Z - target.z) ^ 2
	if distance < (if wild then 1 else 80 ^ 2) then
		return nil
	end
	if
		not cached
		or cached.wild ~= wild
		or cached.roads ~= data.roads
		or cached.x ~= target.x
		or cached.z ~= target.z
	then
		local edges, gap = survey(data, target)
		cached = { roads = data.roads, x = target.x, z = target.z, edges = edges, gap = gap, wild = wild }
	end
	-- Once inside the road-to-stop distance, stay on the last bearing even
	-- while passing other segments. Otherwise the GPS sends the driver back.
	local direct = if wild then target else nil
	if wild and cached.gap and distance <= (cached.gap + 18) ^ 2 then
		return target
	end
	local e, s, miss = nearest(cached.edges, p.X, p.Z)
	if not e or e.a.cost == math.huge then
		return direct
	end
	local endPoint = if e.a.cost + s < e.b.cost + e.len - s then e.a else e.b
	local x, z = e.a.x + s * e.ux, e.a.z + s * e.uz
	if (x - endPoint.x) ^ 2 + (z - endPoint.z) ^ 2 < 18 ^ 2 and miss < 35 ^ 2 then
		x, z = endPoint.x, endPoint.z
		endPoint = endPoint.toward
		if not endPoint then
			return direct
		end
	end
	local dx, dz = endPoint.x - x, endPoint.z - z
	local length = math.sqrt(dx * dx + dz * dz)
	local lookahead = if miss > 30 ^ 2 then 86 else 320
	if length <= lookahead then
		return { x = endPoint.x, z = endPoint.z }
	end
	return { x = x + dx * lookahead / length, z = z + dz * lookahead / length }
end
return Route
