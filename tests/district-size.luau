-- Only structural footprints count. Ignore props, tracks, paths and boundary fences.
local plan = require("../fresh/DistrictPlan")
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local bible = luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
local slots = require("../fresh/Slots")(bible)
local roads = require("../fresh/Plan")(slots).roads
for i, name in { "Mission", "Wattz", "Webb", "Ordo", "Phantom", "Sinkhole", "Comanches" } do
	local site = slots[i + 1]
	local paths = {}
	local entries = plan(luau.load(fs.readFile("fresh/" .. name .. "Blocks.luau"))(), site, paths)
	local corners = {}
	local minx, maxx, minz, maxz = 1e5, -1e5, 1e5, -1e5
	local count, roof, clearance = 0, 0, math.huge
	for _, e in entries do
		local typ, _, x, z, w, d, _, angle = unpack(e)
		if typ ~= "hall" and typ ~= "tower" then
			continue
		end
		if typ == "tower" then
			d = w
		end
		count += 1
		roof += w * d
		local a = math.rad(angle or 0)
		local c, s = math.cos(a), math.sin(a)
		for u = -1, 1, 2 do
			for v = -1, 1, 2 do
				local X, Z = x + (u * w * c + v * d * s) / 2, z + (v * d * c - u * w * s) / 2
				minx, maxx = math.min(minx, X), math.max(maxx, X)
				minz, maxz = math.min(minz, Z), math.max(maxz, Z)
				table.insert(corners, { X, Z })
			end
		end
		for _, r in roads do
			local dx, dz = r.bx - r.ax, r.bz - r.az
			local steps = math.ceil(math.sqrt(dx * dx + dz * dz) / 4)
			for j = 0, steps do
				local px, pz = r.ax + j * dx / steps - site.x - x, r.az + j * dz / steps - site.z - z
				local u = math.max(0, math.abs(px * c - pz * s) - w / 2)
				local v = math.max(0, math.abs(px * s + pz * c) - d / 2)
				clearance = math.min(clearance, math.sqrt(u * u + v * v))
			end
		end
	end
	table.sort(corners, function(a, b)
		return a[1] < b[1] or a[1] == b[1] and a[2] < b[2]
	end)
	local hull = {}
	for _, direction in { 1, -1 } do
		local start = #hull
		for j = 1, #corners do
			local p = corners[if direction == 1 then j else #corners + 1 - j]
			while #hull >= start + 2 do
				local a, b = hull[#hull - 1], hull[#hull]
				if (b[1] - a[1]) * (p[2] - a[2]) > (b[2] - a[2]) * (p[1] - a[1]) then
					break
				end
				table.remove(hull)
			end
			table.insert(hull, p)
		end
		table.remove(hull)
	end
	local area = 0
	for j, a in hull do
		local b = hull[j % #hull + 1]
		area += (a[1] * b[2] - a[2] * b[1]) / 2
	end
	print(name, count, math.floor(maxx - minx), math.floor(maxz - minz), math.floor(area), roof, math.floor(clearance))
	assert(maxx - minx >= 800 and maxz - minz >= 615 and area >= 717 * 541 and clearance >= 15 and roof > 60000, name)
end
