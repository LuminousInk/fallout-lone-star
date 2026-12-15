-- Offline greybox builder. Roblox and the review renderer read the very same solids.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local noise = require("../strawn-world/WastelandNoise")
local V, F, A = rb.Vector3.new, rb.CFrame.new, rb.CFrame.Angles
local rad, pi = math.rad, math.pi
local function land(x, z)
	local a, b = math.floor(x / 16) * 16, math.floor(z / 16) * 16
	local function y(i, j)
		return noise.SampleColumn(i, j, 2294, {}, {}, {}, {}).height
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
local function track(a, b, bed)
	local length = (a - b).Magnitude
	local base = rb.CFrame.lookAt((a + b) / 2, b)
	if bed then
		part(rail, "Ballast", base * F(0, -0.62, 0), 10, 1, length + 0.36, "slate", true)
	end
	for _, side in { -1, 1 } do
		part(rail, "Rail", base * F(side * 3.1, 0, 0), 0.44, 0.36, length + 0.64, "shadow")
	end
end
local function surface(x, z)
	return V(x, land(x, z) + 0.56, z)
end
local function oval(rx, rz, a)
	local t = rad(a)
	local north = math.max(0, -math.cos(t))
	return surface(rx * math.sin(t), rz * math.cos(t) - (268 - rz - (337 - rx) * 0.50) * north ^ 2)
end
for _, pair in { { 337, 254 }, { 313, 233 }, { 284, 207 } } do
	local rx, rz = unpack(pair)
	for a = -180, 174, 6 do
		track(oval(rx, rz, a), oval(rx, rz, a + 6), true)
	end
end
local function siding(points)
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local n = math.ceil((b - a).Magnitude / 34)
		for k = 1, n do
			track(a:Lerp(b, (k - 1) / n), a:Lerp(b, k / n), true)
		end
	end
end
local turn = group("Turntable", root)
local datum = land(0, 0) + 0.74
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
track(deck * V(0, 0.53, 65), deck * V(0, 0.53, -65))
for _, side in { -1, 1 } do
	part(turn, "Bridge curb", deck * F(side * 6.7, 0.5, 0), 0.56, 0.58, 130, "ochre")
end
local fan = group("Roundhouse", root)
local function car(parent, name, base, kind, col)
	local m = group(name, parent)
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
	if tank then
		tube(m, "Tank", base * F(0, 8.55, 0), 10.7, 36, col, true)
		for _, z in { -13, 13 } do
			tube(m, "Band", base * F(0, 8.55, z), 11.1, 1, "iron")
		end
		disk(m, "Hatch", base * F(0, 14.15, 0), 3.8, 1.1, "slate")
	elseif flat then
		part(m, "Flat deck", base * F(0, 3.68, 0), 12, 0.56, 36, col, true)
	else
		part(m, "Box", base * F(0, 9.12, 0), 11.7, 11.5, 38, col, true)
		part(m, "Rain cap", base * F(0, 15, 0), 12.2, 0.75, 39, "slate", true)
		for _, side in { -1, 1 } do
			part(m, "Sliding door", base * F(5.94 * side, 9, 0), 0.3, 10.6, 11, "iron")
		end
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
	part(bay, "Rear wall", at(222, 17), 39.25, 34, 2, "clay", true)
	for k, s in { { 113, 143, 33 }, { 143, 179, 41 }, { 179, 223, 35 } } do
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
		part(bay, "Clerestory", at(r, 37.6), r * 0.176, 6.7, 1.5, "iron", true)
		part(bay, "Glass", at(r - 0.83, 37.7), r * 0.152, 3.6, 0.27, "shell")
	end
	part(bay, "Header", at(113, 29.8), 20.1, 3.8, 2.3, "clay", true)
	for _, s in { -1, 1 } do
		part(bay, "Haunch", at(113, 26.55) * F(7.3 * s, 0, 0) * A(0, 0, -s * 0.73), 6, 2.4, 2.1, "rust", true)
	end
	part(bay, "Keystone", at(111.65, 29.7), 3.7, 3, 0.65, if i == 5 then "ochre" else "bone")
	if i == 2 or i == 7 then
		car(bay, "Boxcar", ray(deg, 144), "box", if i == 2 then "clay" else "pine")
		car(bay, "Flatbed", ray(deg, 191), "flat", "ochre")
	end
end
for i = 0, 9 do
	local d = -35 + i * 10
	for _, r in { 114, 144, 179, 220 } do
		part(fan, "Truss pier", F(0, foundation + 15.4, 0) * polar(d, r), 2.4, 34, 3, "clay", true)
	end
	if i == 0 or i == 9 then
		local side = if i == 0 then -1 else 1
		local g = F(0, foundation + 16, 0) * polar(d, 168)
		part(fan, "End wall", g, 2, 34, 110, "clay", true)
		for j = -3, 3 do
			part(fan, "High window", g * F(side * 1.07, 5, 14 * j), 0.4, 12, 8, "iron")
		end
	end
end
-- No. 6 projects out of the center door onto the aligned bridge.
local loco = group("Locomotive_No_6", root)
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
-- Two service towers and one steel-leg water tank, west of the fan.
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
tower(-91, 86, 32, 34, "Coal hopper")
tower(-153, -55, 43, 18, "Feed water")
tower(-239, 34, 25, 26, "West tank")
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
for i = -4, 4 do
	if i ~= -2 and i ~= 3 then
		local a = if i == 2 then 0.23 else -0.055
		part(garage, "Buckled roof", gar * F(i * 8.25, 23, 0) * A(a, 0, 0), 8.3, 0.9, 55, "slate", true)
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
	for k = 0, 2 do
		local x = 138 + k * 43 + i * 2
		car(freight, "Oil_" .. i .. "_" .. k, ontrack(x, z, 90), "tank", if k == 2 then "shell" else "bone")
	end
end
local south = group("South freight apron", root)
for i = 0, 3 do
	local z = 74 + 24 * i
	siding({ surface(25 + i * 5, 61 - i * 3), surface(86, z), surface(165, z), surface(237 - i * 18, z - 10) })
	for j = 0, if i >= 2 then 1 else 2 do
		local x = 95 + j * 42
		local kind = if i == 0 or i == 2 then "tank" elseif i == 3 then "flat" else "box"
		car(south, "Freight_" .. i .. "_" .. j, ontrack(x, z, 90), kind, if i % 2 == 0 then "bone" else "rust")
	end
end
siding({ surface(-273, 58), surface(-185, 59), surface(-110, 45), surface(-63, 20) })
siding({ surface(-272, 106), surface(-201, 113), surface(-145, 90), surface(-108, 54), surface(-76, 41) })
local function consist(rx, rz, angles, col, kind)
	for _, a in angles do
		local p = oval(rx, rz, a)
		local tangent = oval(rx, rz, a + 1) - oval(rx, rz, a - 1)
		car(south, "Stored " .. kind, rb.CFrame.lookAt(p, tangent + p), kind, col)
	end
end
consist(337, 254, { -68, -59, -50, -42, -34, -26, -18, -10, 10, 18, 26, 34, 42 }, "shell", "box")
consist(313, 233, { -64, -55, -46, -37, -28, -19, -10, 10, 19, 28, 37, 46 }, "iron", "box")
consist(284, 207, { -58, -48, -38, -28, -18, -9, 10, 20, 30 }, "clay", "flat")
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
	disk(fan, "Flue", frame * F(0, 38, 0), 2.7, 12, "iron")
	disk(fan, "Flue crown", frame * F(0, 44, 0), 3.7, 0.9, "shadow")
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
siding({ surface(-215, -115), surface(-215, -33), surface(-202, 6), surface(-180, 52) })
for _, x in { -116, -64 } do
	car(south, "Stores", ontrack(x, 144, 90), "flat", "ochre")
end
siding({ surface(-218, 133), surface(-165, 144), surface(-31, 144), surface(85, 145) })
local count = #root:GetDescendants()
print("Yard", count)
fs.writeFile("yard/Boneyard.rbxm", rb.serializeModel({ root }))
