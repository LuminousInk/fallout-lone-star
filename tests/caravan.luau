local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local V = rb.Vector3.new
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local source = bank.Pickup
local function signal()
	local s = {}
	function s:Connect(fn)
		assert(not self.fire, "connection leak")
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
local etaChanged, heartbeat = signal(), signal()
local changes = { eta = etaChanged, cargo = signal(), trip = signal(), freight = signal(), crewDrivers = signal() }
local root = { Destroying = signal() }
local attributes = { crewDrivers = "Wren, Ellis" }
local ledger = {
	Destroying = signal(),
	GetAttribute = function(_, key)
		return attributes[key]
	end,
	GetAttributeChangedSignal = function(_, key)
		return assert(changes[key], "manifest binding")
	end,
}
local position = V(900, 10, 0)
local character = {
	Parent = root,
	GetPivot = function()
		return rb.CFrame.new(position)
	end,
}
local truck, pose, deferred
local function clone()
	assert(not truck, "clone survived teardown")
	local body = source:Clone()
	truck = {
		FloorPanel = body.FloorPanel,
		SetAttribute = function(_, key, value)
			body:SetAttribute(key, value)
		end,
		GetAttribute = function(_, key)
			return body:GetAttribute(key)
		end,
		AddTag = function(self, tag)
			assert(not self.Parent and tag == "StaffedCaravan", "late rider tag")
			assert(body:GetAttribute("CrewNames") == attributes.crewDrivers, "unassigned cab")
			assert(body:GetAttribute("CaravanFrame") == body.FloorPanel.CFrame, "wrong chassis origin")
			assert(body:GetAttribute("CaravanScale") == 0.82, "wrong rider scale")
			body:AddTag(tag)
		end,
		HasTag = function(_, tag)
			return body:HasTag(tag)
		end,
		GetDescendants = function()
			return body:GetDescendants()
		end,
		ScaleTo = function(_, n)
			assert(n == 0.82, "incorrect vehicle scale")
			body.FloorPanel.CFrame = rb.CFrame.new(body.FloorPanel.CFrame.Position * n)
		end,
		PivotTo = function(_, cf)
			pose = cf
		end,
		Destroy = function()
			body:Destroy()
			truck = nil
		end,
	}
	return truck
end
local services = {
	ReplicatedStorage = rb.Instance.new("Folder"),
	ServerStorage = {
		Salvage = {
			Scrapper = bank.Scrapper,
			Pickup = {
				Clone = clone,
				GetAttribute = function(_, key)
					return source:GetAttribute(key)
				end,
			},
		},
	},
	RunService = { Heartbeat = heartbeat },
	Players = {
		GetPlayers = function()
			return { { Character = character } }
		end,
	},
}
local env = table.clone(rb)
local now = 0
env.os = {
	clock = function()
		return now
	end,
}
env.game = {
	GetService = function(_, key)
		return services[key]
	end,
}
env.task = {
	defer = function(fn)
		deferred = fn
	end,
}
local install = luau.load(fs.readFile("fresh/Caravan.luau"), { environment = env })()
local ready = false
local panels = {}
local g = {
	finishCaravan = function(panel)
		assert(not panel:IsDescendantOf(source), "modified shared pickup")
		panels[panel.Name] = (panels[panel.Name] or 0) + 1
	end,
	sample = function(x, z)
		assert(position.X < 800, "distant ground query")
		if ready then
			return V(x, 10 + x * 0.1, z), rb.Vector3.yAxis, rb.Enum.Material.Asphalt
		end
	end,
}
local path = { { x = 0, z = 0, at = 0 }, { x = 50, z = 0, at = 50 }, { x = 50, z = 50, at = 100 } }
local loads, unloads, product = 0, 0, nil
local alternate = { {x=0,z=0,at=0}, {x=0,z=150,at=150} }
install(root, g, ledger, { path, alternate }, function(body, units, kind)
	assert(units == 1, "automated trip used hauler capacity")
	product = kind
	assert(body == truck, "lost freight carrier")
	loads += 1
	return {
		Destroy = function()
			unloads += 1
		end,
	}
end)
assert(not truck and not heartbeat.fire, "idle heartbeat")
local replica = services.ReplicatedStorage
local template = replica.CaravanRider
assert(template ~= bank.Scrapper and #template:GetChildren() == 15, "missing premade rider")
assert(template.Head.CFrame == bank.Scrapper.Head.CFrame, "modified rider template")
local function tick(eta, marker)
	attributes.eta = eta
	etaChanged.fire()
	attributes.freight, attributes.trip, attributes.caravan = 1, 5, marker
	deferred()
end
tick(5, V(0, 0, 0))
assert(not truck and not heartbeat.fire, "outside visibility")
position = V(0, 10, 0)
tick(4, V(40, 0, 0))
assert(not truck and not heartbeat.fire, "ground missing")
ready = true
tick(5, V(0, 0, 0))
assert(truck.Parent == root and pose.Y == 10, "missing grounded pickup")
assert(truck:HasTag("StaffedCaravan"), "missing rider tag")
for _, key in { "VehicleSeat", "SeatFR", "SeatRL", "SeatRR" } do
	assert(truck:GetAttribute(key) == source:GetAttribute(key), "lost original seat " .. key)
end
local previous = heartbeat.fire
attributes.crewDrivers = "Dalton"
changes.crewDrivers.fire()
assert(truck:GetAttribute("CrewNames") == "Dalton" and previous == heartbeat.fire, "same ETA driver change")
assert(panels.roof == 1 and panels.glass == 1 and panels.body == 1, "caravan missing finish or repainted on roster change")
for _, p in truck:GetDescendants() do
	assert(
		p:IsA("BasePart") and p.Anchored and not p.CanCollide and not p.CanQuery and not p.CanTouch,
		"unsecured body"
	)
end
heartbeat.fire(0.5)
assert(
	math.abs(pose.X - 20) < 0.001 and math.abs(pose.Y - 12) < 0.001 and pose.LookVector.X > 0.98,
	"axle interpolation"
)
tick(4, V(40, 0, 0))
heartbeat.fire(0.5)
assert(pose.X == 50 and pose.Z == 10 and pose.LookVector.Z > 0.99, "corner direction")
tick(3, V(50, 0, 30))
heartbeat.fire(0.5)
assert(pose.Z == 50 and loads == 1 and unloads == 1, "cargo not unloaded at buyer")
heartbeat.fire(0.5)
assert(not heartbeat.fire and math.abs(pose.Z - 30) < 0.001 and pose.LookVector.Z < -0.99, "buyer turnaround")
tick(2, V(50, 0, 30))
ready = false
local before, lastPose = truck, pose
heartbeat.fire(0.1)
assert(truck == before and pose == lastPose, "transient miss discarded truck")
ready = true
now += 0.1
heartbeat.fire(0.1)
assert(truck == before and pose ~= lastPose, "ground recovery failed")
ready = false
heartbeat.fire(0.1)
now += 0.4
heartbeat.fire(0.4)
assert(not truck and not heartbeat.fire, "unsafe tile")
ready = true
tick(1, V(40, 0, 0))
assert(pose.LookVector.X < -0.98 and loads == 1, "return trip must be empty")
tick(0, nil)
assert(not truck and not heartbeat.fire, "leftover truck")
assert(replica.CaravanRider == template and #replica:GetChildren() == 1, "duplicate rider template")
tick(3, V(50, 0, 30))
assert(truck and math.abs(pose.Z - 30) < 0.001, "failed restore")
attributes.cargo, attributes.freight, attributes.caravan = 2, 2, V(0, 0, 120)
changes.freight.fire()
local queued = deferred
changes.cargo.fire()
assert(queued == deferred, "duplicate deferred restore")
deferred()
assert(product == 2 and pose.Position.Z == 120 and pose.LookVector.Z > .98, "same ETA route restore")
attributes.cargo = 3
changes.cargo.fire()
deferred()
assert(product == 3, "ore restore left barrels")
attributes.trip = 6
attributes.caravan = V(0,0,150)
changes.trip.fire()
deferred()
assert(pose.LookVector.Z < -.98 and loads == unloads, "same ETA return left cargo")
etaChanged.fire()
root.Destroying.fire()
deferred()
assert(#replica:GetChildren() == 0 and bank.Scrapper.Parent == bank, "rider cleanup")
assert(not truck and not heartbeat.fire and not etaChanged.fire and not ledger.Destroying.fire, "leaked signal")
for _, event in changes do
	assert(not event.fire, "leaked contract listener")
end
print("Caravan visibility, road bends, suspension, turnaround, restore and teardown passed")
