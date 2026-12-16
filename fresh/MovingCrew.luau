-- Only the terrain loop calls tile. A single deferred builder consumes a completed
-- footprint, so its own waits never suspend the next crew coverage pass.
local function nearby(index, site, centers)
	if index > 8 then
		for _, p in centers do
			local x, z = p.X - site.x, p.Z - site.z
			if site.radius then
				if x * x + z * z < site.radius ^ 2 then
					return true
				end
			elseif math.abs(x) < site.rangeX and math.abs(z) < site.rangeZ then
				return true
			end
		end
		return false
	end
	for _, p in centers do
		local x, z = p.X - site.x, p.Z - site.z
		if
			math.abs(z) < 780
			and (
				math.abs(x) < 825
				or (index == 4 and x > -1770 and x < -500 and math.abs(z + 130) < 501)
				-- Load the steamer across the fault for visitors from the east intake.
				or (index == 7 and x >= 825 and x < 1610)
			)
		then
			return true
		end
	end
	return false
end

local function footprint(index, site)
	local chunks = {}
	local function rect(west, east, north, south)
		for x = math.floor((site.x + west) / 128), math.floor((site.x + east) / 128) do
			for z = math.floor((site.z + north) / 128), math.floor((site.z + south) / 128) do
				table.insert(chunks, { x, z })
			end
		end
	end
	if index > 8 then
		local limits = site.bounds or { 0, 0, 0, 0 }
		rect(limits[1], limits[2], limits[3], limits[4])
		return chunks
	end
	rect(-570, if index == 7 then 1360 else 570, if index == 7 then -556 else -510, 510)
	if index == 4 then
		-- The shared column on the eastern boundary belongs to the first rectangle.
		rect(-1450, math.floor((site.x - 570) / 128) * 128 - site.x - 1, -310, 60)
	end
	return chunks
end

-- Roadside jobs share the same writer, time slice and single assembler.
-- These work indices are private to the scheduler. Slots[9] stays Rust Maw.
return function(slots, tile, defer, assemble, stops)
	local sites = {}
	for i = 2, 8 do
		sites[i] = slots[i]
	end
	local last = 8
	for _, stop in stops or {} do
		last += 1
		sites[last] = stop
	end
	local jobs = {}
	local cursor = 2
	local busy = false
	local function finish(index)
		local site = sites[index]
		local ok, message = pcall(if index > 8 then site.run else assemble, index)
		busy = false
		if not ok then
			-- Never duplicate a partially parented district or stop terrain service.
			warn("Location build failed", site.key or site.name or index, message)
		end
	end
	return function(centers)
		local active = {}
		local remaining = 0
		for index = 2, last do
			local job = jobs[index]
			if job ~= false and nearby(index, sites[index], centers) then
				if not job then
					job = { chunks = footprint(index, sites[index]), next = 1 }
					jobs[index] = job
				end
				active[index] = job
				remaining += 1
			end
		end
		-- Serve one fresh tile per district per turn. Cached cells cost no budget.
		local budget = 8
		local deadline = os.clock() + 0.008
		local ready, closest = nil, math.huge
		while remaining > 0 and budget > 0 and os.clock() < deadline do
			local index = cursor
			cursor = if cursor == last then 2 else cursor + 1
			local job = active[index]
			if not job then
				continue
			end
			local chunk = job.chunks[job.next]
			if chunk then
				job.next += 1
				if tile(chunk[1], chunk[2]) then
					budget -= 1
				end
			else
				active[index] = nil
				remaining -= 1
				-- Pick from all completed footprints this pass. Don't let a row
				-- of distant streets block a ready district or the other entrance.
				local distance = -1
				if index > 8 then
					local site = sites[index]
					distance = math.huge
					for _, p in centers do
						distance = math.min(distance, (p.X - site.x) ^ 2 + (p.Z - site.z) ^ 2)
					end
				end
				if distance < closest then
					ready, closest = index, distance
				end
			end
		end
		if ready and not busy then
			busy = true
			jobs[ready] = false
			defer(finish, ready)
		end
		return remaining > 0 or busy or ready ~= nil
	end
end
