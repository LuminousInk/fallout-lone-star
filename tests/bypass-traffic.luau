local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local env = table.clone(rb)
local F = rb.CFrame
local truck = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1].Pickup
local offset = F.new(0.4, 3, -0.9) * F.Angles(0, 0.35, 0)
local origin = F.new(12, 7, 45)
local midpoint = F.new(14, 8, 24) * F.Angles(0.07, -0.06, 0.04)
local parked = F.new(16, 9, 4)
local floor = truck.FloorPanel
local localFloor = floor.CFrame
floor.CFrame = parked * localFloor
truck.WorldPivot = parked * offset
truck:SetAttribute("BypassFloor", localFloor)
truck:SetAttribute("BypassStartAt", 10)
truck:SetAttribute("BypassSeconds", 4)
truck:SetAttribute("BypassCount", 3)
truck:SetAttribute("BypassPath1", origin)
truck:SetAttribute("BypassPath2", midpoint)
local moves = 0
rb.implementMethod("Model", "GetPivot", function(model)
	return model.WorldPivot
end)
rb.implementMethod("Model", "PivotTo", function(model, cf)
	local delta = cf * model.WorldPivot:Inverse()
	floor.CFrame = delta * floor.CFrame
	model.WorldPivot = cf
	moves += 1
end)
local function at(basis)
	local expected = basis * localFloor
	assert(floor.CFrame.Position:FuzzyEq(expected.Position, 0.001), "floor displaced")
	assert(floor.CFrame.LookVector:FuzzyEq(expected.LookVector, 0.001), "orientation drift")
end
local function signal()
	local s = {}
	function s:Connect(fn)
		assert(not s.fire, "duplicate binding")
		s.fire = fn
		return { Disconnect = function()
			s.fire = nil
		end }
	end
	s.Once = s.Connect
	return s
end
local heartbeat, added, removed, stop = signal(), signal(), signal(), signal()
local services = {
	RunService = { Heartbeat = heartbeat },
	CollectionService = {
		GetInstanceAddedSignal = function() return added end,
		GetInstanceRemovedSignal = function() return removed end,
		GetTagged = function(_, tag)
			assert(tag == "BypassTraffic", "wrong tag")
			return { truck }
		end,
	},
}
local now = 10
env.game = { GetService = function(_, key)
	return services[key]
end }
env.workspace = { GetServerTimeNow = function()
	return now
end }
env.script = { Destroying = stop }
luau.load(fs.readFile("cab/BypassTraffic.client.luau"), { environment = env })()
assert(moves == 0 and heartbeat.fire, "partial replication moved truck")
truck:SetAttribute("BypassPath3", parked)
heartbeat.fire()
at(origin)
now = 11
heartbeat.fire()
at(origin:Lerp(midpoint, 0.3125))
removed.fire(truck)
assert(not heartbeat.fire, "offscreen tick")
at(parked)
now = 12
added.fire(truck)
at(midpoint)
now = 14
heartbeat.fire()
at(parked)
local prior = moves
added.fire(truck)
assert(not heartbeat.fire and moves == prior, "replayed arrival")
truck:SetAttribute("BypassStartAt", 14)
truck:SetAttribute("BypassPath2", nil)
added.fire(truck)
now = 15.1
heartbeat.fire()
assert(not heartbeat.fire and moves == prior, "missing path leaked")
truck:SetAttribute("BypassPath2", midpoint)
added.fire(truck)
stop.fire()
at(parked)
assert(not heartbeat.fire and not added.fire and not removed.fire, "leaked listener")
print("PASS pickup approach, floor pivot, late samples, stream clock, parked teardown")
