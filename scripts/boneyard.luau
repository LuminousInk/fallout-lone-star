local mainline = require("../fresh/Mainline")
-- Offline greybox builder. Roblox and the review renderer read the very same solids.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local noise = require("../strawn-world/WastelandNoise")
local V, F, A = rb.Vector3.new, rb.CFrame.new, rb.CFrame.Angles
local rad, pi = math.rad, math.pi
local bible =
	require("@lune/luau").load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
local slots = require("../fresh/Slots")(bible)
local cfg = require("../fresh/Plan")(slots)
local spurs = require("../fresh/Spurs")(slots, mainline)
local function land(x, z)
	local a, b = math.floor(x / 16) * 16, math.floor(z / 16) * 16
	local function y(i, j)
		return noise.SampleColumn(i, j, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height
	end
	local u, v = (x - a) / 16, (z - b) / 16
	return ((1 - u) * y(a, b) + u * y(a + 16, b)) * (1 - v) + ((1 - u) * y(a, b + 16) + u * y(a + 16, b + 16)) * v
end
local function group(name, parent)
	local m = rb.Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end
local root = group("Boneyard")
local palette = {
	stone = { 157, 153, 141 },
	bone = { 212, 206, 186 },
	iron = { 61, 67, 69 },
	shadow = { 39, 46, 49 },
	slate = { 98, 109, 110 },
	shell = { 165, 169, 160 },
	clay = { 149, 87, 63 },
	rust = { 115, 70, 51 },
	ochre = { 213, 147, 57 },
	cream = { 237, 217, 172 },
	ice = { 121, 213, 206 },
	pine = { 78, 96, 91 },
}
local activeSpan
local function part(m, name, cf, w, h, d, color, solid, kind)
	local p = rb.Instance.new("Part")
	p.Name = name
	p.Size = V(w, h, d)
	p.CFrame = cf
	p.Anchored = true
	p.CanCollide = solid == true
	p.CanTouch = false
	p.CanQuery = solid == true
	p.CastShadow = math.max(w, h, d) > 6 and math.min(w, h, d) > 0.36
	p.Material = if color == "ice" then rb.Enum.Material.Neon else rb.Enum.Material.SmoothPlastic
	p.Color = rb.Color3.fromRGB(unpack(palette[color]))
	if kind then
		p.Shape = rb.Enum.PartType.Cylinder
	end
	if activeSpan then
		p:SetAttribute("TrackSpan", activeSpan)
	end
	p.Parent = m
	return p
end
local function disk(m, name, cf, d, h, c, solid)
	return part(m, name, cf * A(0, 0, pi / 2), h, d, d, c, solid, true)
end
local function tube(m, name, cf, d, l, c, solid)
	return part(m, name, cf * A(0, pi / 2, 0), l, d, d, c, solid, true)
end
local function beam(m, a, b, w, c)
	part(m, "Brace", rb.CFrame.lookAt((a + b) / 2, b), w, w, (b - a).Magnitude, c)
end
local function yaw(d)
	return A(0, rad(d), 0)
end
local function site(x, z, deg)
	return F(x, land(x, z), z) * yaw(deg)
end
local function polar(deg, r)
	return yaw(-deg) * F(0, 0, -r)
end
local rail = group("Rail network", root)
local function track(a, b, bed, parent)
	local target = parent or rail
	local length = (a - b).Magnitude
	local base = rb.CFrame.lookAt((a + b) / 2, b)
	if bed then
		part(target, "Ballast", base * F(0, -0.62, 0), 10, 1, length + 0.36, "slate", true).Material =
			rb.Enum.Material.Pebble
	end
	for _, side in { -1, 1 } do
		part(target, "Rail", base * F(side * 3.1, 0, 0), 0.44, 0.36, length + 0.64, "shadow").Material =
			rb.Enum.Material.CorrodedMetal
	end
end
local function surface(x, z)
	return V(x, land(x, z) + 0.56, z)
end
-- A passing siding peels off the north main at unequal distances from the yard.
local function lead(x, z)
	local offset = mainline(x)
	if z == 207 then
		local t = math.clamp((math.abs(x) - 200) / (if x < 0 then 264 else 168), 0, 1)
		local gap = (26 + 5 * math.sin(x / 70)) * (1 - t * t * (3 - 2 * t))
		return surface(x, offset - 21 - gap)
	end
	return surface(x, offset + z - 254)
end
-- Use the unmodified surface. The server seats each tagged span against
-- the actual smooth terrain as its endpoint tiles stream in.
local station = lead
local serial = 0
local function beginSpan()
	serial += 1
	activeSpan = serial
end
for _, z in { 254, 233, 207 } do
	local first, last = -8192, 8192
	if z == 207 then
		first, last = -464, 368
	end
	for x = first, last - 16, 16 do
		local a, b = station(x, z), station(x + 16, z)
		beginSpan()
		track(a, b, true)
		if math.abs(x) < 480 then
			for j = 1, 4 do
				part(
					rail,
					"Sleeper",
					rb.CFrame.lookAt(a:Lerp(b, (j - 0.5) / 4), b) * F(0, -0.12, 0),
					8.9,
					0.22,
					0.9,
					"rust"
				)
			end
		end
	end
end
activeSpan = nil
for _, line in spurs do
	local branch = group(line.name .. " Spur", rail)
	local points = line.points
	local a = station(points[1][1], line.main)
	local first = a
	for i = 2, #points do
		local b = surface(points[i][1], points[i][2])
		beginSpan()
		track(a, b, true, branch)
		if i <= 12 or i > #points - 6 then
			for j = 1, 4 do
				part(
					branch,
					"Tie",
					rb.CFrame.lookAt(a:Lerp(b, (j - 0.5) / 4), b) * F(0, -0.15, 0),
					9,
					0.22,
					0.86,
					"rust"
				)
			end
		end
		a = b
	end
	local endFrame = F(a)
	part(branch, "Stop beam", endFrame * F(0, 2.65, 0), 1.4, 1.4, 10, "ochre", true)
	for _, side in { -3, 3 } do
		part(branch, "Buffer", endFrame * F(0, 1.1, side), 2, 3, 1.5, "iron", true)
	end
	activeSpan = nil
	local direction = if line.main == 233 then -1 else 1
	local sign = site(first.X - 40, mainline(first.X - 40) + line.main - 254 + direction * 14, 0)
	part(branch, "Mast", sign * F(0, 5, 0), 0.7, 12, 0.7, "rust", true)
	local plate = part(branch, "Freight board", sign * F(0, 10, 0), 0.45, 5, 19, "pine")
	for _, face in { rb.Enum.NormalId.Left, rb.Enum.NormalId.Right } do
		local gui = rb.Instance.new("SurfaceGui")
		gui.Face = face
		gui.CanvasSize = rb.Vector2.new(608, 160)
		gui.LightInfluence = 1
		gui.Parent = plate
		local title = rb.Instance.new("TextLabel")
		title.Size = rb.UDim2.fromScale(1, 1)
		title.BackgroundTransparency = 1
		title.Text = string.upper(line.name) .. "  /  " .. (if direction == -1 then "N" else "S")
		title.TextColor3 = rb.Color3.fromRGB(242, 216, 160)
		title.FontFace = rb.Font.fromEnum(rb.Enum.Font.Highway)
		title.TextScaled = true
		title.Parent = gui
	end
	print(line.name, "turnout", first, "stop", a)
end
local function siding(points)
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local n = math.ceil((b - a).Magnitude / 34)
		for k = 1, n do
			beginSpan()
			track(a:Lerp(b, (k - 1) / n), a:Lerp(b, k / n), true)
			activeSpan = nil
		end
	end
end
local turn = group("Turntable", root)
-- The rigid apron must clear the high side of the rim. Studio terrain rays
-- here run half a four-stud voxel above the sampled column heights.
local rim = land(0, 0)
for i = 0, 31 do
	local p = polar(i * 11.25, 63.3).Position
	rim = math.max(rim, land(p.X, p.Z))
end
local datum = rim + 2 + 0.12
disk(turn, "Concrete apron", F(0, datum - 1.05, 0), 132, 2, "stone", true)
disk(turn, "Flooded well", F(0, datum - 0.05, 0), 123, 0.22, "pine", true)
disk(turn, "Race", F(0, datum + 0.06, 0), 114, 0.24, "iron", true)
disk(turn, "Inner plate", F(0, datum + 0.18, 0), 109, 0.14, "slate", true)
for k = 0, 31 do
	local at = F(0, datum + 0.2, 0) * polar(k * 11.25, 63.3)
	part(turn, "Coping", at, 10, 0.55, 4.7, if k % 4 == 0 then "ochre" else "bone")
end
local deck = F(0, datum + 0.5, 0) * yaw(-10)
part(turn, "Transfer bridge", deck, 14, 0.78, 131, "iron", true)
-- Keep both bridge rails rigid. Only the approach spans follow terrain.
track(deck * V(0, 0.53, 66), deck * V(0, 0.53, -66), false, turn)
for _, side in { -1, 1 } do
	part(turn, "Bridge curb", deck * F(side * 6.7, 0.5, 0), 0.56, 0.58, 130, "ochre")
end
local fan = group("Roundhouse", root)
local variants = {
	["Hopper tender"] = "coal",
	["Repair van"] = "hopper",
	["West work train"] = "lumber",
	["Stores"] = "lumber",
	["Freight_5"] = "coal",
	["Freight_2"] = "hopper",
}
local function car(parent, name, base, kind, col)
	local m = group(name, parent)
	local style = variants[name] or kind
	if name == "Stored flat" then
		style = if col == "clay" or col == "pine" then "lumber" else "flat"
	end
	if style == "box" then
		if col == "pine" or col == "slate" then
			style = "oxide"
		elseif col == "shell" or col == "ochre" then
			style = "cream"
		end
	elseif style == "tank" then
		if col == "shell" or col == "cream" then
			style = "silver"
		elseif col == "rust" or col == "slate" then
			style = "tar"
		end
	end
	m:SetAttribute("Wagon", style)
	m.ModelStreamingMode = rb.Enum.ModelStreamingMode.Atomic
	m:AddTag("StrawnWagon")
	local flat = kind == "flat"
	local tank = kind == "tank"
	local len = if flat then 36 else 39
	part(m, "Underframe", base * F(0, 2.65, 0), 11.6, 1.75, len, "shadow", true)
	for _, z in { -12, 12 } do
		part(m, "Bogie", base * F(0, 1.54, z), 8.5, 2.6, 8, "iron", true)
		for _, s in { -1, 1 } do
			part(m, "Axle", base * F(0, 1.45, z + s * 2.25), 9.2, 3, 3, "shadow", false, true)
		end
	end
	for _, side in { -1, 1 } do
		part(m, "Coupler", base * F(0, 2.65, side * (len / 2 + 0.7)), 2, 1.1, 2.1, "iron")
		part(m, "Sill stripe", base * F(side * 5.85, 2.7, 0), 0.18, 0.5, len - 0.4, "ochre")
	end
	if tank then
		tube(m, "Tank", base * F(0, 8.55, 0), 10.7, 36, col, true)
		for _, z in { -13, 13 } do
			tube(m, "Band", base * F(0, 8.55, z), 11.1, 1, "iron")
		end
		part(m, "Service deck", base * F(0, 13.95, 0), 7, 0.4, 7, "iron")
		for _, side in { -1, 1 } do
			part(m, "Safety rail", base * F(side * 3, 15.55, 0), 0.22, 0.25, 7, "ochre")
			for _, z in { -3, 3 } do
				part(m, "Post", base * F(side * 3, 14.75, z), 0.24, 1.7, 0.24, "iron")
			end
		end
		disk(m, "Hatch", base * F(0, 14.15, 0), 3.8, 1.1, "slate")
	elseif flat then
		part(m, "Flat deck", base * F(0, 3.68, 0), 12, 0.56, 36, col, true)
		if name == "Stored flat" and style == "flat" then
			for _, x in { -3, 0, 3 } do
				tube(m, "Pipe stock", base * F(x, 5.42, 0), 2.88, 26, "rust")
			end
			for _, z in { -9, 9 } do
				part(m, "Tie down", base * F(0, 6.8, z), 10, 0.22, 0.8, "iron")
			end
		end
	else
		part(m, "Box", base * F(0, 9.12, 0), 11.7, 11.5, 38, col, true)
		part(m, "Rain cap", base * F(0, 15, 0), 12.2, 0.75, 39, "slate", true)
		for _, side in { -1, 1 } do
			for _, z in { -17, -12, -7, 7, 12, 17 } do
				part(m, "Stiffener", base * F(side * 5.89, 9.1, z), 0.33, 11, 0.48, "rust")
			end
			part(m, "Latch", base * F(side * 6.15, 8, 3), 0.3, 6, 0.5, "ochre")
			part(m, "Sliding door", base * F(5.94 * side, 9, 0), 0.3, 10.6, 11, "iron")
		end
	end
	if style == "lumber" then
		part(m, "Timber load", base * F(0, 8, 0), 10, 8, 30, "rust", true)
	elseif style == "hopper" then
		m.Box.CanCollide = false
		m.Box.CanQuery = false
		m["Rain cap"].CanCollide = false
		m["Rain cap"].CanQuery = false
		for _, sign in { -1, 1 } do
			part(m, "Hopper side", base * F(sign * 5.4, 8.5, 0), 0.85, 9, 33, "iron", true).Transparency = 1
			part(m, "Hopper end", base * F(0, 8.5, sign * 16), 10, 9, 0.9, "iron", true).Transparency = 1
		end
		part(m, "Hopper floor", base * F(0, 5.3, 0), 10.8, 2.7, 32, "iron", true).Transparency = 1
		m.Box.Size = V(11.7, 9.5, 38)
		m.Box.CFrame = base * F(0, 8.12, 0)
		m["Rain cap"].CFrame = base * F(0, 13, 0)
	end
	return m
end
local function ontrack(x, z, deg)
	return site(x, z, deg) + V(0, 0.68, 0)
end
local function ray(deg, r)
	local pos = polar(deg, r).Position
	return F(pos.X, 5.94, pos.Z) * yaw(-deg)
end
local function spoke(deg, r)
	local p = {}
	for i = 0, 6 do
		local v = polar(deg, 66 + (r - 66) * i / 6).Position
		table.insert(p, V(v.X, 5.72 + 0.34 * math.max(0, 1 - i / 2), v.Z))
	end
	siding(p)
end
-- Nine separate open stalls behind the radial facade. A central clerestory
-- and stepped roofs follow the wider spacing at the rear of the fan.
local foundation = 5.4
for i = 1, 9 do
	local deg = -30 + 10 * (i - 1)
	local bay = group("Bay_" .. i, fan)
	local function at(r, y)
		return F(0, foundation + y, 0) * polar(deg, r)
	end
	spoke(deg, 222)
	part(bay, "Floor", at(168, -1.67), 26, 3.25, 110, "stone", true)
	part(bay, "Rear apron", at(184, -1.81), 39.4, 3.4, 78, "stone", true)
	part(bay, "Rear wall", at(222, 20), 39.25, 40, 2, "clay", true)
	for k, s in { { 113, 143, 39 }, { 143, 179, 47 }, { 179, 223, 41 } } do
		local near, far, y = unpack(s)
		local w = far * 0.175 + 1
		local roof = at((near + far) / 2, y + 0.04 * (i % 2))
			* A(rad(if k == 1 then 6 elseif k == 2 then 0 else -6), 0, 0)
		part(bay, "Roof", roof, w, 1.4, far - near + 0.8, "slate", true)
		if k == 2 then
			part(bay, "Monitor", roof * F(0, 1, 0), 12, 2.1, 22, "iron")
			part(bay, "Rooflight", roof * F(0, 2.18, 0), 10, 0.35, 20, "shell")
		end
	end
	for _, r in { 143, 179 } do
		part(bay, "Clerestory", at(r, 43.6), r * 0.176, 6.7, 1.5, "iron", true)
		part(bay, "Glass", at(r - 0.83, 37.7), r * 0.152, 3.6, 0.27, "shell")
	end
	part(bay, "Header", at(113, 35.8), 20.1, 3.8, 2.3, "clay", true)
	for _, s in { -1, 1 } do
		part(bay, "Haunch", at(113, 32.55) * F(7.3 * s, 0, 0) * A(0, 0, -s * 0.73), 6, 2.4, 2.1, "rust", true)
	end
	part(bay, "Keystone", at(111.65, 35.7), 3.7, 3, 0.65, if i == 5 then "ochre" else "bone")
	if i == 2 or i == 7 then
		car(bay, "Boxcar", ray(deg, if i == 2 then 138 else 194), "box", if i == 2 then "clay" else "pine")
		car(bay, "Flatbed", ray(deg, if i == 2 then 183 else 144), "flat", "ochre")
	end
end
for i = 0, 9 do
	local d = -35 + i * 10
	for _, r in { 114, 144, 179, 220 } do
		part(fan, "Truss pier", F(0, foundation + 18.4, 0) * polar(d, r), 2.4, 40, 3, "clay", true)
	end
	if i == 0 or i == 9 then
		local side = if i == 0 then -1 else 1
		local g = F(0, foundation + 19, 0) * polar(d, 168)
		part(fan, "End wall", g, 2, 40, 110, "clay", true)
		for j = -3, 3 do
			part(fan, "High window", g * F(side * 1.07, 5, 14 * j), 0.4, 12, 8, "iron")
		end
	end
end
-- No. 6 projects out of the center door onto the aligned bridge.
local loco = group("Locomotive_No_6", root)
loco.ModelStreamingMode = rb.Enum.ModelStreamingMode.Atomic
local engine = F(0, 6.15, 0) * polar(10, 93)
local function e(x, y, z)
	return engine * F(x, y, z)
end
part(loco, "Spine", e(0, 4, 0), 15, 3.5, 104, "iron", true)
part(loco, "Pilot", e(0, 3.5, 52), 16, 5, 3, "ochre", true)
for _, side in { -1, 1 } do
	for i = -4, 4 do
		local z = 10 * i
		part(loco, "Driver", e(6.7 * side, 3.45, z), 1.9, 7.5, 7.5, "shadow", true, true)
		part(loco, "Hub", e(7.75 * side, 3.45, z), 0.38, 3.6, 3.6, "rust", false, true)
	end
	part(loco, "Connecting rod", e(8 * side, 3.3, 0), 0.42, 0.94, 82, "bone")
	part(loco, "Running board", e(7 * side, 7.6, 0), 3.2, 0.7, 98, "ochre", true)
	tube(loco, "Heat exchanger", e(7 * side, 12.5, 9), 2.2, 70, "slate")
end
tube(loco, "Fusion jacket", e(0, 15, 8), 15.4, 78, "iron", true)
for z = -24, 44, 11 do
	tube(loco, "Collar", e(0, 15, z), 16.2, 1.45, "shell")
end
tube(loco, "Forward shield", e(0, 15, 47), 15.8, 2.4, "ochre", true)
tube(loco, "Reactor face", e(0, 15, 48.5), 12.6, 1.2, "shadow")
tube(loco, "Cold core", e(0, 15, 49.25), 7.7, 0.45, "ice")
tube(loco, "Cap", e(0, 15, 49.6), 5.4, 0.45, "iron")
part(loco, "Cab", e(0, 15, -40), 16.6, 19, 19, "rust", true)
part(loco, "Windshield", e(0, 21, -39.8), 16.9, 5.1, 19.3, "shadow")
part(loco, "Cab roof", e(0, 25, -40), 17.4, 1.2, 21, "ochre", true)
for _, z in { -12, 26 } do
	disk(loco, "Cooling stack", e(0, 24, z), 6, 7, "iron", true)
	disk(loco, "Stack rim", e(0, 27.5, z), 7, 1.4, "ochre")
	disk(loco, "Throat", e(0, 28.25, z), 5, 0.3, "shadow")
end
for _, s in { -1, 1 } do
	disk(loco, "Accumulator", e(s * 4.2, 22, 5), 4.5, 6, "slate")
end
-- Detached western service shed. Opaque cross-braced doors at day one.
local nine = group("Shed_09", root)
local s9 = ray(-49, 164)
spoke(-49, 213)
part(nine, "Foundation", s9 * F(0, -1.96, 0), 38, 3.1, 98, "stone", true)
for _, s in { -1, 1 } do
	part(nine, "Wall", s9 * F(18 * s, 13, 0), 2, 27, 98, "rust", true)
	part(nine, "Roof pitch", s9 * F(9.5 * s, 28, 0) * A(0, 0, -s * 0.34), 21, 1.3, 101, "slate", true)
	part(nine, "Welded doors", s9 * F(9 * s, 13, 49), 17.8, 26, 1.6, "iron", true)
	beam(nine, s9 * V(0, 4, 50), s9 * V(17 * s, 22, 50), 1.3, "ochre")
	beam(nine, s9 * V(0, 22, 50), s9 * V(17 * s, 4, 50), 1.3, "ochre")
end
part(nine, "Rear", s9 * F(0, 13, -49), 37, 27, 2, "rust", true)
part(nine, "Lintel", s9 * F(0, 26, 49), 38, 4, 2, "clay", true)
local tanker = car(nine, "WestTek_TankCar_17", s9, "tank", "cream")
tanker:SetAttribute("Sealed", true)
-- One water tower. The jib doubles as a bridge to the lookout.
local function tower(x, z, h, d, name)
	local m = group(name, root)
	local base = site(x, z, 0)
	local q = d * 0.32
	for i = 0, 3 do
		local g = base * yaw(i * 90)
		part(m, "Post", g * F(q, h / 2 - 1, q), 1.7, h + 2, 1.7, "iron", true)
		for j = 0, 1 do
			beam(m, g * V(q, j * h / 2, q), g * V(-q, (j + 1) * h / 2, q), 0.83, "slate")
			beam(m, g * V(-q, j * h / 2, q), g * V(q, (j + 1) * h / 2, q), 0.83, "slate")
		end
	end
	disk(m, "Tank", base * F(0, h + d * 0.36, 0), d, d * 0.74, "iron", true)
	for _, y in { 0, 0.62, 0.74 } do
		disk(m, "Hoop", base * F(0, h + d * y, 0), d + 1, 1.3, "slate")
	end
	disk(m, "Hatch", base * F(0, h + d * 0.74 + 1, 0), d * 0.32, 2, "iron")
end
tower(-91, 86, 32, 34, "Water tower")
local watch = group("Crane lookout", root)
local top = site(-91, 86, 0) * F(0, 58, 0)
disk(watch, "Lookout deck", top, 36, 1.2, "slate", true)
for j = 0, 15 do
	if j ~= 4 then
		local q = top * polar(-22.5 * j, 17.3)
		part(watch, "Guard", q * F(0, 3.7, 0), 7, 0.45, 0.5, "ochre", true)
		part(watch, "Stanchion", q * F(3.35, 2, 0), 0.45, 3.6, 0.45, "iron", true)
	end
end
local mast = top * F(-59, 0, 0)
for _, z in { -4, 4 } do
	for _, x in { -4, 4 } do
		part(watch, "Mast leg", mast * F(x, -20, z), 1.4, 82, 1.4, "ochre", true)
	end
	for j = -6, 1 do
		local x = if j % 2 == 0 then -4 else 4
		beam(watch, mast * V(x, j * 10, z), mast * V(-x, j * 10 + 10, z), 0.92, "rust")
	end
	beam(watch, mast * V(0, 21, z), mast * V(42, -1, z), 0.54, "iron")
	beam(watch, mast * V(0, 21, z), mast * V(-17, -1, z), 0.54, "iron")
	part(watch, "Jib", mast * F(14, -1, z), 65, 2, 1.2, "ochre", true)
	part(watch, "Guard", mast * F(22, 3.5, z), 42, 0.55, 0.55, "ochre", true)
	for i = 1, 6 do
		part(watch, "Rail post", mast * F(i * 7, 2, z), 0.5, 3, 0.5, "iron", true)
	end
end
part(watch, "Counterweight", mast * F(-14, 2, 0), 9, 6, 9, "slate", true)
part(watch, "Catwalk", mast * F(18, 0, 0), 50, 1.2, 8, "iron", true)
local ladder = rb.Instance.new("TrussPart")
ladder.Name = "Climb"
ladder.Size = V(2, 60, 2)
ladder.CFrame = mast * F(-2, -29, 5.1)
ladder.Anchored = true
ladder.CanTouch = false
ladder.Parent = watch
part(watch, "Landing", mast * F(-2, 0, 2.6), 6, 1.2, 3, "ochre", true)
local garage = group("Maintenance", root)
local gar = site(-215, -88, 0)
part(garage, "Shop slab", gar * F(0, -0.67, 0), 74, 2.7, 53, "stone", true)
part(garage, "Back wall", gar * F(0, 12, -26), 74, 25, 2, "slate", true)
for _, x in { -36, -12, 12, 36 } do
	part(garage, "Portal", gar * F(x, 12, 25), 2, 24, 2, "iron", true)
	if math.abs(x) > 20 then
		part(garage, "Side", gar * F(x, 10, 0), 1.5, 21, 52, "rust", true)
	end
end
part(garage, "Lintel", gar * F(0, 23, 25), 74, 3, 2, "iron", true)
part(garage, "Reinforced roof", gar * F(0, 25, 0), 78, 2.5, 57, "stone", true)
for _, x in { -36, -12, 12, 36 } do
	part(garage, "Buttress", gar * F(x, 11, 26), 3.5, 26, 5, "stone", true)
	part(garage, "Footing", gar * F(x, 3, 26), 5, 8, 6, "iron", true)
	part(garage, "Roof girder", gar * F(x, 23, 0), 3, 2, 55, "iron", true)
end
for _, x in { -24, 0, 24 } do
	part(garage, "Roller housing", gar * F(x, 20, 26), 20, 3.4, 3, "rust", true)
	part(garage, "Clerestory", gar * F(x, 28, -6), 18, 4, 22, "iron", true)
	part(garage, "Glazing", gar * F(x, 28, 5), 16, 2, 0.5, "shell")
	part(garage, "Cap", gar * F(x, 30, -6), 19, 0.8, 23, "slate", true)
end
for _, x in { -36, 36 } do
	part(garage, "Side beam", gar * F(x, 22, 0), 3, 4, 54, "iron", true)
	for _, z in { -24, -8, 8 } do
		part(garage, "Pier", gar * F(x, 11, z), 4, 26, 3, "stone", true)
	end
end
for _, x in { -23, 0 } do
	for _, s in { -1, 1 } do
		part(garage, "Lift", gar * F(x + s * 7, 6, 0), 1.6, 12, 2, "ochre", true)
	end
end
for j = 0, 2 do
	local g = gar * F(23, 0, -17 + j * 12)
	for _, s in { -1, 1 } do
		part(garage, "Armor rack", g * F(3 * s, 5, 0), 0.85, 10, 1, "iron", true)
	end
	part(garage, "Hoist", g * F(0, 10, 0), 7, 1, 1.4, "ochre")
end
-- East freight sidings and seven switchyard tracks across the foreground.
local freight = group("East tank sidings", root)
for i = 0, 2 do
	local z = -29 - i * 21
	siding({ surface(62, z * 0.4), surface(119, z), surface(199, z), surface(259 - i * 3, z) })
	local oil = { { 143, 186, 229 }, { 211 }, { 158, 201 } }
	for k, x in oil[i + 1] do
		car(
			freight,
			"Oil_" .. i .. "_" .. k,
			ontrack(x, z, 90),
			"tank",
			if i == 1 then "rust" elseif k == 2 then "shell" else "bone"
		)
	end
end
-- Two refuge spurs with separate buffer stops. The western spur crosses the field road at grade.
local function spur(name, points)
	siding(points)
	local a, b = points[#points - 1], points[#points]
	local cf = rb.CFrame.lookAt(b, b + (b - a))
	part(rail, name, cf * F(0, 2, 0), 10, 3.5, 2, "rust", true)
	part(rail, "Stop beam", cf * F(0, 3.7, 0), 11, 0.6, 2.2, "ochre")
	return cf
end
local ore = spur(
	"Ore spur",
	{ surface(119, -71), surface(148, -82), surface(173, -100), surface(206, -124), surface(265, -144) }
)
car(freight, "Hopper tender", ore * F(0, 0, 30), "box", "clay")
local repair = spur("Repair spur", {
	surface(-226, 58.5),
	surface(-251, 54),
	surface(-270, 38),
	surface(-277, 14),
	surface(-278, -41),
	surface(-286, -138),
})
car(freight, "Stripped wagon", repair * F(0, 0, 28), "flat", "iron")
car(freight, "Repair van", repair * F(0, 0, 78), "box", "pine")
-- A ladder of turnouts connects the outbound tank tracks to the through route.
siding({
	surface(253, -71),
	surface(296, -98),
	surface(344, -101),
	surface(386, -78),
	surface(411, -32),
	surface(429, 32),
	surface(454, 96),
	surface(487, 134),
	surface(532, 152),
	station(576, 233),
})
siding({ surface(256, -50), surface(284, -66), surface(316, -99) })
siding({ surface(259, -29), surface(284, -45), surface(304, -86) })
local south = group("South freight apron", root)
local cuts = {
	{ { 25, 61 }, { 86, 74 }, { 170, 74 }, { 247, 60 } },
	{ { 30, 58 }, { 89, 95 }, { 177, 98 }, { 223, 101 } },
	{ { 35, 55 }, { 94, 122 }, { 176, 122 }, { 219, 128 } },
	{ { 40, 52 }, { 85, 146 }, { 165, 146 } },
}
for _, cut in cuts do
	local points = {}
	for _, v in cut do
		table.insert(points, surface(v[1], v[2]))
	end
	siding(points)
end
for i, v in
	{
		{ 118, 74, 90, "tank", "bone" },
		{ 213, 66, 100, "box", "pine" },
		{ 115, 96, 88, "box", "rust" },
		{ 158, 97, 88, "flat", "ochre" },
		{ 201, 100, 86, "box", "slate" },
		{ 143, 122, 90, "tank", "rust" },
		{ 88, 146, 90, "flat", "iron" },
	}
do
	car(south, "Freight_" .. i, ontrack(v[1], v[2], v[3]), v[4], v[5])
end
siding({ surface(-265, 58), surface(-185, 59), surface(-110, 45), surface(-63, 20) })
siding({
	surface(-329, 184),
	surface(-324, 156),
	surface(-308, 127),
	surface(-289, 111),
	surface(-272, 106),
	surface(-198, 106),
	surface(-141, 106),
	surface(-113, 71),
	surface(-76, 41),
})
-- Leave open rail between stranded strings, with a few wheelsets off the ballast.
local parked = {
	{
		254,
		{
			{ -284, "tank" },
			{ -242, "tank" },
			{ -200, "box" },
			{ -98, "flat" },
			{ 66, "box" },
			{ 109, "box" },
			{
				152,
				"tank",
			},
		},
	},
	{
		233,
		{
			{ -181, "box" },
			{ -138, "flat" },
			{ -95, "box" },
			{ -52, "box" },
			{ 147, "flat" },
			{ 239, "tank" },
			{
				282,
				"box",
			},
		},
	},
	{ 207, { { -256, "box" }, { -212, "flat" }, { -92, "tank" }, { 54, "flat" }, { 97, "flat" }, { 185, "box" } } },
}
local paints = { "rust", "pine", "ochre", "clay", "shell", "slate" }
for index, row in parked do
	local z = row[1]
	for k, v in row[2] do
		local x, kind = unpack(v)
		local at = lead(x, z)
		local cf = rb.CFrame.lookAt(at, at + lead(x + 10, z) - lead(x - 10, z))
		car(south, "Stored " .. kind, cf, kind, paints[(k + index * 3) % 6 + 1])
	end
end
siding({
	surface(-165, 144),
	surface(-224, 148),
	surface(-275, 161),
	surface(-329, 184),
	surface(-368, 192),
	lead(-416, 207),
})
siding({ surface(165, 146), surface(225, 149), surface(278, 164), surface(315, 172), lead(368, 207) })
for _, v in
	{ { -239, 284, 67, "box" }, { 178, 270, 115, "tank" }, { 216, 289, 75, "flat" }, { -123, 302, 123, "flat" } }
do
	local cf = site(v[1], v[2], v[3])
	car(south, "Runaway " .. v[4], cf, v[4], if v[4] == "tank" then "rust" else "slate")
end
-- Vehicle-width gaps stay open on all three approaches.
local berm = group("Salvage defenses", root)
for _, v in
	{ { -315, -69, 0 }, { -301, 89, -18 }, { 314, -68, 17 }, { 303, 86, -14 }, { -73, 288, 79 }, { 81, 285, 95 } }
do
	local base = site(v[1], v[2], v[3])
	car(berm, "Derailed boxcar", base * F(9, 5.94, 0) * A(0, 0, pi / 2), "box", "clay")
end
for _, v in { { -351, -39, 0 }, { -352, 43, 0 }, { 352, -39, 0 }, { 352, 43, 0 }, { -34, 273, 90 }, { 34, 274, 90 } } do
	local base = site(v[1], v[2], v[3])
	for i = 0, 1 do
		local b = base * F(0.6 * i, 5 + i * 10, 0) * yaw(i * 4)
		part(berm, "ISO container", b, 10, 10, 32, if i == 1 then "pine" else "rust", true)
		for _, s in { -1, 1 } do
			part(berm, "End frame", b * F(0, 0, 15.6 * s), 10.2, 10.2, 1, "iron")
		end
	end
end
-- The west gate lost its weigh office. A salvaged roof now leans against
-- the inside container wall, leaving the full rail crossing open to the south.
do
	local shelter = group("West check-in", berm)
	local ridge = land(-352, 43) + 12.5
	local fall = 0.16
	local function sheet(name, cf, w, h, d, paint, solid)
		local piece = part(shelter, name, cf, w, h, d, paint, solid)
		piece.Material = rb.Enum.Material.CorrodedMetal
		return piece
	end
	local roof = F(-338, ridge - 9 * fall, 39) * A(0, 0, -math.atan(fall))
	for i = -1, 1 do
		sheet("Roof sheet", roof * F(0, i * 0.07, i * 7.8), 19.2, 0.3, 8, if i == 0 then "rust" else "slate", true)
	end
	for _, z in { 29, 49 } do
		local foot = land(-330, z) - 0.8
		local cap = ridge - 17 * fall
		sheet("Gate post", F(-330, (cap + foot) / 2, z), 0.9, cap - foot, 0.9, "ochre", true)
		sheet("Rafter", roof * F(0, -0.4, z - 39), 18.8, 0.65, 0.85, "iron", true)
		beam(shelter, V(-330, cap - 3, z), V(-334, cap + 0.4, z), 0.5, "iron")
	end
	sheet("Weigh counter", F(-339, ridge - 9, 29), 11, 0.45, 2.7, "slate", true)
	for _, x in { -343, -335 } do
		local foot = land(x, 29) - 0.4
		sheet("Cabinet", F(x, (ridge - 9 + foot) / 2, 29), 2.25, ridge - 9 - foot, 2.3, "rust", true)
	end
end
-- A light servicing gantry straddles the outbound tank tracks.
local gantry = group("Loading gantry", root)
local crane = site(163, 111, 0)
for _, x in { -6, 6 } do
	for _, z in { -53, 53 } do
		part(gantry, "Leg", crane * F(x, 11, z), 1.4, 26, 1.4, "slate", true)
	end
	part(gantry, "Runway", crane * F(x, 24, 0), 1.8, 3, 110, "shell", true)
end
for i = -5, 5 do
	beam(gantry, crane * V(-6, 24, i * 10), crane * V(6, 24, i * 10 + 5), 1.1, "iron")
	beam(gantry, crane * V(6, 24, i * 10 + 5), crane * V(-6, 24, i * 10 + 10), 1.1, "iron")
end
part(gantry, "Hoist", crane * F(0, 26, 8), 17, 4, 9, "ochre")
-- Cab and service piping break up the locomotive silhouette.
for _, side in { -1, 1 } do
	part(loco, "Cab side", e(7.9 * side, 15, -5), 1.5, 8, 15, "rust")
	part(loco, "Cab port", e(8.74 * side, 17, -5), 0.22, 3.5, 10, "cream")
	tube(loco, "Low return", e(7.4 * side, 10, 25), 1.4, 34, "ochre")
	for i = 1, 3 do
		tube(loco, "Headlight", e(side * 5.7, 8.8 + i * 1.5, 49.4), 1.2, 1, "cream")
	end
end
for i = 1, 9 do
	local frame = F(0, foundation, 0) * polar(-30 + 10 * (i - 1), 201)
	disk(fan, "Flue", frame * F(0, 44, 0), 2.7, 12, "iron")
	disk(fan, "Flue crown", frame * F(0, 50, 0), 3.7, 0.9, "shadow")
end
-- Old switchman's hut and freight scale on the west apron.
local hut = group("Yard office", root)
local b = site(-167, 27, 9)
part(hut, "Timber shell", b * F(0, 7, 0), 34, 16, 19, "ochre", true)
for _, s in { -1, 1 } do
	part(hut, "Roof", b * F(0, 16, 5 * s) * A(s * 0.27, 0, 0), 37, 1, 11.8, "iron", true)
	part(hut, "Window", b * F(s * 10, 8, 9.6), 7, 6, 0.4, "shadow")
end
part(hut, "Entry", b * F(0, 5, 9.7), 5, 10, 0.5, "rust")
local scale = site(-87, -41, -15)
part(hut, "Scale canopy", scale * F(0, 11, 0), 24, 1, 17, "shell", true)
for _, x in { -11, 11 } do
	for _, z in { -7, 7 } do
		part(hut, "Post", scale * F(x, 5, z), 1, 12, 1, "iron", true)
	end
end
-- Open-ended west maintenance lead and two short strings on the apron.
siding({ surface(-215, -115), surface(-215, -33), surface(-208, 6), surface(-194, 30), surface(-166, 55.5) })
car(south, "Stores", ontrack(-107, 144, 90), "flat", "ochre")
siding({ surface(-165, 144), surface(-31, 144), surface(85, 146) })
-- Freight left on the west storage leads, repair stock and line-side salvage.
local stores = group("Freight stores", root)
car(stores, "West reserve", ontrack(-208, 58.5, 90), "box", "rust")
car(stores, "West work train", ontrack(-244, 106, 90), "flat", "ochre")
for _, loc in
	{
		{ -263, -76, 5 },
		{ -216, 79, 90 },
		{ -253, 132, 82 },
		{ -121, 175, 88 },
		{ -45, 178, 92 },
		{ 209, 113, 12 },
		{ 243, -98, 86 },
		{ 104, 38, 91 },
		{ 279, 123, -13 },
		{ -118, -73, 35 },
		{ -301, 147, 87 },
	}
do
	local at = site(unpack(loc))
	for row = 0, 2 do
		local q = at * F(row * 5 - 5, 0, 0)
		local h = if row == 1 then 7 else 4
		part(stores, "Pallet", q * F(0, 0.25, 0), 5, 1.2, 7, "rust", true)
		part(
			stores,
			"Crated spares",
			q * F(0, 0.85 + h / 2, 0),
			4.7,
			h,
			6.5,
			if row == 1 then "pine" else "stone",
			true
		)
		for _, z in { -2, 2 } do
			part(stores, "Band", q * F(0, 0.85 + h / 2, z), 4.83, h + 0.1, 0.36, "iron")
		end
	end
	for j = 0, 3 do
		disk(stores, "Drum", at * F(-7 + 3.2 * j, 1.9, 6), 3, 4, if j == 1 then "ochre" else "rust", true)
	end
end
for _, side in { -1, 1 } do
	for j = 1, 8 do
		local x = side * (j * 75 + 54)
		local pole = site(x, mainline(x) + 26, 0)
		part(stores, "Telegraph pole", pole * F(0, 12, 0), 1, 28, 1, "rust", true)
		for _, y in { 21, 24 } do
			part(stores, "Crossarm", pole * F(0, y, 0), 1, 0.7, 11, "iron")
		end
	end
end
local count = #root:GetDescendants()
print("Yard", count)
fs.writeFile(require("@lune/process").args[1] or "yard/Boneyard.rbxm", rb.serializeModel({ root }))
