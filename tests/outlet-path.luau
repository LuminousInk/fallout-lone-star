-- Exercise the two entrances and the west loading bay using the actual district and spur.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local env = table.clone(rb)
local function load(path)
	return luau.load(fs.readFile(path), { environment = env })()
end
local slots = require("../fresh/Slots")(load("src/shared/WorldBibleCatalog.luau"))
local cfg = require("../fresh/Plan")(slots)
local spur = require("../fresh/Spurs")(slots, require("../fresh/Mainline"))[1]
local site = slots[3]
local noise = require("../strawn-world/WastelandNoise")
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local V, F = rb.Vector3.new, rb.CFrame.new
local function sample(x, z)
	return V(x, noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height, z)
end
local walls = {}
local function put(_, key, x, z, yaw, scale, mode)
	local item = { name = key, size = bank[key]:GetAttribute("Span") * scale }
	function item:PivotTo(cf)
		self.cf = cf * F(0, self.size.Y / 2, 0)
	end
	item:PivotTo(F(sample(x, z)) * rb.CFrame.Angles(0, math.rad(yaw), 0))
	if mode == "solid" or mode == "building" then
		table.insert(walls, item)
	end
	return item
end
-- Initial layout only. The shared field job test drives the live signal.
rb.implementMethod("Model", "GetAttributeChangedSignal", function()
	return {
		Connect = function()
			return { Disconnect = function() end }
		end,
	}
end)
local sign = load("fresh/FreightSign.luau")
env.require = function()
	return sign
end
env.script = { Parent = { FreightSign = true } }
local model = load("fresh/Wattz.luau")(rb.Instance.new("Folder"), { required = sample, put = put }, site)
local entries = require("../fresh/DistrictPlan")(load("fresh/WattzBlocks.luau"), site, cfg.roads)
local kit = load("fresh/DistrictKit.luau")
kit(model, { required = sample, put = put }, site, entries)
local walk = {}
for _, p in model:GetDescendants() do
	if not p:IsA("BasePart") or not p.CanCollide then
		continue
	end
	local item = { name = p.Name, size = p.Size, cf = p.CFrame }
	if p.Name == "Foundation" or p.Name == "Dock ramp" or p.Name == "Sales entrance" or p.Name == "Receiving ramp" then
		table.insert(walk, item)
	else
		table.insert(walls, item)
	end
end
local function path(label, x, first, last, transverse)
	local worst = 0
	local localWalls = {}
	for _, item in walls do
		local c = item.cf.Position
		local a, b = c.X - site.x, c.Z - site.z
		if transverse then
			a, b = b, a
		end
		local radius = item.size.Magnitude * 0.5 + 5
		if math.abs(a - x) <= radius and b >= first - radius and b <= last + radius then
			table.insert(localWalls, item)
		end
	end
	local blocked = {}
	local width = if transverse then 2 else 4
	for offset = -width, width, 1 do
		local prev
		for z = first, last do
			local pos = if transverse
				then sample(site.x + z, site.z + x + offset)
				else sample(site.x + x + offset, site.z + z)
			local y = pos.Y
			for _, p in walk do
				local n = p.cf.UpVector
				local point = pos + V(0, ((p.cf.Position - pos):Dot(n) + p.size.Y / 2) / n.Y, 0)
				local delta = p.cf:PointToObjectSpace(point)
				if math.abs(delta.X) <= p.size.X / 2 and math.abs(delta.Z) <= p.size.Z / 2 then
					y = math.max(y, point.Y)
				end
			end
			if prev then
				worst = math.max(worst, math.abs(y - prev))
			end
			prev = y
			for _, p in localWalls do
				if (p.cf.Position - pos).Magnitude > p.size.Magnitude / 2 + 15 then
					continue
				end
				for dy = 1, 6 do
					local d = p.cf:PointToObjectSpace(V(pos.X, y + dy, pos.Z))
					if
						math.abs(d.X) < p.size.X / 2
						and math.abs(d.Z) < p.size.Z / 2
						and math.abs(d.Y) < p.size.Y / 2
					then
						if not blocked[p.name] then
							print(label, p.name, z, offset)
						end
						blocked[p.name] = true
					end
				end
			end
		end
	end
	assert(next(blocked) == nil, label .. " path obstructed")
	assert(worst < 0.35, label .. " step or slope")
	print("PASS", label, "maximum rise per stud", worst)
end
path("Dock 01", 53, -37, 14)
local dock = spur.points[#spur.points]
assert(dock[1] >= site.x + 185 and dock[2] == site.z + 472, "spur no longer aligned with outlet")
path("Outlet", 185, 352, dock[2] - site.z - 10)
path("Rail to crosswalk", 352, 53, 185, true)
path("Through to Dock 01", 53, 14, 352)
path("Back Order", -26, 53, 135, true)

path("Outlet cross aisle", 416, 135, 237, true)
path("Radio counter", 141, 409, 418)
path("Repair counter", 233, 409, 418)
path("Stock room", 185, 390, 418)
path("Reclamation aisle", 392, 126, 239, true)

-- Players entering through the platform face north at the outlet gate.
-- A service trail should turn left here and pass west of the transfer pier.
local function onTrail(x, z)
	for _, road in cfg.roads do
		if not road.isDirt then
			continue
		end
		local line = V(road.bx - road.ax, 0, road.bz - road.az)
		local relative = V(site.x + x - road.ax, 0, site.z + z - road.az)
		local t = math.clamp(relative:Dot(line) / line:Dot(line), 0, 1)
		if (relative - line * t).Magnitude <= road.halfWidth then
			return true
		end
	end
	return false
end
for x = 53, 185, 2 do
	assert(onTrail(x, 352), "missing route at x=" .. x)
end
for z = 14, 352, 2 do
	assert(onTrail(53, z), "missing route at z=" .. z)
end
-- Keep the two dock labels consistent with the current shared order.
local labels = {}
for _, panel in model:GetChildren() do
	if panel.Name == "Bay legend" then
		labels[math.round(panel.CFrame.Position.X - site.x)] = panel.Enamel.TextLabel.Text
	end
end
assert(labels[53]:find("INVOICES") and labels[121]:find("PICKUP"), "bay numbers contradict order")
local gate = model["Rolling gate"]
assert(gate.Enamel.Face == rb.Enum.NormalId.Back and gate.Enamel.TextLabel.Text:find("<<"), "inbound direction missing")
-- Sightlines from the center of the cross aisle to both physical pickups.
for _, stop in { { 69, "Mail" }, { 135, "Crate" } } do
	local x, key = stop[1], stop[2]
	local eye = V(site.x + x, model:GetAttribute("DeckY") + 5, site.z - 26)
	local target
	for _, w in walls do
		if
			w.name == key
			and math.abs(w.cf.Position.X - eye.X) < 0.1
			and math.abs(w.cf.Position.Z - site.z + 20) < 0.1
		then
			target = w
			break
		end
	end
	assert(target and (target.cf.Position - eye).Magnitude < 12, "missing or distant " .. key)
	for _, w in walls do
		if w == target or (w.cf.Position - eye).Magnitude > w.size.Magnitude / 2 + 12 then
			continue
		end
		for i = 0, 20 do
			local p = w.cf:PointToObjectSpace(eye:Lerp(target.cf.Position, i / 20))
			assert(
				math.abs(p.X) > w.size.X / 2 or math.abs(p.Y) > w.size.Y / 2 or math.abs(p.Z) > w.size.Z / 2,
				w.name .. " hides " .. key
			)
		end
	end
end
print("PASS inbound gate, continuous dirt alignment, dock numbers and both pickup sightlines")
-- Use the sanitized City Props footprint. Require full roof / platform contact.
local appliances = { AirUnit = "Roof", NewsRack = "Rail platform", Hydrant = "ground" }
local installed = {}
for _, prop in walls do
	local support = appliances[prop.name]
	if not support then
		continue
	end
	installed[prop.name] = (installed[prop.name] or 0) + 1
	local bottom = prop.cf.Position.Y - prop.size.Y / 2
	if support == "ground" then
		local pos = prop.cf.Position
		assert(math.abs(bottom - sample(pos.X, pos.Z).Y) < 0.01, "floating hydrant")
		continue
	end
	local seated = false
	for _, slab in walls do
		if slab.name ~= support then
			continue
		end
		local top = slab.cf.Position.Y + slab.size.Y / 2
		if math.abs(bottom - top) > 0.01 then
			continue
		end
		local inside = true
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				local corner = slab.cf:PointToObjectSpace(prop.cf * (V(x, -1, z) * prop.size / 2))
				if math.abs(corner.X) > slab.size.X / 2 or math.abs(corner.Z) > slab.size.Z / 2 then
					inside = false
				end
			end
		end
		if inside then
			seated = true
			break
		end
	end
	assert(seated, "unsupported " .. prop.name)
end
assert(installed.AirUnit == 2 and installed.NewsRack == 1 and installed.Hydrant == 1, "missing city fixtures")
print("PASS dispatch roof units, passenger newsrack and apron hydrant")
-- Two turning circles below the raised loading apron. Bound a full-sized
-- pickup by its unshrunk kit span, including the diagonally swept bumpers.
local truck = bank.Pickup:GetAttribute("Span")
local radius = 16
local swept = math.sqrt((radius + truck.X / 2) ^ 2 + (truck.Z / 2) ^ 2)
assert(64 > 2 * swept, "turning circles overlap")
for _, cx in { 48, 112 } do
	local center = sample(site.x + cx, site.z + 38)
	local nearest = math.huge
	local function clear(item)
		local d = item.cf:PointToObjectSpace(center)
		local qx = math.max(0, math.abs(d.X) - item.size.X / 2)
		local qz = math.max(0, math.abs(d.Z) - item.size.Z / 2)
		if item.cf.Position.Y - item.size.Y / 2 > center.Y + truck.Y + 3 then
			return
		end
		local gap = math.sqrt(qx * qx + qz * qz) - swept
		if gap < 0 then
			print(cx, item.name, gap, item.cf.Position)
		end
		nearest = math.min(nearest, gap)
	end
	for _, item in walls do
		clear(item)
	end
	for _, item in walk do
		clear(item)
	end
	assert(nearest > 0, "truck circle blocked")
	for step = 0, 95 do
		local theta = step * math.pi / 48
		local heading = V(-math.sin(theta), 0, math.cos(theta))
		local c = center + V(math.cos(theta), 0, math.sin(theta)) * radius
		local function height(offset)
			local pt = c + offset
			return sample(pt.X, pt.Z).Y
		end
		local axle = heading * (truck.Z * 0.31)
		local wheel = heading:Cross(rb.Vector3.yAxis) * (truck.X * 0.42)
		assert(math.abs(height(axle) - height(-axle)) < axle.Magnitude, "axle slope")
		assert(math.abs(height(wheel) - height(-wheel)) < wheel.Magnitude, "cross slope")
	end
	print("PASS pickup swivel", cx, "minimum margin", nearest)
end
