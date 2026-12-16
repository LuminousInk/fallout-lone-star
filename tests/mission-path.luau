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
local walls, bridges, aprons, crates = {}, {}, {}, {}
local place = require("./helpers/job-ground")(bank, sample).put
local function put(parent, key, x, z, yaw, scale, mode)
	if parent.Name == "Ward shift" then
		return place(parent, key, x, z, yaw, scale, mode)
	end
	local size = bank[key]:GetAttribute("Span") * scale
	local item = { name = key, half = size / 2, scale = scale }
	-- Retain the actual kit models used to discover prompts and speakers.
	local prop
	local basis = rb.CFrame.new(sample(x, z)) * rb.CFrame.Angles(0, math.rad(yaw), 0)
	if key == "Crate" then
		prop, basis = place(parent, key, x, z, yaw, scale, mode)
		crates[prop:FindFirstChildWhichIsA("BasePart")] = item
	elseif key == "Scrapper" then
		prop = bank[key]:Clone()
		prop.Parent = parent
		prop.WorldPivot = basis
	end
	function item:PivotTo(cf)
		if prop then
			prop:PivotTo(cf)
		end
		self.cf = cf * rb.CFrame.new(0, self.half.Y, 0)
	end
	item:PivotTo(basis)
	if mode == "solid" or mode == "building" then
		table.insert(walls, item)
	end
	return item, item.cf * rb.CFrame.new(0, -size.Y / 2, 0), size
end
-- Lune has no replicated attribute signals. Drive San Saba and both
-- production prompt listeners from the same shared FieldStep change.
local listeners = {}
rb.implementMethod("Model", "GetAttributeChangedSignal", function(_, key)
	assert(key == "FieldStep" or key == "DressingPlan", "unexpected mission observer")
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
local mission = load("fresh/SanSaba.luau")(rb.Instance.new("Folder"), { required = sample, put = put }, site)
local entries = require("../fresh/DistrictPlan")(load("fresh/MissionBlocks.luau"), site, cfg.roads)
local kit = load("fresh/DistrictKit.luau")
kit(mission, { required = sample, put = put }, site, entries)
local function contains(boardName, phrase)
	for _, line in mission[boardName].SurfaceGui:GetChildren() do
		if line.Text:find(phrase, 1, true) then
			return true
		end
	end
	return false
end
assert(contains("Order tablet", "ORDER OF THE LEAD ROSARY"), "missing faction identity")
assert(
	contains("Clinic threshold", "MERCY RUN") and contains("Clinic threshold", "DRESSINGS INSIDE"),
	"clinic directions"
)
local function returnSigns()
	assert(contains("Webb turn", "WEBB AIRFIELD") and contains("Webb turn", "← SOUTH ROAD"), "missing Webb turn")
	assert(contains("Pilgrim route", "LEFT TO WEST BRIDGE") and contains("Gate tally", "STRAWN"), "return directions")
	assert(contains("Ward direction", "WARD   /   LEFT"), "west bridge directions")
end
returnSigns()
assert(contains("Mercy fork", "← CLINIC    WEST BRIDGE →"), "chapel fork")
assert(contains("South gate", "WEST GATE") and contains("South gate", "WASH COURT"), "south bridge directions")
assert(not mission:FindFirstChild("Clean dressings"), "premature delivery")
local restock = assert(next(listeners), "ward has no field job observer")
local zone = {}
function zone:GetDescendants()
	return mission:GetDescendants()
end
function zone:GetAttributeChangedSignal(key)
	return mission:GetAttributeChangedSignal(key)
end
function zone:SetAttribute(key, value)
	mission:SetAttribute(key, value)
	for fn, attr in listeners do
		if attr == key then
			fn()
		end
	end
end
local survey = rb.Instance.new("StringValue")
local routeJob = require("../cab/Route").job
local controls = {}
local function prompt(model, title, action, fn, radius)
	assert(title == "Mercy Run" and radius == 12, "wrong mission")
	local button = rb.Instance.new("ProximityPrompt")
	button.RequiresLineOfSight = false
	button.MaxActivationDistance = radius
	button.Parent = model:FindFirstChildWhichIsA("BasePart")
	controls[action] = {
		button = button,
		use = function(player)
			fn(player, button)
		end,
	}
	return button
end
local rewards = {}
local jobsEnv = table.clone(rb)
jobsEnv.Instance = {
	new = function()
		return { Destroying = { Once = function() end } }
	end,
}
local install = luau.load(fs.readFile("fresh/FieldJobs.luau"), { environment = jobsEnv })()
install(zone, site, prompt, function(scrap)
	table.insert(rewards, scrap)
end, survey)
local replies = {}
env.script = { Parent = {
	Talk = function(_, _, _, reply)
		table.insert(replies, reply)
	end,
} }
env.require = function(id)
	return id
end
load("fresh/DistrictTalk.luau")(mission.Parent, mission, site.key)
local function visit(position, expected, direction)
	local waypoint = routeJob(survey, position, site)
	assert(waypoint == expected, "visitor has stale directions")
	assert(#replies == 2, "missing orderly")
	for _, reply in replies do
		assert(reply():find(direction, 1, true), "stale orderly directions")
	end
end
local collect, deliver = controls["Collect dressings"], controls["Restock the convent"]
local clinic = collect.button.Parent.Parent:GetPivot().Position
local gate = deliver.button.Parent.Parent:GetPivot().Position
assert((clinic - sample(site.x - 116, site.z + 66)).Magnitude < 0.25, "wrong collection chest")
assert((gate - sample(site.x + 210, site.z - 341)).Magnitude < 0.25, "wrong delivery chest")
local sash = mission["Receiving band"]
assert(collect.button.Enabled and not deliver.button.Enabled and sash.Transparency == 1, "handoff offered early")
local kitWalls = table.clone(walls)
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
	local crossingWalls = {}
	for _, wall in walls do
		if (wall.cf.Position - cf.Position).Magnitude < wall.half.Magnitude + 65 then
			table.insert(crossingWalls, wall)
		end
	end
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
			for _, wall in crossingWalls do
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
local floors = {
	["Cloister terrace"] = true,
	["Terrace approach"] = true,
	["Chapter house"] = true,
	["Chapter approach"] = true,
	Drawbridge = true,
	["Bridge apron"] = true,
}
for _, group in { bridges, aprons } do
	for _, p in group do
		table.insert(walls, { name = p.Name, cf = p.CFrame, half = p.Size / 2 })
	end
end
local function surface(p, nearby)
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
	return y
end
local function stand(x, z)
	local p = V(site.x + x, 0, site.z + z)
	return p + V(0, surface(p, walls), 0)
end
local function route(label, points, halfWidth)
	halfWidth = halfWidth or 2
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
		for offset = -halfWidth, halfWidth, 1 do
			local last
			for j = 0, count do
				local p = origin + v * (j / count) + side * offset
				local y = surface(p, nearby)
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
	return worst
end
local departure
for _, road in cfg.roads do
	if road.ax == site.x and road.az == site.z and road.bz > site.z + 450 then
		departure = road
		break
	end
end
assert(departure, "Webb departure moved")
local exitX = (departure.bx - site.x) * 450 / (departure.bz - site.z)
assert(route("Webb pickup", { { 0, 0 }, { exitX, 450 } }, 6) <= 0.35, "steep Webb exit")
route("west", { { 199, -306 }, { 237, -297 }, { 264, -282 }, { 305, -282 } })
route("cemetery", { { 33, 8 }, { 117, 21 }, { 177, -5 }, { 248, -36 }, { 256, -101 }, { 256, -115 } })
route("south", { { 256, -195 }, { 237, -224 }, { 237, -278 }, { 264, -282 }, { 305, -282 } })
route("wash court", { { 237, -278 }, { 262.5, -277 }, { 262.5, -254 } })
local washRamp = { { 256, -195 }, { 262.5, -230 }, { 262.5, -254 } }
route("causeway to wash court", washRamp)
route("south to west gate", { { 237, -278 }, { 237, -297 }, { 214, -302 }, { 199, -306 } })
route("chapter", { { 305, -282 }, { 305, -340 }, { 314, -346 }, { 314, -365 } })
route("font", { { 305, -282 }, { 330, -298 }, { 367, -298 }, { 388, -282 } })

route("ward", { { 237, -297 }, { 236, -335 }, { 264, -345 }, { 264, -360 }, { 254, -366 }, { 254, -380 } })
route("ledger", { { 314, -365 }, { 305, -365 }, { 305, -383 } })
route("refectory", { { 314, -346 }, { 346, -346 }, { 346, -378 } })
route("handoff", { { 214, -302 }, { 223, -316 }, { 222, -329 }, { 210, -335 } })
route("restocked ward", { { 210, -335 }, { 222, -329 }, { 236, -335 } })

-- Walk the laid stones, not the straight diagonal through the chapel pier.
local stones = {}
for _, p in mission:GetChildren() do
	if p.Name == "Pilgrim flagstone" then
		assert(not p.CanCollide and not p.CanQuery and not p.CanTouch, "raised obstacle at chapel")
		for x = -1, 1 do
			for z = -1, 1 do
				local top = p.CFrame * (V(x, 1, z) * p.Size / 2)
				local height = top.Y - sample(top.X, top.Z).Y
				assert(height > 0 and height < 0.3, "buried or detached flagstone " .. height)
			end
		end
		table.insert(
			stones,
			{ point = { p.CFrame.X - site.x, p.CFrame.Z - site.z }, top = p.CFrame * V(0, p.Size.Y / 2, 0) }
		)
	end
end
table.sort(stones, function(a, b)
	return a.point[1] > b.point[1]
end)
assert(#stones >= 5, "missing chapel bend")
local chapel = { { 146, -306 } }
for _, stone in stones do
	table.insert(chapel, stone.point)
end
table.insert(chapel, { 73, -258 })
route("chapel bend", chapel)
route("road to clinic", { { 0, 80 }, { -24, 80 } })
local courier = {
	{ -116, 59 },
	{ -114, 56 },
	{ -98, 60 },
	{ -88, 69 },
	{ -64, 68 },
	{ -48, 80 },
	{ -24, 80 },
	{ -13, 47 },
	{ 15, -32 },
	{ 42, -65 },
	{ 76, -61 },
	{ 136, -98 },
	{ 148, -135 },
	{ 140, -212 },
	{ 132, -288 },
}
for i = 4, 1, -1 do
	table.insert(courier, stones[i].point)
end
for _, point in { { 146, -306 }, { 199, -306 }, { 214, -302 }, { 223, -316 }, { 222, -329 }, { 210, -335 } } do
	table.insert(courier, point)
end

local beds = 0
for _, part in mission:GetChildren() do
	if part.Name == "Cot" then
		beds += 1
	end
end
assert(beds == 3 and mission:FindFirstChild("Refectory table"), "incomplete mission interior")
for _, sign in
	{
		"Clinic threshold",
		"Webb turn",
		"Mercy fork",
		"South gate",
		"Ward direction",
		"Cellar ledger",
		"Hospice board",
		"Refectory board",
	}
do
	local board = mission[sign]
	assert(not board.CanCollide and not board.CanTouch and not board.CanQuery and not board.CastShadow, sign)
	assert(#board.SurfaceGui:GetChildren() == 2, sign .. " missing text")
end

-- Read the actual plaque faces at eye level on the county road and
-- inside both gates. Test the projected width and intervening solid kit.
local function sight(name, eye, beam, target, blockers)
	for distance = 2, beam.Magnitude, 2 do
		local here = eye + beam.Unit * distance
		assert(here.Y > sample(here.X, here.Z).Y, name .. " hidden by slope")
	end
	for _, wall in blockers or walls do
		if target == wall then
			continue
		end
		local start = wall.cf:PointToObjectSpace(eye)
		local span = wall.cf:VectorToObjectSpace(beam)
		local near, far = 0, 1
		for _, k in { "X", "Y", "Z" } do
			if math.abs(span[k]) < 0.0001 then
				if math.abs(start[k]) > wall.half[k] then
					far = -1
					break
				end
			else
				local a = (-wall.half[k] - start[k]) / span[k]
				local b = (wall.half[k] - start[k]) / span[k]
				near = math.max(near, math.min(a, b))
				far = math.min(far, math.max(a, b))
			end
			if near > far then
				break
			end
		end
		assert(near > far, name .. " obscured by " .. wall.name)
	end
end
local function seeBend(x, z, first, last)
	local eye = stand(x, z) + V(0, 5, 0)
	sight("ward linen", eye, mission["Pilgrim linen"].CFrame.Position - eye)
	for i = first, last do
		sight("chapel bend", eye, stones[i].top - eye)
	end
end
seeBend(150, -306, 1, 3)
seeBend(104, -279, #stones - 2, #stones)
seeBend(133, -270, 3, 5)
local function see(name, x, z)
	local board = mission[name]
	local eye = stand(x, z) + V(0, 5, 0)
	local ray = board.CFrame.Position - eye
	local cosine = -ray.Unit:Dot(board.CFrame.ZVector)
	local width = math.deg(math.atan2(board.Size.X * cosine, ray.Magnitude))
	assert(width > 3.5, name .. " too oblique " .. width)
	assert(
		board.SurfaceGui.Face == rb.Enum.NormalId.Back and ray.Magnitude < board.SurfaceGui.MaxDistance,
		name .. " beyond draw range"
	)
	for _, offset in { V(0, 0, 0), V(-0.4, -0.3, 0), V(0.4, -0.3, 0), V(-0.4, 0.3, 0), V(0.4, 0.3, 0) } do
		sight(name, eye, ray + board.CFrame:VectorToWorldSpace(offset * board.Size))
	end
end
see("Order tablet", 94, 58)
see("Order tablet", 0, 0)
see("Order tablet", 0, 145)
see("Clinic threshold", 94, 58)
see("Clinic threshold", 0, 0)
see("Clinic threshold", 0, 145)
see("Webb turn", 94, 58)
see("Webb turn", 48, 30)
see("Webb turn", 0, 0)
see("Ward direction", 136, -306)
local function checkGallery(scene, supplied)
	local eye = stand(136, -306) + V(0, 5, 0)
	local count = 0
	for _, window in scene:GetChildren() do
		if window.Name == "Gallery openings" then
			count += 1
			assert((window.Material == rb.Enum.Material.Neon) == supplied, "west gate lights out of sync")
			sight("gallery window", eye, window.CFrame.Position - eye)
		end
	end
	assert(count == 5, "missing gallery window")
end
checkGallery(mission, false)
see("Gate tally", 237, -297)
see("Gate tally", 237, -278)
see("Mercy fork", 15, -32)
see("Mercy fork", 42, -65)
see("Mercy fork", 100, -76)
see("South gate", 256, -101)
see("South gate", 256, -142)
see("Hospice board", 236, -335)
see("Hospice board", 264, -345)
see("Refectory board", 346, -346)
see("Pilgrim route", -84, 70)
see("Pilgrim route", -60, 69)
print("PASS gate and order signs from Strawn, Webb, junction and return")

local function reachOrderly(x, z, atX, atZ)
	local feet = stand(x, z)
	local eye = feet + V(0, 5, 0)
	for _, model in walls do
		local pos = model.cf.Position
		if model.name ~= "Scrapper" or math.abs(pos.X - site.x - atX) > 0.1 or math.abs(pos.Z - site.z - atZ) > 0.1 then
			continue
		end
		local mesh = bank.Scrapper.UpperTorso
		local anchor = model.cf * (mesh.CFrame.Position * model.scale - V(0, model.half.Y, 0))
		local approach = feet + V(0, 3, 0) - anchor
		assert(approach.Magnitude < 7, "orderly out of prompt range")
		local front = model.cf:VectorToWorldSpace(mesh.CFrame.LookVector)
		assert(front:Dot(approach.Unit) > 0.65, "orderly facing away")
		sight("orderly", eye, anchor - eye, model)
		return
	end
	error("Missing orderly")
end
reachOrderly(262.5, -254, 266.5, -254.7)
reachOrderly(259, -363, 263, -367)

-- Check the live prompt while its step is active, before the ward changes.
local function reachChest(button, x, z)
	assert(button.Enabled and not button.RequiresLineOfSight, "inactive or occluded Mercy Run prompt")
	local target = assert(crates[button.Parent], "prompt detached from crate mesh")
	local anchor = button.Parent.CFrame.Position
	-- A queryable decoration can hide a prompt without blocking the walk.
	local blockers = table.clone(kitWalls)
	for _, p in mission:GetDescendants() do
		if p:IsA("BasePart") and p.CanQuery and p ~= button.Parent then
			table.insert(blockers, { name = p.Name, cf = p.CFrame, half = p.Size / 2 })
		end
	end
	for _, offset in { -2, 0, 2 } do
		local feet = stand(x + offset, z)
		local eye = feet + V(0, 5, 0)
		assert((feet + V(0, 3, 0) - anchor).Magnitude < button.MaxActivationDistance, "chest out of range")
		sight("Mercy Run", eye, anchor - eye, target, blockers)
	end
end

local carrier = rb.Instance.new("Player")
visit(clinic, clinic, "clinic past the well")
reachChest(collect.button, -116, 59)
collect.use(carrier)
carrier:Destroy()
local visitor = rb.Instance.new("Player")
visit(clinic, gate, "inside the west gate")
assert(not collect.button.Enabled and deliver.button.Enabled and #rewards == 0, "bad handoff")
assert(mission["Mercy band"].Transparency == 1 and not mission:FindFirstChild("Clean dressings"), "collection state")
assert(
	contains("Clinic threshold", "DELIVER AT WEST GATE") and contains("Mercy fork", "WEST GATE →"),
	"visitor sent back to empty clinic"
)
assert(contains("Ward direction", "LEFT INSIDE") and contains("Gate tally", "CRATE ON RIGHT"), "delivery directions")
assert(contains("Hospice board", "LEAVE DRESSINGS AT WEST GATE"), "ward diverts courier")
local chest = deliver.button.Parent.Parent:GetPivot()
local sashOffset = chest:PointToObjectSpace(sash.CFrame.Position)
local chestSize = bank.Crate:GetAttribute("Span") * 1.15
assert(sash.Transparency == 0 and not sash.CanCollide and not sash.CanQuery and not sash.CanTouch, "handoff mark")
assert((sashOffset - V(0, chestSize.Y / 2, chestSize.Z / 2)).Magnitude < 0.05, "mark detached from delivery chest")
zone:SetAttribute("DressingPlan", 2)
assert(not mission:FindFirstChild("Ward shift"), "extra staff appeared before delivery")
zone:SetAttribute("DressingPlan", 0)
reachChest(deliver.button, 210, -335)
route("clinic to delivery", courier)
print("PASS both Mercy Run prompts in sight and in range from their aisles")
checkGallery(mission, false)
deliver.use(visitor)
checkGallery(mission, true)
assert(not collect.button.Enabled and not deliver.button.Enabled, "job offered twice")
local returning = rb.Instance.new("Player")
visit(gate, nil, "Strawn ledger / Allies")
deliver.use(returning)
assert(#rewards == 1 and rewards[1] == 8, "repeated Mercy Run payment")
assert(
	contains("Clinic threshold", "WARD SUPPLIED") and contains("Hospice board", "ALL BEDS"),
	"ward signs out of sync"
)
assert(
	not mission:FindFirstChild("Receiving band") and contains("Mercy fork", "← CLINIC & ROAD    WEST BRIDGE →"),
	"stale delivery marker or missing road directions"
)
returnSigns()
assert(mission:GetAttribute("FieldStep") == 3, "incomplete job")
assert(not listeners[restock], "ward observer still active")
-- Rebuild from the delivered scene so newly stocked items cannot block the way home.
walls = table.clone(kitWalls)
for _, p in mission:GetDescendants() do
	if p:IsA("BasePart") and p.CanCollide then
		table.insert(walls, { name = p.Name, cf = p.CFrame, half = p.Size / 2 })
	end
end
local home = {}
for i = #courier, 1, -1 do
	table.insert(home, courier[i])
end
route("delivery to clinic", home)
route("wash court to causeway", { washRamp[3], washRamp[2], washRamp[1] })
print("PASS Mercy Run courier left, late visitor delivered, both orderlies and signs updated, one eight-scrap payment")
local parcels = 0
local supports = {}
for _, wall in walls do
	if wall.name == "Crate" then
		table.insert(supports, wall)
	end
end
for _, part in mission:GetChildren() do
	if part.Name == "Wool cover" then
		table.insert(supports, { cf = part.CFrame, half = part.Size / 2 })
	end
end
local stocked = {}

for _, p in mission:GetDescendants() do
	if p.Name == "Clean dressings" or p.Name == "Order seal" then
		assert(not p.CanTouch and not p.CanQuery and not p.CanCollide and not p.CastShadow, "unsafe package")
		if p.Name == "Clean dressings" then
			local matched = false
			for _, support in supports do
				local delta = support.cf:PointToObjectSpace(p.CFrame.Position)
				if
					math.abs(delta.X) + p.Size.X / 2 <= support.half.X + 0.01
					and math.abs(delta.Z) + p.Size.Z / 2 <= support.half.Z + 0.01
					and math.abs(delta.Y - p.Size.Y / 2 - support.half.Y) < 0.01
				then
					assert(not stocked[support], "two deliveries on the same surface")
					stocked[support] = true
					matched = true
					break
				end
			end
			assert(matched, "dressings above or beyond support")
		end
		parcels += 1
	end
end
assert(parcels == 8, "missing linen or seals")

local baseline = #mission:GetDescendants()
zone:SetAttribute("DressingPlan", 1)
assert(
	contains("Clinic threshold", "STRAWN")
		and contains("Hospice board", "45s RECOVERY")
		and #mission:GetDescendants() == baseline,
	"extra camp reserve"
)
zone:SetAttribute("DressingPlan", 2)
local shift = mission["Ward shift"]
zone:SetAttribute("DressingPlan", 2)
assert(
	mission["Ward shift"] == shift and #shift:GetChildren() == 2 and contains("Hospice board", "PER VICTORY"),
	"ward choice not idempotent"
)
local floor = stand(245, -362).Y
local patient = shift["Ward patient"]
local medic = shift["Ward medic"]
for _, actor in { patient, medic } do
	assert(actor:HasTag("DistrictStaff") and actor:GetAttribute("DistrictRole") == actor.Name, "ward role")
	assert(actor:GetAttribute("DistrictFaction") == 3, "wrong SPECIAL faction")
	assert(actor.ModelStreamingMode == rb.Enum.ModelStreamingMode.Atomic, "partial ward rig")
end
assert(math.abs(medic:GetPivot().Y - floor) < 0.02, "medic floating")
assert(
	patient:GetPivot().ZVector.Y > 0.99
		and math.abs(patient:GetPivot().Y - floor - 2.42 - bank.Scrapper:GetAttribute("Span").Z * 0.77 / 2) < 0.01,
	"patient orientation"
)
for _, p in shift:GetDescendants() do
	if p:IsA("BasePart") then
		assert(not p.CanCollide and not p.CanTouch and not p.CanQuery, "new ward blocker")
	end
end
zone:SetAttribute("DressingPlan", 1)
assert(not shift.Parent and #mission:GetDescendants() == baseline, "ward shift leaked")
zone:SetAttribute("DressingPlan", 0)
assert(
	contains("Clinic threshold", "WARD SUPPLIED") and contains("Hospice board", "ALL BEDS") and #rewards == 1,
	"restore changed delivery"
)
print("PASS Mercy dressing choices, staffed ward, no repeated payout or blockers")

-- A restored delivery skips the collection stage entirely.
table.clear(listeners)
local restored = load("fresh/SanSaba.luau")(rb.Instance.new("Folder"), { required = sample, put = put }, site)
restored:SetAttribute("DressingPlan", 2)
restored:SetAttribute("FieldStep", 3)
local restore = assert(next(listeners))
restore()
checkGallery(restored, true)

assert(restored:FindFirstChild("Ward shift"), "ward choice lost on late delivery restore")
