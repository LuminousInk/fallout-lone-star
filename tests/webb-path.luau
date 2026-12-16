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
-- Use Ground.put for the job crates and the water stop, including the
-- original mesh offsets, scaled geometry, foundations and local slope.
local place = require("./helpers/job-ground")(bank, ground).put
local walls, dressing = {}, {}
local waterStop = {}
local function put(parent, key, x, z, yaw, scale, mode)
	if parent.Name == "H3 detail" then
		return place(parent, key, x, z, yaw, scale, mode)
	end
	if z > site.z + 300 and (key == "HeaderTank" or key == "Cargo") then
		local item, cf, size = place(parent, key, x, z, yaw, scale, mode)
		waterStop[key] = { cf = cf, size = size, item = item }
		return item
	end
	if key == "Crate" then
		return place(parent, key, x, z, yaw, scale, mode)
	end
	local item = { name = key, size = bank[key]:GetAttribute("Span") * scale }
	function item:PivotTo(cf)
		self.cf = cf * F(0, self.size.Y / 2, 0)
	end
	item:PivotTo(F((ground(x, z))) * rb.CFrame.Angles(0, math.rad(yaw), 0))
	if mode == "solid" or mode == "building" then
		table.insert(walls, item)
	else
		table.insert(dressing, item)
	end
	return item
end
local g = { required = ground, put = put }
local entries = require("../fresh/DistrictPlan")(load("fresh/WebbBlocks"), site, cfg.roads)
local notify
local branch = {}
rb.implementMethod("Model", "GetAttributeChangedSignal", function(_, key)
	if key == "WebbPlan" or key == "WebbWaiting" then
		return {
			Connect = function(_, fn)
				branch[key] = fn
			end,
		}
	end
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
local supplied = fs.isFile("kit/WebbStock.rbxm") and not table.find(require("@lune/process").args,"--fallback")
if supplied then
	local storage = rb.Instance.new("Folder")
	rb.deserializeModel(fs.readFile("kit/WebbStock.rbxm"))[1].Parent = storage
	env.game = {GetService=function() return storage end}
end
local model = load("fresh/Webb")(rb.Instance.new("Folder"), g, site)
local kit = load("fresh/DistrictKit")
kit(model, g, site, entries)
load("fresh/FieldSignal")(model, g, site)
local support, tip, margin = 0, 0, math.huge
local layout = {}
local obstacles = {}
local sightBlocks = table.clone(walls)
for _, p in model:GetDescendants() do
	if not p:IsA("BasePart") then
		continue
	end
	local bounds = { name = p.Name, cf = p.CFrame, size = p.Size, part = p }
	if p.CanCollide then
		table.insert(walls, bounds)
	end
	if p.CanQuery then
		table.insert(sightBlocks, bounds)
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
	if x < -600 and (w.name == "Wingtip" or w.name == "Outer spar" or w.part and w.part.Parent:GetAttribute("PackId") == "8634056928") then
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
local route = { { 0, 0 }, { -43, -35 }, { -82, -35 }, { -82, -130 }, { -865, -130 }, { -865, -196 } }
local blocked = {}
for i = 2, #route do
	local a, b = route[i - 1], route[i]
	local step = V(b[1] - a[1], 0, b[2] - a[2])
	local lateral = V(step.Unit.Z, 0, -step.Unit.X)
	local start = V(site.x + a[1], 0, site.z + a[2])
	local radius = if i <= 3 then 4 else 2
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
		if i <= 3 then
			local surface = noise.SampleColumn(at.X, at.Z, cfg.seed, cfg.craters, cfg.roads, {}, cfg.biomes)
			assert(surface.roadMask == 1 or surface.dirtRoadMask == 1, "gap in flight log approach")
		end
		for _, w in near do
			if (w.cf.Position - at).Magnitude > w.size.Magnitude / 2 + math.abs(y) + 12 then
				continue
			end
			for k = -radius, radius do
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
if not table.find(require("@lune/process").args, "--no-export") then
	fs.writeFile(
		"build/webb-route.json",
		require("@lune/serde").encode("json", { walls = layout, route = route, margin = margin })
	)
end
if supplied then
	for _,plane in {model.W19,model.W08} do
		local seats=0
		for _,p in plane:GetChildren() do
			if p.Name:find("wheel") then
				local cf=p.CFrame
				local gap = cf.Y - extent(cf,p.Size,V(0,1,0)) - ground(cf.X,cf.Z).Y
				assert(gap < 0 and gap > -1, "wheel gap "..gap)
				seats+=1
			end
		end
		assert(seats==2,"missing contact points")
	end
	local count=0
	for _,shell in model:GetChildren() do
		if shell:GetAttribute("PackId")=="129964071449311" then count+=1 end
	end
	assert(count==3 and #model.W19:GetChildren()==30 and #model.W08:GetChildren()==28,"supplied vehicles")
	assert(margin > 6 and margin < math.huge,"aircraft clearance")
else
	assert(support == 3 and tip == 3 and margin > 6, "wreck geometry")
end
assert(next(blocked) == nil, "Ground Crew blocked")

-- Include both shoulders through the turn, even for parts whose centers
-- lie beyond the end of a segment. The pickup needs 13 studs on each side.
local gap, links = math.huge, 0
for _, r in cfg.roads do
	if (r.ax == site.x and r.az == site.z and r.bz > site.z) or (r.ax == site.x + 197 and r.az == site.z + 370) then
		links += 1
		local span = V(r.bx - r.ax, 0, r.bz - r.az)
		local along = span.Unit
		local across = V(-along.Z, 0, along.X)
		for _, w in walls do
			local offset = w.cf.Position - V(r.ax, 0, r.az)
			local station, reach = offset:Dot(along), extent(w.cf, w.size, along)
			if station + reach >= 0 and station - reach <= span.Magnitude then
				local edge = math.abs(offset:Dot(across)) - extent(w.cf, w.size, across)
				assert(edge >= 15, w.name .. " blocks Bell Ranch shoulder")
				gap = math.min(gap, edge)
			end
		end
	end
end
assert(links == 2, "missing Webb exit or continuation")
print("Closest solid to road centerline", gap)
local footing = model.Footing
assert(
	(footing.CFrame * V(0, footing.Size.Y / 2, 0) - waterStop.HeaderTank.cf.Position).Magnitude < 0.01,
	"tank detached"
)
for _, base in { { cf = footing.CFrame * F(0, -footing.Size.Y / 2, 0), size = footing.Size }, waterStop.Cargo } do
	for _, i in { -1, 1 } do
		for _, j in { -1, 1 } do
			local p = base.cf * V(i * base.size.X / 2, 0, j * base.size.Z / 2)
			assert(p.Y <= ground(p.X, p.Z).Y, "water stop corner floats")
		end
	end
end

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

-- Keep even thin, noncolliding stock off the 22-stud taxiway between
-- the runway edge and the apron. A wheel-path sample can miss a sign.
for _, w in dressing do
	local x, z = w.cf.X - site.x, w.cf.Z - site.z
	local dz = extent(w.cf, w.size, V(0, 0, 1))
	if z + dz > -98 and z - dz < -62 then
		assert(math.abs(x + 82) >= 11 + extent(w.cf, w.size, V(1, 0, 0)), w.name .. " in H3 taxiway")
	end
end
-- Follow the actual pitched apron through Hangar 3 and walk across to
-- the mechanic. A terrain-only probe would pass under the floor here.
local hangar = model["Alert floor"]
local hangarY = hangar.CFrame.Y + hangar.Size.Y / 2
for z = -98, 37 do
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
-- The drive drill parks facing south in H3. On a siege recall, leave
-- the runway at the same taxi line and round the tail to reach Drive.
local truck = F(site.x - 82, hangarY, site.z + 59) * rb.CFrame.Angles(0, math.pi, 0)
local span = bank.Pickup:GetAttribute("Span") * 0.88
local driver = truck * (bank.Pickup:GetAttribute("VehicleSeat") * 0.88)
assert(span.Z / 2 < 59 - 39 and span.X / 2 < 6, "parked pickup closes the aisle")
for z = 37, 61 do
	for x = -76, -72 do
		clearance(x, z, hangarY + 3.2, 6)
	end
end
assert((driver - V(site.x - 74, hangarY + 3, site.z + 61)).Magnitude <= 7, "out of Drive range")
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
-- Exercise the shared job against the same crate placements used for the
-- clearance sweep. Lune supplies no live property signals or players.
local routeJob = require("../cab/Route").job
local observers, keys, labels = {}, {}, {}
local zone = {}
function zone:GetDescendants()
	return model:GetDescendants()
end
function zone:SetAttribute(key, value)
	model:SetAttribute(key, value)
	if key ~= "FieldStep" then
		if branch[key] then
			branch[key]()
		end
		return
	end
	if notify then
		notify()
	end
	for _, refresh in observers do
		refresh()
	end
end
function zone:GetAttributeChangedSignal(key)
	assert(key == "FieldStep", "unexpected job signal")
	return {
		Connect = function(_, fn)
			table.insert(observers, fn)
			return {}
		end,
	}
end
local jobsEnv = table.clone(rb)
jobsEnv.Instance = {
	new = function(class)
		local ui = { Destroying = { Once = function() end } }
		if class == "BillboardGui" then
			table.insert(labels, ui)
		end
		return ui
	end,
}
local install = luau.load(fs.readFile("fresh/FieldJobs.luau"), { environment = jobsEnv })()
local survey = rb.Instance.new("StringValue")
local payout, grants = 0, 0
install(zone, site, function(crate, job, action, trigger, range)
	assert(job == "Ground Crew" and range == 12, "prompt mismatch")
	local key = {
		Parent = crate:FindFirstChildWhichIsA("BasePart"),
		MaxActivationDistance = range,
		position = crate:GetPivot().Position,
		action = action,
		trigger = trigger,
	}
	table.insert(keys, key)
	return key
end, function(amount)
	payout += amount
	grants += 1
end, survey)
assert(
	#keys == 2 and #labels == 2 and keys[1].action:find("flight log") and keys[2].action:find("recorder"),
	"missing job"
)
local h3, wreck
for _, panel in model:GetChildren() do
	if panel.Name == "Ground crew" then
		if panel.CFrame.X < site.x - 600 then
			wreck = face(panel, rb.Enum.NormalId.Back)
		else
			h3 = face(panel, rb.Enum.NormalId.Back)
		end
	end
end
local taxi = face(model["H3 turnoff"], rb.Enum.NormalId.Front)
local dispatch = face(model["H3 dispatch"], rb.Enum.NormalId.Front)
local clinicStatus = model["Charter ledger"].SurfaceGui.TextLabel
local function visit(player, step)
	local destination = if step == 2 then "W 19 WEST" else "H3 EAST"
	assert(orders.Text:find(destination) and turn.Text:find(destination), "conflicting shelter directions")
	local cue = ({ "<<  FLIGHT LOG", "W 19 WEST", "<<  W 19 TAPE" })[step]
	assert(dispatch.Text:find(cue), "wrong turn at the H3 apron")
	local taxiDirection = model["East taxiway"].SurfaceGui.TextLabel.Text
	assert(taxiDirection == (if step == 2 then "W 19  >>" else "H3  >>"), "wrong taxiway direction from San Saba")
	for _, panel in model:GetChildren() do
		if panel.Name == "Search marker" then
			local outbound = face(panel, rb.Enum.NormalId.Front).Text
			local inbound = face(panel, rb.Enum.NormalId.Back).Text
			if step == 2 then
				local atWreck = panel.CFrame.X < site.x - 800
				assert(outbound:find(if atWreck then "RIGHT" else "WEST"), "bad westbound bearing")
				assert(inbound:find(if atWreck then "LEFT" else "TURN BACK"), "bad eastbound bearing")
			else
				assert(inbound:find("EAST") and not outbound:find("W 19"), "runway still sends players to the wreck")
			end
		end
	end
	assert(model:GetAttribute("FieldStep") == step, "wrong shared step")
	local expected = if step == 3 then rb.Enum.Material.Neon else rb.Enum.Material.Metal
	assert(model["Observation glass"].Material == expected, "tower out of sync with recovery")
	local pin = routeJob(survey, player.position, site)
	assert(pin == (if step < 3 then keys[step].position else nil), "wrong route on arrival")
	for i, key in keys do
		assert(
			key.Enabled == (step == i) and labels[i].Enabled == key.Enabled and key.RequiresLineOfSight == false,
			"prompt out of sync"
		)
	end
	if step == 1 then
		assert(
			wreck.Text:find("LOG") and wreck.Text:find("EAST") and h3.Text:find("FLIGHT LOG"),
			"wreck offers locked recovery"
		)
	elseif step == 2 then
		assert(h3.Text:find("RUNWAY.*WEST") and wreck.Text:find("PICKUP"), "missing runway departure")
		assert(taxi.Text:find("WEST") and clinicStatus.Text:find("WEST"), "stale taxiway or clinic clue")
	else
		assert(
			h3.Text:find("RECOVERED") and wreck.Text:find("SOUTH TO RUNWAY.*TAPE AT H3") and taxi.Text:find("H3"),
			"stale transfer notice"
		)
		assert(clinicStatus.Text:find("RECORDER AT H3") and not notify, "clinic or transfer listener stale")
	end
	if step < 3 then
		checkTray(-856, -207)
	else
		checkTray(-43, -48)
	end
end
-- Trace sign sightlines, including the foam bay and the flight-line wind mast.
local function eye(x, z)
	return ground(site.x + x, site.z + z) + V(0, 5, 0)
end
local function ray(source, target, skip)
	local delta = target - source
	for _, w in sightBlocks do
		if w.part == skip or (w.part and w.part.Parent == skip) then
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
local glass = model["Observation glass"]
for _, approach in { eye(157, 296), eye(252, -300) } do
	local visible, why = ray(approach, glass.CFrame * V(14, 0, 0), glass)
	assert(visible, "Webb watch room hidden by " .. why)
end
-- The raised reservoir should break the skyline from either approach.
local tank = waterStop.HeaderTank
for _, approach in { eye(141, 265), eye(280, 456) } do
	local visible, why = ray(approach, tank.cf * V(0, tank.size.Y * 0.85, 0), tank.item)
	assert(visible, "Webb water stop hidden by " .. why)
end
print("PASS grounded Webb water stop and both Bell Ranch approach sightlines")
local function checkRead(x, z, panel, side, deck)
	local src = if deck then V(site.x + x, deck + 5, site.z + z) else eye(x, z)
	local pose = panel.CFrame
	local gui = face(panel, side or panel.SurfaceGui.Face).Parent
	local normal = if gui.Face == rb.Enum.NormalId.Back then -pose.LookVector else pose.LookVector
	assert(normal:Dot((src - pose.Position).Unit) >= 0.38, panel.Name .. " edge-on")
	assert((src - pose.Position).Magnitude <= gui.MaxDistance, panel.Name .. " too far")
	local visible, why = ray(src, pose.Position, panel)
	assert(visible, panel.Name .. " hidden at " .. x .. ", " .. z .. " by " .. why)
end
-- Approach on foot while each prompt is active. Only the actual prompt
-- parent is exempt from the ray, even if another part shares its pose.
local function approach(step, stop)
	local key = keys[step]
	local src = eye(stop[1], stop[2])
	local player = { position = src - V(0, 2, 0) }
	visit(player, step)
	local parent = key.Parent
	assert(parent.Name == "CargoCrate4x4" and labels[step].Adornee == parent, "wrong Ground Crew attachment")
	assert(
		math.abs(key.position.X - src.X) < 0.1 and math.abs(key.position.Z - src.Z + (if step == 1 then 8 else 6)) < 0.1,
		"wrong crate"
	)
	local target = parent.CFrame.Position
	assert((player.position - target).Magnitude <= key.MaxActivationDistance, "out of Ground Crew range")
	local visible, why = ray(src, target, parent)
	assert(visible, key.action .. " hidden by " .. why)
	return player
end
local logReader = approach(1, route[2])
for _, dx in { -2, 2 } do
	local src = eye(route[2][1] + dx, route[2][2])
	local target = keys[1].Parent
	assert((src - target.CFrame.Position).Magnitude <= keys[1].MaxActivationDistance, "outside log range")
	assert(ray(src, target.CFrame.Position, target), "flight log hidden from crew")
end
keys[1].trigger(logReader, keys[1])
logReader.position = nil
local relief = approach(2, route[#route])
assert(payout == 0, "paid before recovery")
keys[2].trigger(relief, keys[2])
visit(relief, 3)
-- A delayed prompt from the returning crew member cannot pay a second time.
logReader = { position = keys[2].position }
local stale = table.clone(keys[2])
stale.Enabled = true
stale.trigger(logReader, stale)
visit(logReader, 3)
assert(grants == 1 and payout == 8, "reward mismatch")
print("PASS Ground Crew prompt sightlines, late pickup, shared signs, recorder at H3 and one payout on return")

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
	elseif panel.Name == "Search marker" then
		local x = panel.CFrame.X - site.x
		checkRead(x + 96, -130, panel, rb.Enum.NormalId.Front)
		checkRead(x - 96, -130, panel, rb.Enum.NormalId.Back)
	end
end
checkRead(181, 80, model["Charter ledger"], rb.Enum.NormalId.Front, clinic)
for _, x in { -310, -230, -178 } do
	checkRead(x, -130, model["H3 turnoff"])
end
for _, z in { -130, -90, -48 } do
	checkRead(-82, z, model["H3 dispatch"])
end
print("PASS north and south identification, eastbound H3 turn and log desk directions from the taxiway")

local incoming = V(504, 0, -600).Unit
local shoulder = V(-incoming.Z, 0, incoming.X)
for _, part in model:GetChildren() do
	if part.Name == "Field post" then
		local cf = part.CFrame
		assert(cf.Y - part.Size.Y / 2 < ground(cf.X, cf.Z).Y, "floating field sign")
	end
	if part.Name == "Field post" or part.Name == "Webb Field" or part.Name == "East taxiway" then
		local offset = part.CFrame.Position - V(site.x, 0, site.z)
		assert(offset:Dot(shoulder) - extent(part.CFrame, part.Size, shoulder) > 15, "field sign on shoulder")
	end
end
for _, distance in { 450, 360, 285 } do
	for _, side in { -5, 5 } do
		local at = incoming * distance + shoulder * side
		checkRead(at.X, at.Z, model["Webb Field"])
		checkRead(at.X, at.Z, model["East taxiway"])
	end
end
print("PASS Webb Field and taxiway directions from both San Saba lanes")
for distance = 0, 400, 4 do
	for side = -8, 8, 4 do
		local at = incoming * distance + V(-incoming.Z, 0, incoming.X) * side
		clearance(at.X, at.Z, ground(site.x + at.X, site.z + at.Z).Y + 5.25, 10.5)
	end
end
print("PASS inbound San Saba convoy clearance")

-- Mid-session choices and a restore with waiting survivors already set.
local baseline = #model:GetDescendants()
local function checkBay(scene, remaining)
	local detail = scene["H3 detail"]
	assert(#detail:GetChildren() == (if remaining then 2 + remaining else 3), "stale hangar staff")
	local slab = scene["Alert floor"]
	for _, m in detail:GetChildren() do
		local staff = m.Name == "Fleet mechanic" or m.Name == "Recorder examiner" or m.Name == "Evacuee 1" or m.Name == "Evacuee 2"
		assert(m:HasTag("DistrictStaff") == staff, "wrong staff tag on " .. m.Name)
		if staff then
			assert(m.ModelStreamingMode == rb.Enum.ModelStreamingMode.Atomic, "partial actor")
			assert(m:GetAttribute("DistrictRole") == m.Name, "wrong staff role")
			assert(m:GetAttribute("DistrictFaction") == 1, "wrong SPECIAL faction")
		end
		local p = m:GetPivot()
		local q = slab.CFrame:PointToObjectSpace(p.Position)
		assert(math.abs(q.Y - slab.Size.Y / 2) < 0.01, "ungrounded H3 equipment")
		for _, part in m:GetDescendants() do
			if part:IsA("BasePart") then
				assert(not part.CanTouch and not part.CanQuery and not part.CanCollide, "new H3 blocker")
				local pt = slab.CFrame:PointToObjectSpace(part.CFrame.Position)
				assert(
					pt.X - extent(part.CFrame, part.Size, V(1, 0, 0)) > 19
						and pt.Z - extent(part.CFrame, part.Size, V(0, 0, 1)) > -21,
					"occupied marked route"
				)
			end
		end
	end
end
zone:SetAttribute("WebbWaiting", 2)
zone:SetAttribute("WebbPlan", 1)
checkBay(model, 2)
local rescue = model["H3 detail"]
local firstPerson = rescue["Evacuee 1"]
assert(clinicStatus.Text:find("2 WAITING") and h3.Text:find("2 FOUND"), "missing survivor count")
local supported = false
for _, p in model:GetChildren() do
	if p.Name == "Bench top" then
		local offset = p.CFrame:PointToObjectSpace(recorder.CFrame.Position)
		if
			math.abs(offset.X) < 0.01
			and math.abs(offset.Z) < 0.01
			and math.abs(offset.Y - (p.Size.Y + recorder.Size.Y) / 2) < 0.01
		then
			supported = true
		end
	end
end
assert(supported, "recorder not on bench")
zone:SetAttribute("WebbWaiting", 1)
zone:SetAttribute("WebbWaiting", 1)
checkBay(model, 1)
assert(rescue["Evacuee 1"] == firstPerson and dispatch.Text:find("1 WAITING"), "survivor replaced")
zone:SetAttribute("WebbWaiting", 0)
checkBay(model, 0)
assert(not firstPerson.Parent and clinicStatus.Text:find("2 AT STRAWN"), "departed survivor still waiting")
zone:SetAttribute("WebbPlan", 2)
checkBay(model, nil)
checkTray(-43, -48)
assert(not rescue.Parent and dispatch.Text:find("REFIT 3") and clinicStatus.Text:find("MISSING"), "salvage mismatch")
zone:SetAttribute("WebbPlan", 0)
assert(#model:GetDescendants() == baseline and clinicStatus.Text:find("RECORDER AT H3"), "hangar details leaked")
print("PASS H3 investigation, waiting survivors, equipment, aisle clearance and reset")

-- A completed save can skip the search step entirely on district reload.
local restored = load("fresh/Webb")(rb.Instance.new("Folder"), g, site)
restored:SetAttribute("WebbWaiting", 1)
restored:SetAttribute("WebbPlan", 1)
assert(not restored:FindFirstChild("H3 detail"), "premature recovery")
restored:SetAttribute("FieldStep", 3)
notify()
checkBay(restored, 1)
local lit = restored["Observation glass"]
assert(lit.Material == rb.Enum.Material.Neon and lit.Color == glass.Color and not notify, "tower failed to restore")
print("PASS Webb tower from both roads, live recovery and completed save")
