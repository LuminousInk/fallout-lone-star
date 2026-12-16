local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local env = table.clone(rb)
local F = rb.CFrame
local kit = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local truck = kit.Pickup:Clone()
local storage = rb.Instance.new("Folder")
local function signal()
	local s = {}
	function s:Connect(fn)
		assert(not self.fire, "duplicate binding")
		self.fire = fn
		return { Disconnect = function()
			self.fire = nil
		end }
	end
	s.Once = s.Connect
	return s
end
local heartbeat, added, removed, stop = signal(), signal(), signal(), signal()
local camera = { CFrame = F.identity }
local player = {}
local services = {
	Players = { LocalPlayer = player },
	RunService = { Heartbeat = heartbeat },
	ReplicatedStorage = storage,
	CollectionService = {
		GetInstanceAddedSignal = function() return added end,
		GetInstanceRemovedSignal = function() return removed end,
		GetTagged = function(_, tag)
			assert(tag == "StaffedCaravan", "wrong tag")
			return { truck }
		end,
	},
}
env.workspace = { CurrentCamera = camera }
env.game = { GetService = function(_, k)
	return services[k]
end }
env.script = { Destroying = stop, Parent = { WaitForChild = function(_, name)
	assert(name == "CaravanSeat", "wrong seat module")
	return luau.load(fs.readFile("cab/CaravanSeat.luau"), { environment = env })()
end } }
env.require = function(m)
	return m
end
local moves = 0
rb.implementMethod("Model", "ScaleTo", function(model, scale)
	assert(math.abs(scale - 0.82) < 0.001, "wrong pickup scale")
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Size *= scale
			part.CFrame = part.CFrame.Rotation + part.CFrame.Position * scale
		end
	end
end)
rb.implementMethod("Model", "PivotTo", function(model, frame)
	moves += 1
	local delta = frame * model.WorldPivot:Inverse()
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CFrame = delta * part.CFrame
		end
	end
	model.WorldPivot = frame
end)
truck:ScaleTo(0.82)
local floor = truck.FloorPanel
local offset = floor.CFrame
truck:SetAttribute("CaravanFrame", offset)
truck:SetAttribute("CaravanScale", 0.82)
truck:SetAttribute("CrewNames", "Marisol, Teodoro, Ellis, Nadine")
luau.load(fs.readFile("cab/CaravanRiders.client.luau"), { environment = env })()
local function crew()
	return truck:FindFirstChild("Caravan crew")
end
heartbeat.fire()
assert(not crew(), "riders before template")
local source = kit.Scrapper:Clone()
source.Name = "CaravanRider"
source.Parent = storage
heartbeat.fire()
local party = crew()
assert(party and #party:GetChildren() == 4, "missing full caravan")
local head = party.Marisol.Head.CFrame
heartbeat.fire()
assert(moves == 1, "static riders moved")
local slope = F.new(41, 10, 53) * F.Angles(0.19, 1.1, -0.14)
floor.CFrame = slope * offset
heartbeat.fire()
assert(crew() == party and party.Marisol.Head.CFrame.Position:FuzzyEq((slope * head).Position, 0.001), "cab drift")
local passenger = party.Teodoro.Head
local rest = passenger.CFrame
player.Character = rb.Instance.new("Model")
local target = rb.Instance.new("Part")
target.Name = "Head"
target.CFrame = rest * F.new(16, 0, -9)
target.Parent = player.Character
heartbeat.fire(0.1)
local function alignment()
	local bearing = (target.CFrame.Position - rest.Position).Unit
	return passenger.CFrame.LookVector:Dot(bearing) - rest.LookVector:Dot(bearing)
end
assert(alignment() > 0.1, "passenger turned away from front-right escort")
assert(party.Marisol.Head.CFrame.LookVector:FuzzyEq((slope * head).LookVector, 0.001), "distracted driver")
target.CFrame = rest * F.new(-9, 0, -12)
heartbeat.fire(0.4)
assert(alignment() > 0.1, "missed front-left escort")
target.CFrame = rest * F.new(8, 0, 12)
heartbeat.fire(0.4)
assert(passenger.CFrame.LookVector:FuzzyEq(rest.LookVector, 0.001), "tracking through back of seat")
target.CFrame = rest * F.new(16, 0, 0)
heartbeat.fire(0.1)
assert(alignment() > 0.1, "missed side window")
player.Character = nil
heartbeat.fire(0.2)
assert(passenger.CFrame.LookVector:FuzzyEq(rest.LookVector, 0.001), "passenger never faced forward")
truck:SetAttribute("CrewNames", "Ellis")
heartbeat.fire()
assert(not party.Parent and #crew():GetChildren() == 1 and crew().Ellis, "wrong replacement")
camera.CFrame = F.new(400, 0, 0)
heartbeat.fire()
assert(not crew(), "distant riders")
camera.CFrame = slope
heartbeat.fire()
assert(crew() and crew().Ellis, "crew did not return")
removed.fire(truck)
assert(not heartbeat.fire and not crew(), "unloaded crew")
added.fire(truck)
heartbeat.fire()
assert(crew(), "returning truck empty")
stop.fire()
assert(not crew() and not heartbeat.fire and not added.fire and not removed.fire, "crew teardown")
print("PASS four named riders, late template, scaled chassis, slope, crew swap, distance and teardown")
