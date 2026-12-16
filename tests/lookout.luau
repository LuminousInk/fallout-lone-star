-- Static clearance for a 3-stud-wide climber, including the final step onto the jib.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local env = require("@lune/luau")
local world = rb.deserializePlace(fs.readFile(require("@lune/process").args[1]))
local yard = world:GetService("Workspace").Boneyard
local rig = yard["Crane lookout"]
local ladder, walk, deck = rig.Climb, rig.Catwalk, rig["Lookout deck"]
local bible = env.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
local cfg = require("../fresh/Plan")(require("../fresh/Slots")(bible))
local noise = require("../strawn-world/WastelandNoise")
local V = rb.Vector3.new
local p = ladder.CFrame.Position
local ground = noise.SampleColumn(p.X, p.Z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height
local bottom = p.Y - ladder.Size.Y / 2
local top = p.Y + ladder.Size.Y / 2
local floor = walk.CFrame.Y + walk.Size.Y / 2
print("Ladder ground gap", bottom - ground, "exit lip", top - floor)
local obstacles = {}
for _, item in yard:GetDescendants() do
	if not item:IsA("BasePart") or not item.CanCollide or item == ladder then
		continue
	end
	local c = item.CFrame.Position
	local h = item.Size.Magnitude / 2
	if
		c.X + h >= p.X - 2
		and c.X - h <= deck.CFrame.X
		and c.Z + h >= walk.CFrame.Z - 2
		and c.Z - h <= p.Z + 3
		and c.Y + h >= ground
	then
		table.insert(obstacles, { cf = item.CFrame, half = item.Size / 2, item = item })
	end
end
local function clear(x, y, z)
	for _, part in obstacles do
		local delta = part.cf:PointToObjectSpace(V(x, y, z))
		local half = part.half
		if math.abs(delta.X) < half.X and math.abs(delta.Y) < half.Y and math.abs(delta.Z) < half.Z then
			error(part.item:GetFullName() .. " blocks climber at " .. tostring(V(x, y, z)))
		end
	end
end
for y = ground + 1, floor + 5, 0.5 do
	for offset = -1.5, 1.5, 0.5 do
		clear(p.X + offset, y, p.Z + 1.5)
		clear(p.X + offset, y, p.Z + 3)
	end
end
local function step(x, z)
	local supported = false
	for _, part in { walk, rig.Landing, deck, ladder } do
		local d = part.CFrame:PointToObjectSpace(V(x, part.CFrame.Y, z))
		if part == deck then
			supported = d.Magnitude <= deck.Size.Y / 2
		else
			supported = math.abs(d.X) <= part.Size.X / 2 and math.abs(d.Z) <= part.Size.Z / 2
		end
		if supported then
			break
		end
	end
	assert(supported, "gap in walk")
	for y = 1, 6, 0.5 do
		clear(x, floor + y, z)
	end
end
for z = p.Z, walk.CFrame.Z, -0.25 do
	step(p.X, z)
end
for x = p.X, deck.CFrame.X, 0.5 do
	for offset = -1.5, 1.5, 0.5 do
		step(x, walk.CFrame.Z + offset)
	end
end
assert(bottom <= ground + 0.5 and top - floor >= 0 and top - floor <= 1, "ladder reach")
print("PASS south climb and lookout walk")
