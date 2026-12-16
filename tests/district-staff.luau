local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local F = rb.CFrame
local template = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1].Scrapper
local world = rb.Instance.new("Workspace")
local camera = rb.Instance.new("Camera")
camera.Name = "CurrentCamera"
camera.Parent = world
world.CurrentCamera = camera
local base = F.new(5210, 60, -3280) * F.Angles(0, 1.4, 0)
camera.CFrame = base
rb.implementMethod("Model", "GetPivot", function(model)
	return model.WorldPivot
end)
local function signal()
	local s = {}
	function s:Connect(fn)
		assert(not self.fire, "duplicate listener")
		self.fire = fn
		return {
			Disconnect = function()
				self.fire = nil
			end,
		}
	end
	s.Once = s.Connect
	return s
end
local add, remove, pulse, shutdown = signal(), signal(), signal(), signal()
local function actor(name)
	local model = template:Clone()
	local cf = if name == "Ward patient" then base * F.Angles(-math.pi / 2, 0, 0) else base
	for _, limb in model:GetChildren() do
		limb.CFrame = cf * limb.CFrame
	end
	model.WorldPivot = cf
	model:SetAttribute("DistrictRole", name)
	model.Parent = world
	return model
end
local human = { Health = 100 }
local root = { Position = (base * F.new(0, 4, 24)).Position }
local visitor = {
	FindFirstChild = function()
		return root
	end,
	FindFirstChildOfClass = function()
		return human
	end,
}
local initial = actor("Lookout")
local storage = rb.Instance.new("Folder")
local ledger = rb.Instance.new("RemoteEvent")
ledger.Name, ledger.Parent = "CampLedger", storage
local services = {
	ReplicatedStorage = storage,
	Players = { LocalPlayer = { Character = visitor } },
	RunService = { Heartbeat = pulse },
	CollectionService = {
		GetTagged = function(_, tag)
			assert(tag == "DistrictStaff", "wrong roster")
			return { initial }
		end,
		GetInstanceAddedSignal = function()
			return add
		end,
		GetInstanceRemovedSignal = function()
			return remove
		end,
	},
}
local env = table.clone(rb)
env.game = {
	GetService = function(_, key)
		return services[key]
	end,
}
env.workspace = world
local appearances = {}
local look = {
	update = function(a, model, stock, time, distance, yaw, age)
		assert(a.basis == model.WorldPivot and distance < 140, "appearance origin")
		appearances[model] = { stock = stock, yaw = yaw, age = age }
	end,
	release = function(a)
		appearances[a.joints.Head.limb.Parent] = nil
	end,
}
env.require = function(m)
	assert(m == look, "unexpected dependency")
	return m
end
env.script = { Destroying = shutdown, Parent = { DistrictLook = look } }
luau.load(fs.readFile("cab/DistrictStaff.client.luau"), { environment = env })()
local function close(a, b)
	return a.Position:FuzzyEq(b.Position, 0.004) and a.UpVector:FuzzyEq(b.UpVector, 0.003)
end
local function original(model, limb)
	return model.WorldPivot * template[limb].CFrame
end
pulse.fire(0.1)
assert(not close(initial.Head.CFrame, original(initial, "Head")), "missed existing crew")
remove.fire(initial)
assert(not pulse.fire, "idle connection")
local late = actor("Evacuee 2")
late:SetAttribute("DistrictRole", nil)
add.fire(late)
pulse.fire(0.1)
late:SetAttribute("DistrictRole", "Evacuee 2")
late.WorldPivot = F.new()
pulse.fire(0.6)
assert(not appearances[late], "loaded from a temporary origin")
late.WorldPivot = base
pulse.fire(0.6)
assert(appearances[late] and appearances[late].stock == "VendorStock3", "late civilian never loaded")
remove.fire(late)
assert(not pulse.fire, "streamed actor retained a heartbeat")
local civilians = {
	Traveler = "VendorStock1", Arrival = "VendorStock2",
	["Evacuee 1"] = "VendorStock4", ["Evacuee 2"] = "VendorStock3",
	["Freight porter"] = "SorterStock", Loader = "MechanicStock",
}
local roles = {
	"Ward patient",
	"Ward medic",
	"Dock operator",
	"Recorder examiner",
	"Fleet mechanic",
	"Evacuee 1",
	"Evacuee 2",
	"Lookout",
	"Courier",
	"Radio operator",
	"Loader",
	"Sorter",
	"Tank operator",
	"Dispatcher",
	"Marshal",
	"Tire hand",
	"Freight porter",
	"Shipping clerk",
	"Attendant",
	"Traveler",
	"Arrival",
}
for _, name in roles do
	local m = actor(name)
	add.fire(m)
	assert(pulse.fire, "unrecognized " .. name)
	local moving = false
	local hand = m.RightHand
	local maxRaise = 0
	for i = 1, 45 do
		pulse.fire(0.1)
		local rest = original(m, "UpperTorso")
		if not close(m.UpperTorso.CFrame, rest) then
			moving = true
		end
		assert(close(m.LeftFoot.CFrame, original(m, "LeftFoot")), "sliding foot " .. name)
		local gap = (m.RightLowerArm.CFrame.Position - hand.CFrame.Position).Magnitude
		assert(gap > 0.68 and gap < 1, "detached wrist " .. name)
		if name == "Ward patient" then
			assert((rest.Position - m.UpperTorso.CFrame.Position).Magnitude < 0.03, "patient lifted off bed")
		elseif name == "Marshal" then
			if i == 5 then
				assert(hand.CFrame.Y < base.Y + 3.1, "signaled to pedestrian")
				human.SeatPart = rb.Instance.new("VehicleSeat")
			end
			maxRaise = math.max(maxRaise, hand.CFrame.Y - base.Y)
		elseif name == "Dock operator" and i == 20 then
			assert(hand.CFrame.Y > base.Y + 3, "operator idle during orders")
			m:SetAttribute("PriorityOrders", 0)
		end
	end
	if name == "Marshal" then
		assert(maxRaise > 4.9, "marshal missed driver")
		human.SeatPart = nil
	elseif name == "Dock operator" then
		assert(hand.CFrame.Y < base.Y + 3, "operator continued after last order")
	end
	assert(moving, "no pose for " .. name)
	if civilians[name] then
		assert(appearances[m].stock == civilians[name], "missing civilian for " .. name)
	elseif name == "Ward patient" or name == "Marshal" then
		assert(not appearances[m], "special animation replaced")
	elseif name == "Radio operator" then
		assert(appearances[m].stock == "SignalStock", "wrong appearance for " .. name)
	elseif name == "Tank operator" then
		assert(appearances[m].stock == "FireStock", "wrong appearance for " .. name)
	elseif name == "Sorter" then
		assert(appearances[m].stock == "SorterStock", "wrong appearance for " .. name)
	elseif name == "Attendant" then
		assert(appearances[m].stock == "ChefStock", "missing Sinkhole attendant")
	elseif name == "Dispatcher" then
		assert(appearances[m].stock == "DispatcherStock", "missing Comanche dispatcher")
	elseif name == "Courier" then
		assert(appearances[m].stock == "CourierStock", "missing courier")
	elseif name == "Recorder examiner" then
		assert(appearances[m].stock == "PilotStock", "missing pilot")
	elseif name == "Dock operator" then
		assert(appearances[m].stock == "OperatorStock" and appearances[m].age == nil, "dock shift continued")
	end
	camera.CFrame = F.identity
	pulse.fire(0.1)
	assert(not appearances[m], "appearance retained out of range")
	for _, limb in m:GetChildren() do
		assert(close(limb.CFrame, original(m, limb.Name)), "stale distant pose " .. name)
	end
	camera.CFrame = base
	pulse.fire(0.1)
	remove.fire(m)
	assert(not pulse.fire and close(m.Head.CFrame, original(m, "Head")), "unload " .. name)
	m:Destroy()
end
local clerk = actor("Shipping clerk")
clerk:SetAttribute("DistrictFaction", 7)
root.Position = (base * F.new(3, 4, 8)).Position
ledger:SetAttribute("trust7", 3)
add.fire(clerk)
for _ = 1, 6 do
	pulse.fire(0.1)
end
local function facing()
	return base:VectorToObjectSpace(clerk.Head.CFrame.LookVector)
end
local greeted = facing()
assert(appearances[clerk].stock == "ClerkStock" and appearances[clerk].age < 1, "missed greeting")
assert(greeted.X > 0.2 and greeted.Y < -0.2, "missing trusted greeting")
for _ = 1, 20 do
	pulse.fire(0.1)
end
assert(math.abs(facing().Y) < 0.06, "repeating greeting")
ledger:SetAttribute("feud7", true)
pulse.fire(0.1)
assert(facing().X < -0.45, "rival still greeted")
for _ = 1, 5 do
	pulse.fire(0.1)
end
assert(appearances[clerk].age == nil and appearances[clerk].yaw < 0, "rival gesture")
remove.fire(clerk)
assert(not appearances[clerk], "stale appearance")
add.fire(initial)
pulse.fire(0.1)
shutdown.fire()
assert(not add.fire and not remove.fire and not pulse.fire, "leaked callback")
print("PASS", #roles, "district roles, patient support, marshal, exhausted orders, distance and cleanup")
