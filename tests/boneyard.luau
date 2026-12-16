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
	assert(b.Floor.Size.Z == 110, "stall depth")
	table.insert(bays, b)
	if b:FindFirstChild("Boxcar") then
		box += 1
	end
	if b:FindFirstChild("Flatbed") then
		flat += 1
	end
end
assert(box == 2 and flat == 2 and yard.Locomotive_No_6.Spine.Size.Z == 104, "rolling stock count")
local nine = yard.Shed_09
assert(nine.WestTek_TankCar_17:GetAttribute("Sealed") and not nine:FindFirstChildWhichIsA("ProximityPrompt", true), "tanker state")
local walls, cars, boxes = {}, 0, 0
for _, p in yard:GetDescendants() do
	if p.Name == "Derailed boxcar" then
		cars += 1
	end
	if p.Name == "ISO container" then
		boxes += 1
	end
	if p:IsA("BasePart") then
		assert(p.Anchored and not p.CanTouch and p.CanQuery == p.CanCollide, "unsafe yard geometry")
		if p.CanCollide and p.Name ~= "Ballast" then
			table.insert(walls, { p.CFrame, p.Size, p:GetFullName() })
		end
	end
end
for _, r in scene.home do
	if r[6] == "building" or r[6] == "solid" then
		table.insert(walls, {
			rb.CFrame.new(r[2], 0, r[3]) * rb.CFrame.Angles(0, math.rad(r[4]), 0),
			bank[r[1]]:GetAttribute("Span") * r[5],
			r[1],
		})
	end
end
assert(cars == 6 and boxes == 12, "salvage count")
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
assert(lookout.Climb:IsA("TrussPart") and lookout.Climb.CanCollide, "lookout ladder")
local walk = lookout.Catwalk
local deck = lookout["Lookout deck"]
assert(walk.CanCollide and deck.CanCollide and math.abs(deck.CFrame.Position.Y - walk.CFrame.Position.Y) < 0.01, "lookout deck height")
assert(walk.CFrame.Position.X + walk.Size.X / 2 >= deck.CFrame.Position.X - deck.Size.Y / 2, "short catwalk")
local rail = yard["Rail network"]
assert(rail:FindFirstChild("Ore spur") and rail:FindFirstChild("Repair spur"), "stub sidings")
for _, bay in bays do
	assert(bay.Header.CFrame.Position.Y - bay.Header.Size.Y / 2 > 39, "Low lintel")
end
local line = require("../fresh/Mainline")
local seated = require("./rail-surface")
local spans = {}
for _, p in rail:GetChildren() do
	if p.Name ~= "Ballast" then
		continue
	end
	local pos = p.CFrame.Position + p.CFrame.UpVector * 0.62
	assert(pos.Z > -224, "Rail behind shed")
	local i = math.floor(pos.X / 16)
	local offset = (line(i * 16) + line((i + 1) * 16)) / 2 - pos.Z
	if math.abs(pos.X - (i * 16 + 8)) < 0.05 and (math.abs(offset) < 0.05 or math.abs(offset - 21) < 0.05) then
		seated(p)
		spans[i] = spans[i] or {}
		spans[i][math.round(offset)] = true
	end
end
for i = -512, 511 do
	assert(spans[i] and spans[i][0] and spans[i][21], "Missing double track at " .. i * 16)
end
print("2 x 1024 through spans, 2 stub sidings, raised headers and lookout checked")

-- Reproduce the half-voxel collision offset measured at the Strawn depot.
-- An untagged siding remains buried even if the county mainline sits correctly.
local v = rb.Vector3.new
local bridge = yard.Turntable["Transfer bridge"].CFrame
local fixed = 0
for _, p in yard.Turntable:GetChildren() do
	if p.Name == "Rail" then
		fixed += 1
		assert(math.abs(p.CFrame.Y - bridge.Y - 0.53) < 0.01 and not p:GetAttribute("TrackSpan"), "bridge iron")
	end
end
assert(fixed == 2 and bridge.Y > 6.35, "buried transfer bridge")
local nearby = {}
for _, p in rail:GetDescendants() do
	if p:IsA("BasePart") then
		p.Position = p.CFrame.Position
		if p.Name == "Rail" or p.Name == "Ballast" then
			assert(p:GetAttribute("TrackSpan"), "unbound yard " .. p.Name)
			if p.Name == "Rail" and math.abs(p.CFrame.X) < 300 and p.CFrame.Z < 175 then
				table.insert(nearby, p)
			end
		end
	end
end
local fit = env.load(modules.RailBed.Source, { environment = table.clone(rb) })()(rail, {
	sample = function(x, z)
		return v(x, 6.35 - 0.003 * x, z)
	end,
})
for x = -3, 2 do
	for z = -3, 2 do
		fit(x, z)
	end
end
local joins = 0
for _, p in nearby do
	local cf = p.CFrame
	assert(cf.Y > 6.35 - 0.003 * cf.X, "buried siding")
	for _, sign in { -1, 1 } do
		local tip = bridge:PointToObjectSpace(cf.Position + cf.LookVector * (sign * (p.Size.Z - 0.64) / 2))
		if math.abs(tip.Z + 66) < 0.05 and math.abs(tip.X) < 4 then
			joins += 1
			assert(math.abs(tip.Y - 0.53) < 0.01, "engine lead detached")
		end
	end
end
assert(#nearby >= 360 and joins == 2, "missing yard rails or locomotive connection")
print("Seated yard rails", #nearby, "bridge contacts", joins)
