local fs = require("@lune/fs")
local load = require("@lune/luau").load
local rb = require("@lune/roblox")
local F = rb.CFrame
local packing = rb.Instance.new("Model")
packing:SetAttribute("LineStage", "Packing")
local crate = rb.Instance.new("MeshPart")
crate.Name = "CargoCrate4x4"
crate.Parent = packing
rb.Instance.new("ProximityPrompt").Parent = crate
rb.Instance.new("SurfaceAppearance").Parent = crate
local stationTags = {
	GetTagged = function()
		return { packing }
	end,
}
local porterEnv = table.clone(rb)
porterEnv.workspace = rb.Instance.new("Folder")
porterEnv.game = {
	GetService = function()
		return stationTags
	end,
}
local porter = load(fs.readFile("cab/Porter.luau"), { environment = porterEnv })()
local clip, at, freed, removed = nil, nil, 0, 0
local deferred, fail, builds = false, false, 0
local thread, playTime
local function build(data, height)
	assert(
		data == "farmer" or data == "male" or data == "female" or (data == "drone" and height == 1.8),
		"unrecognized model"
	)
	builds += 1
	if deferred then
		coroutine.yield()
	end
	return {
		clone = function()
			return {
				PivotTo = function(_, cf)
					at = cf
				end,
				Destroy = function()
					removed += 1
				end,
			}
		end,
		frame = function(_, idx, seconds)
			playTime = seconds
			assert(not fail, "simulated device failure")
			clip = idx
			return true, 1
		end,
		destroy = function()
			freed += 1
		end,
	}
end
local patient = rb.Instance.new("Model")
local playerRoot = rb.Instance.new("Part")
playerRoot.Name = "HumanoidRootPart"
playerRoot.Parent = patient
local env = {
	game = {
		GetService = function()
			return { LocalPlayer = { Character = patient } }
		end,
	},
	CFrame = F,
	script = {
		Parent = {
			Porter = porter,
			WorkerMesh = build,
			MedicStock = "medical",
			CourierStock = "courier",
			MechanicStock = "mechanic",
			WorkshopMesh = function(data, clips)
				if clips then
					assert((data == "press" and clips == 3) or (data == "porter" and clips == 4), "wrong crew clips")
					return build("male")
				end
				assert(data == "medical" or data == "courier" or data == "mechanic", "greeting data")
				local mesh = build(if data == "medical" then "female" else "male")
				mesh.greetingSeconds = 2.4
				return mesh
			end,
			DriverFarmer = "farmer",
			PorterStock = "porter",
			PressStock = "press",
			FactoryDroneData = "drone",
		},
	},
	require = function(mod)
		return mod
	end,
	task = {
		spawn = function(fn, ...)
			thread = coroutine.create(fn)
			local ok, err = coroutine.resume(thread, ...)
			assert(ok, tostring(err))
		end,
	},
}
local display = load(fs.readFile("cab/WorkerDisplay.luau"), { environment = env })()
local limb = {
	IsA = function(_, kind)
		return kind == "BasePart"
	end,
	LocalTransparencyModifier = 0.32,
}
local attrs = { WorkerSkin = "PressStock", Working = false }
local model = {
	GetAttribute = function(_, k)
		return attrs[k]
	end,
	GetDescendants = function()
		return { limb }
	end,
}
local home = F.new(-35, 8, 84) * F.Angles(0, math.rad(-12), 0)
local rest = F.new(0, 3, 0) * F.Angles(0, math.pi, 0)
local r = { model = model, home = home, rest = rest, root = { CFrame = home * rest }, seed = 0 }
local function tick(t, d)
	display.update(r, d or 20, t)
end
tick(0, 98)
assert(builds == 0, "loaded outside range")
tick(1)
tick(1.1)
assert(r.workerVisible and limb.LocalTransparencyModifier == 1 and clip == 1, "idle display")
assert(
	(at.Position - home.Position).Magnitude < 0.001 and at.LookVector:Dot(home.LookVector) > 0.999,
	"feet offset or reversed"
)
attrs.Working = true
tick(2)
assert(clip == 3, "press pickup")
local sample = r.display.sample
assert(sample and sample.Parent == porterEnv.workspace and not sample.CanQuery, "missing bench parcel")
assert((sample.CFrame.Position - home.Position).Magnitude < 4, "parcel left its station")
tick(3.3)
assert(clip == 1 and not sample.Parent, "intermittent idle")
r.points = {}
r.root.CFrame = F.new(32, 6, 28) * rest
tick(4)
assert(clip == 2 and at.X == 32, "walking display")
r.points = nil
r.root.CFrame = home * rest
attrs.Working = false
tick(5, 105)
assert(clip == 1 and builds == 1 and math.abs(at.X + 35) < 0.001, "arrival and distance hysteresis")
tick(6, 123)
assert(removed == 1 and freed == 1 and limb.LocalTransparencyModifier == 0.32, "range cleanup")
attrs.WorkerSkin = "PorterStock"
deferred = true
tick(7)
display.release(r)
assert(coroutine.resume(thread), "late import")
assert(freed == 2 and removed == 1 and not r.workerVisible, "streamed-out import")
deferred = false
r.drone, r.home, r.root = true, home, nil
attrs.WorkerSkin, attrs.ShiftMode = "FactoryDroneData", 1
tick(8)
tick(8.1)
assert(clip == 1 and at.Y > home.Y + 2 and at.Y < home.Y + 3, "hover height")
attrs.AirStop = F.new(home.X + 6, 0, home.Z + 3)
attrs.ShiftMode = 2
tick(8.2)
assert(clip == 2, "sort")
attrs.ShiftMode = 3
tick(8.3)
assert(at.X == home.X and at.Y > home.Y + 4, "drone crossed before climbing")
for i = 1, 12 do
	tick(8.3 + i / 10)
end
assert(math.abs(at.X - home.X - 6) < 0.1 and at.Y > home.Y + 6, "drone missed station")
attrs.AirStop = nil
for i = 1, 14 do
	tick(9.5 + i / 10)
end
assert(math.abs(at.X - home.X) < 0.1 and at.Y < home.Y + 3, "drone missed dock")
assert(clip == 3, "packing interrupted by human pickup pause")
fail = true
tick(11)
tick(12)
assert(
	not r.workerVisible and freed == 3 and removed == 2 and builds == 3 and limb.LocalTransparencyModifier == 0.32,
	"device fallback"
)
-- A drone failure must not block a different skin. The path can also fail
-- after the driver's mesh loads while still waiting for waypoints.
attrs.WorkerSkin = "DriverFarmer"
r.drone, r.root, fail = nil, { CFrame = F.new(12, 0, 10) * rest }, false
tick(13)
assert(r.workerVisible and at.X == 12, "driver blocked by drone cooldown")
r.root.CFrame = home * rest
tick(13.1)
assert(clip == 1 and at.Position:FuzzyEq(home.Position, 0.001), "driver stranded after path failure")
r.points = {}
r.root.CFrame = F.new(1, 2, 3) * rest
r.walked = 1.825
tick(14)
assert(clip == 2 and at.X == 1 and math.abs(playTime - 0.625) < 0.001, "driver ignored transfer")
tick(14.5)
assert(math.abs(playTime - 0.625) < 0.001, "feet moving during path stall")
attrs.WorkerSkin = nil
tick(15)
assert(not r.workerVisible and freed == 4 and limb.LocalTransparencyModifier == 0.32, "driver removal")
r.role, r.home, r.points = "Medic", home, nil
attrs.WorkerSkin = "MedicStock"
playerRoot.Position = (home * F.new(0, 0, 20)).Position
tick(16)
tick(16.2)
assert(r.workerVisible and not playTime and at.LookVector:Dot(home.LookVector) > 0.999, "medic facing")
playerRoot.Position = (home * F.new(6, 0, 6)).Position
tick(16.4)
tick(16.6)
assert(math.abs(playTime - 0.2) < 0.001 and at.Position:FuzzyEq(home.Position, 0.001), "medic greeting")
assert(home:ToObjectSpace(at).LookVector.X < -0.1, "medic turned away")
tick(19)
tick(20)
assert(not playTime, "greeting repeated")
playerRoot.Position = (home * F.new(0, 0, 20)).Position
tick(21)
playerRoot.Position = (home * F.new(0, 0, 7)).Position
tick(22)
assert(playTime == 0, "new visit ignored")
fail = true
tick(22.2)
assert(not r.workerVisible and freed == 5 and limb.LocalTransparencyModifier == 0.32, "medic fallback")
print("PASS medic grounded greeting, turn, return visits and fallback")
fail = false
r.role, attrs.WorkerSkin = "Visiting faction buyer", "CourierStock"
for _, id in { false, "1", 0, 1.5, 8 } do
	attrs.BuyerFaction = id
	tick(23)
	assert(not r.display, "accepted invalid sponsor")
end
for id = 1, 7 do
	attrs.BuyerFaction, r.role = id, "Faction " .. id .. " buyer"
	tick(24)
	tick(24.1)
	tick(24.3)
	assert(r.workerVisible and math.abs(playTime - 0.2) < 0.001, "buyer greeting")
	assert(at.Position:FuzzyEq(home.Position, 0.001), "buyer moved from post")
	if id == 7 then
		fail = true
	else
		attrs.BuyerFaction = nil
	end
	tick(25)
	assert(not r.workerVisible and freed == 5 + id and limb.LocalTransparencyModifier == 0.32, "buyer cleanup")
end
print("PASS visiting buyer eligibility, greeting, sponsor removal and fallback")
fail, attrs.WorkerSkin, attrs.FleetKit = false, "MechanicStock", 0
tick(26)
assert(not r.display, "mechanic skin assigned to a buyer")
r.role = "Mechanic"
for _, kit in { false, "1", -1, 1.5, 4 } do
	attrs.FleetKit = kit
	tick(26)
	assert(not r.display, "invalid fleet kit")
end
attrs.FleetKit = 0
tick(27)
tick(27.1)
assert(r.workerVisible and playTime == 0, "stock garage greeting")
local built = builds
for kit = 1, 3 do
	local now = 27 + 3 * kit
	tick(now)
	assert(not playTime, "repeated garage greeting")
	attrs.FleetKit = kit
	tick(now + 0.1)
	assert(playTime == 0 and builds == built, "kit swap failed to gesture in place")
	tick(now + 0.3)
	assert(math.abs(playTime - 0.2) < 0.001, "kit gesture restarted")
end
playerRoot.Position = (home * F.new(0, 0, 21)).Position
attrs.FleetKit = 0
tick(40)
assert(not playTime, "distant swap triggered gesture")
attrs.FleetKit = nil
tick(41)
assert(not r.workerVisible and limb.LocalTransparencyModifier == 0.32, "missing kit fallback")
attrs.FleetKit, fail = 1, true
tick(42)
tick(42.1)
assert(not r.display and limb.LocalTransparencyModifier == 0.32, "mechanic device fallback")
print("PASS garage greeting, nearby kit swaps, kit validation and fallback")
local post = rb.Instance.new("Model")
local nodes = { F.new(-37.55, 8, 86.1), F.new(-35.2, 8, 85.55), F.new(-35.2, 8, 77.15) }
for i, cf in nodes do
	post:SetAttribute("Aisle" .. i, cf)
end
local p = porter.new(post, home, 0)
local time = 0
local function advance(goal, active, count)
	local result
	for _ = 1, count do
		time += 0.05
		local before = p.cf
		result = porter.update(p, goal, active, time)
		assert(before.LookVector:Dot(p.cf.LookVector) >= math.cos(math.rad(21.1)), "snapped around aisle corner")
		local travel = p.cf.Position - before.Position
		assert(travel:Dot(-p.cf.LookVector) >= -0.001, "walked backwards during turn")
		if result == 3 then
			assert(p.cf.LookVector:Dot(nodes[goal].LookVector) > 0.999, "worked before facing bench")
		end
	end
	return result
end
assert(advance(1, true, 30) == 3 and p.cf.Position:FuzzyEq(nodes[1].Position, 0.001) and not p.box, "sorter arrival")
assert(advance(2, true, 2) == 4 and p.box, "no sorted cargo")
local box = p.box
assert(not box.CanCollide and not box.CanQuery and not box.CanTouch, "physical cargo")
assert(#box:GetChildren() == 1 and box:FindFirstChildWhichIsA("SurfaceAppearance"), "copied prompt or lost paint")
local held = p.cf
assert(advance(2, false, 25) == 4 and held == p.cf and p.box == box, "paused mid-transfer")
assert(advance(2, true, 30) == 3 and not p.box and p.cf.Position:FuzzyEq(nodes[2].Position, 0.001), "press delivery")
assert(advance(3, true, 4) == 4 and p.box, "no processed cargo")
assert(advance(3, true, 40) == 3 and not p.box and p.cf.Position:FuzzyEq(nodes[3].Position, 0.001), "packing delivery")
assert(advance(nil, false, 60) == 1 and not p.box and p.cf.Position:FuzzyEq(home.Position, 0.001), "did not return")
assert(p.cf.LookVector:Dot(home.LookVector) > 0.999, "lost home heading")
-- Players can complete the batch ahead of the porter, with or without
-- another batch queued. Keep an in-flight parcel until it reaches the table.
for _, goal in { 1, 0 } do
	advance(1, true, 30)
	advance(2, true, 30)
	advance(3, true, 10)
	local carried = assert(p.box, "expected a parcel en route to packing")
	local nextGoal = if goal == 1 then 1 else nil
	assert(advance(nextGoal, goal == 1, 1) == 4 and p.box == carried, "parcel vanished mid-aisle")
	for _ = 1, 40 do
		advance(nextGoal, goal == 1, 1)
		if not p.box then break end
	end
	assert(not p.box and p.cf.Position:FuzzyEq(nodes[3].Position, 0.001), "wrong parcel drop point")
	advance(nextGoal, goal == 1, 65)
	assert(not p.box and p.index == goal, "parcel returned with porter")
end
advance(1, true, 30)
advance(2, true, 2)
porter.clear(p)
assert(not p.box and crate.Parent == packing, "unload leaked or destroyed original")
print("PASS sorting, carrying, pause, press, packing, return and release")
print("PASS worker feet, idle, loading, walk, arrival, range, late completion and device fallback")
