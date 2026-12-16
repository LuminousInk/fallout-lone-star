-- Static sightlines from the water tank to the three field approaches.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local place = rb.deserializePlace(fs.readFile(require("@lune/process").args[1]))
local yard = place:GetService("Workspace").Boneyard
local deck = yard["Crane lookout"]["Lookout deck"]
local V = rb.Vector3.new
local bible = luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
local cfg = require("../fresh/Plan")(require("../fresh/Slots")(bible))
local noise = require("../strawn-world/WastelandNoise")
local function height(x, z)
	return noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height
end
local function hits(cf, size, a, b)
	local start = cf:PointToObjectSpace(a)
	local delta = cf:VectorToObjectSpace(b - a)
	local low, high = 0, 1
	for _, axis in { "X", "Y", "Z" } do
		local v, d, half = start[axis], delta[axis], size[axis] / 2
		if math.abs(d) < 1e-6 then
			if math.abs(v) > half then
				return false
			end
		else
			local l, r = (-half - v) / d, (half - v) / d
			low = math.max(low, math.min(l, r))
			high = math.min(high, math.max(l, r))
			if low > high then
				return false
			end
		end
	end
	return true
end
local walls = {}
for _, part in yard:GetDescendants() do
	if part:IsA("BasePart") and part.CanCollide and part.CFrame.Y + part.Size.Magnitude / 2 > 1 then
		table.insert(walls, { cf = part.CFrame, size = part.Size, name = part.Name })
	end
end
local bank = place:GetService("ServerStorage").Salvage
local scenes = luau.load(place:GetService("ServerScriptService").Strawn.Scenes.Source)()
for _, r in scenes.home do
	if r[6] == "building" or r[6] == "solid" then
		local size = bank[r[1]]:GetAttribute("Span") * r[5]
		table.insert(
			walls,
			{
				cf = rb.CFrame.new(r[2], height(r[2], r[3]) + size.Y / 2, r[3])
					* rb.CFrame.Angles(0, math.rad(r[4]), 0),
				size = size,
				name = r[1],
			}
		)
	end
end
local function visible(a, b)
	for _, wall in walls do
		if hits(wall.cf, wall.size, a, b) then
			return false
		end
	end
	for i = 1, 99 do
		local v = a:Lerp(b, i / 100)
		if height(v.X, v.Z) > v.Y then
			return false
		end
	end
	return true
end
local approach = require("../fresh/Approach")
for _, lane in approach.lanes do
	local seen = 0
	for d = lane.range - 80, lane.range, 10 do
		local x, z = approach.point(lane, d, 0)
		local target = V(x, height(x, z) + 4, z)
		local eye = deck.CFrame.Position + V(0, 5.6, 0)
		local direction = (V(x, eye.Y, z) - eye).Unit
		if visible(eye + direction * 14, target) then
			seen += 1
		end
	end
	print(lane.name, seen, "of 9 visible on approach")
	assert(seen >= (if lane.name == "South" then 5 else 9), lane.name .. " sightline lost")
end
