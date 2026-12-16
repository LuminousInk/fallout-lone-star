-- Build the shortest-path tree once per selected pin. A bend is never skipped
-- by the long straightaway lookahead used for the county map.
local Route = {}
local cached

-- Use the marked truck lanes for freight only. Offsets start at county graph
-- junctions. No district street or rail crossing changes the terrain survey.
local approaches = {
	[2] = { key = "wattz", turns = { { -195, 690 }, { -176, 622 }, { 24, 540 }, { 186, 540 } } },
	[3] = { key = "sinkhole", turns = { { 0, 0 }, { 9, 24 } } },
}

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
	local function link(a, b, driveway)
		if a == b then
			return
		end
		local dx, dz = b.x - a.x, b.z - a.z
		local len = math.sqrt(dx * dx + dz * dz)
		a.links[b], b.links[a] = len, len
		local edge = { a = a, b = b, ux = dx / len, uz = dz / len, len = len }
		table.insert(edges, edge)
		if driveway then
			table.insert(driveway, edge)
		end
	end
	-- A pickup cannot drive across the elevated transfer bridge. Keep the
	-- district pin centered, but connect through traffic around its south lip.
	local home = data.districts[1]
	local returning = (target.x - home.x) ^ 2 + (target.z - home.z) ^ 2 < 80 ^ 2
	local function roadNode(x, z)
		if not returning then
			if x == home.x and z == home.z + 66 then
				z = home.z + 78
			end
			if z == home.z and math.abs(x - home.x) == 66 then
				x = home.x + math.sign(x - home.x) * 108
			end
		end
		return node(x, z)
	end
	for _, road in data.roads do
		link(roadNode(road.ax, road.az), roadNode(road.bx, road.bz))
	end
	local hub = node(home.x, home.z + (if returning then 0 else 78))
	if returning then
		for _, n in nodes do
			if (n.x - home.x) ^ 2 + (n.z - home.z) ^ 2 <= 70 ^ 2 then
				link(hub, n)
			end
		end
	else
		for _, side in { -1, 1 } do
			local previous = hub
			for _, offset in { { 49, 74 }, { 69, 57 }, { 78, 23 }, { 108, 0 } } do
				local bend = node(home.x + side * offset[1], home.z + offset[2])
				link(previous, bend)
				previous = bend
			end
		end
		-- Allow 3.3 seconds for the double rail crossing on the southern exit.
		for n, weight in hub.links do
			if n.z > hub.z then
				hub.links[n] = weight + 150
				n.links[hub] = weight + 150
			end
		end
	end
	local lane = approaches[target.hub]
	local driveway
	if lane then
		for _, site in data.districts do
			if site.key ~= lane.key then
				continue
			end
			local previous
			driveway = {}
			for _, turn in lane.turns do
				local n = node(site.x + turn[1], site.z + turn[2])
				if previous then
					link(previous, n, driveway)
				elseif not next(n.links) then
					break
				end
				previous = n
			end
			if previous then
				link(previous, node(target.x, target.z), driveway)
			end
			break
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
	return edges, math.sqrt(gap), hub, driveway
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
			if math.abs(prev.x - x) < 0.001 and math.abs(prev.z - z) < 0.001 then
				return
			end
			distance += math.sqrt((x - prev.x) ^ 2 + (z - prev.z) ^ 2)
		end
		table.insert(points, { x = x, z = z, at = distance })
	end
	-- Meet a dispatched truck at its outbound gate. The central apron is
	-- occupied by crew at the desk and workshop.
	if head.toward and head.toward.z > head.z then
		stop(head.x, head.z + 85)
		head = head.toward
	else
		while head.toward and head.z > data.districts[1].z + 25 do
			head = head.toward
		end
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
function Route.job(markers, pos, pin, ledger)
	if not pin or not pin.key or (pos.X - pin.x) ^ 2 + (pos.Z - pin.z) ^ 2 >= 1050 ^ 2 then
		return nil
	end
	local job = markers:GetAttribute("Job_" .. pin.key)
	if job or not ledger or ledger:GetAttribute("Resume_" .. pin.key) then
		return job
	end
	local point = ledger:GetAttribute("ReliefPoint_" .. pin.key)
	if point then
		return point, ledger:GetAttribute("ReliefRole_" .. pin.key) or "District relief"
	end
	return nil
end

-- The county survey survives district streaming. A wave offers a detour,
-- never a forced route change. New arrivals can pick up the nearest shared job.
function Route.priority(districts, markers, remaining, position, preferred, ledger)
	if remaining > 0 then
		return districts[1], "DEFEND BONEYARD  /  " .. remaining
	end
	local best, caption, distance = nil, nil, math.huge
	for _, district in districts do
		local title = markers:GetAttribute("InProgress_" .. district.key)
		-- A checkpoint may load before its distant district streams in.
		local resumed = ledger and ledger:GetAttribute("Resume_" .. district.key)
		if (title and markers:GetAttribute("Job_" .. district.key)) or resumed then
			title = title or district.name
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
		or cached.buyer ~= target.hub
		or cached.roads ~= data.roads
		or cached.x ~= target.x
		or cached.z ~= target.z
	then
		local edges, gap, hub, driveway = survey(data, target)
		cached = {
			driveway = driveway,
			buyer = target.hub,
			hub = hub,
			roads = data.roads,
			x = target.x,
			z = target.z,
			edges = edges,
			gap = gap,
			wild = wild,
		}
	end
	-- Once inside the road-to-stop distance, stay on the last bearing even
	-- while passing other segments. Otherwise the GPS sends the driver back.
	local direct = if wild then target else nil
	if wild and cached.gap and distance <= (cached.gap + 18) ^ 2 then
		return target
	end
	local home = data.districts[1]
	if (p.X - home.x) ^ 2 + (p.Z - home.z) ^ 2 < 24 ^ 2 and cached.hub and cached.hub.toward then
		return cached.hub.toward
	end
	-- At Wattz the county road runs almost parallel to the buyer lane.
	-- Stay on the delivery bearing anywhere inside its shoulder.
	local e, s, miss
	if cached.driveway then
		e, s, miss = nearest(cached.driveway, p.X, p.Z, 15 ^ 2)
	end
	if not e then
		e, s, miss = nearest(cached.edges, p.X, p.Z)
	end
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
	-- Leave the gate straight until the rear axle clears the first fence.
	-- Aim into the gap early. The distant highway node alone gives a
	-- four-degree bearing that reads as straight into the containers.
	if math.abs(p.X) <= 29 and p.Z >= 100 and p.Z < 270 and endPoint.x == 0 and endPoint.z >= 320 then
		if p.Z < 137 and math.abs(p.X) >= 19 then
			return { x = p.X, z = 146, lane = "Clear fence" }
		elseif p.Z < 205 then
			return { x = 0, z = 225, lane = "Rail crossing" }
		end
		return { x = 0, z = 295, lane = "Container gap" }
	end
	local dx, dz = endPoint.x - x, endPoint.z - z
	local length = math.sqrt(dx * dx + dz * dz)
	local lookahead = if miss > 30 ^ 2 then 86 else 320
	if length <= lookahead then
		return { x = endPoint.x, z = endPoint.z }
	end
	return { x = x + dx * lookahead / length, z = z + dz * lookahead / length }
end
-- Last-mile guidance after the crew opts into a Boneyard return.
-- Reach a shoulder before dismounting, then walk around the turntable.
local function mark(x, z, title, park)
	return { x = x, z = z, name = title, park = park }
end
-- The job marker can replicate long before the market buildings do.
-- Stay on the highway to the interchange, then park short of the taxi.
function Route.marketArrival(p, target, riding)
	if not riding or not target or target.key ~= "loop" then
		return nil
	end
	if (p.X - target.x) ^ 2 + (p.Z - target.z) ^ 2 <= 100 ^ 2 then
		return mark(target.x + 45, target.z + 32, "Last Exit parking", true)
	end
	return nil
end
function Route.arrival(p, riding, trading)
	local x, z = p.X, p.Z
	if math.max(math.abs(x), math.abs(z)) > 530 or z < -48 then
		return nil
	end
	if riding then
		if math.abs(x) > 0.63 * z then
			if x < -109 then
				return mark(-105, 0, "West gate")
			end
			if x > 136 then
				return mark(130, 0, "East gate")
			end
			if x < 0 then
				return mark(-65, 20, "West parking", true)
			end
			return mark(77, 21, "East parking", true)
		end
		-- Line up before crossing the container barricades at Z 280.
		if z > 330 then
			return mark(0, 318, "South approach")
		end
		if z > 230 then
			return mark(0, 224, "South gate")
		end
		return mark(-18, 164, "South parking", true)
	end
	if x < -55 and z < 66 then
		return mark(-66, 69, "West walk")
	end
	if x > 50 and z < 62 then
		return mark(70, 64, "East walk")
	end
	if x > 10 and z < 68 then
		return mark(50, 70, "East walk")
	end
	if z > 148 then
		return mark(-6, 146, "South walk")
	end
	if z > 100 then
		return mark(-6, 96, "South walk")
	end
	if trading then
		return mark(-41, 74, "Trade desk")
	end
	return mark(-28, 81, "Workshop")
end
return Route
