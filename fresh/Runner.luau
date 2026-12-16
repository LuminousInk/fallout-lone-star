-- The salvaged fifteen-piece mesh faces local +Z. Only the pelvis replicates travel.
local dress = require(script.Parent.IronhideKit)
local pickup = game:GetService("ServerStorage").Salvage.Pickup
local function rig(bot, basis, seed, scale, role)
	bot.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	bot:SetAttribute("Stride", seed)
	bot:SetAttribute("StrideScale", (scale or 1.23) / 1.23)
	local function joint(parent, child, level)
		local a, b = bot[parent], bot[child]
		local center = basis:PointToObjectSpace(b.Position)
		local at = basis * CFrame.new(center.X, level * (scale or 1.23), center.Z)
		local motor = Instance.new("Motor6D")
		motor.Name = child .. "Joint"
		motor.C0 = a.CFrame:ToObjectSpace(at)
		motor.C1 = b.CFrame:ToObjectSpace(at)
		motor.Part0 = a
		motor.Part1 = b
		motor.Parent = b
		b.Anchored = false
	end
	joint("LowerTorso", "UpperTorso", 3.7)
	joint("UpperTorso", "Head", 5.1)
	for _, side in { "Left", "Right" } do
		joint("LowerTorso", side .. "UpperLeg", 3.03)
		joint(side .. "UpperLeg", side .. "LowerLeg", 1.88)
		joint(side .. "LowerLeg", side .. "Foot", 0.48)
		joint("UpperTorso", side .. "UpperArm", 4.91)
		joint(side .. "UpperArm", side .. "LowerArm", 3.91)
		joint(side .. "LowerArm", side .. "Hand", 2.98)
	end
	local pelvis = bot.LowerTorso
	local rest = basis:ToObjectSpace(pelvis.CFrame)
	pelvis.PivotOffset = rest:Inverse()
	bot.PrimaryPart = pelvis
	dress(bot, basis, scale, role, pickup)
	bot:AddTag("FieldRunner")
	return rest
end
return rig
