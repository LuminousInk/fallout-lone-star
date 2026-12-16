-- Walk both Dead Air stops and the listening post gate with the salvage kit.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local env = table.clone(rb)
env.task = require("@lune/task")
local function load(path)
	return luau.load(fs.readFile(path), { environment = env })()
end
local slots = require("../fresh/Slots")(load("src/shared/WorldBibleCatalog.luau"))
local cfg = require("../fresh/Plan")(slots)
local site = slots[6]
local noise = require("../strawn-world/WastelandNoise")
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local V = rb.Vector3.new
local function sample(x, z)
	return V(x, noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, {}, cfg.biomes).height, z)
end
local g = require("./helpers/job-ground")(bank, sample)
local root = rb.Instance.new("Folder")
local entries = require("../fresh/DistrictPlan")(load("fresh/PhantomBlocks.luau"), site, cfg.roads)
local listeners = {}
rb.implementMethod("Model", "GetAttributeChangedSignal", function(_, key)
	assert(key == "FieldStep" or key == "PhantomPlan", "unexpected relay trigger")
	return {
		Connect = function(_, fn)
			listeners[fn] = key
			return {
				Disconnect = function()
					listeners[fn] = nil
				end,
			}
		end,
	}
end)
local model = load("fresh/Phantom.luau")(root, g, site, entries)
load("fresh/DistrictKit.luau")(model, g, site, entries)
local walls = {}
for _, part in root:GetDescendants() do
	if part:IsA("BasePart") and part.CanCollide then
		table.insert(walls, { name = part.Name, cf = part.CFrame, size = part.Size })
	end
end
-- The doorway may be several studs above the surrounding rock.
-- Compare terrain and the upper planes of actual supporting construction.
local function supported(at, nearby)
	local y = at.Y
	for _, part in nearby do
		if part.name ~= "Raft" and part.name ~= "Threshold" then
			continue
		end
		local up = part.cf.UpVector
		local height = at.Y + (up:Dot(part.cf.Position - at) + part.size.Y / 2) / up.Y
		local d = part.cf:PointToObjectSpace(V(at.X, height, at.Z))
		if math.abs(d.X) <= part.size.X / 2 and math.abs(d.Z) <= part.size.Z / 2 then
			y = math.max(y, height)
		end
	end
	return V(at.X, y, at.Z)
end
local function path(a, b, w)
	local start = V(site.x + a[1], 0, site.z + a[2])
	local delta = V(b[1] - a[1], 0, b[2] - a[2])
	local axis = delta.Unit
	local span = V(-axis.Z, 0, axis.X)
	local nearby = {}
	for _, wall in walls do
		local dist = (wall.cf.Position - start)
		local r = wall.size.Magnitude / 2 + w
		if math.abs(dist:Dot(span)) <= r and dist:Dot(axis) >= -r and dist:Dot(axis) <= delta.Magnitude + r then
			table.insert(nearby, wall)
		end
	end
	local hits = {}
	local peak = 0
	for side = -w, w do
		local prev
		for i = 0, math.ceil(delta.Magnitude) do
			local p = start + delta * (i / math.ceil(delta.Magnitude)) + side * span
			local at = supported(sample(p.X, p.Z), nearby)
			if prev then
				peak = math.max(peak, math.abs(prev - at.Y))
			end
			prev = at.Y
			for _, wall in nearby do
				local d = wall.cf:PointToObjectSpace(at + V(0, 3.5, 0))
				local h = wall.size / 2
				if math.abs(d.X) < h.X and math.abs(d.Y) < h.Y + 2.5 and math.abs(d.Z) < h.Z then
					if not hits[wall] then
						print(wall.name, wall.cf.Position - V(site.x, 0, site.z), i, side)
						hits[wall] = true
					end
				end
			end
		end
	end
	assert(next(hits) == nil, "blocked path")
	assert(peak < 0.45, "high walking step " .. peak .. " from " .. tostring(a[1]) .. "," .. a[2])
end
local points = {
	{ -240, 24 },
	{ -229, 35 },
	{ -170, 32 },
	{ -111, 11 },
	{ 0, 0 },
	{ 136, -36 },
	{ 194, -30 },
	{ 300, -18 },
	{ 378, 0 },
	{ 397, 2 },
	{ 402, -160 },
	{ 432, -200 },
	{ 444, -194 },
}
for i = 2, #points do
	path(points[i - 1], points[i], 2)
end
local entry = { { 364, 146 }, { 371, 99 }, { 304, 64 }, { 308, 40 }, { 376, 24 }, { 378, 0 } }
for i = 2, #entry do
	path(entry[i - 1], entry[i], 2)
end
print("Fort Phantom: two crate approaches, 17 clear segments, five walking lines each")

local function walk(route)
	for i = 2, #route do
		path(route[i - 1], route[i], 2)
	end
end

walk({
	{ 0, 0 },
	{ -20, 45 },
	{ -3, 160 },
	{ -3, 185 },
	{ 72, 192 },
	{ 65, 248 },
	{ -17, 265 },
	{ -18, 314 },
	{ -60, 314 },
	{ -60, 327 },
	{ -65, 395 },
})
walk({ { -170, 32 }, { -140, -53 }, { -232, -111 }, { -350, -130 }, { -346, -144 }, { -352, -196 } })
walk({ { -229, 35 }, { -229, 16 }, { -224, -29 } })
walk({ { 378, 0 }, { 331, -35 }, { 315, -99 } })
walk({ { 300, -18 }, { 331, -35 }, { 315, -99 } })
walk({ { 560, 269 }, { 364, 175 }, { 364, 146 } })
walk({ { -530, 372 }, { -260, 183 }, { -138, 97 }, { -114, 20 }, { -111, 11 } })
walk({ { 0, 0 }, { 6, -48 }, { 10, -104 }, { 13, -112 } })
for _, name in { "Signal log", "Briefing board" } do
	assert(#model[name]["Ranger record"]:GetChildren() == 5, "unreadable record")
end
assert(#model["Rangers standard"]:GetChildren() == 2, "missing flag face")
print("PASS both highways, watch ladder, shore relay, warrant office, Band 4 desks and tape archive")

-- Read the side that actually faces an incoming player at each decision point.
local function readSign(x, z, fromX, fromZ)
	local eye = sample(site.x + fromX, site.z + fromZ) + V(0, 5, 0)
	for _, board in model:GetChildren() do
		if board.Name ~= "Unit placard" then
			continue
		end
		local pos = board.CFrame.Position
		if (pos - V(site.x + x, pos.Y, site.z + z)).Magnitude > 1 then
			continue
		end
		local ray = pos - eye
		local dot = board.CFrame.LookVector:Dot(ray.Unit)
		assert(math.abs(dot) > 0.65, "edge-on sign from " .. fromX .. ", " .. fromZ)
		for i = 0, math.floor(ray.Magnitude), 2 do
			local at = eye + ray.Unit * i
			assert(at.Y > sample(at.X, at.Z).Y, "sign hidden by slope")
			for _, wall in walls do
				if (wall.cf.Position - at).Magnitude > wall.size.Magnitude / 2 then
					continue
				end
				local d = wall.cf:PointToObjectSpace(at)
				local h = wall.size / 2
				assert(
					math.abs(d.X) >= h.X or math.abs(d.Y) >= h.Y or math.abs(d.Z) >= h.Z,
					"sign behind " .. wall.name
				)
			end
		end
		local side = if dot > 0 then rb.Enum.NormalId.Back else rb.Enum.NormalId.Front
		for _, gui in board:GetChildren() do
			if gui.Face == side and gui.MaxDistance > ray.Magnitude then
				return gui.TextLabel
			end
		end
	end
	error("no readable marker at " .. x .. ", " .. z)
end
assert(readSign(389, 135, 415, 199).Text == "TEXAS RANGERS", "Route 5 checkpoint")
for _, approach in { { 282, 135 }, { 341, 83 }, entry[2] } do
	assert(
		readSign(389, 135, approach[1], approach[2]).Text == "DRY JACK   SE\nAT SADDLE  ↘ WATTZ",
		"Route 5 exit from " .. approach[1] .. ", " .. approach[2]
	)
end
-- Check the archive turn and relay return as well as the highway approaches.
assert(readSign(328, -48, 378, 0).Text == "TAPE ARCHIVE", "archive entrance from east fork")
local east = { readSign(386, -15, 376, 24), readSign(386, -15, 402, -90), readSign(386, -15, 300, -18) }
local west = {
	readSign(-137, 50, -55, 6),
	readSign(-137, 50, -219, 155),
	readSign(-137, 50, -180, 126),
	readSign(-137, 50, -100, 70),
	readSign(-137, 50, -111, 11),
	readSign(-137, 50, -170, 32),
	readSign(-137, 50, -229, 35),
}
local signalPost = readSign(-250, 18, -229, 35)
local partsPost = readSign(443, -205, 402, -160)
local warrant
for _, line in model["Briefing board"]["Ranger record"]:GetChildren() do
	if line.Text:sub(1, 3) == "044" then
		warrant = line
	end
end
assert(warrant, "missing warrant 044")

local function relay(stage, status, expected)
	assert(model:GetAttribute("FieldStep") == stage, "shared step")
	assert(
		signalPost.Text == (if stage == 3 then "BAND 4 LIVE" elseif stage == 2 then "BIG EAR   E" else "01   RELAY"),
		"relay directions"
	)
	assert(
		partsPost.Text == (if stage == 3 then "BAND 4 LIVE" elseif stage == 2 then "02   PARTS" else "01 RELAY   W"),
		"early parts diversion"
	)
	assert(
		warrant.Text
			== (
				if stage == 3
					then "044   AUSTIN        FILED"
					elseif stage == 2 then "044   BIG EAR       PARTS"
					else "044   WEST RELAY    TRACE"
			),
		"stale warrant"
	)
	for _, label in east do
		assert(
			label.Text
				== (
					if stage == 3
						then "ARCHIVE   W\nDRY JACK   S"
						elseif stage == 2 then "02 BIG EAR   N"
						else "01 RELAY   W"
				),
			"east fork"
		)
	end
	local station = if stage == 3 then "ARCHIVE   E" elseif stage == 2 then "02 BIG EAR   E" else "01 RELAY   W"
	for _, label in west do
		assert(label.Text == station .. "\nRUST-MAW   SW" and label.TextSize == 48, "west fork")
	end
	local powered, found, markers = 0, false, 0
	local beacons = 0
	local receiver = model["Big Ear reflector"].Receiver
	local pitch = receiver.CFrame.LookVector.Y
	if stage == 3 then
		assert(pitch < -0.25, "Big Ear didn't acquire Austin")
	elseif stage == 2 then
		assert(math.abs(pitch) < 0.001, "Big Ear didn't return to level for search")
	else
		assert(pitch > 0.2, "Big Ear didn't park")
	end
	assert(model["Reel 044"]["Ranger record"].Enabled == (stage == 3), "Austin recording availability")
	local recording = false
	for _, item in model:GetDescendants() do
		if item:IsA("TextLabel") then
			if item.Text == "AUSTIN 00:11   /   TAPE ARCHIVE" then
				recording = true
			end
			if item.Text == status then
				found = true
			end
			if item.Text == "BAND 4 LIVE" then
				markers += 1
			end
		elseif item.Name == "Beacon" or item.Name == "Obstruction lamp" then
			beacons += 1
			assert(
				item.Material == (if stage == 3 then rb.Enum.Material.Neon else rb.Enum.Material.Metal),
				"beacon material disagrees with job stage"
			)
			if stage == 3 then
				assert(item.Color == signalPost.TextColor3, "skyline disagrees with Band 4")
			end
		elseif
			item:IsA("BasePart")
			and (item.Name == "Tuning scale" or item.Name == "Relay lamp")
			and item.Material == rb.Enum.Material.Neon
		then
			powered += 1
		end
	end
	assert(beacons == 3, "missing mast or dish light")
	assert(recording == (stage == 3), "Big Ear archive direction")
	assert(
		found and powered == expected and markers == (if expected == 4 then 2 else 0),
		"Band 4 appearance " .. tostring(stage)
	)
end
relay(nil, "KEEP THE DISH HOT", 0)

-- Lune does not replicate attribute changes. Feed both prompt listeners
-- and the dish, signs and log from the real shared job's SetAttribute.
local zone = {}
function zone:GetDescendants()
	return model:GetDescendants()
end
function zone:GetAttributeChangedSignal(key)
	return model:GetAttributeChangedSignal(key)
end
function zone:SetAttribute(key, value)
	model:SetAttribute(key, value)
	for fn, attribute in listeners do
		if attribute == key then
			fn()
		end
	end
end
local replies = {}
env.script = {
	Parent = {
		Talk = function(_, name, _, reply)
			assert(name == "Deputy Lupe Armistead" or name == "Deputy Lupe Armistead · Radio", "wrong speaker")
			table.insert(replies, reply)
		end,
	},
}
env.require = function(m)
	return m
end
local dispatch = load("fresh/DistrictTalk.luau")
assert(dispatch(root, model, site.key) == 3, "missing operator")
local survey = rb.Instance.new("StringValue")
local route = require("../cab/Route").job
local function visit(expected, cue)
	for _, approach in { points[1], points[#points], entry[1] } do
		local mark = route(survey, V(site.x + approach[1], 0, site.z + approach[2]), site)
		assert(if expected then mark and (mark - expected).Magnitude < 0.01 else not mark, "map disagrees with route")
	end
	for _, reply in replies do
		assert(reply():find(cue, 1, true), "stale Ranger advice")
	end
end
local controls, rewards, markers = {}, {}, {}
local function prompt(crate, title, action, fn, radius)
	assert(title == "Dead Air" and radius == 12, "wrong contract")
	local button = rb.Instance.new("ProximityPrompt")
	button.RequiresLineOfSight = false
	button.MaxActivationDistance = radius
	button.Parent = crate:FindFirstChildWhichIsA("BasePart")
	controls[action] = {
		button = button,
		use = function(player)
			fn(player, button)
		end,
	}
	return button
end
local jobsEnv = table.clone(rb)
jobsEnv.Instance = {
	new = function(class)
		local ui = { Destroying = { Once = function() end } }
		if class == "BillboardGui" then
			table.insert(markers, ui)
		end
		return ui
	end,
}
local install = luau.load(fs.readFile("fresh/FieldJobs.luau"), { environment = jobsEnv })()
install(zone, site, prompt, function(amount)
	table.insert(rewards, amount)
end, survey)
local trace, parts = controls["Trace the signal"], controls["Retrieve radio parts"]
assert(
	#markers == 2 and markers[1].Adornee == trace.button.Parent and markers[2].Adornee == parts.button.Parent,
	"missing or detached Dead Air marker"
)
-- Intersect the eye-to-prompt segment with the current oriented kit bounds.
local function blocks(part, eye, ray)
	local o = part.CFrame:PointToObjectSpace(eye)
	local d = part.CFrame:VectorToObjectSpace(ray)
	local lo, hi = 0, 1
	for _, axis in { "X", "Y", "Z" } do
		local h = part.Size[axis] / 2
		if math.abs(d[axis]) < 1e-5 then
			if math.abs(o[axis]) > h then
				return false
			end
		else
			local a, b = (-h - o[axis]) / d[axis], (h - o[axis]) / d[axis]
			lo, hi = math.max(lo, math.min(a, b)), math.min(hi, math.max(a, b))
			if hi < lo then
				return false
			end
		end
	end
	return true
end
-- The west feed is decorative, so walking collision alone would miss a low span.
local spans = 0
for _, wire in model:GetChildren() do
	if wire.Name ~= "Relay cable" then
		continue
	end
	spans += 1
	local ray = wire.CFrame.LookVector * wire.Size.Z
	local start = wire.CFrame.Position - ray / 2
	for i = 0, 10 do
		local p = start + ray * (i / 10)
		assert(p.Y - sample(p.X, p.Z).Y > 16, "low relay cable")
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.CanCollide then
			assert(not blocks(part, start, ray), "relay cable through " .. part.Name)
		end
	end
end
assert(spans > 0, "missing overhead feed at west fork")
local function stop(button, point, x, z, cue)
	local mesh = button.Parent
	assert(button.Enabled and not button.RequiresLineOfSight, "inactive or occluded Dead Air prompt")
	assert(mesh.Name == "CargoCrate4x4" and mesh.Parent.Name == "Crate", "wrong Dead Air attachment")
	local pivot = mesh.Parent:GetPivot().Position
	assert(math.abs(pivot.X - site.x - x) < 0.1 and math.abs(pivot.Z - site.z - z) < 0.1, "wrong job crate")
	visit(pivot, cue)
	for _, marker in markers do
		assert(marker.Enabled == (marker.Adornee == mesh), "stale Dead Air marker")
	end
	local feet = supported(sample(site.x + point[1], site.z + point[2]), walls)
	local eye = feet + V(0, 5, 0)
	local ray = mesh.CFrame.Position - eye
	local distance = (mesh.CFrame.Position - feet - V(0, 3, 0)).Magnitude
	assert(distance <= button.MaxActivationDistance, "Dead Air prompt out of reach")
	for i = 0, 32 do
		local p = eye + ray * (i / 32)
		assert(p.Y > sample(p.X, p.Z).Y, "Dead Air prompt behind terrain")
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.CanQuery and part ~= mesh then
			assert(not blocks(part, eye, ray), "Dead Air prompt hidden by " .. part.Name)
		end
	end
	print(string.format("PASS Dead Air %s visible at eye height, %.2f studs from prompt", cue, distance))
	return eye
end
local scout = rb.Instance.new("Player")
relay(1, "KEEP THE DISH HOT", 0)
local fromRelay = stop(trace.button, points[1], -240, 17, "signal crate")
assert(trace.button.Enabled and not parts.button.Enabled, "wrong starting prompt")
parts.use(scout)
assert(#rewards == 0 and model:GetAttribute("FieldStep") == 1, "paid before trace")
trace.use(scout)
assert(not route(survey, V(site.x + 1200, 0, site.z), site), "departing scout still sees local directions")
scout:Destroy()
local visitor = rb.Instance.new("Player")
relay(2, "AWAITING PARTS", 0)
stop(parts.button, points[#points], 449, -190, "radio parts")
local destination = markers[2].Adornee.CFrame.Position + markers[2].StudsOffsetWorldSpace
assert((destination - fromRelay).Magnitude <= markers[2].MaxDistance, "parts marker out of range at relay")
assert(not trace.button.Enabled and parts.button.Enabled and #rewards == 0, "handoff failed")
parts.use(visitor)
visitor:Destroy()
local returning = rb.Instance.new("Player")
visit(nil, "Austin")
assert(not markers[1].Enabled and not markers[2].Enabled, "completed job still marked")
assert(not trace.button.Enabled and not parts.button.Enabled, "stale prompt")
parts.use(returning)
trace.use(returning)
assert(#rewards == 1 and rewards[1] == 8, "duplicate payout")
relay(3, "BAND 4   ON AIR", 4)
for _, approach in { { -530, 372 }, { 560, 269 } } do
	local eye = sample(site.x + approach[1], site.z + approach[2]) + V(0, 5, 0)
	local visible = false
	for _, light in model:GetDescendants() do
		if light.Name ~= "Beacon" and light.Name ~= "Obstruction lamp" then
			continue
		end
		local ray = light.CFrame.Position - eye
		local clear = true
		for _, wall in model:GetDescendants() do
			if wall:IsA("BasePart") and wall.CanCollide and blocks(wall, eye, ray) then
				clear = false
				break
			end
		end
		for distance = 0, ray.Magnitude, 4 do
			local p = eye + ray.Unit * distance
			if sample(p.X, p.Z).Y >= p.Y then
				clear = false
				break
			end
		end
		if clear then
			visible = true
			break
		end
	end
	assert(visible, "no live beacon from " .. approach[1])
end
local baseline = #model:GetDescendants()
local function checkCrew(plan)
	zone:SetAttribute("PhantomPlan", plan)
	local crew = model["Band 4 crew"]
	zone:SetAttribute("PhantomPlan", plan)
	assert(model["Band 4 crew"] == crew, "repeated sync rebuilt crew")
	assert(#crew:GetChildren() == (if plan == 1 then 4 else 3), "unexpected crew size")
	if plan == 1 then
		assert(
			crew["Caravan van"] and crew.Courier and partsPost.Text == "CARAVAN CHANNEL\n+1 SAFETY",
			"missing courier or caravan status"
		)
	else
		assert(
			crew["Warning patrol"] and crew.Lookout and partsPost.Text == "SIEGE WARNING\n+8 SECONDS",
			"missing lookout or siege status"
		)
	end
	local staff = { Courier = true, Lookout = true, ["Radio operator"] = true }
	for _, asset in crew:GetChildren() do
		local actor = staff[asset.Name] == true
		assert(asset:HasTag("DistrictStaff") == actor, "wrong staff tag on " .. asset.Name)
		if actor then
			assert(asset:GetAttribute("DistrictRole") == asset.Name, "wrong district role")
			assert(asset:GetAttribute("DistrictFaction") == 2, "wrong SPECIAL faction")
			assert(asset.ModelStreamingMode == rb.Enum.ModelStreamingMode.Atomic, "partial district actor")
		end
		local at = asset:GetPivot().Position
		if asset.Name == "Lookout" then
			local roof = model.Landing.CFrame:PointToObjectSpace(at)
			assert(
				math.abs(roof.Y - model.Landing.Size.Y / 2) < 0.01 and math.abs(roof.X) < 7 and math.abs(roof.Z) < 7,
				"lookout outside platform"
			)
			assert((at - model["Overlook ladder"].CFrame.Position).X > 3, "lookout blocks ladder")
		else
			assert(math.abs(at.Y - sample(at.X, at.Z).Y) < 0.01, "ungrounded " .. asset.Name)
			assert(at.X - site.x - asset:GetAttribute("Span").Magnitude / 2 > 454, "blocked parts approach")
		end
		for _, part in asset:GetChildren() do
			assert(not part.CanCollide and not part.CanQuery and not part.CanTouch, "deployment blocks interaction")
		end
	end
	return crew
end
local caravan = checkCrew(1)
local warning = checkCrew(2)
assert(not caravan.Parent, "caravan still active")
zone:SetAttribute("PhantomPlan", 0)
assert(not warning.Parent and #model:GetDescendants() == baseline, "warning reset left props")
relay(3, "BAND 4   ON AIR", 4)
zone:SetAttribute("FieldStep", 1)
zone:SetAttribute("PhantomPlan", 2)
assert(not model:FindFirstChild("Band 4 crew"), "crew arrived before route completion")
zone:SetAttribute("FieldStep", 3)
assert(model["Band 4 crew"].Lookout, "late route restore")
zone:SetAttribute("FieldStep", 1)
assert(#model:GetDescendants() == baseline, "route reset left props")
print("PASS Band 4 caravan and siege deployments, support, clear approach, repeated sync and restore")
relay(1, "KEEP THE DISH HOT", 0)
print("PASS Dead Air handoff, shared GPS, Cole warrant, operators, Big Ear, Austin tape and one 8 scrap award")
