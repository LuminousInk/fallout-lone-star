-- Fit each span once, when the terrain on both sides has been written.
local V = Vector3.new
-- Outside the yard, ease the iron into the asphalt. Index the original
-- highways by column once. District alleys and trails do not move tracks.
local function crossings(roads)
	local columns = {}
	for _, road in roads or {} do
		local start = V(road.ax, 0, road.az)
		local delta = V(road.bx, 0, road.bz) - start
		local width = road.halfWidth + road.shoulder + 10
		local extent = width + 24
		local first = math.floor((math.min(road.ax, road.bx) - extent) / 128)
		local last = math.floor((math.max(road.ax, road.bx) + extent) / 128)
		local segment = { start = start, delta = delta, length2 = math.max(delta:Dot(delta), 0.01), width = width }
		for x = first, last do
			columns[x] = columns[x] or {}
			table.insert(columns[x], segment)
		end
	end
	return function(point)
		local candidates = columns[math.floor(point.X / 128)]
		if not candidates or math.abs(point.X) < 512 then
			return 0
		end
		local closest = 24
		for _, road in candidates do
			local offset = V(point.X, 0, point.Z) - road.start
			local relative = offset - road.delta * math.clamp(offset:Dot(road.delta) / road.length2, 0, 1)
			closest = math.min(closest, relative.Magnitude - road.width)
		end
		local t = 1 - math.max(closest, 0) / 24
		return t * t * (3 - 2 * t)
	end
end
return function(network, ground, roads)
	local crossing = crossings(roads)
	local turn = network.Parent and network.Parent:FindFirstChild("Turntable")
	local deck = turn and turn:FindFirstChild("Transfer bridge")
	local bridge = deck and deck.CFrame
	local spans, queue = {}, {}
	for _, p in network:GetDescendants() do
		local id = p:GetAttribute("TrackSpan")
		if not id then
			continue
		end
		local span = spans[id] or { parts = {} }
		spans[id] = span
		if p.Name == "Ballast" then
			span.bed = p
		end
		table.insert(span.parts, p)
	end
	-- Wait for both sides of voxel seams. A ray cast on the edge of the
	-- first tile alone hits its rounded lip before the next tile fills in.
	for _, span in spans do
		local bed = span.bed
		local pos = bed.Position
		local extent = bed.CFrame.LookVector:Abs() * (bed.Size.Z / 2) + Vector3.new(8, 0, 8)
		span.pending = 0
		for x = math.max(-64, math.floor((pos.X - extent.X) / 128)), math.min(63, math.floor((pos.X + extent.X) / 128)) do
			for z = math.max(-64, math.floor((pos.Z - extent.Z) / 128)), math.min(63, math.floor((pos.Z + extent.Z) / 128)) do
				local k = x * 256 + z
				queue[k] = queue[k] or {}
				table.insert(queue[k], span)
				span.pending += 1
			end
		end
	end
	local function fit(span)
		local bed = span.bed
		local old = bed.CFrame * CFrame.new(0, 0.62, 0)
		local half = old.LookVector * ((bed.Size.Z - 0.36) / 2)
		local side = old.RightVector * 3.1
		local function endpoint(v)
			local top, left, right = -math.huge, 0, 0
			for i = -1, 1 do
				local point = v + side * i
				local x, z = math.clamp(point.X, -8191, 8191), math.clamp(point.Z, -8191, 8191)
				local hit = ground.sample(x, z)
				if not hit then
					if (span.retries or 0) < 3 then
						span.retries = (span.retries or 0) + 1
						task.delay(0.08, fit, span)
					else
						warn("Missing rail ground", x, z)
					end
					return nil, 0, 0
				end
				top = math.max(top, hit.Y)
				if i == -1 then
					left = hit.Y
				elseif i == 1 then
					right = hit.Y
				end
			end
			-- The cab rides on terrain. Bank the pair across the existing
			-- asphalt using the two rail samples, with the crown just proud.
			local blend = crossing(v)
			local raised = top + 0.48
			-- The locomotive lead mates with a rigid bridge at radius 66.
			-- Ease its first span down to the terrain without moving the deck.
			if bridge and math.abs(v.X) < 96 and math.abs(v.Z) < 96 then
				local point = bridge:PointToObjectSpace(v)
				local distance = math.abs(point.Z)
				if math.abs(point.X) < 1 and distance >= 65.9 and distance < 92 then
					raised += (bridge.Y + 0.53 - raised) * math.clamp((92 - distance) / 26, 0, 1)
				end
			end
			local flush = (left + right) / 2 - 0.07
			return V(v.X, raised + (flush - raised) * blend, v.Z), (right - left) / 6.2 * blend, blend
		end
		local a, leanA, blendA = endpoint(old.Position - half)
		if not a then
			return
		end
		local b, leanB, blendB = endpoint(old.Position + half)
		if not b then
			return
		end
		local up = Vector3.yAxis - old.RightVector * ((leanA + leanB) / 2)
		local frame = CFrame.lookAt((a + b) / 2, b, up)
		local length = (b - a).Magnitude
		local ratio = length / (2 * half.Magnitude)
		for _, part in span.parts do
			local localCF = old:ToObjectSpace(part.CFrame)
			if part.Name == "Ballast" or part.Name == "Rail" then
				local size = part.Size
				part.Size = V(size.X, size.Y, length + (if part == bed then 0.36 else 0.64))
			end
			local pose = frame * (localCF + V(0, 0, localCF.Z * (ratio - 1)))
			-- Let each rail follow its own two contact points when the
			-- road twists across a span. Keep gravel under the asphalt.
			if part.Name == "Rail" and (leanA ~= leanB) then
				local dx = localCF.X
				local start = a + old.RightVector * dx + V(0, dx * leanA, 0)
				local finish = b + old.RightVector * dx + V(0, dx * leanB, 0)
				pose = CFrame.lookAt((start + finish) / 2, finish, up)
			elseif part.Name == "Ballast" then
				pose -= V(0, 0.16 * math.min(blendA, blendB), 0)
			end
			part.CFrame = pose
		end
	end
	return function(cx, cz)
		local k = cx * 256 + cz
		local items = queue[k]
		if not items then
			return
		end
		queue[k] = nil
		for _, span in items do
			span.pending -= 1
			if span.pending == 0 then
				fit(span)
			end
		end
	end
end
