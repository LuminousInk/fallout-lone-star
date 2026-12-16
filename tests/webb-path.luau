-- Inspect the assembled flight line, including DistrictKit and stock bounds.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local env = table.clone(rb)
local function load(name)
	return luau.load(fs.readFile(name .. ".luau"), { environment = env })()
end
local slots = require("../fresh/Slots")(load("src/shared/WorldBibleCatalog"))
local site = slots[4]
local cfg = require("../fresh/Plan")(slots)
local noise = require("../strawn-world/WastelandNoise")
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local V, F = rb.Vector3.new, rb.CFrame.new
local function ground(x, z)
	return V(x, noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height, z),
		V(0, 1, 0),
		rb.Enum.Material.Ground
end
local walls = {}
local function put(_, key, x, z, yaw, scale, mode)
	local item = { name = key, size = bank[key]:GetAttribute("Span") * scale }
	function item:PivotTo(cf)
		self.cf = cf * F(0, self.size.Y / 2, 0)
	end
	item:PivotTo(F((ground(x, z))) * rb.CFrame.Angles(0, math.rad(yaw), 0))
	if mode == "solid" or mode == "building" then
		table.insert(walls, item)
	end
	return item
end
local g = { required = ground, put = put }
local entries = require("../fresh/DistrictPlan")(load("fresh/WebbBlocks"), site, cfg.roads)
local notify
rb.implementMethod("Model", "GetAttributeChangedSignal", function(_, key)
	assert(key == "FieldStep", "unexpected district event")
	return {
		Connect = function(_, handler)
			notify = handler
			return {
				Disconnect = function()
					notify = nil
				end,
			}
		end,
	}
end)
local model = load("fresh/Webb")(rb.Instance.new("Folder"), g, site)
local kit = load("fresh/DistrictKit")
kit(model, g, site, entries)
load("fresh/FieldSignal")(model, g, site)
local support, tip, margin = 0, 0, math.huge
local layout = {}
local obstacles = {}
for _, p in model:GetDescendants() do
	if not p:IsA("BasePart") then
		continue
	end
	if p.CanCollide then
		table.insert(walls, { name = p.Name, cf = p.CFrame, size = p.Size })
	end
	if p.Name == "Buckled pressure hull" or (p.Name == "Tail cone" and p.CFrame.X < site.x - 1050) then
		local c = p.CFrame.Position
		local depth = ground(c.X, c.Z).Y - (c.Y - p.Size.Y / 2)
		assert(depth > 0 and depth < 4, p.Name .. " unseated")
		support += 1
	end
	if p.Name == "Wingtip" then
		tip += 1
	end
end
local function extent(cf, s, v)
	local d = cf:VectorToObjectSpace(v)
	return (math.abs(d.X) * s.X + math.abs(d.Y) * s.Y + math.abs(d.Z) * s.Z) / 2
end
for _, w in walls do
	local cf, size = w.cf, w.size
	local x, z = cf.X - site.x, cf.Z - site.z
	local sx, sz = extent(cf, size, V(1, 0, 0)), extent(cf, size, V(0, 0, 1))
	if x + sx < -1375 or x - sx > 40 or z + sz < -335 or z - sz > 80 then
		continue
	end
	if x < -600 and (w.name == "Wingtip" or w.name == "Outer spar") then
		margin = math.min(margin, math.abs(z + 130) - sz - 32)
	end
	assert(z + sz <= -162 or z - sz >= -98, w.name .. " intrudes onto runway")
	local corners = {}
	for _, pair in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
		local v = cf * V(pair[1] * size.X / 2, 0, pair[2] * size.Z / 2)
		table.insert(corners, { v.X - site.x, v.Z - site.z })
	end
	table.insert(layout, { w.name, corners })
	table.insert(obstacles, w)
end
print("Wreck supports", support, "tips", tip, "minimum wing margin", margin)
local route = { { 0, 0 }, { -43, -37 }, { -75, -37 }, { -75, -130 }, { -865, -130 }, { -865, -196 } }
local blocked = {}
for i = 2, #route do
	local a, b = route[i - 1], route[i]
	local step = V(b[1] - a[1], 0, b[2] - a[2])
	local lateral = V(step.Unit.Z, 0, -step.Unit.X)
	local start = V(site.x + a[1], 0, site.z + a[2])
	local near = {}
	for _, w in obstacles do
		local v = w.cf.Position - start
		if math.abs(lateral:Dot(v)) < w.size.Magnitude / 2 + 4 then
			table.insert(near, w)
		end
	end
	for j = 0, step.Magnitude do
		local at = start + step.Unit * j
		local y = ground(at.X, at.Z).Y
		for _, w in near do
			if (w.cf.Position - at).Magnitude > w.size.Magnitude / 2 + math.abs(y) + 12 then
				continue
			end
			for k = -2, 2 do
				local q = w.cf:PointToObjectSpace(at + lateral * k + V(0, y + 3.5, 0))
				if
					math.abs(q.X) < w.size.X / 2
					and math.abs(q.Z) < w.size.Z / 2
					and math.abs(q.Y) < w.size.Y / 2 + 2.5
					and not blocked[w.name]
				then
					print("blocked", w.name, at.X - site.x, at.Z - site.z)
					blocked[w.name] = true
				end
			end
		end
	end
end
fs.writeFile(
	"build/webb-route.json",
	require("@lune/serde").encode("json", { walls = layout, route = route, margin = margin })
)
assert(support == 3 and tip == 3 and margin > 6, "wreck geometry")
assert(next(blocked) == nil, "Ground Crew blocked")

-- The Bell Ranch road crosses the airfield diagonally south of the tower.
local along = V(197, 0, 370).Unit
local across = V(-along.Z, 0, along.X)
local gap = math.huge
for _, w in walls do
	local localAt = w.cf.Position - V(site.x, 0, site.z)
	local station = localAt:Dot(along)
	if station > 0 and station < 400 then
		local edge = math.abs(localAt:Dot(across)) - extent(w.cf, w.size, across)
		if edge < 15 then
			print("Road overlap", w.name, edge)
		end
		gap = math.min(gap, edge)
	end
end
print("Closest solid to road centerline", gap)
assert(gap >= 15, "blocked Bell Ranch access")

local floors = { ["Rescue pad"] = true, ["Rescue ramp"] = true, ["Aid pad"] = true, ["Triage threshold"] = true }
local function clearance(x, z, y, height)
	local p = V(site.x + x, y, site.z + z)
	for _, w in walls do
		if floors[w.name] or (w.cf.Position - p).Magnitude > w.size.Magnitude / 2 + height then
			continue
		end
		local q = w.cf:PointToObjectSpace(p)
		if math.abs(q.X) < w.size.X / 2 and math.abs(q.Z) < w.size.Z / 2 then
			assert(math.abs(q.Y) >= w.size.Y / 2 + height / 2, w.name .. " blocks rescue access at " .. x .. ", " .. z)
		end
	end
end
local pad = model["Rescue pad"]
local aid = model["Aid pad"]
local floor = pad.CFrame.Y + pad.Size.Y / 2
local clinic = aid.CFrame.Y + aid.Size.Y / 2
local ramps, cots = 0, 0
for _, part in model:GetChildren() do
	if part.Name == "Flight cot" then
		cots += 1
	end
	if part.Name == "Rescue ramp" then
		ramps += 1
		assert(part:HasTag("CountyDeck"), "truck cannot drive onto deck")
		local surface = part.CFrame * F(0, part.Size.Y / 2, 0)
		local side = if surface.Z < pad.CFrame.Z then -1 else 1
		local seam = surface * V(0, 0, -side * (part.Size.Z - 0.08) / 2)
		assert(math.abs(seam.Y - floor) < 0.02 and math.abs(seam.Z - pad.CFrame.Z - side * 18.5) < 0.02, "open seam")
		local toe = surface * V(0, 0, side * (part.Size.Z - 0.08) / 2)
		for dx = -10, 10, 5 do
			assert(toe.Y < ground(toe.X + dx, toe.Z).Y, "exposed lip")
		end
	end
end
assert(cots == 2 and ramps == 2 and pad:HasTag("CountyDeck"), "triage incomplete")
for z = 10, 156 do
	for x = 130, 142, 2 do
		local terrain = ground(site.x + x, site.z + z).Y
		clearance(x, z, math.max(terrain, if math.abs(z - 80) <= 19 then floor else terrain) + 5.25, 10.5)
	end
end
local bridge = model["Triage threshold"]
local surface = bridge.CFrame * F(0, bridge.Size.Y / 2, 0)
assert(math.abs(surface.RightVector.Y / surface.RightVector.X) < 0.35, "steep triage threshold")
for _, side in { -1, 1 } do
	local seam = surface * V(side * (bridge.Size.X - 0.08) / 2, 0, 0)
	local want = if side == -1 then V(site.x + 150, floor, site.z + 80) else V(site.x + 158, clinic, site.z + 80)
	assert((seam - want).Magnitude < 0.02, "triage threshold detached")
end
for x = 136, 181 do
	for z = 77, 83 do
		clearance(x, z, floor + math.clamp((x - 150) / 8, 0, 1) * (clinic - floor) + 3, 6)
	end
end
print("PASS 312th triage, ramp seams, pickup lane and Bell Ranch shoulder")

-- Leave the flight line at the north taxiway and enter the middle pen.
local threshold = model["Shelter threshold"]
local top = threshold.CFrame * F(0, threshold.Size.Y / 2, 0)
local half = (threshold.Size.Z - 0.08) / 2
local head, foot = top * V(0, 0, -half), top * V(0, 0, half)
local shelter
for _, p in model:GetChildren() do
	if p.Name == "Dispersal pad" and p.CFrame.X == site.x - 419 then
		shelter = p.CFrame.Y + p.Size.Y / 2
	end
end
assert((head - V(site.x - 419, shelter, site.z - 330)).Magnitude < 0.02, "detached relief ramp")
assert(math.abs(head.Y - foot.Y) / (foot.Z - head.Z) < 0.35, "steep relief ramp")
for offset = -5, 5 do
	assert(foot.Y < ground(foot.X + offset, foot.Z).Y, "exposed relief threshold")
end
for z = -353, -130 do
	local mid = -402 - 17 * math.clamp((-z - 216) / 94, 0, 1)
	for offset = -4, 4, 2 do
		local x = mid + offset
		local y = ground(site.x + x, site.z + z).Y
		if z <= -310 then
			y = math.max(y, foot.Y + (shelter - foot.Y) * math.clamp((-z - 310) / 20, 0, 1))
		end
		clearance(x, z, y + 3.2, 6)
	end
end
for x = -424, -419 do
	clearance(x, -350, shelter + 3.2, 6)
end

-- Follow the actual pitched apron through Hangar 3 and walk across to
-- the mechanic. A terrain-only probe would pass under the floor here.
local hangar = model["Alert floor"]
local hangarY = hangar.CFrame.Y + hangar.Size.Y / 2
for z = -62, 37 do
	local y = ground(site.x - 82, site.z + z).Y
	for _, w in walls do
		if (w.name == "Apron" or w.name == "Alert floor") and w.cf.X == site.x - 82 then
			local up = w.cf.UpVector
			local deck = w.cf.Position + up * w.size.Y / 2
			if math.abs(site.z + z - deck.Z) <= w.size.Z / 2 then
				y = math.max(y, deck.Y - (site.z + z - deck.Z) * up.Z / up.Y)
			end
		end
	end
	for x = -89, -75, 2 do
		clearance(x, z, y + 5.4, 10.5)
	end
end
for x = -82, -48 do
	for z = 35, 39 do
		clearance(x, z, hangarY + 3.2, 6)
	end
end

-- Talk attaches to the original UpperTorso, which faces +Z in this kit.
-- These spots are on the aisle side of the attendant, within Talk's 7 studs.
local torso = bank.Scrapper.UpperTorso.CFrame
local crew = 0
for _, w in walls do
	if w.name ~= "Scrapper" then
		continue
	end
	local x, z, y = -424, -350, shelter
	if w.cf.X > site.x then
		x, z, y = 181, 80, clinic
	elseif w.cf.Z > site.z then
		x, z, y = -48, 37, hangarY
	end
	clearance(x, z, y + 3.2, 6)
	local scale = w.size.Y / bank.Scrapper:GetAttribute("Span").Y
	local target = w.cf * (torso.Position * scale - V(0, w.size.Y / 2, 0))
	local toward = V(site.x + x, y + 3, site.z + z) - target
	assert(toward.Magnitude <= 7, "out of talk range")
	assert(w.cf:VectorToWorldSpace(torso.LookVector):Dot(toward.Unit) > 0.7, "crew faces away from aisle")
	crew += 1
end
assert(crew == 3, "missing Webb duty crew")
print("PASS Highway 180 shelter access, ramp and three duty crew approaches")

local function face(panel, side)
	for _, gui in panel:GetChildren() do
		if gui:IsA("SurfaceGui") and gui.Face == side then
			return gui.TextLabel
		end
	end
	error("missing " .. panel.Name .. " face")
end
local banner, fork = model["Shelter colors"], model["Relief turn"]
local orders, turn = face(banner, rb.Enum.NormalId.Front), face(fork, rb.Enum.NormalId.Front)
assert(orders.Text:find("FLIGHT LOG"), "shelter lacks log clue")
local recorder = model["W19 recorder"]
local function checkTray(x, z)
	local at = recorder.CFrame
	assert(math.abs(at.X - site.x - x) < 0.01 and math.abs(at.Z - site.z - z - 1.25) < 0.01, "wrong transfer station")
	assert(math.abs(at.Y - ground(at.X, site.z + z).Y - 3.89) < 0.01, "recorder off tray")
	assert((model["Recorder sleeve"].CFrame.Position - (at * V(-0.82, 0, 0))).Magnitude < 0.01, "loose sleeve")
end
checkTray(-856, -207)
for stage = 1, 3 do
	model:SetAttribute("FieldStep", stage)
	notify()
	local destination = if stage == 2 then "W 19 WEST" else "H3 EAST"
	assert(orders.Text:find(destination) and turn.Text:find(destination), "conflicting shelter directions")
	if stage == 2 then
		for _, p in model:GetChildren() do
			if p.Name == "Ground crew" and p.CFrame.X - site.x > -100 then
				assert(p.SurfaceGui.TextLabel.Text:find("WEST"), "missing recovery direction")
			end
		end
	end
	if stage < 3 then
		checkTray(-856, -207)
	end
end
checkTray(-43, -48)
assert(not notify, "transfer listener left active")
assert(model["Charter ledger"].SurfaceGui.TextLabel.Text:find("RECORDER AT H3"), "clinic board stale")
print("PASS W 19 transfer and clinic notification")

-- Trace sign sightlines, including the foam bay and the flight-line wind mast.
local function eye(x, z)
	return ground(site.x + x, site.z + z) + V(0, 5, 0)
end
local function ray(source, target, skip)
	local delta = target - source
	for _, w in walls do
		if w.cf == skip then
			continue
		end
		local o = w.cf:PointToObjectSpace(source)
		local d = w.cf:VectorToObjectSpace(delta)
		local lo, hi = 0, 1
		for _, ax in { "X", "Y", "Z" } do
			local r = w.size[ax] / 2
			if math.abs(d[ax]) < 1e-5 then
				if math.abs(o[ax]) > r then
					hi = -1
					break
				end
			else
				local a, b = (-r - o[ax]) / d[ax], (r - o[ax]) / d[ax]
				lo = math.max(lo, math.min(a, b))
				hi = math.min(hi, math.max(a, b))
			end
		end
		if hi >= lo then
			return false, w.name
		end
	end
	for sample = 0, 1, 0.025 do
		local p = source + delta * sample
		if ground(p.X, p.Z).Y >= p.Y then
			return false, "Terrain"
		end
	end
	return true, "clear"
end
local function checkRead(x, z, panel, side, deck)
	local src = if deck then V(site.x + x, deck + 5, site.z + z) else eye(x, z)
	local pose = panel.CFrame
	local gui = face(panel, side or panel.SurfaceGui.Face).Parent
	local normal = if gui.Face == rb.Enum.NormalId.Back then -pose.LookVector else pose.LookVector
	assert(normal:Dot((src - pose.Position).Unit) >= 0.38, panel.Name .. " edge-on")
	assert((src - pose.Position).Magnitude <= gui.MaxDistance, panel.Name .. " too far")
	local visible, why = ray(src, pose.Position, pose)
	assert(visible, panel.Name .. " hidden at " .. x .. ", " .. z .. " by " .. why)
end
-- Ground Crew uses a 12-stud, line-of-sight prompt on each cargo crate.
for _, stop in { { -43, -43 }, { -865, -202 } } do
	local x, z = stop[1], stop[2]
	local found = false
	for _, w in walls do
		if w.name == "Crate" and w.cf.X == site.x + x and w.cf.Z == site.z + z then
			local src = eye(x, z + 6)
			assert((src - V(0, 2, 0) - w.cf.Position).Magnitude <= 12, "out of Ground Crew range")
			assert(ray(src, w.cf.Position, w.cf))
			found = true
		end
	end
	assert(found, "missing Ground Crew crate")
end
assert(face(banner, rb.Enum.NormalId.Back).Text:find("180"), "shelter name missing")
assert(face(fork, rb.Enum.NormalId.Back).Text:find("180"), "taxiway unmarked")
checkRead(-256, -130, fork, rb.Enum.NormalId.Back)
checkRead(-402, -216, banner, rb.Enum.NormalId.Back)
checkRead(-419, -355, model["Evacuee roll"], rb.Enum.NormalId.Back, shelter)
checkRead(-424, -350, banner, rb.Enum.NormalId.Front, shelter)
checkRead(-416, -290, fork, rb.Enum.NormalId.Front)
print("PASS Highway 180 direction boards, relief roll and flight line return")
-- Both inbound roads must identify Webb before the crew reaches the fork.
assert(model["Return lane"].SurfaceGui.TextLabel.Text:find("312"), "south approach lacks callsign")
for _, point in { { 157, 296 }, { 112, 210 }, { 75, 140 } } do
	checkRead(point[1], point[2], model["Return lane"])
end
for _, point in { { 168, -200 }, { 84, -100 } } do
	checkRead(point[1], point[2], model["Tower callsign"])
end
for _, panel in model:GetChildren() do
	if panel.Name == "Ground crew" then
		if panel.CFrame.X - site.x < -600 then
			checkRead(-865, -196, panel)
			assert(panel.SurfaceGui.TextLabel.Text:find("EAST"), "missing return direction")
		else
			checkRead(0, 0, panel)
			checkRead(-35, -31, panel)
		end
	end
end
for _, x in { -310, -230, -178 } do
	checkRead(x, -130, model["H3 turnoff"])
end
print("PASS north and south identification, log access and eastbound H3 turn")

local incoming = V(504, 0, -600).Unit
for distance = 0, 400, 4 do
	for side = -8, 8, 4 do
		local at = incoming * distance + V(-incoming.Z, 0, incoming.X) * side
		clearance(at.X, at.Z, ground(site.x + at.X, site.z + at.Z).Y + 5.25, 10.5)
	end
end
print("PASS inbound San Saba convoy clearance")
