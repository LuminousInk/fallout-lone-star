-- Read the identical 128-stud tiles used by the server. 16-bit height in 1/64 stud.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local args = require("@lune/process").args
local n = require("../strawn-world/WastelandNoise")
local bible =
	require("@lune/luau").load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
local slots = require("../fresh/Slots")(bible)
local cfg = require("../fresh/Plan")(slots)
local function scan()
	local b = buffer.create(4096 * 4096 * 3)
	local zones = buffer.create(1024 * 1024)
	local ids = { divide = 1, iron = 2, mission = 3, webb = 4, trinity = 5, karst = 6, oil = 7, dunes = 8, basin = 9 }
	local minRange = math.huge
	local lo, hi = 1e6, -1e6
	local count = 0
	local north = {}
	for z = 0, 127 do
		local west
		for x = 0, 127 do
			local g = n.SampleChunkGrid(
				(x - 64) * 128,
				(z - 64) * 128,
				32,
				4,
				cfg.seed,
				cfg.craters,
				cfg.roads,
				cfg.pads,
				cfg.biomes
			)
			local h = g.heights
			local mn, mx = 1e6, -1e6
			for i = 1, 32 do
				if west then
					assert(math.abs(west[33 * 34 + i + 1] - h[34 + i + 1]) < 0.001, "E-W seam")
				end
				if north[x] then
					assert(math.abs(north[x][i * 34 + 34] - h[i * 34 + 2]) < 0.001, "N-S seam")
				end
				for j = 1, 32 do
					local k = i * 34 + j + 1
					local value = h[k]
					mn, mx = math.min(mn, value), math.max(mx, value)
					lo, hi = math.min(lo, value), math.max(hi, value)
					local offset = ((z * 32 + j - 1) * 4096 + x * 32 + i - 1) * 3
					buffer.writei16(b, offset, math.round(value * 64))
					local code = if g.scorched[k] > 0
						then 1
						elseif g.tarMask[k] > 0 then 2
						elseif g.riverMask[k] == 2 and value < -20 then 5
						elseif g.riverMask[k] > 0 then 3
						elseif g.saltMask[k] > 0 then 4
						else 0
					local wx, wz = (x * 32 + i - 0.5) * 4 - 8192, (z * 32 + j - 0.5) * 4 - 8192
					if i % 4 == 2 and j % 4 == 2 then
						buffer.writeu8(
							zones,
							(z * 8 + math.floor(j / 4)) * 1024 + x * 8 + math.floor(i / 4),
							ids[n.Zone(wx, wz)]
						)
					end
					if value < -28 and wx >= 792 and wx <= 1872 and math.abs(wz - 5580) < 209 then
						code = 6
					end
					buffer.writeu8(b, offset + 2, code)
					count += 1
				end
			end
			minRange = math.min(minRange, mx - mn)
			west = h
			north[x] = h
		end
		if z % 16 == 15 then
			print(z + 1, lo, hi)
		end
	end
	print("minimum tile relief", minRange)
	assert(minRange > 0, "Flat terrain tile")
	fs.writeFile("build/zones.bin", buffer.tostring(zones))
	fs.writeFile("build/county-grid.bin", buffer.tostring(b))
	print("columns", count, lo, hi)
end
if args[1] == "preview" then
	local b = buffer.create(512 * 512 * 2)
	for z = 0, 511 do
		for x = 0, 511 do
			local h = n.SampleColumn(x * 32 - 8176, z * 32 - 8176, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height
			buffer.writei16(b, (z * 512 + x) * 2, math.round(h * 64))
		end
	end
	fs.writeFile("build/world-preview.bin", buffer.tostring(b))
else
	scan()
end
local main = {}
for x = -8192, 8192, 32 do
	table.insert(main, { x, require("../fresh/Mainline")(x) })
end
fs.writeFile(
	"build/world-layout.json",
	require("@lune/serde").encode(
		"json",
		{ plan = cfg, sites = slots, spurs = require("../fresh/Spurs")(slots, require("../fresh/Mainline")), main = main }
	)
)
