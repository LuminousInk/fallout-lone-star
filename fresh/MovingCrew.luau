-- Only the terrain loop calls tile. A single deferred builder consumes a completed
-- footprint, so its own waits never suspend the next crew coverage pass.
local function nearby(index, site, centers)
	for _, p in centers do
		local x, z = p.X - site.x, p.Z - site.z
		if
			math.abs(z) < 780 and (
				math.abs(x) < 825 or (index == 4 and x > -1770 and x < -500 and math.abs(z + 130) < 501)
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
	rect(-570, if index == 7 then 1360 else 570, if index == 7 then -556 else -510, 510)
	if index == 4 then
		-- The shared column on the eastern boundary belongs to the first rectangle.
		rect(-1450, math.floor((site.x - 570) / 128) * 128 - site.x - 1, -310, 60)
	end
	return chunks
end

return function(slots, tile, defer, assemble)
	local jobs = {}
	local cursor = 2
	local busy = false
	local function finish(index)
		local ok, message = pcall(assemble, index)
		busy = false
		if not ok then
			-- Never duplicate a partially parented district or stop terrain service.
			warn("District build failed", slots[index].key, message)
		end
	end
	return function(centers)
		local active = {}
		local remaining = 0
		for index = 2, 8 do
			local job = jobs[index]
			if job ~= false and nearby(index, slots[index], centers) then
				if not job then
					job = { chunks = footprint(index, slots[index]), next = 1 }
					jobs[index] = job
				end
				active[index] = job
				remaining += 1
			end
		end
		-- Serve one fresh tile per district per turn. Cached cells cost no budget.
		local budget = 8
		local deadline = os.clock() + 0.008
		while remaining > 0 and budget > 0 and os.clock() < deadline do
			local index = cursor
			cursor = if cursor == 8 then 2 else cursor + 1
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
				if not busy then
					busy = true
					jobs[index] = false
					defer(finish, index)
				end
			end
		end
		return remaining > 0 or busy
	end
end
