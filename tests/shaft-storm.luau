-- Run the real terrain and local storm math with disposable effect and spring spies.
local rb, fs = require("@lune/roblox"), require("@lune/fs")
local load = require("@lune/luau").load
local V, F = rb.Vector3.new, rb.CFrame.new
local slots = require("../fresh/Slots")(
	load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
)
local plan = require("../fresh/Plan")(slots)
local n = require("../strawn-world/WastelandNoise")
local c = plan.shaft
local eye = V(c.x, -28, c.z)
local function sample(x, z)
	return n.SampleColumn(eye.X + x, eye.Z + z, plan.seed, plan.craters, {}, {}, plan.biomes).height
end
local lowest = 0
for i = 0, 47 do
	local a = i * math.pi / 24
	for r = 0, 480, 8 do
		local h = sample(math.cos(a) * r, math.sin(a) * r)
		lowest = math.min(lowest, h)
		assert(h > -72, "crater bed cut through voxel floor")
		if r <= 232 then
			assert(h < -32, "dry spot in flooded bowl")
		end
	end
end
assert(sample(0, 310) > 20 and sample(0, -310) > 20, "two rim faces missing")
assert(sample(555, 0) < -28, "lost east fault")
local left = n.SampleChunkGrid(1024, 5504, 32, 4, plan.seed, plan.craters, plan.roads, {}, plan.biomes)
local right = n.SampleChunkGrid(1152, 5504, 32, 4, plan.seed, plan.craters, plan.roads, {}, plan.biomes)
for k = 1, 34 do
	assert(left.heights[32 * 34 + k] == right.heights[k], "wet tile seam")
end
local made, emitted, clears, stops = {}, 0, 0, 0
local env = table.clone(rb)
env.Instance = {
	new = function(kind)
		local item = { kind = kind }
		function item:Destroy()
			self.dead = true
		end
		function item:Emit(count)
			assert(count > 0 and count <= 4, "particle burst")
			emitted += count
		end
		function item:Clear()
			clears += 1
		end
		table.insert(made, item)
		return item
	end,
}
local storm = load(fs.readFile("cab/ShaftStorm.luau"), { environment = env })()
local spring = {
	target = function(effect, _, _, values)
		for k, v in values do
			effect[k] = v
		end
	end,
	stop = function()
		stops += 1
	end,
}
local update, clear = storm.install({}, {}, spring)
local grade = made[1]
local center = F(eye + V(0, 48, 0))
assert(update(nil, center, 0) == 0 and not grade.Enabled, "weather before eye replicated")
for i = 0, 480 do
	local t = i / 10
	local strength = update(eye, center, t)
	assert(strength >= 0.72 and strength <= 1 and grade.Enabled, "missing radstorm")
	assert(grade.TintColor.G > grade.TintColor.R and grade.TintColor.R > grade.TintColor.B, "wrong grade")
	assert(storm.sample(eye, V(0, 20, 0), t) == 0, "storm leaked to Strawn")
	assert(storm.sample(eye, eye + V(720, 45, 0), t) < strength, "missing falloff")
end
assert(emitted > 0 and emitted < 2000, "emission cap")
local vents = 0
for _, item in made do
	if item.kind == "PointLight" then
		local pos = item.Parent.WorldPosition - eye
		assert(item.Enabled and sample(pos.X, pos.Z) < -28 and pos.Y == 4, "dry vent")
		vents += 1
	end
end
assert(vents == 8, "missing vents")
assert(update(eye, F(), 49) == 0 and not grade.Enabled and stops == 1 and clears == 10, "storm persisted on return")
clear()
assert(grade.dead and stops == 2, "grade cleanup")
for _, item in made do
	if item.kind == "Attachment" then
		assert(item.dead, "leaked attachment")
	end
end
print("PASS flooded crater, east fault, two rims, eight vents, local color, fade and cleanup. Bed low", lowest)
