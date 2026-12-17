-- Animated locally so two players can each talk to the same guide.
local tags = game:GetService("CollectionService")
local player = game.Players.LocalPlayer
local rigs = {}
local function add(m)
	local head = m:FindFirstChild("Head")
	local neck = head and head:FindFirstChildWhichIsA("Motor6D")
	if neck and m.PrimaryPart then
		rigs[m] = neck
	end
end
tags:GetInstanceAddedSignal("CountyGuide"):Connect(add)
tags:GetInstanceRemovedSignal("CountyGuide"):Connect(function(m)
	rigs[m] = nil
end)
for _, m in tags:GetTagged("CountyGuide") do
	add(m)
end
game:GetService("RunService").PreSimulation:Connect(function(dt)
	local target = player.Character and player.Character:FindFirstChild("Head")
	if not target then
		return
	end
	for m, neck in rigs do
		if not neck.Parent or not m.PrimaryPart then
			continue
		end
		local d = m:GetPivot():VectorToObjectSpace(target.Position - neck.Parent.Position)
		if d.Magnitude > 90 then
			continue
		end
		local yaw, pitch = 0, 0
		if d.Magnitude < 19 and d.Z < 0 then
			yaw = math.clamp(math.atan2(-d.X, -d.Z), -0.73, 0.73)
			pitch = math.clamp(math.atan2(d.Y, math.max(1, -d.Z)), -0.32, 0.28)
		end
		neck.Transform = neck.Transform:Lerp(
			CFrame.Angles(pitch + 0.022 * math.sin(os.clock() * 1.85 + m.PrimaryPart.Position.X), yaw, 0),
			1 - math.exp(-6 * dt)
		)
	end
end)
