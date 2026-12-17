local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local load = require("@lune/luau").load
local pacts = require("../fresh/Pacts")
local env = table.clone(rb)
env.script = { Parent = { Pacts = pacts } }
env.require = function(mod)
	return mod
end
env.workspace = {
	CurrentCamera = { CFrame = rb.CFrame.identity },
	GetServerTimeNow = function()
		return 33
	end,
}
env.task = {
	spawn = function(fn, ...)
		fn(...)
	end,
}
env.script.Parent.BodyRig = load(fs.readFile("fresh/BodyRig.luau"), { environment = env })()
local install = load(fs.readFile("fresh/Workforce.luau"), { environment = env })()
local yard = rb.deserializeModel(fs.readFile("yard/Boneyard.rbxm"))[1]
local stock = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local terrain = require("../strawn-world/WastelandNoise")
local root = rb.Instance.new("Folder")
local fixed = {}
local function reserve(name, x, z, w, d)
	table.insert(fixed, { name, x, z, w / 2, d / 2 })
end
for _, p in yard:GetDescendants() do
	if p:IsA("BasePart") and p.CFrame.Y - p.Size.Y / 2 < 16 then
		local cf, s = p.CFrame, p.Size
		local function width(axis)
			local v = cf:VectorToObjectSpace(axis)
			return math.abs(v.X) * s.X + math.abs(v.Y) * s.Y + math.abs(v.Z) * s.Z
		end
		reserve(p:GetFullName(), cf.X, cf.Z, width(rb.Vector3.xAxis), width(rb.Vector3.zAxis))
		fixed[#fixed][6] = p
	end
end
local function footprint(key, x, z, yaw, scale)
	local size = stock[key]:GetAttribute("Span") * scale
	local c, s = math.abs(math.cos(math.rad(yaw))), math.abs(math.sin(math.rad(yaw)))
	reserve(key, x, z, size.X * c + size.Z * s, size.Z * c + size.X * s)
	return size
end
for _, p in require("../fresh/Scenes").home do
	footprint(table.unpack(p))
end
footprint("Bench", -203, -55, 180, 0.87)
for _, x in { -239, -215, -191 } do
	reserve("Lift lane", x, -54, 17, 20)
end
reserve("Desk", -41, 74, 7, 4)
reserve("South road", 0, 110, 30, 100)
reserve("Spawn", -19, 78, 8, 8)
for _, p in
	{
		{ -64, 89 },
		{ -70, 73 },
		{ -39, 97 },
		{ -28, 81 },
		{ -13, 71 },
		{ -22, 90 },
		{ -16, 90 },
		{ -26, 73 },
		{ -13, 82 },
		{ -25, 85 },
		{ -42, 85 },
		{ -15, 120 },
		{ 15, 120 },
	}
do
	reserve("Depot", p[1], p[2], 4, 4)
end

local changes = 0
local function put(parent, key, x, z, yaw, scale, mode)
	changes += 1
	local model = stock[key]:Clone()
	model.Parent = parent
	local size = footprint(key, x, z, yaw, scale)
	local box = fixed[#fixed]
	box[7] = parent
	for i = 1, #fixed - 1 do
		local a = fixed[i]
		if a[7] and not a[7].Parent then
			continue
		end
		if math.abs(x - a[2]) >= a[4] + box[4] or math.abs(z - a[3]) >= a[5] + box[5] then
			continue
		end
		if a[6] then
			local p = a[6]
			local cf = p.CFrame
			local v = cf:PointToObjectSpace(rb.Vector3.new(x, cf.Y, z))
			local function extent(axis)
				return math.abs(axis.X) * box[4] + math.abs(axis.Z) * box[5]
			end
			if
				math.abs(v.X) >= p.Size.X / 2 + extent(cf.RightVector)
				or math.abs(v.Z) >= p.Size.Z / 2 + extent(cf.LookVector)
			then
				continue
			end
		end
		error(key .. " " .. x .. "," .. z .. " intersects " .. a[1])
	end
	local function height(dx, dz)
		return terrain.SampleColumn(x + dx, z + dz, 2294, {}, {}, {}, {}).height
	end
	local h = height(0, 0)
	for _, dx in { -box[4], box[4] } do
		for _, dz in { -box[5], box[5] } do
			assert(
				math.abs(height(dx, dz) - h) < (if mode == "building" then 1.5 else 0.3),
				"post exceeds terrain tolerance"
			)
		end
	end
	return model, rb.CFrame.new(x, h, z), size
end
local sites = load(fs.readFile("fresh/BuildSites.luau"), { environment = env })()
local line = {}
local function register(model, stage)
	assert(
		not line[stage] and model:HasTag("WorkshopStation") and model:GetAttribute("LineStage") == stage,
		"invalid station registration"
	)
	line[stage] = model
end
local function required(x, z)
	return rb.Vector3.new(x, terrain.SampleColumn(x, z, 2294, {}, {}, {}, {}).height, z)
end
local update, resetTransfers, snapshot, publish = install(root, { put = put, required = required }, sites, require("../fresh/Enterprise")(pacts).layout, register)
local function deskNames()
	local values = {}
	publish(function(key, value)
		values[key] = value
	end)
	return values
end
local function checkLine(stage, paused)
	for _, name in { "Sorting", "Processing", "Packing" } do
		local station = line[name]
		local running = stage == name
		assert(station.Parent and station:GetAttribute("LineActive") == running, "wrong station active")
		assert(station:GetAttribute("LinePaused") == (running and paused == true), "wrong pause marker")
		assert(station:FindFirstChildWhichIsA("BillboardGui", true).Enabled == running, "wrong station label")
	end
end
checkLine()
local function roster(expected)
	local residents = { Militia = true, Workshop = true, Driver = true, Recovery = true }
	local names, total = {}, 0
	for _, slot in root.Workforce:GetChildren() do
		local actor = slot:FindFirstChild("Scrapper")
		local name = actor and actor:GetAttribute("ResidentName")
		if residents[slot.Name] then
			assert(type(name) == "string" and name:find("%S"), "unnamed resident at " .. slot.Name)
			assert(not names[name], "resident occupies multiple posts " .. name)
			names[name] = slot.Name
			total += 1
		else
			assert(name == nil, "nonresident took a name at " .. slot.Name)
		end
	end
	assert(total == expected, "wrong number of named residents")
	return names
end
local town =
	{ population = 12, injured = 0, militia = 4, workers = 4, drivers = 4, housing = 12, water = 12, allies = 4527 }
update(town)
assert(changes == 36, "full camp count")
local full = roster(12)
update(town)
for name, role in roster(12) do
	assert(full[name] == role, "refresh changed resident assignment")
end
assert(changes == 36, "repeated update rebuilt posts")
-- Check the casualty position with all four alliance stations and a visiting buyer.
town.drivers, town.injured, town.recovery = 3, 1, 75
local waiting, visiting = update(town, true, nil, false, 4)
roster(12)
assert(visiting:GetAttribute("BuyerFaction") == 4 and waiting == root.Workforce.Recovery.Scrapper, "missing recovery post in busy yard")
local medic = root.Workforce.Medic.Scrapper
assert(medic:HasTag("CampCrew") and medic:GetAttribute("PostRole") == "Medic", "missing medic rig")
assert(medic:GetAttribute("WorkerSkin") == "MedicStock" and medic:GetAttribute("Patients") == 1, "missing medic skin or patient")
local firstPatient = waiting:GetAttribute("ResidentName")
town.drivers, town.injured = 2, 2
update(town, true, nil, false, 4)
assert(root.Workforce.Medic.Scrapper == medic and medic:GetAttribute("Patients") == 2, "rebuilt or stale medic")
roster(11) -- one visible patient represents both injuries
assert(medic:FindFirstChildWhichIsA("TextLabel", true).Text == "Treating 2", "stale treatment count")
assert(waiting:GetAttribute("ResidentName") == firstPatient, "new injury displaced first patient")
town.drivers, town.injured = 3, 1
update(town, true, nil, false, 4, true)
assert(roster(12)[firstPatient] == "Driver", "treated wrong patient")
local nextPatient = waiting:GetAttribute("ResidentName")
assert(nextPatient ~= firstPatient and waiting:FindFirstChildWhichIsA("TextLabel", true).Text:find(nextPatient, 1, true), "stale bedside name")
town.drivers, town.injured, town.recovery = 4, 0, 0
update(town)
assert(not root.Workforce:FindFirstChild("Medic"), "medic remained after recovery")

local camp = root.Workforce
local enterprise = require("../fresh/Enterprise")(pacts)
town.shift, town.batch, town.goods, town.ammo = 3, 5, 0, 0
town.recovery, town.eta, town.reactor = 0, 0, 1
local function caption(slot)
	return slot:FindFirstChildWhichIsA("TextLabel", true).Text
end
update(town)
do
	local mechanic = camp.Mechanic.Scrapper
	assert(mechanic:HasTag("CampCrew") and mechanic:GetAttribute("PostRole") == "Mechanic", "mechanic role")
	assert(mechanic:GetAttribute("WorkerSkin") == "MechanicStock" and not mechanic:GetAttribute("WalkFrom"), "mechanic skin or transfer")
	local placed = changes
	for i, name in { "Engine", "Hauler", "Suspension", "Stock" } do
		town.engine = i % 4
		update(town)
		assert(mechanic:GetAttribute("FleetKit") == town.engine and caption(camp.Mechanic) == "Mechanic / " .. name, "stale kit")
		assert(changes == placed and camp.Mechanic.Scrapper == mechanic, "mechanic rebuilt during kit change")
	end
	print("PASS grounded garage mechanic, lift access and kit changes")
end
local press, worker = camp.Press, camp.Workshop
local workshopLooks = {}
for _, slot in camp:GetChildren() do
	if slot.Name == "Workshop" then
		local name = slot.Scrapper:GetAttribute("WorkerSkin")
		assert(not workshopLooks[name], "duplicate workshop skin")
		workshopLooks[name] = true
	end
end
for _, name in { "PorterStock", "PressStock", "BenchStock", "StoresStock" } do
	assert(workshopLooks[name], "missing " .. name)
end
local added, removed, updateFrame = {}, {}, nil
function added:Connect(fn)
	self.fire = fn
end
removed.Connect = added.Connect
local actors = { worker.Scrapper, camp.Militia.Scrapper, camp.Driver.Scrapper }
for _, actor in actors do
	assert(actor:HasTag("CampCrew") and not actor:HasTag("FieldRunner"), "mixed animation ownership")
	local n = 0
	for _, joint in actor:GetDescendants() do
		if joint:IsA("Motor6D") then
			n += 1
			local a, b = joint.Part0.CFrame * joint.C0, joint.Part1.CFrame * joint.C1
			assert(a.Position:FuzzyEq(b.Position, 0.001) and not joint.Part1.Anchored, "arm detached")
		end
	end
	assert(
		n == 15 and actor.HumanoidRootPart.Anchored and not actor.LowerTorso.Anchored and not actor.LeftFoot.Anchored and not actor.RightFoot.Anchored,
		"crew rig"
	)
end
local services = {
	ReplicatedStorage = rb.Instance.new("Folder"),
	CollectionService = {
		GetInstanceAddedSignal = function()
			return added
		end,
		GetInstanceRemovedSignal = function()
			return removed
		end,
		GetTagged = function(_, tag)
			assert(tag == "CampCrew", "unexpected tag")
			return actors
		end,
	},
	RunService = {
		IsStudio = function()
			return true
		end,
		PreSimulation = {
			Connect = function(_, fn)
				assert(not updateFrame, "multiple frame callbacks")
				updateFrame = fn
				return {
					Disconnect = function()
						updateFrame = nil
					end,
				}
			end,
		},
	},
}
env.game = {
	GetService = function(_, key)
		return services[key]
	end,
}

local viewed, viewedDriver = false, false
local replacement, porter
env.script.Parent.WorkerDisplay = {
	update = function(r, distance)
		if r.model == actors[1] then
			r.workerVisible = replacement ~= nil
			r.display = replacement and { part = replacement, porter = porter }
		end
		if distance < 120 then
			local skin = r.model:GetAttribute("WorkerSkin")
			if skin == "DriverFarmer" then
				assert(r.model == actors[3], "farmer on wrong crew member")
				viewedDriver = true
			else
				assert(skin == "PorterStock", "missing lead porter")
				viewed = true
			end
		end
	end,
	release = function() end,
}
load(fs.readFile("cab/CampMotion.client.luau"), { environment = env })()
local function frame()
	for _ = 1, 60 do
		updateFrame(1 / 60)
	end
	return worker.Scrapper.LeftUpperArm.LeftShoulder.Transform.UpVector.Z
end
assert(frame() < -0.3, "worker did not raise hands")
assert(viewed, "worker display was not updated")
assert(viewedDriver, "lead driver display was not updated")
for _, slot in camp:GetChildren() do
	if slot.Name == "Driver" and slot.Scrapper ~= actors[3] then
		assert(not slot.Scrapper:GetAttribute("WorkerSkin"), "duplicate lead driver")
	end
end
local function patches(n)
	update(town, false, nil, false, nil, false, nil, n)
	local seen = 0
	for _, slot in camp:GetChildren() do
		if slot.Name == "Militia" then
			if slot.Scrapper:GetAttribute("Patching") then
				assert(caption(slot) == "Patching hull", "missing patch status")
				seen += 1
			else
				assert(not slot:FindFirstChildWhichIsA("BillboardGui", true), "stale repair label")
			end
		end
	end
	assert(seen == (n or 0), "wrong repair crew count")
end
local cueLedger = rb.Instance.new("Folder")
cueLedger.Name, cueLedger.Parent = "CampLedger", services.ReplicatedStorage
cueLedger:SetAttribute("active", 3)
cueLedger:SetAttribute("EastWatchAt", 32.5)
local guardHome = actors[2].HumanoidRootPart.CFrame
frame()
assert(actors[2].LeftUpperArm.LeftShoulder.Transform.UpVector.Z < -0.9, "missing militia signal")
patches(4)
env.workspace.CurrentCamera.CFrame = actors[2].UpperTorso.CFrame
frame()
assert(not actors[2].HumanoidRootPart:FindFirstChild("ResidentPlate"), "name covered repair status")
env.workspace.CurrentCamera.CFrame = rb.CFrame.identity
local brace = actors[2].LeftUpperArm.LeftShoulder
assert(brace.Transform.UpVector.Z < -0.5, "guard did not brace patch")
assert(actors[2].HumanoidRootPart.CFrame:FuzzyEq(guardHome, 0.01), "repair interrupted by lane change")
cueLedger:Destroy()
patches(2)
patches()
frame()
assert(math.abs(brace.Transform.UpVector.Z) < 0.12, "guard did not resume watch")
local look = actors[2].Head.Neck.Transform
env.workspace.CurrentCamera.CFrame = rb.CFrame.new(400, 0, 0)
frame()
assert(look == actors[2].Head.Neck.Transform, "animated distant crew")
env.workspace.CurrentCamera.CFrame = rb.CFrame.identity
assert(caption(press) == "Processing 5 / 3s" and not camp:FindFirstChild("Warehouse"), "premature output")
update(town, false, "Sorting")
checkLine("Sorting")
local lead = worker.Scrapper
assert(lead:GetAttribute("LineStop") == 1 and lead:GetAttribute("Aisle3"), "missing porter route")
local function checkLead(taskName)
	env.workspace.CurrentCamera.CFrame = lead.UpperTorso.CFrame
	frame()
	local captionText = lead:GetAttribute("ResidentName") .. "  /  " .. taskName
	assert(lead.HumanoidRootPart.ResidentPlate.TextLabel.Text == captionText, "wrong shift task " .. taskName)
end
checkLead("Sorting")
for _, slot in camp:GetChildren() do
	if slot.Name == "Workshop" and slot.Scrapper ~= lead then
		assert(not slot.Scrapper:GetAttribute("LineStop"), "duplicate parcel")
	end
end
assert(caption(camp.Sorting) == "Sorting 5 / 3s", "missing sorting label")
update(town, false, "Processing", "Need hands")
checkLine("Processing", true)
assert(lead:GetAttribute("LineStop") == 2, "lost press on pause")
checkLead("Paused")
assert(math.abs(frame()) < 0.12, "paused porter kept reaching")
assert(
	not worker.Scrapper:GetAttribute("Working") and caption(press) == "Need hands",
	"blocked shift still working"
)
update(town, false, "Processing")
checkLine("Processing")
checkLead("Processing")
assert(worker.Scrapper:GetAttribute("Working") and caption(press) == "Processing 5 / 3s", "crew failed to restart")
local loaded = changes
enterprise.step(town)
update(town, false, "Packing")
checkLine("Packing")
checkLead("Packing")
local lifted = lead.LeftUpperArm.LeftShoulder.Transform
local opposite = lead.RightUpperArm.RightShoulder.Transform
assert(math.abs(lifted.UpVector.Z - opposite.UpVector.Z) < 0.055, "uneven packing lift")
replacement = rb.Instance.new("MeshPart")
replacement.CFrame = lead.UpperTorso.CFrame
porter = { index = 2, nextIndex = 3, box = true }
checkLead("Carrying")
assert(lead.LeftUpperArm.LeftShoulder.Transform == lifted, "duplicate fallback motion behind porter")
porter = { index = 3 }
checkLead("Packing")
replacement:Destroy()
replacement, porter = nil, nil
assert(lead:GetAttribute("LineStop") == 3, "missed packing")
assert(changes == loaded and camp.Press == press and caption(camp.Packing) == "Packing 5 / 2s", "rebuilt on countdown")
enterprise.step(town)
enterprise.step(town)
update(town)
assert(not lead:GetAttribute("LineStop"), "stale delivery")
assert(math.abs(frame()) < 0.12, "hands did not return to rest")
do
	local camera = env.workspace.CurrentCamera
	camera.CFrame = lead.UpperTorso.CFrame
	frame()
	local plate = lead.HumanoidRootPart.ResidentPlate
	assert(plate.Adornee == lead.UpperTorso and not plate.AlwaysOnTop and plate.MaxDistance == 18, "resident plate visibility")
	assert(plate.TextLabel.Text == lead:GetAttribute("ResidentName") .. "  /  Workshop", "wrong worker label")
	replacement = rb.Instance.new("MeshPart")
	replacement.CFrame = camera.CFrame
	frame()
	assert(plate.Adornee == replacement, "name did not follow premade worker")
	camera.CFrame = camera.CFrame + rb.Vector3.new(26, 0, 0)
	frame()
	assert(not lead.HumanoidRootPart:FindFirstChild("ResidentPlate"), "distant name retained")
	replacement:Destroy()
	replacement = nil
	camera.CFrame = lead.UpperTorso.CFrame
	frame()
	assert(lead.HumanoidRootPart.ResidentPlate.Adornee == lead.UpperTorso, "missing fallback name")
	camera.CFrame = rb.CFrame.identity
end
for _, actor in actors do
	removed.fire(actor)
end
assert(not lead.HumanoidRootPart:FindFirstChild("ResidentPlate"), "streamed worker left a name")
assert(not updateFrame, "animation callback leak")
assert(camp.Press == press and camp.Workshop == worker, "shift failed to stop")
assert(caption(camp.Warehouse) == "5 goods" and town.ammo == 15, "incorrect output")
-- Walk the actual approaches with the warehouse occupied. The porter
-- replaces the lead hand, so exclude that worker's stationary server rig.
do
	local center = lead:GetAttribute("Aisle2").Position
	for leg, target in {lead:GetAttribute("PostBasis"), lead:GetAttribute("Aisle1"), lead:GetAttribute("Aisle3")} do
		local direction = (target.Position - center).Unit
		for i = 0, 40 do
			local foot = center:Lerp(target.Position, i/40)
			assert(math.abs(required(foot.X, foot.Z).Y - foot.Y) < .2, "aisle crosses uneven ground")
			for _, box in fixed do
				if math.abs(center.X - box[2]) > box[4]+12 or math.abs(center.Z - box[3]) > box[5]+12 then
					continue
				end
				if box[7] and (box[7] == lead.Parent or not box[7].Parent) then
					continue
				end
				local dx = math.max(0,math.abs(foot.X-box[2])-box[4])
				local dz = math.max(0,math.abs(foot.Z-box[3])-box[5])
				assert(dx*dx + dz*dz > 1.2^2, "porter blocked by " .. box[1])
				if leg ~= 1 then
					local sign = if target.Position.X < center.X then -1 else 1
					local parcel = foot + direction * (1.5 * sign)
					local x = math.abs(parcel.X-box[2])-box[4]
					local z = math.abs(parcel.Z-box[3])-box[5]
					assert(x > .56*math.abs(direction.X)+1.06*math.abs(direction.Z)
						or z > .56*math.abs(direction.Z)+1.06*math.abs(direction.X), "crate clips " .. box[1])
				end
			end
		end
	end
end
local warehouse = camp.Warehouse
town.goods, town.shift, town.batch = 2, 1, 3
update(town)
assert(warehouse == camp.Warehouse and caption(warehouse) == "2 goods" and camp.Press, "running restore")
town.goods, town.shift, town.batch = 0, 0, 0
update(town)
assert(camp.Press == press and not camp:FindFirstChild("Warehouse"), "idle restore")
checkLine()
print("PASS permanent stations, shift countdown, stock, completion and restore without rebuilding workers")

town.turret = 1
update(town, true)
assert(#camp:GetChildren() == 34, "full camp missing both guards")
town.goods, town.shift, town.batch = 1, 3, 5
local colors = {}
for index, faction in pacts.list do
	local patientModel, courier = update(town, true, "Processing", nil, index)
	local title = faction.name .. " buyer"
	local buyer = camp[title]
	assert(not patientModel and courier == buyer.Scrapper, "wrong visiting buyer")
	assert(
		courier:GetAttribute("WorkerSkin") == "CourierStock" and courier:GetAttribute("BuyerFaction") == index,
		"missing courier mesh or wrong faction"
	)
	assert(courier:GetAttribute("PostRole") == title, "wrong buyer role")
	local stripe = courier:FindFirstChildWhichIsA("TextLabel", true).Livery
	assert(stripe.BackgroundColor3 == courier.UpperTorso.Color, "courier lost sponsor color")
	assert(
		not buyer.Scrapper:HasTag("AlliedWatch")
			and buyer.Scrapper:GetAttribute("WatchFaction") == nil
			and buyer.Scrapper:GetAttribute("WatchName") == nil,
		"buyer registered as allied watch"
	)
	assert(#camp:GetChildren() == 36 and caption(buyer) == title, "expected a single named buyer")
	assert(buyer.Scrapper:HasTag("CampCrew") and not buyer.Scrapper:GetAttribute("WalkFrom"), "visitor consumed worker")
	local color = tostring(buyer.Scrapper.UpperTorso.Color)
	assert(not colors[color], "buyer livery repeated")
	colors[color] = true
	local placed = changes
	update(town, true, "Processing", nil, index)
	assert(changes == placed and buyer == camp[title], "visitor rebuilt on unchanged order")
end
town.goods, town.shift, town.batch = 0, 0, 0
local _, departed = update(town, true)
assert(not departed and #camp:GetChildren() == 34, "buyer outstayed order")
print("PASS all seven buyers, livery, active camp clearance and departure")
town.eta = 60
update(town, true)
assert(camp:FindFirstChild("Gate sentry") and camp:FindFirstChild("Relief"), "missing hired or purchased guard")
assert(
	not camp:FindFirstChild("Driver") and camp:FindFirstChild("Wattz watch"),
	"driver doubled or pact patrol missing"
)
town.turret, town.eta = 0, 0
update(town, false)
assert(
	not camp:FindFirstChild("Gate sentry") and not camp:FindFirstChild("Relief") and camp:FindFirstChild("Driver"),
	"deployment cleanup"
)
local function count(name)
	local n = 0
	for _, slot in camp:GetChildren() do
		if slot.Name == name then
			n += 1
		end
	end
	return n
end
assert(count("Militia") == 4 and count("Driver") == 4 and count("Workshop") == 4, "worker role count")
assert(count("Cabin") == 3 and count("Water") == 3 and count("Sentry") == 2, "expanded housing, water or sentry count")
local priorShift = town.shift
town.shift = 15
local drone = camp.Sentry.Sentry
assert(drone:HasTag("FactoryDrone") and drone:GetAttribute("PostBasis"), "unplaced drone")
update(town, false, "Sorting")
local sortStop = drone:GetAttribute("AirStop")
assert(sortStop and drone:GetAttribute("ShiftMode") == 2, "no sorting motion")
update(town, false, "Processing")
local pressStop = drone:GetAttribute("AirStop")
assert(pressStop and pressStop ~= sortStop, "skipped the press")
update(town, false, "Packing")
assert(drone:GetAttribute("AirStop") ~= pressStop and drone:GetAttribute("ShiftMode") == 3, "no packing motion")
update(town, false, "Packing", "Need hands")
assert(not drone:GetAttribute("AirStop") and drone:GetAttribute("ShiftMode") == 1, "paused drone still working")
town.shift = priorShift
update(town)
local original = enterprise.layout(town)
local previous, previousSlot
for i = 11, 13 do
	town.plots = bit32.bor(original, 2 ^ (i - 1))
	town.reserve = 5
	local _, _, crate = update(town)
	local locker = camp.Reserve
	assert(count("Reserve") == 1 and locker.Crate and caption(locker) == "Reserve 5/30 scrap", "wrong locker")
	assert(crate == locker.Crate and crate:IsA("Model"), "wrong reserve target")
	assert(crate:FindFirstChildWhichIsA("BasePart"), "no physical anchor for locker prompts")
	assert(not previous or (previous ~= crate and not previous.Parent and not previousSlot.Parent), "stale reserve")
	local placed = changes
	town.reserve = 30
	assert(select(3, update(town)) == crate, "stock change replaced reserve target")
	assert(
		changes == placed and locker == camp.Reserve and caption(locker) == "Reserve 30/30 scrap",
		"locker rebuilt or stale"
	)
	previous, previousSlot = crate, locker
end
town.reserve, town.plots = 0, 0
assert(select(3, update(town)) == nil, "returned missing reserve")
assert(count("Reserve") == 0 and not previous.Parent, "reserve survived restore")
print("PASS one grounded reserve at each site, stock refresh, relocation and legacy cleanup")
local defaultCabin = camp.Cabin
local beforeMove = changes
town.plots = bit32.bor(28, bit32.lshift(28, 5))
update(town)
assert(
	not defaultCabin.Parent and changes == beforeMove + 4 and count("Cabin") == 3 and count("Water") == 3,
	"alternate sites"
)
town.plots = 0
update(town)
assert(changes == beforeMove + 8 and count("Cabin") == 3 and count("Water") == 3, "original plots")
local posts = { "Webb rescue", "Phantom rangers", "San Saba", "Wattz", "Ordo", "Comanche", "Sinkhole" }
local fixtures = { "OilBarrel", "StreetSignal", "Crate", "NewsRack", "Valve", "Tire", "Cistern" }
for _, code in { 1237, 3617, 4567, 5671, 6317, 7123 } do
	assert(pacts.valid(code), "test coalition unavailable")
	town.allies = code
	update(town)
	assert(#camp:GetChildren() == 30 + pacts.effects(code).robots, "wrong allied delivery count")
	local watched = 0
	for _, model in camp:GetDescendants() do
		if model:HasTag("AlliedWatch") then
			watched += 1
		else
			assert(
				not model:GetAttribute("WatchFaction") and not model:GetAttribute("WatchName"),
				"watch identity leaked"
			)
		end
	end
	assert(watched == 4, "wrong number of allied watches")
	local beforeRefresh = changes
	update(town)
	assert(changes == beforeRefresh, "unchanged watch was rebuilt")
	for i, name in posts do
		local post = camp:FindFirstChild(name .. " watch")
		if pacts.has(code, i) then
			assert(post and #post:GetChildren() == 2 and post.Scrapper:HasTag("CampCrew"), "missing station attendant")
			assert(
				caption(post) == pacts.list[i].name and post:FindFirstChild(fixtures[i]),
				"incorrect faction station"
			)
			local actor = post.Scrapper
			assert(
				actor:HasTag("AlliedWatch")
					and actor.ModelStreamingMode == rb.Enum.ModelStreamingMode.Atomic
					and actor:GetAttribute("WatchFaction") == i
					and actor:GetAttribute("WatchName") == pacts.list[i].name,
				"watch identity or streaming mismatch"
			)
			assert(#post[fixtures[i]]:GetChildren() <= 2, "fixture budget exceeded")
		else
			assert(not post, "stale station after coalition change")
		end
	end
end
print("PASS seven staffed stations, coalition rotation, fixture budget and clearance")
town.allies = 4
update(town)
local wattz = camp.Wattz
local watcher = camp["Wattz watch"].Scrapper
local ledger = rb.Instance.new("Folder")
ledger.Name = "CampLedger"
ledger.Parent = services.ReplicatedStorage
local function checkWatch(age, active, listening, bowed)
	ledger:SetAttribute("watchLossAt", if age then 33 - age else nil)
	ledger:SetAttribute("active", active)
	updateFrame(1 / 30)
	local arm = watcher.RightUpperArm.RightShoulder.Transform
	local head = watcher.Head.Neck.Transform
	assert((arm.UpVector.Z < -0.6) == listening, "watch radio gesture")
	assert((head.UpVector.Z > 0.3) == bowed, "watch head bow")
end
added.fire(watcher)
checkWatch(0, 0, false, false)
checkWatch(3, 0, true, false)
checkWatch(3, 1, false, false)
removed.fire(watcher)
added.fire(watcher)
checkWatch(9, 0, false, true)
checkWatch(nil, 0, false, false)
checkWatch(20, 0, false, false)
do
	local postRoot = watcher.HumanoidRootPart
	local home = watcher:GetAttribute("PostBasis")
	local initial = postRoot.CFrame
	local offset = home:ToObjectSpace(initial)
	local function checkFacing(expected, listening)
		for _ = 1, 30 do
			updateFrame(1 / 30)
		end
		local post = postRoot.CFrame * offset:Inverse()
		assert(post.Position:FuzzyEq(home.Position, 0.001), "watch left its post")
		assert((-post.LookVector):Dot(expected) > 0.999, "watch faced wrong lane")
		local arm = watcher.RightUpperArm.RightShoulder.Transform
		assert((arm.UpVector.Z < -0.6) == listening, "wrong watch signal")
	end
	ledger:SetAttribute("active", 5)
	ledger:SetAttribute("watchLane", 1)
	checkFacing(-rb.Vector3.xAxis, false)
	ledger:SetAttribute("SouthWatchAt", 32.2)
	checkFacing(rb.Vector3.zAxis, true)
	ledger:SetAttribute("EastWatchAt", 32.6)
	checkFacing(rb.Vector3.xAxis, true)
	removed.fire(watcher)
	assert(postRoot.CFrame:FuzzyEq(initial, 0.001), "stream-out left watch turned")
	ledger:SetAttribute("EastWatchAt", 29)
	ledger:SetAttribute("SouthWatchAt", 30)
	added.fire(watcher)
	checkFacing(-rb.Vector3.xAxis, false)
	ledger:SetAttribute("active", 0)
	checkFacing(-home.LookVector, false)
	ledger:SetAttribute("watchLane", 0)
	print("PASS watch priority, emergency override, newest lane, stream cleanup and expiry")
end
removed.fire(watcher)
assert(not updateFrame, "watch callback leak")
print("PASS watch overrun gesture, combat, streaming, restore and expiry")
local before = changes
town.allies = 47
update(town)
assert(changes == before + 3 and wattz == camp.Wattz and camp.Sinkhole.Drum, "water buyout replaced existing prop")
assert(camp["Wattz watch"].Scrapper == watcher, "existing watch replaced by new pact")
town.population, town.injured = 3, 1
town.workers, town.drivers, town.militia = 1, 1, 1
town.robots, town.allies, town.housing, town.water = 0, 0, 3, 3
update(town)
assert(not watcher.Parent, "old watch not removed")
for _, item in camp:GetDescendants() do
	assert(not item:HasTag("AlliedWatch"), "stale watch after wipe")
end
print("PASS atomic allied watch identity, buyer exclusion, stable refresh and removal")
assert(#camp:GetChildren() == 6 and count("Driver") == 0, "injured driver still visible")
town.injured = 0
update(town)
assert(#camp:GetChildren() == 7 and count("Driver") == 1, "recovered driver missing")
local driverName = camp.Driver.Scrapper:GetAttribute("ResidentName")
town.drivers, town.injured, town.recovery = 0, 1, 74
update(town)
assert(roster(3)[driverName] == "Recovery", "injured driver lost identity")
local patient = camp.Recovery.Scrapper
local bedside = patient:GetAttribute("PostBasis").Position
assert(patient:GetAttribute("PostRole") == "Recovery" and caption(camp.Recovery) == driverName .. "  /  1 injured  /  74s", "missing patient")
added.fire(patient)
env.workspace.CurrentCamera.CFrame = patient.UpperTorso.CFrame
updateFrame(1 / 30)
assert(not patient.HumanoidRootPart:FindFirstChild("ResidentPlate"), "name covered recovery status")
env.workspace.CurrentCamera.CFrame = rb.CFrame.identity
assert(patient.RightLowerArm.RightElbow.Transform.UpVector.Z < -0.7, "missing recovery pose")
removed.fire(patient)
town.recovery = 73
update(town)
assert(patient == camp.Recovery.Scrapper and caption(camp.Recovery) == driverName .. "  /  1 injured  /  73s", "rebuilt patient")
town.drivers, town.injured, town.recovery = 1, 0, 0
update(town, false, nil, false, nil, true)
assert(roster(3)[driverName] == "Driver", "treatment changed resident")
assert(not camp:FindFirstChild("Recovery") and camp.Driver.Scrapper:GetAttribute("WalkFrom") == bedside, "lost recovery walk")
-- One player treats without assigning. A second player assigns the free hand.
town.drivers, town.injured, town.recovery = 0, 1, 32
update(town)
town.injured, town.recovery = 0, 0
update(town)
assert(not camp:FindFirstChild("Recovery") and not camp:FindFirstChild("Driver"), "discharge assigned a post")
town.drivers = 1
update(town)
assert(roster(3)[driverName] == "Driver" and camp.Driver.Scrapper:GetAttribute("WalkFrom") == bedside, "split treatment lost bedside walk")
-- A recovering resident cannot be the one walking over from the cab.
town.militia, town.injured, town.recovery = 0, 1, 23
update(town)
local origin = camp.Driver.Scrapper:GetAttribute("PostBasis").Position
local waitingName = camp.Recovery.Scrapper:GetAttribute("ResidentName")
town.drivers, town.workers = 0, 2
update(town, false, nil, false, nil, false, "drivers")
assert(roster(3)[waitingName] == "Recovery", "shift cover displaced a patient")
local transferred = 0
for _, slot in camp:GetChildren() do
	if slot.Name == "Workshop" and slot.Scrapper:GetAttribute("WalkFrom") == origin then
		assert(slot.Scrapper:GetAttribute("ResidentName") == driverName, "shift cover renamed driver")
		transferred += 1
	end
end
assert(transferred == 1 and camp.Recovery and not camp:FindFirstChild("Driver"), "wrong relief worker")
town.drivers, town.workers, town.militia, town.injured, town.recovery = 1, 1, 1, 0, 0
update(town)
local guard = camp.Militia
local workerName = camp.Workshop.Scrapper:GetAttribute("ResidentName")
local released = camp.Workshop.Scrapper:GetAttribute("PostBasis").Position
town.workers = 0
update(town)
town.workers, town.drivers = 0, 2
update(town)
assert(
	guard == camp.Militia and count("Workshop") == 0 and count("Driver") == 2,
	"reassignment rebuilt unaffected posts"
)
print("Camp assignments, pact deliveries, restore and yard clearance passed")
local arrival
for _, slot in camp:GetChildren() do
	if slot:FindFirstChild("Scrapper") and slot.Scrapper:GetAttribute("WalkFrom") == released then
		arrival = slot.Scrapper
	end
end
assert(arrival, "transfer origin lost")
assert(arrival:GetAttribute("ResidentName") == workerName, "manual transfer renamed worker")
local destroyed = false
services.PathfindingService = {
	CreatePath = function()
		return {
			Status = rb.Enum.PathStatus.Success,
			ComputeAsync = function(self, a, b)
				assert(a == released and b == arrival:GetAttribute("PostBasis").Position, "wrong path endpoints")
				self.route = { { Position = a }, { Position = (a + b) * 0.5 }, { Position = b } }
			end,
			GetWaypoints = function(self)
				return self.route
			end,
			Destroy = function()
				destroyed = true
			end,
		}
	end,
}
local pelvis = arrival.HumanoidRootPart
local finish = pelvis.CFrame
added.fire(arrival)
updateFrame(1 / 30)
assert(destroyed and (pelvis.CFrame.Position - finish.Position).Magnitude > 4, "worker skipped transfer")
local hip = arrival.LeftUpperLeg.LeftHip
assert(math.abs(hip.Transform.UpVector.Z) > 0.03, "legs did not move")
for _ = 1, 240 do
	updateFrame(1 / 30)
end
assert(
	pelvis.CFrame.Position:FuzzyEq(finish.Position, 0.001) and hip.Transform == rb.CFrame.identity,
	"worker missed post"
)
removed.fire(arrival)
assert(not updateFrame, "arrival callback leaked")
-- Reverse the shift after a few steps. Hold the new path request to check
-- the visible position while the client waits for navigation.
local originalPath = services.PathfindingService.CreatePath
added.fire(arrival)
for _ = 1, 18 do
	updateFrame(1 / 30)
end
local departureTime = arrival:GetAttribute("WalkStart")
local destination = arrival:GetAttribute("PostBasis").Position
local intermediate = released:Lerp(destination, 4.8 / (destination - released).Magnitude)
removed.fire(arrival)
town.drivers, town.workers = 1, 1
update(town)
local reverse = camp.Workshop.Scrapper
assert(reverse:GetAttribute("PriorWalk") == departureTime, "lost interrupted walk")
local scheduled
local spawnNow = env.task.spawn
env.task.spawn = function(fn, ...)
	local args = table.pack(...)
	scheduled = function()
		fn(table.unpack(args, 1, args.n))
	end
end
local from
services.PathfindingService.CreatePath = function()
	local path = originalPath()
	path.ComputeAsync = function(self, a, b)
		from = a
		self.route = { { Position = a }, { Position = b } }
	end
	return path
end
local torso = reverse.HumanoidRootPart
local home = torso.CFrame
added.fire(reverse)
updateFrame(1 / 30)
assert((torso.CFrame.Position - home.Position).Magnitude < 5, "snapped to abandoned destination")
scheduled()
assert(from:FuzzyEq(intermediate, 0.01), "new route ignored actual walking position")
for _ = 1, 30 do
	updateFrame(1 / 30)
end
assert(torso.CFrame.Position:FuzzyEq(home.Position, 0.001), "reversed walk missed home")
removed.fire(reverse)
env.task.spawn = spawnNow
services.PathfindingService.CreatePath = originalPath
town.drivers, town.workers = 2, 0
update(town)
for _, slot in camp:GetChildren() do
	if slot.Name == "Driver" and slot.Scrapper:GetAttribute("ResidentName") == workerName then
		arrival = slot.Scrapper
	end
end
pelvis = arrival.HumanoidRootPart
finish = pelvis.CFrame
print("PASS interrupted reassignment and delayed navigation")
local oldStart = arrival:GetAttribute("WalkStart")
added.fire(arrival)
updateFrame(1 / 30)
assert(not pelvis.CFrame.Position:FuzzyEq(finish.Position, 0.001), "no walk to interrupt")
arrival:SetAttribute("WalkStart", nil)
updateFrame(1 / 30)
assert(pelvis.CFrame.Position:FuzzyEq(finish.Position, 0.001), "restore did not cancel active walk")
removed.fire(arrival)
arrival:SetAttribute("WalkStart", oldStart)
services.PathfindingService.CreatePath = function()
	return {
		ComputeAsync = function()
			error("no path")
		end,
		Destroy = function()
			destroyed = true
		end,
	}
end
destroyed = false
added.fire(arrival)
updateFrame(1 / 30)
assert(destroyed and pelvis.CFrame.Position:FuzzyEq(finish.Position, 0.001), "failed path stranded crew")
removed.fire(arrival)
print("PASS post transfer, walking, arrival and cleanup")
local departing = roster(3)
local guardName = camp.Militia.Scrapper:GetAttribute("ResidentName")
town.eta = 20
update(town)
assert(roster(1)[guardName] == "Militia", "dispatch renamed guard")
assert(count("Driver") == 0, "drivers remained in camp on dispatch")
local releasedGuard = camp.Militia.Scrapper:GetAttribute("PostBasis").Position
town.militia = 0
update(town)
town.eta = 0
update(town)
local farmers = 0
for _, slot in camp:GetChildren() do
	if slot.Name == "Driver" then
		local shoulder = slot.Scrapper:GetAttribute("WalkFrom")
		if slot.Scrapper:GetAttribute("WorkerSkin") == "DriverFarmer" then
			farmers += 1
			assert(shoulder and (shoulder - required(-48, 109)).Magnitude < .01 and slot.Scrapper:GetAttribute("WalkStart"), "missing depot return")
			local post = slot.Scrapper:GetAttribute("PostBasis").Position
			for i = 0, 32 do
				local foot = shoulder:Lerp(post, i / 32)
				for _, box in fixed do
					if box[7] and (box[7] == slot or not box[7].Parent) then
						continue
					end
					local dx = math.max(0, math.abs(foot.X - box[2]) - box[4])
					local dz = math.max(0, math.abs(foot.Z - box[3]) - box[5])
					assert(dx*dx + dz*dz > 1.2^2, "driver blocked by " .. box[1])
				end
			end
		else
			assert(not shoulder, "returning driver consumed free hand")
		end
	end
end
assert(farmers == 1 and count("Driver") == 2, "wrong returning crew")
for name in roster(2) do
	assert(departing[name] == "Driver", "dispatch replaced driver")
end
town.workers = 1
update(town)
assert(roster(3)[guardName] == "Workshop", "returning driver took guard identity")
assert(camp.Workshop.Scrapper:GetAttribute("WalkFrom") == releasedGuard, "lost guard during caravan")
town.drivers = 1
update(town)
local lastEpoch = camp.Workshop.Scrapper:GetAttribute("LineEpoch")
resetTransfers()
town.drivers, town.militia = 0, 1
update(town)
assert(camp.Workshop.Scrapper:GetAttribute("LineEpoch") == lastEpoch + 1, "stale workshop delivery")
assert(not camp.Workshop.Scrapper:GetAttribute("WalkStart"), "old walk replayed on restore")
assert(not camp.Militia.Scrapper:GetAttribute("WalkFrom"), "restored guard inherited driver position")
town.drivers = 1
update(town)
assert(not camp.Driver.Scrapper:GetAttribute("WalkFrom"), "pre-restore post leaked into next assignment")
roster(3)
print("PASS resident names, injury, bedside treatment, cover, reassignment and caravan return")
print("PASS lead driver, caravan return and checkpoint transfer isolation")

-- Exercise the same snapshot hook the party checkpoint uses, including a
-- victory that changes the head count before the next visible crew update.
local round = require("../fresh/Round")
local party, state = enterprise.new(), round.new()
local codes = enterprise.codec(party, round, snapshot)
resetTransfers()
update(party)
local legacy = codes.save(state)
assert(legacy == round.save(state), "untouched crew upgraded legacy code")
local originalCrew = roster(3)
local firstGuard = camp.Militia.Scrapper:GetAttribute("ResidentName")
local originalWorker = camp.Workshop.Scrapper:GetAttribute("ResidentName")
local originalDriver = camp.Driver.Scrapper:GetAttribute("ResidentName")
party.workers, party.militia = 0, 2
update(party)
party.drivers, party.workers = 0, 1
update(party)
party.militia, party.drivers = 1, 1
update(party)
assert(roster(3)[originalDriver] == "Workshop", "driver never reached workshop")
enterprise.breach(party, 1)
party.housing, party.water, party.population = 6, 6, 4
local saved = codes.save(state)
assert(saved:match("^STR15%-"), "pre-refresh roster missing")
local function resume(code)
	codes.restore(state, assert(codes.load(code), "bad crew save"))
	resetTransfers()
	update(party)
	assert(codes.save(state) == code, "crew order drift")
end
resume(legacy)
for name, job in originalCrew do
	assert(roster(3)[name] == job, "legacy reset leaked a reassignment")
end
resume(saved)
local restored = roster(3)
local desk = deskNames()
assert(desk.crewPatient == originalDriver and desk.crewDrivers == originalWorker, "desk mixed up patient and driver")
assert(desk.crewMilitia == firstGuard and desk.crewWorkers == "" and desk.crewFree ~= "", "desk missing available hand")
assert(restored[firstGuard] == "Militia" and restored[originalWorker] == "Driver", "restored wrong posts")
assert(restored[originalDriver] == "Recovery", "lost the injured worker")
party.injured, party.recovery, party.workers = 0, 0, 1
update(party, false, nil, false, nil, true)
assert(roster(3)[originalDriver] == "Workshop", "treated a different resident after reload")
party.workers = 2
update(party)
local crew = roster(4)
assert(deskNames().crewWorkers == originalDriver .. ", " .. desk.crewFree and deskNames().crewFree == "", "wrong assignment order")
for name, job in crew do
	if not originalCrew[name] then
		assert(job == "Workshop", "new arrival lost free place")
	end
end
print("PASS live crew snapshot before refresh, returning patients, new arrivals and legacy reset")

enterprise.clear(party, 6)
party.goods = 1
assert(enterprise.work(party, state, "dispatch", 1, { 2800, 4100, 5800, 3050 }), "dispatch failed")
update(party)
local payment = party.payout
assert(deskNames().crewDrivers == originalWorker, "missing away driver")
local trip = codes.save(state)
resume(legacy)
resume(trip)
assert(not camp:FindFirstChild("Driver") and party.eta > 0, "driver returned early")
for _ = 1, party.eta do
	enterprise.step(party)
end
update(party)
assert(party.caps == payment and roster(4)[originalWorker] == "Driver", "wrong driver or payment")
resume(codes.save(state))
enterprise.step(party)
assert(party.caps == payment, "duplicate delivery after restore")
print("PASS absent caravan driver, correct return and single settlement across reload")
