-- Run from the project root with Lune. Use the mapped kits and actual slot /
-- scene data, simulating only the Studio transforms, driver and movement event.
local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local F, V = rb.CFrame, rb.Vector3.new
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local now = 1
local env = table.clone(rb)
local players = {}
function players:GetPlayerFromCharacter(character)
	return players[character]
end
env.game = {
	GetService = function(_, name)
		if name == "Players" then
			return players
		end
		assert(name == "ServerStorage", "Unexpected service")
		return { Salvage = bank }
	end,
}
env.os = {
	clock = function()
		return now
	end,
}
local function load(path)
	return luau.load(fs.readFile(path .. ".luau"), { environment = env })()
end
local freight = load("fresh/TruckFreight")
local slots = require("../fresh/Slots")(load("src/shared/WorldBibleCatalog"))
local scenes = require("../fresh/Scenes")
local cfg = require("../fresh/Plan")(slots)
local noise = require("../strawn-world/WastelandNoise")
local function height(x, z)
	return noise.SampleColumn(x, z, cfg.seed, cfg.craters, {}, cfg.pads, cfg.biomes).height
end
rb.implementMethod("Model", "GetPivot", function(model)
	return model.WorldPivot
end)
rb.implementMethod("Model", "GetScale", function(model)
	return model:GetAttribute("TestScale")
end)
rb.implementMethod("Model", "ScaleTo", function(model, scale)
	model:SetAttribute("TestScale", scale)
	for _, part in model:GetChildren() do
		part.Size *= scale
		part.CFrame = part.CFrame.Rotation + part.CFrame.Position * scale
	end
end)
rb.implementMethod("Model", "PivotTo", function(model, frame)
	local delta = frame * model.WorldPivot:Inverse()
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CFrame = delta * part.CFrame
		end
	end
	model.WorldPivot = frame
end)
local moved = {}
rb.implementMethod("VehicleSeat", "GetPropertyChangedSignal", function(seat, key)
	assert(key == "CFrame", "Cab movement signal")
	return {
		Connect = function(_, fn)
			moved[seat.Parent:GetAttribute("FreightCar")] = fn
		end,
	}
end)
local root = rb.Instance.new("Folder")
local cars = {}
for i, entries in { scenes.home, scenes.oil } do
	local site = slots[if i == 1 then 1 else 5]
	local yard = rb.Instance.new("Folder")
	yard.Name, yard.Parent = site.key, root
	for _, row in entries do
		if row[1] ~= "Pickup" then
			continue
		end
		local car = bank.Pickup:Clone()
		car.WorldPivot = F.new()
		car:ScaleTo(row[5])
		local x, z = site.x + row[2], site.z + row[3]
		car:PivotTo(F.new(x, height(x, z), z) * F.Angles(0, math.rad(row[4]), 0))
		car.Parent = yard
		local seat = rb.Instance.new("VehicleSeat")
		seat.Name, seat.Parent = "Cab", car
		cars[i] = car
	end
end
local h = rb.Instance.new("Humanoid")
h.Health = 100
local driver = { Character = {
	Parent = root,
	FindFirstChildOfClass = function()
		return h
	end,
} }
local show = freight.install(root, slots)
local function near()
	return freight.near(driver, root, slots)
end
local function drive(seat)
	h.SeatPart = seat
	seat.Occupant = h
end
drive(cars[1].Cab)
do
	local function locate(index)
		return freight.locate(root, slots, index)
	end
	assert(not locate(0) and not locate(3) and not locate("1") and not locate(nil), "invalid pickup")
	assert(not freight.locate(root, {}, 1), "missing yard")
	local car, seat = cars[1], cars[1].Cab
	local yard = car.Parent
	car.Parent = nil
	assert(not locate(1), "removed pickup")
	car.Parent = yard
	local character = rb.Instance.new("Model")
	character.Parent, h.Parent = root, character
	players[character] = { DisplayName = "First" }
	local position, name, seconds = locate(1)
	assert(position == car.WorldPivot.Position and name == "First" and not seconds, "first driver")
	h.Health = 0
	assert(select(2, locate(1)) == nil, "dead driver")
	h.Health = 100
	local second = rb.Instance.new("Model")
	second.Parent = root
	local replacement = rb.Instance.new("Humanoid")
	replacement.Health, replacement.Parent, replacement.SeatPart = 100, second, seat
	seat.Occupant = replacement
	players[second] = { DisplayName = "Next" }
	assert(select(2, locate(1)) == "Next", "driver handoff")
	players[second] = nil
	car:SetAttribute("RecallSeconds", 8)
	position, name, seconds = locate(1)
	assert(position == car.WorldPivot.Position and not name and seconds == 8, "driver left")
	car:SetAttribute("RecallSeconds", "bad")
	assert(select(3, locate(1)) == nil, "invalid recall time")
	car:SetAttribute("RecallSeconds", nil)
	drive(seat)
end
local index, hub = near()
assert(index == 1 and hub == 0, "Starting pickup should be in Strawn")
h.Health = 0
assert(not near(), "Dead driver")
h.Health = 100
cars[1].Cab.Occupant = rb.Instance.new("Humanoid")
assert(not near(), "Wrong occupant")
drive(rb.Instance.new("Seat"))
assert(not near(), "Passenger seat")
drive(rb.Instance.new("VehicleSeat"))
assert(not near(), "Unregistered seat")
drive(cars[1].Cab)
show(1, 2)
local cargo = cars[1]["Truck freight"]
show(1, 2)
assert(cars[1]["Truck freight"] == cargo and #cargo:GetChildren() == 4, "Duplicate cargo")
assert(cars[1]:GetAttribute("FreightHub") == 2, "Missing destination")
local function checkBed(car)
	local bed = car["Truck freight"]
	local ties = bed:FindFirstChild("Tie downs", true)
	if bed:FindFirstChild("Crate") then
		assert(ties and #ties:GetChildren() == 6, "missing cargo restraints")
		local layers = #bed:GetChildren() / 4
		local top = 5.12 + bank.Crate:GetAttribute("Span").Y * 0.86 * layers
		for _, band in ties:GetChildren() do
			assert(band.Anchored and not band.CanCollide and not band.CanQuery and not band.CanTouch and not band.CastShadow, "ties interfere with driving")
			local localY = car.WorldPivot:PointToObjectSpace(band.CFrame.Position).Y / car:GetScale()
			local side = band.Size.Y > band.Size.X
			local half = if side then band.Size.Y / (2 * car:GetScale()) else 0
			assert(math.abs(localY + half - top) < .003, "tie separated from goods")
			assert(not side or math.abs(localY - half - 5.12) < .003, "tie did not reach bed")
		end
	else
		assert(not ties, "crate ties survived product swap")
	end
	for _, crate in car["Truck freight"]:GetChildren() do
		local part = crate:FindFirstChildWhichIsA("BasePart")
		assert(
			part.Anchored and not part.CanQuery and not part.CanTouch and not part.CanCollide,
			"Cargo interferes with driving"
		)
		local offset = car.WorldPivot:PointToObjectSpace(part.CFrame.Position) / car:GetScale()
		local half = part.Size / (2 * car:GetScale())
		assert(
			math.abs(offset.X) + half.X < 3.5 and offset.Z - half.Z > 4 and offset.Z + half.Z < 11.4,
			"Crate extends outside pickup bed"
		)
	end
end
checkBed(cars[1])
for _, kind in { 2, 3, 1 } do
	show(1, 2, 1, kind)
	local bed = cars[1]["Truck freight"]
	assert(bed ~= cargo and not cargo.Parent, "same-truck product swap")
	cargo = bed
	assert(#bed:GetChildren() == (if kind == 3 then 5 else 4), "wrong load count")
	assert(bed:FindFirstChild(({"Crate", "StreetBarrel", "Rock"})[kind]), "wrong product")
	checkBed(cars[1])
	for _, item in bed:GetChildren() do
		local part = item:FindFirstChildWhichIsA("BasePart")
		local floor = cars[1].WorldPivot:PointToObjectSpace(part.CFrame.Position).Y - part.Size.Y/2
		assert(math.abs(floor / cars[1]:GetScale() - 5.12) < .002, "floating product")
	end
	show(1, 2, 1, kind)
	assert(cars[1]["Truck freight"] == bed, "repeated refresh rebuilt load")
end
local function doubleLoad(truckId, destination)
	local car = cars[truckId]
	local single = car["Truck freight"]
	show(truckId, destination, 2)
	local double = car["Truck freight"]
	assert(not single.Parent and #double:GetChildren() == 8, "Second layer missing or stale single load")
	show(truckId, destination, 2)
	assert(car["Truck freight"] == double, "Rebuilt identical double load")
	checkBed(car)
	local stacks = {}
	for _, crate in double:GetChildren() do
		local part = crate:FindFirstChildWhichIsA("BasePart")
		local offset = car.WorldPivot:PointToObjectSpace(part.CFrame.Position)
		local key = string.format("%.2f/%.2f", offset.X, offset.Z)
		local stack = stacks[key] or {}
		stacks[key] = stack
		table.insert(stack, offset.Y)
		if #stack == 2 then
			assert(math.abs(math.abs(stack[1] - stack[2]) - part.Size.Y) < 0.002, "Second layer floats or clips")
		end
	end
	for _, stack in stacks do
		assert(#stack == 2, "Unpaired crate")
	end
	show(truckId, destination, 1)
	assert(
		not double.Parent and #car["Truck freight"]:GetChildren() == 4 and car:GetAttribute("FreightHub") == destination,
		"Same-truck single restore"
	)
	show(truckId, destination, 2)
end
doubleLoad(1, 2)
-- The three outlying docks should remain directly on a painted lane.
-- Last Exit is a forecourt. Keep the entire radius north of the high deck.
local plan = require("../fresh/DistrictPlan")
plan(require("../fresh/WattzBlocks"), slots[3], cfg.roads)
plan(require("../fresh/SinkholeBlocks"), slots[7], cfg.roads)
local function onLane(x, z)
	for _, road in cfg.roads do
		local a = V(road.ax, 0, road.az)
		local span = V(road.bx, 0, road.bz) - a
		local delta = V(x, 0, z) - a
		local t = math.clamp(delta:Dot(span) / span:Dot(span), 0, 1)
		if (delta - span * t).Magnitude < 2 then
			return true
		end
	end
	return false
end
local centers = { { 1665, 1472 }, { 5689, 168 }, { 665, 5674 }, { 2752, 1290 } }
for id, center in centers do
	local x, z, r = freight.zone(slots, id)
	assert(x == center[1] and z == center[2], "Incorrect road target")
	if id == 1 then
		assert(z + r < slots[8].z + 72 - 21, "Market overlaps elevated deck")
	else
		assert(onLane(x, z), "Delivery center off the surveyed road at hub " .. id)
	end
	local y = height(x, z)
	for _, dir in { V(1, 0, 0), V(0, 0, 1) } do
		local function slope(d)
			return math.abs(height(x + dir.X * d, z + dir.Z * d) - height(x - dir.X * d, z - dir.Z * d)) / (2 * d)
		end
		assert(slope(7) < 0.5 and slope(3.4) < 0.66, "Cab slope at hub " .. id)
	end
	cars[1]:PivotTo(F.new(x + r + 1, y, z))
	assert(not near(), "Outside trade radius")
	cars[1]:PivotTo(F.new(x, y, z))
	moved[1]()
	assert(freight.locate(root, slots, 1) == cars[1].WorldPivot.Position, "tracking while moving")
	assert(not near(), "Truck still moving")
	now += 1
	local car, destination = near()
	assert(car == 1 and destination == id, "Incorrect destination")
	checkBed(cars[1])
end
cars[1]:SetAttribute("RunStart", 1)
assert(not near(), "Active time trial")
drive(cars[2].Cab)
assert(not near(), "Perdido is not a hub")
cars[2]:PivotTo(cars[1].WorldPivot)
assert(near() == 2, "Perdido truck identity")
show(2, 4)
assert(select(2, freight.locate(root, slots, 2)) == "First", "Perdido driver")
assert(select(2, freight.locate(root, slots, 1)) == nil, "old driver seat")
assert(not cars[1]:FindFirstChild("Truck freight") and not cars[1]:GetAttribute("FreightHub"), "Stale Strawn cargo")
checkBed(cars[2])
doubleLoad(2, 4)
show(0, 0)
show(0, 0)
assert(not cars[2]:FindFirstChild("Truck freight") and not cars[2]:GetAttribute("FreightHub"), "Stale Perdido cargo")
print(
	"Pickup driver checks, four delivery zones, terrain slopes, single/double kit cargo restore, transfer and cleanup passed"
)
