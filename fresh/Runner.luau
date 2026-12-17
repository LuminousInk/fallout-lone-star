-- The salvaged fifteen-piece mesh faces local +Z. Only the pelvis replicates travel.
local dress = require(script.Parent.IronhideKit)
local pickup = game:GetService("ServerStorage").Salvage.Pickup
local function rig(bot, basis, seed, scale, role)
	bot.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	bot:SetAttribute("Stride", seed)
	bot:SetAttribute("StrideScale", (scale or 1.23) / 1.23)
	local stock = role == "Bullhorn" and game.ServerStorage and game.ServerStorage:FindFirstChild("ArmorStock")
	if stock then
		require(script.Parent.Bullhorn)(bot, basis, scale / 2.15, stock)
	end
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
	joint("LowerTorso", "UpperTorso", if stock then 2.9 else 3.7)
	joint("UpperTorso", "Head", if stock then 4.55 else 5.1)
	for _, side in { "Left", "Right" } do
		joint("LowerTorso", side .. "UpperLeg", if stock then 2.51 else 3.03)
		joint(side .. "UpperLeg", side .. "LowerLeg", if stock then 1.42 else 1.88)
		joint(side .. "LowerLeg", side .. "Foot", if stock then 0.32 else 0.48)
		joint("UpperTorso", side .. "UpperArm", if stock then 4.38 else 4.91)
		joint(side .. "UpperArm", side .. "LowerArm", if stock then 3.63 else 3.91)
		joint(side .. "LowerArm", side .. "Hand", if stock then 2.75 else 2.98)
	end
	local pelvis = bot.LowerTorso
	local rest = basis:ToObjectSpace(pelvis.CFrame)
	pelvis.PivotOffset = rest:Inverse()
	bot.PrimaryPart = pelvis
	if not stock then
		local boss = role == "Scrapjaw" or role == "Mawclaw"
		local bank = boss and game.ServerStorage and game.ServerStorage:FindFirstChild("BadlandsStock")
		if role ~= "Scrapjaw" or not bank then
			dress(bot, basis, scale, if boss then "Colossus" else role, pickup)
		end
		if bank then
			require(script.Parent.WildBoss)(bot, basis, scale, role, bank)
		end
	end
	bot:AddTag("FieldRunner")
	return rest
end
return rig
