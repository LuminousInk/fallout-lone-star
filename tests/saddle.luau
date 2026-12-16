-- Check the shipped content, and the approach from both ends of the saddle.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local load = require("@lune/luau").load
local file = require("@lune/process").args[1] or "build/local-play.rbxl"
local game = rb.deserializePlace(fs.readFile(file))
local bank = game:GetService("ServerStorage").Salvage
local services = game:GetService("ServerScriptService")
local folder = services.Strawn
local env = table.clone(rb)
local function module(obj)
	return load(obj.Source, { environment = env })()
end
local cfg = module(folder.Plan)(module(folder.Slots)(module(services.Bible)))
local noise = module(services.world.WastelandNoise)
env.script = { Parent = { Signs = module(folder.Signs) } }
env.require = function(m)
	return m
end
local scenes = module(folder.Saddle)
local V, F = rb.Vector3.new, rb.CFrame.new
local expected = {
	Bus = 9215374244,
	Litter = 8561543679,
	Hulk = 9213436305,
	Wreck = 8027653806,
	Couch = 16703737576,
	FireDrum = 11090194940,
	Cargo = 8764267622,
}
local function sample(x, z)
	return V(x, noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height, z)
end
local used = {}
local root = rb.Instance.new("Folder")
for _, site in scenes do
	local g = { required = sample }
	function g.put(parent, key, x, z, angle, scale)
		local obj = bank[key]:Clone()
		local cf = F(sample(x, z)) * rb.CFrame.Angles(0, math.rad(angle), 0)
		local span = obj:GetAttribute("Span") * scale
		if expected[key] then
			assert(tonumber(obj:GetAttribute("StoreId")) == expected[key], key)
			used[key] = true
		end
		for i = -1, 1, 2 do
			for j = -1, 1, 2 do
				local p = cf * V(i * span.X / 2, 0, j * span.Z / 2)
				assert(site.reserved(p.X, p.Z, 0), key .. " overlaps random scatter")
				assert(
					math.floor(p.X / 128) == math.floor(site.x / 128)
						and math.floor(p.Z / 128) == math.floor(site.z / 128),
					key .. " crosses tile"
				)
			end
		end
		for _, p in obj:GetChildren() do
			p.CFrame = cf * p.CFrame
		end
		obj.Parent = parent
		return obj, cf, span
	end
	assert(site.kind == "scenery", "unexpected map pin")
	site.build(root, g)
end
for key in expected do
	assert(used[key], "missing " .. key)
end
local board = root["Saddle Junction"]["Saddle turn"]
local turn = V(1200, 0, -3700)
local least = math.huge
for _, origin in { V(125, 0, -4400), V(2798, 0, -3248) } do
	local dir = (origin - turn).Unit
	assert(math.abs(board.CFrame.LookVector:Dot(dir)) > 0.94, "wrong sign angle")
	-- Eastbound the sign is before the fork, westbound it is beyond it.
	local projected = (board.CFrame.Position - turn):Dot(dir)
	for dist = 210, 410, 40 do
		local road = turn + dir * (projected + dist)
		local eye = sample(road.X, road.Z) + V(0, 5, 0)
		local target = board.CFrame.Position - V(0, 4, 0)
		assert((target - eye).Magnitude < 460, "sign outside GUI range")
		for i = 1, 99 do
			local v = eye:Lerp(target, i / 100)
			least = math.min(least, v.Y - sample(v.X, v.Z).Y)
		end
	end
end
assert(least > 0, "sign eclipsed by ridge " .. least)
print("PASS saddle, seven imported sources, two sightlines, minimum ground gap", least)
