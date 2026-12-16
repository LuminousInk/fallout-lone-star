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
		table.insert(
			walls,
			{
				name = key,
				cf = rb.CFrame.new(sample(x, z) + V(0, size.Y / 2, 0)) * rb.CFrame.Angles(0, math.rad(yaw), 0),
				half = size / 2,
			}
		)
	end
end
local mission = load("fresh/SanSaba.luau")(rb.Instance.new("Folder"), { required = sample, put = put }, site)
for _, p in mission:GetDescendants() do
	if p:IsA("BasePart") and p.CanCollide then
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
