local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local pose = luau.load(fs.readFile("cab/CaravanSeat.luau"), { environment = table.clone(rb) })()
local function gap(a, b)
	local lower = a.CFrame.Position - a.CFrame.UpVector * (a.Size.Y / 2)
	local upper = b.CFrame.Position + b.CFrame.UpVector * (b.Size.Y / 2)
	return (lower - upper).Magnitude
end

local highest = 0
for index, key in { "VehicleSeat", "SeatFR", "SeatRL", "SeatRR" } do
	local seat = bank.Pickup:GetAttribute(key)
	local rig = bank.Scrapper:Clone()
	pose(rig, seat, index)
	local count = 0
	for _, part in rig:GetChildren() do
		if part:IsA("BasePart") then
			count += 1
			assert(part.Anchored and not part.CanCollide and not part.CanTouch and not part.CanQuery, part.Name)
			local cf, half = part.CFrame, part.Size / 2
			local up = cf:VectorToObjectSpace(rb.Vector3.yAxis):Abs():Dot(half)
			local right = cf:VectorToObjectSpace(rb.Vector3.xAxis):Abs():Dot(half)
			assert(math.abs(cf.X - seat.X) + right < 1.62, "seat overlap")
			highest = math.max(highest, cf.Y + up)
			assert(cf.Y - up > 3, "below floor")
		end
	end
	assert(count == 15 and highest < 9.25, "roof clearance")
	assert(rig.Head.CFrame.LookVector.Z < -0.94 and rig.Head.CFrame.Y > 7.7, "window sight line")
	assert(math.abs(rig.LowerTorso.CFrame.Y - rig.LowerTorso.Size.Y / 2 - seat.Y) < 0.1, "hip support")
	for _, side in { "Left", "Right" } do
		local thigh, shin = rig[side .. "UpperLeg"], rig[side .. "LowerLeg"]
		local arm, forearm, hand = rig[side .. "UpperArm"], rig[side .. "LowerArm"], rig[side .. "Hand"]
		assert(thigh.CFrame.UpVector.Z > 0.95 and shin.CFrame.UpVector.Y > 0.88, "leg angle")
		assert(gap(thigh, shin) < 0.3 and gap(shin, rig[side .. "Foot"]) < 0.4, "leg detached")
		assert(gap(arm, forearm) < 0.32 and gap(forearm, hand) < 0.32, "arm detached")
		if index == 1 then
			assert(hand.CFrame.Y > 6.5 and hand.CFrame.Z < seat.Z - 1.9, "driver reach")
		else
			assert(hand.CFrame.Y < 6 and hand.CFrame.Y > thigh.CFrame.Y + 0.3, "passenger lap")
		end
	end
	rig:Destroy()
end
print(string.format("PASS four Scrapper seats, 60 limbs, driver reach, passenger lap, highest point %.3f", highest))
