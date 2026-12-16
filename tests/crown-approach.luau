local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local env = table.clone(rb)
local function load(path)
	return luau.load(fs.readFile(path .. ".luau"), { environment = env })()
end
local cfg = require("../fresh/Plan")(require("../fresh/Slots")(load("src/shared/WorldBibleCatalog")))
local noise = require("../strawn-world/WastelandNoise")
env.script = { Parent = { Signs = load("fresh/Signs") } }
env.require = function(m)
	return m
end
local site = load("fresh/CrownApproach")
local V, F = rb.Vector3.new, rb.CFrame.new
local road
for _, segment in cfg.roads do
	if segment.ax == 1620 and segment.az == 1440 and segment.bx == 720 and segment.bz == 5580 then
		road = segment
		break
	end
end
assert(road, "Missing Loop to Sinkhole road")
local along = V(road.bx - road.ax, 0, road.bz - road.az).Unit
local least = math.huge
local function check(name, frame, size)
	for _, dx in { -1, 1 } do
		for _, dy in { -1, 1 } do
			for _, dz in { -1, 1 } do
				local p = frame * (V(dx, dy, dz) * size / 2)
				assert(
					math.floor(p.X / 128) == math.floor(site.x / 128)
						and math.floor(p.Z / 128) == math.floor(site.z / 128),
					name .. " crossed tile"
				)
				assert(site.reserved(p.X, p.Z, 0), name .. " crossed reservation")
				for _, r in cfg.roads do
					local line = V(r.bx - r.ax, 0, r.bz - r.az)
					local delta = V(p.X - r.ax, 0, p.Z - r.az)
					local gap = (delta - line * math.clamp(delta:Dot(line) / line:Dot(line), 0, 1)).Magnitude
						- r.halfWidth
						- r.shoulder
					assert(gap > 10, name .. " near road")
					least = math.min(gap, least)
				end
			end
		end
	end
end
local function sample(x, z)
	return noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height
end
local g = {
	required = function(x, z)
		return V(x, sample(x, z), z)
	end,
}
function g.put(_, key, x, z, yaw, scale)
	local frame = F(x, sample(x, z), z) * rb.CFrame.Angles(0, math.rad(yaw), 0)
	local span = bank[key]:GetAttribute("Span") * scale
	check(key, frame, span)
	return nil, frame, span
end
local model = site.build(rb.Instance.new("Folder"), g, function()
	error("Unexpected reward")
end)
for _, p in model:GetChildren() do
	check(p.Name, p.CFrame, p.Size)
	assert(p.Anchored and not p.CanTouch and not p.CanQuery and not p.CanCollide, p.Name)
end
local board = model["Route blade"]
assert(board.CFrame.LookVector:Dot(along) < -0.999, "route face inverted")
assert(#board:GetChildren() == 2, "missing route legend")
for _, gui in board:GetChildren() do
	local expected = if gui.Face == rb.Enum.NormalId.Front then "SPLIT CROWN" else "I-20 LOOP"
	assert(string.find(gui.Legend.Text, expected, 1, true), "wrong destination")
end
-- Ground sight lines only. Neither fog nor roadside models are simulated here.
local target = board.CFrame.Position
local start = V(road.ax, 0, road.az)
local center = start + along * (target - start):Dot(along)
local across = V(along.Z, 0, -along.X)
local clearance = math.huge
local lowBlocked = false
for _, direction in { -1, 1 } do
	for d = 80, 420, 20 do
		local point = center + along * d * direction + across * 5 * direction
		local eye = point + V(0, sample(point.X, point.Z) + 4, 0)
		for step = 1, 99 do
			local t = step / 100
			local q = eye:Lerp(target, t)
			local gap = q.Y - sample(q.X, q.Z)
			if gap < 30 * t then
				lowBlocked = true
			end
			clearance = math.min(clearance, gap)
		end
	end
end
assert(clearance > 0, "ridge hides board")
print(
	"PASS Crown Transfer, shoulder gap",
	least,
	"terrain sightline gap",
	clearance,
	"lower board obscured",
	lowBlocked
)
