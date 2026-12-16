-- Check placement against the shipped model extents and the live height function.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local env = table.clone(rb)
local bible = luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = env })()
local cfg = require("../fresh/Plan")(require("../fresh/Slots")(bible))
local noise = require("../strawn-world/WastelandNoise")
local stop = luau.load(fs.readFile("fresh/DryJack.luau"), { environment = env })()
local V, F = rb.Vector3.new, rb.CFrame.new
local function sample(x, z)
	return V(x, noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height, z)
end
local layout = {}
local props = 0
local closest = math.huge
local function footprint(key, cf, size)
	local corners = {}
	for _, pair in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
		local p = cf * V(size.X * pair[1] / 2, 0, size.Z * pair[2] / 2)
		assert(math.floor(p.X / 128) == 3 and math.floor(p.Z / 128) == -35, key .. " exceeds streamed tile")
		for _, road in cfg.roads do
			local line = V(road.bx - road.ax, 0, road.bz - road.az)
			local from = V(p.X - road.ax, 0, p.Z - road.az)
			local d = (from - line * math.clamp(from:Dot(line) / line:Dot(line), 0, 1)).Magnitude
			assert(d > road.halfWidth + road.shoulder, key .. " blocks the shoulder")
			closest = math.min(closest, d)
		end
		table.insert(corners, { p.X, p.Z })
	end
	table.insert(layout, { key = key, corners = corners })
end
local g = { required = sample }
function g.put(_, key, x, z, yaw, scale, mode)
	local pos = sample(x, z)
	local cf = F(pos) * rb.CFrame.Angles(0, math.rad(yaw), 0)
	local size = bank[key]:GetAttribute("Span") * scale
	props += 1
	footprint(key, cf, size)
	if mode == "building" then
		local lo, hi = pos.Y, pos.Y
		for i = -1, 1 do
			for j = -1, 1 do
				local p = cf * V(size.X * i * 0.49, 0, size.Z * j * 0.49)
				local y = sample(p.X, p.Z).Y
				lo, hi = math.min(lo, y), math.max(hi, y)
			end
		end
		assert(hi - lo < 2, key .. " excessive foundation")
	end
	return {
		key = key,
		PivotTo = function(_, frame)
			assert(frame.Y > cf.Y, "buried pump")
		end,
	}, cf, size
end
local calls = 0
local model = stop.build(rb.Instance.new("Folder"), g, function(box, title, action)
	assert(
		box.key == "Crate" and title == stop.name and action == "Salvage spares · 4 scrap",
		"unexpected reward binding"
	)
	calls += 1
end)
assert(calls == 1, "one shared salvage binding")
for _, part in model:GetChildren() do
	assert(part.Anchored and not part.CanTouch and part.CanQuery == part.CanCollide, part.Name)
	footprint(part.Name, part.CFrame, part.Size)
end
assert(closest < 50, "Forecourt disconnected from turnout")
fs.writeFile("build/dry-jack-layout.json", require("@lune/serde").encode("json", layout))
print("PASS Dry Jack", props, "kit placements, road shoulder, foundations and shared salvage binding")
