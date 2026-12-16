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
for _, moduleName in { "WestMail", "BrineWorks" } do
	local site = load("fresh/" .. moduleName)
	local V, F = rb.Vector3.new, rb.CFrame.new
	local road = cfg.roads[2]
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
	local crate
	function g.put(parent, key, x, z, yaw, scale)
		local frame = F(x, sample(x, z), z) * rb.CFrame.Angles(0, math.rad(yaw), 0)
		local clone = bank[key]:Clone()
		clone.Parent = parent
		if key == "Crate" then
			crate = clone
		end
		check(key, frame, clone:GetAttribute("Span") * scale)
		return clone, frame
	end
	local calls = 0
	local root = rb.Instance.new("Folder")
	local model = site.build(root, g, function(box, name)
		assert(box == crate and box:IsDescendantOf(root) and name == site.name, "bad recovery target")
		calls += 1
	end)
	assert(calls == 1, "expected one shared recovery")
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then
			check(p.Name, p.CFrame, p.Size)
			assert(
				p.Anchored and not p.CanTouch and p.CanQuery == p.CanCollide and p.CastShadow == p.CanCollide,
				p.Name
			)
		end
	end
	if moduleName == "WestMail" then
		local blade = model["Dispatch blade"]
		assert(blade.CFrame.LookVector:Dot(along) > 0.99, "blade faces away from route")
		assert(#blade:GetChildren() == 2, "missing destination")
	else
		local count = 0
		for _, tank in model:GetChildren() do
			if tank.Name == "Settling tank" then
				count += 1
				local pos = tank.CFrame.Position
				assert(pos.Y - tank.Size.X / 2 < sample(pos.X, pos.Z), "unsupported cistern")
			end
		end
		assert(count == 2, "missing separator pair")
	end
	print("PASS", site.name, "salvage target, tile and shoulder clearance", least)
end
