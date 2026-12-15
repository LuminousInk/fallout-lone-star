local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local env = require("@lune/luau")
local file = require("@lune/process").args[1] or "build/yard.rbxl"
local game = rb.deserializePlace(fs.readFile(file))
local yard = game:GetService("Workspace").Boneyard
local modules = game:GetService("ServerScriptService").Strawn
local a = env.load(modules.Approach.Source)()
local scene = env.load(modules.Scenes.Source)()
local bank = game:GetService("ServerStorage").Salvage
local n = require("../strawn-world/WastelandNoise")
local bays, box, flat = {}, 0, 0
for i = 1, 9 do
	local b = yard.Roundhouse["Bay_" .. i]
	assert(b.Floor.Size.Z == 110)
	table.insert(bays, b)
	if b:FindFirstChild("Boxcar") then
		box += 1
	end
	if b:FindFirstChild("Flatbed") then
		flat += 1
	end
end
assert(box == 2 and flat == 2 and yard.Locomotive_No_6.Spine.Size.Z == 104)
local nine = yard.Shed_09
assert(nine.WestTek_TankCar_17:GetAttribute("Sealed") and not nine:FindFirstChildWhichIsA("ProximityPrompt", true))
local walls, cars, boxes = {}, 0, 0
for _, p in yard:GetDescendants() do
	if p.Name == "Derailed boxcar" then
		cars += 1
	end
	if p.Name == "ISO container" then
		boxes += 1
	end
	if p:IsA("BasePart") then
		assert(p.Anchored and not p.CanTouch and p.CanQuery == p.CanCollide)
		if p.CanCollide and p.Name ~= "Ballast" then
			table.insert(walls, { p.CFrame, p.Size, p:GetFullName() })
		end
	end
end
for _, r in scene.home do
	if r[6] == "building" or r[6] == "solid" then
		table.insert(
			walls,
			{
				rb.CFrame.new(r[2], 0, r[3]) * rb.CFrame.Angles(0, math.rad(r[4]), 0),
				bank[r[1]]:GetAttribute("Span") * r[5],
				r[1],
			}
		)
	end
end
assert(cars == 6 and boxes == 12)
print(#bays, "stalls", box, "boxcars", flat, "flatbeds", cars, "derailed", boxes, "containers")
for _, lane in a.lanes do
	local samples = 0
	for _, item in walls do
		local at = item[1].Position
		if math.abs(at.X * lane.z - at.Z * lane.x) > item[2].Magnitude * 0.5 + 12 then
			continue
		end
		local cf, s = item[1], item[2]
		local function bound(v)
			return (math.abs(v.X) * s.X + math.abs(v.Y) * s.Y + math.abs(v.Z) * s.Z) / 2
		end
		local halfX = bound(cf:VectorToObjectSpace(rb.Vector3.xAxis))
		local halfZ = bound(cf:VectorToObjectSpace(rb.Vector3.zAxis))
		for d = a.breach, lane.range + 15, 2 do
			for i = -8, 8, 2 do
				local x, z = a.point(lane, d, i)
				local p = rb.CFrame.new(at):PointToObjectSpace(rb.Vector3.new(x, at.Y, z))
				assert(
					math.abs(p.X) >= halfX + 1.5 or math.abs(p.Z) >= halfZ + 1.5,
					item[3] .. " blocks " .. lane.name .. " at " .. d
				)
				samples += 1
			end
		end
	end
	print(lane.name, samples, "clearance checks")
end
local h = 0
for x = -260, 260, 16 do
	local peak = 0
	for z = -550, -290, 16 do
		peak = math.max(peak, n.SampleColumn(x, z, 2294, {}, {}, {}, {}).height)
	end
	assert(peak > 68, "gap behind roundhouse")
	h = math.max(h, peak)
end
print("North ridge peak", h)

local lookout = yard["Crane lookout"]
assert(lookout.Climb:IsA("TrussPart") and lookout.Climb.CanCollide)
local walk = lookout.Catwalk
local deck = lookout["Lookout deck"]
assert(walk.CanCollide and deck.CanCollide and math.abs(deck.CFrame.Position.Y - walk.CFrame.Position.Y) < 0.01)
assert(walk.CFrame.Position.X + walk.Size.X / 2 >= deck.CFrame.Position.X - deck.Size.Y / 2)
local spans = {}
for _, p in yard["Rail network"]:GetChildren() do
	if p.Name == "Ballast" then
		assert(p.CFrame.Position.Z > -224, "Rail behind shed")
		if math.abs(p.CFrame.Position.X) > 600 then
			assert(math.abs(p.CFrame.LookVector.Y) < 0.0501, "Excess mainline grade")
			spans[math.floor(p.CFrame.Position.X / 16)] = true
		end
	end
end
for i = 38, 511 do
	assert(spans[i] and spans[-i - 1], "Missing mainline span")
end
print("Mainline reaches both edges, crane deck connected")
