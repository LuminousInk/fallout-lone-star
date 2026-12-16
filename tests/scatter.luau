-- Run the dressing code against synthetic terrain and the real premade asset spans.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local env = table.clone(rb)
env.game = {
	GetService = function()
		return {
			WaitForChild = function()
				return bank
			end,
		}
	end,
}
env.RaycastParams = {
	new = function()
		return {}
	end,
}
local mat = rb.Enum.Material.Sand
local up = rb.Vector3.yAxis
env.workspace = {
	Terrain = {},
	Raycast = function(_, origin)
		return { Position = rb.Vector3.new(origin.X, 5, origin.Z), Normal = up, Material = mat }
	end,
}
-- Lune has no Roblox Random. Supply a seeded generator to test repeatability and bounds.
env.Random = {
	new = function(seed)
		return {
			NextInteger = function(self, a, b)
				return math.floor(self:NextNumber(a, b + 1))
			end,
			NextNumber = function(_, a, b)
				seed = seed * 48271 % 2147483647
				return a + (b - a) * seed / 2147483647
			end,
		}
	end,
}
local source = fs.readFile("fresh/Ground.luau")
local log = {}
env.record = function(_, name, x, z, yaw, scale, mode)
	if name == "Rock" and scale >= 0.3 then
		assert(mode == "solid")
	else
		assert(mode == "scatter" or mode == "detail")
	end
	table.insert(log, { name, x, z, yaw, scale })
end
source = source:gsub("local function dress", "local put = record\nlocal function dress", 1)
local g = luau.load(source, { environment = env })()
local line = require("../fresh/Mainline")
local roads = { { ax = 2000, az = 2112, bx = 3000, bz = 2112, halfWidth = 10, shoulder = 5 } }
local function run(cx, cz)
	log = {}
	g.dress({}, cx, cz, line, roads)
	assert(#log <= 8)
	for _, entry in log do
		local name, x, z, _, scale = unpack(entry)
		assert(x >= cx * 128 and x < (cx + 1) * 128 and z >= cz * 128 and z < (cz + 1) * 128)
		local span = bank[name]:GetAttribute("Span") * scale
		local r = math.sqrt(span.X ^ 2 + span.Z ^ 2) / 2
		if x >= 2000 and x <= 3000 then
			assert(math.abs(z - 2112) >= 15 + r)
		end
		if math.abs(x) >= 340 then
			assert(math.abs(z - line(x) + 10.5) >= 27 + r)
		end
		assert((x / 365) ^ 2 + (z / 309) ^ 2 >= 1)
		assert((x - 3960) ^ 2 + (z - 1980) ^ 2 >= 110 ^ 2)
	end
	return log
end
assert(#run(0, 0) == 0)
local seen = {}
local boulders = 0
for x = -10, 23 do
	for z = -6, 19 do
		local a = run(x, z)
		local b = run(x, z)
		assert(#a == #b)
		for i, entry in a do
			seen[entry[1]] = true
			if entry[1] == "Rock" and entry[5] >= 0.3 then
				boulders += 1
			end
			for k, value in entry do
				assert(value == b[i][k])
			end
		end
	end
end
for _, name in { "Brush", "Oak", "Snag", "Stump", "Log", "Rock", "Shale" } do
	assert(seen[name], name)
end
assert(boulders > 0 and boulders < 884)
print("Prairie boulders across 884 sampled tiles", boulders)
mat = rb.Enum.Material.Asphalt
assert(#run(12, 17) == 0)
mat = rb.Enum.Material.Sandstone
up = rb.Vector3.new(0.6, 0.8, 0)
local talus = run(12, 17)
assert(#talus >= 2)
for _, v in talus do
	assert(({ Rock = true, Shale = true, Talus = true, Scree = true, Outcrop = true })[v[1]], v[1])
end
print("PASS clustered scatter, exclusion zones, road shoulders, deterministic tile budget, rocky slopes")
