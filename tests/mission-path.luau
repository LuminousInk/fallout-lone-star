local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local env = table.clone(rb)
local function load(path)
	return luau.load(fs.readFile(path), { environment = env })()
end
local slots = require("../fresh/Slots")(load("src/shared/WorldBibleCatalog.luau"))
local site = slots[2]
local cfg = require("../fresh/Plan")(slots)
local noise = require("../strawn-world/WastelandNoise")
local V = rb.Vector3.new
local function sample(x, z)
	return V(x, noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height, z)
end
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local walls, bridges, aprons = {}, {}, {}
local function put(_, key, x, z, yaw, scale, mode)
	if mode == "solid" then
		local size = bank[key]:GetAttribute("Span") * scale
		table.insert(walls, {
			name = key,
			cf = rb.CFrame.new(sample(x, z) + V(0, size.Y / 2, 0)) * rb.CFrame.Angles(0, math.rad(yaw), 0),
			half = size / 2,
		})
	end
end
local mission = load("fresh/SanSaba.luau")(rb.Instance.new("Folder"), { required = sample, put = put }, site)
local entries = require("../fresh/DistrictPlan")(load("fresh/MissionBlocks.luau"), site, cfg.roads)
local kit = load("fresh/DistrictKit.luau")
kit(mission, { required = sample, put = put }, site, entries)
for _, p in mission:GetDescendants() do
	if p:IsA("BasePart") and p.CanCollide and p.CFrame.X > site.x + 80 and p.CFrame.Z < site.z - 50 then
		if p.Name == "Bridge apron" then
			table.insert(aprons, p)
		elseif p.Name == "Drawbridge" then
			table.insert(bridges, p)
		else
			table.insert(walls, { name = p.Name, cf = p.CFrame, half = p.Size / 2 })
		end
	end
end
assert(#bridges == 2 and #aprons == 4, "missing bridge")
for _, bridge in bridges do
	local cf = bridge.CFrame
	local worst = 0
	local seen = {}
	for offset = -4, 4, 2 do
		local previous
		for step = -33, 50 do
			local p = cf * V(offset, bridge.Size.Y / 2, -step)
			local ground = sample(p.X, p.Z).Y
			local h = if math.abs(step) <= bridge.Size.Z / 2 then math.max(ground, p.Y) else ground
			for _, apron in aprons do
				local frame = apron.CFrame
				local up = frame.UpVector
				local y = p.Y + ((frame.Position - p):Dot(up) + apron.Size.Y / 2) / up.Y
				local point = frame:PointToObjectSpace(V(p.X, y, p.Z))
				if math.abs(point.X) <= apron.Size.X / 2 and math.abs(point.Z) <= apron.Size.Z / 2 then
					h = math.max(h, y)
				end
			end
			if previous then
				worst = math.max(worst, math.abs(h - previous))
			end
			previous = h
			for _, wall in walls do
				if (wall.cf.Position - p).Magnitude > wall.half.Magnitude + 10 then
					continue
				end
				for dy = 1, 6 do
					local d = wall.cf:PointToObjectSpace(V(p.X, h + dy, p.Z))
					if math.abs(d.X) < wall.half.X and math.abs(d.Y) < wall.half.Y and math.abs(d.Z) < wall.half.Z then
						if not seen[wall.name] then
							print(wall.name, step, offset)
							seen[wall.name] = true
						end
					end
				end
			end
		end
	end
	print(cf.Position, "max step", worst)
	assert(next(seen) == nil, "crossing blocked")
	assert(worst < 0.45, "high bridge lip")
end

-- Trace both routes through the assembled district, following the walkable
-- top of each plinth or incline. Walls and props cannot serve as steps.
local floors =
	{ ["Cloister terrace"] = true, ["Terrace approach"] = true, ["Chapter house"] = true, ["Chapter approach"] = true }
local function route(label, points)
	local worst = 0
	local seen = {}
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local v = V(b[1] - a[1], 0, b[2] - a[2])
		local origin = V(site.x + a[1], 0, site.z + a[2])
		local side = V(v.Unit.Z, 0, -v.Unit.X)
		local count = math.ceil(v.Magnitude)
		local nearby = {}
		for _, w in walls do
			if ((origin + v / 2) - w.cf.Position * V(1, 0, 1)).Magnitude < count / 2 + w.half.Magnitude + 6 then
				table.insert(nearby, w)
			end
		end
		for offset = -2, 2, 1 do
			local last
			for j = 0, count do
				local p = origin + v * (j / count) + side * offset
				local y = sample(p.X, p.Z).Y
				for _, w in nearby do
					if not floors[w.name] then
						continue
					end
					local up = w.cf.UpVector
					local h = ((w.cf.Position - p):Dot(up) + w.half.Y) / up.Y
					local q = w.cf:PointToObjectSpace(p + V(0, h, 0))
					if math.abs(q.X) <= w.half.X and math.abs(q.Z) <= w.half.Z then
						y = math.max(y, h)
					end
				end
				if last and math.abs(y - last) > worst then
					worst = math.abs(y - last)
					if worst > 0.6 then
						print(label, "lip", p.X - site.x, p.Z - site.z, worst)
					end
				end
				last = y
				for _, w in nearby do
					if floors[w.name] then
						continue
					end
					local q = w.cf:PointToObjectSpace(p + V(0, y + 3.5, 0))
					if
						math.abs(q.X) < w.half.X
						and math.abs(q.Z) < w.half.Z
						and math.abs(q.Y) < w.half.Y + 2.5
						and not seen[w.name]
					then
						print(label, w.name, p.X - site.x, p.Z - site.z)
						seen[w.name] = true
					end
				end
			end
		end
	end
	print(label, "worst step", worst)
	assert(next(seen) == nil, label .. " obstructed")
	assert(worst < 0.8, label .. " large step")
end
route("west", { { 199, -306 }, { 237, -297 }, { 264, -282 }, { 305, -282 } })
route("south", { { 256, -195 }, { 237, -224 }, { 237, -278 }, { 264, -282 }, { 305, -282 } })
route("chapter", { { 305, -282 }, { 305, -340 }, { 314, -346 }, { 314, -365 } })
route("font", { { 305, -282 }, { 330, -298 }, { 367, -298 }, { 388, -282 } })
