-- Assemble all near tiles in alternating passes with the real crane stock.
local rb = require("@lune/roblox")
local load = require("@lune/luau").load
local fs = require("@lune/fs")
local env = table.clone(rb)
local function mod(path)
	return load(fs.readFile(path .. ".luau"), { environment = env })()
end
local slots = require("../fresh/Slots")(mod("src/shared/WorldBibleCatalog"))
local cfg = require("../fresh/Plan")(slots)
local noise = require("../strawn-world/WastelandNoise")
local function y(x, z)
	return noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height
end
local V = rb.Vector3.new
local mainline = require("../fresh/Mainline")
local spurs = require("../fresh/Spurs")(slots, mainline)
env.workspace = { Boneyard = rb.deserializeModel(fs.readFile("yard/Boneyard.rbxm"))[1] }
env.script = { Parent = { Mainline = mainline, Signs = mod("fresh/Signs") } }
env.require = function(module)
	return module
end
if fs.isFile("kit/SkylineStock.rbxm") then
	local storage = rb.Instance.new("Folder")
	rb.deserializeModel(fs.readFile("kit/SkylineStock.rbxm"))[1].Parent = storage
	env.game = {GetService = function() return storage end}
end
local line = mod("fresh/Transmission")
env.script.Parent.RanchHouse = mod("fresh/RanchHouse")
local stops = mod("fresh/WildernessStops")
for _, name in
	{
		"WestMail",
		"BrineWorks",
		"CrownApproach",
		"DryJack",
		"Highway",
		"Rescue",
		"Breaker",
		"Ranch",
		"Mile47",
		"PhantomBend",
		"CopperBreaks",
	}
do
	table.insert(stops, mod("fresh/" .. name))
end
local function reserved(x, z, r)
	for _, s in stops do
		if s.reserved(x, z, r) then
			return true
		end
	end
	return false, 7
end
local cx, cz
local function sample(x, z)
	assert(math.floor(x / 128) == cx and math.floor(z / 128) == cz, "read unbuilt tile")
	return V(x, y(x, z), z)
end
local root = rb.Instance.new("Folder")
local visit, blocked = line(root, { required = sample }, cfg, slots, reserved)
local _, index = blocked(0, 0, 0)
assert(index == 7, "lost district mask")
for pass = 0, 2 do
	for a = 63, -64, -1 do
		if pass == 2 or a % 2 == pass then
			for b = -64, 63 do
				cx, cz = a, b
				visit(a, b)
			end
		end
	end
end
local towers = root:GetChildren()
assert(#towers == 129, "missing or duplicate towers " .. #towers)
local damaged, spans, gap = 0, 0, math.huge
local counts = { 0, 0, 0 }
local function corridor(z)
	return if z < -3000 then 1 elseif z > 0 then 3 else 2
end
for _, tower in towers do
	if tower.Name == "Buckled pylon" then
		damaged += 1
	end
	if env.game and tower.Name == "Transmission tower" then
		assert(tower.Pylon.MeshId == "rbxassetid://8603887801", "missing supplied tower")
		assert(#tower.Pylon:GetChildren() == 3, "expected three clamps")
	end
	local feet = 0
	local base = tower.Counterweight.CFrame.Position
	for _, part in tower:GetDescendants() do
		if part:IsA("BasePart") then
			assert(part.Anchored and not part.CanTouch and part.CanQuery == part.CanCollide, "unsafe steel")
			if part.Name == "Counterweight" then
				feet += 1
				local p = part.CFrame.Position
				assert(math.abs(p.Y - y(p.X, p.Z)) < 0.02, "ungrounded")
				assert(blocked(p.X, p.Z, 0) and not reserved(p.X, p.Z, 4), "reservation")
				assert(math.abs(p.Z - mainline(p.X)) > 80, "rail")
				for _, branch in spurs do
					for _, pt in branch.points do
						assert((pt[1] - p.X) ^ 2 + (pt[2] - p.Z) ^ 2 > 80 ^ 2, "spur")
					end
				end
			end
			for _, i in { -1, 1 } do
				for _, j in { -1, 1 } do
					for _, k in { -1, 1 } do
						local p = part.CFrame * (part.Size * V(i, j, k) / 2)
						assert(
							math.floor(p.X / 128) == math.floor(base.X / 128)
								and math.floor(p.Z / 128) == math.floor(base.Z / 128),
							"steel over tile"
						)
						for _, r in cfg.roads do
							local d = V(r.bx - r.ax, 0, r.bz - r.az)
							local delta = V(p.X - r.ax, 0, p.Z - r.az)
							assert(
								(delta - d * math.clamp(delta:Dot(d) / d:Dot(d), 0, 1)).Magnitude
									> r.halfWidth + r.shoulder,
								"road"
							)
						end
					end
				end
			end
		elseif part:IsA("Beam") then
			spans += 1
			local a, b = part.Attachment0, part.Attachment1
			local start = a.Parent.CFrame * a.CFrame
			local finish = b.Parent.CFrame * b.CFrame
			local p0, p3 = start.Position, finish.Position
			local route = corridor(p0.Z)
			assert(route == corridor(p3.Z) and p3.X - p0.X < 700, "misrouted span")
			counts[route] += 1
			local p1 = p0 + start.RightVector * part.CurveSize0
			local p2 = p3 - finish.RightVector * part.CurveSize1
			assert(p1.Y < p0.Y and p2.Y < p3.Y and p3.X > p0.X, "wire direction")
			local prev = p0
			for n = 1, part.Segments do
				local t = n / part.Segments
				local u = 1 - t
				local point = p0 * u ^ 3 + p1 * (3 * u ^ 2 * t) + p2 * (3 * u * t ^ 2) + p3 * t ^ 3
				for i = 1, 4 do
					local p = prev:Lerp(point, i / 4)
					gap = math.min(gap, p.Y - y(p.X, p.Z))
				end
				prev = point
			end
		end
	end
	assert(feet == 4, "legs missing")
end
assert(spans == 378 and damaged == 15, "bad conductor count or damage")
for _, count in counts do
	assert(count == 126, "incomplete corridor")
end
assert(gap > 25, "unsafe cable gap " .. gap)
print("PASS transmission towers, damaged, spans and minimum clearance", #towers, damaged, spans, gap)
