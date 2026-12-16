local n = require("../strawn-world/WastelandNoise")
local rb = require("@lune/roblox")
local bible = require("@lune/luau").load(
	require("@lune/fs").readFile("src/shared/WorldBibleCatalog.luau"),
	{ environment = table.clone(rb) }
)()
local slots = require("../fresh/Slots")(bible)
local c = require("../fresh/Plan")(slots)
local cache = {}
local function y(x, z)
	local key = x * 30000 + z
	if not cache[key] then
		cache[key] = n.SampleColumn(x, z, c.seed, c.craters, {}, {}, c.biomes).height
	end
	return cache[key]
end
local function surface(x, z)
	local u, v = math.floor(x / 16) * 16, math.floor(z / 16) * 16
	local a, b = (x - u) / 16, (z - v) / 16
	return (1 - a) * ((1 - b) * y(u, v) + b * y(u, v + 16)) + a * ((1 - b) * y(u + 16, v) + b * y(u + 16, v + 16))
end
local function score(x, z, u, v)
	local dx, dz = u - x, v - z
	local length = math.sqrt(dx * dx + dz * dz)
	local worst = 0
	for side = -8, 8, 8 do
		local prev = nil
		for d = 0, length, 4 do
			local px, pz = x + (d * dx + side * dz) / length, z + (d * dz - side * dx) / length
			local h = surface(px, pz)
			if prev then
				worst = math.max(worst, math.abs(h - prev) / 4)
			end
			prev = h
		end
	end
	return worst
end
assert(#c.pads == 0, "Roads must not grade terrain")
local previous = slots[6]
local peak = 0
for _, node in
	{
		{ -1150, -5131 },
		{ -1010, -4940 },
		{ -820, -4480 },
		{ 125, -4400 },
		{ 1200, -3700 },
		{ 1890, -1024 },
		{ 2112, -304 },
		{ 1850, 626 },
	}
do
	local nextPoint
	for _, r in c.roads do
		if r.ax == previous.x and r.az == previous.z and r.bx == node[1] and r.bz == node[2] then
			peak = math.max(peak, score(r.ax, r.az, r.bx, r.bz))
			nextPoint = { x = r.bx, z = r.bz }
			break
		end
	end
	previous = assert(nextPoint, "Missing Route 5 saddle link")
end
assert(peak < 0.26, "Phantom saddle grade")
print("Route 5 to freight junction, peak grade", peak)
local worst = 0
for _, r in c.roads do
	worst = math.max(worst, score(r.ax, r.az, r.bx, r.bz))
end
print("Longitudinal grade on three tracks", worst, #c.roads, "segments")
assert(worst < 0.33, "road grade")
