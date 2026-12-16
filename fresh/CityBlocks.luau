-- Keep each street independent of the district job. One small group can be
-- occupied before the full depot or interchange has even finished loading.
local cell = 192
local function key(x, z)
	return x * 1024 + z
end

return function(kit)
	local blocks, buckets = {}, {}
	local function reserve(x, z, halfX, halfZ)
		local lot = { x, z, halfX + 2, halfZ + 2 }
		for i = math.floor((x - lot[3]) / cell), math.floor((x + lot[3]) / cell) do
			for j = math.floor((z - lot[4]) / cell), math.floor((z + lot[4]) / cell) do
				local id = key(i, j)
				buckets[id] = buckets[id] or {}
				table.insert(buckets[id], lot)
			end
		end
	end

	local function reserved(x, z, radius)
		for i = math.floor((x - radius) / cell), math.floor((x + radius) / cell) do
			for j = math.floor((z - radius) / cell), math.floor((z + radius) / cell) do
				local lots = buckets[key(i, j)]
				if lots then
					for _, p in lots do
						if math.abs(x - p[1]) <= radius + p[3] and math.abs(z - p[2]) <= radius + p[4] then
							return true
						end
					end
				end
			end
		end
		return false
	end

	local function split(site, entries)
		local localBlocks, core = {}, {}
		for _, e in entries do
			if not e.city then
				table.insert(core, e)
				continue
			end
			local x, z = site.x + e[3], site.z + e[4]
			local i, j = math.floor(x / cell), math.floor(z / cell)
			local id = key(i, j)
			local block = localBlocks[id]
			if not block then
				block = {
					name = site.key .. " street " .. i .. "/" .. j,
					x = (i + 0.5) * cell,
					z = (j + 0.5) * cell,
					bounds = { math.huge, -math.huge, math.huge, -math.huge },
					lots = {},
				}
				localBlocks[id] = block
				table.insert(blocks, block)
			end
			local half = kit[e[2]]:GetAttribute("Span") * (e[6] * 0.5)
			local a = math.rad(e[5])
			local c, s = math.abs(math.cos(a)), math.abs(math.sin(a))
			local w, d = c * half.X + s * half.Z, s * half.X + c * half.Z
			reserve(x, z, w, d)
			local b = block.bounds
			b[1], b[2] = math.min(b[1], x - w - block.x), math.max(b[2], x + w - block.x)
			b[3], b[4] = math.min(b[3], z - d - block.z), math.max(b[4], z + d - block.z)
			table.insert(block.lots, { e[2], x, z, e[5], e[6], e[7] or "scatter" })
		end
		return core
	end

	local function register(stops, root, ground)
		for _, block in blocks do
			table.insert(stops, {
				name = block.name,
				x = block.x,
				z = block.z,
				rangeX = 860,
				rangeZ = 860,
				bounds = block.bounds,
				run = function()
					local street = Instance.new("Folder")
					street.Name = block.name
					local deadline = os.clock() + 0.006
					for i, lot in block.lots do
						ground.put(street, table.unpack(lot))
						if i % 8 == 0 or os.clock() >= deadline then
							task.wait()
							deadline = os.clock() + 0.006
						end
					end
					street.Parent = root
				end,
			})
		end
	end
	return { split = split, reserved = reserved, register = register }
end
