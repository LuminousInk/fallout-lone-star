-- Cosmetic only. Four simultaneous sweeps can strike at most eight runners.
local event = game:GetService("ReplicatedStorage"):WaitForChild("WaveImpact")
local tween = game:GetService("TweenService")
local fade = TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local amber = Color3.fromRGB(255, 187, 87)
local blue = Color3.fromRGB(96, 206, 231)
local mint = Color3.fromRGB(116, 245, 200)
local pool = {}
local cursor = 0
local connection = event.OnClientEvent:Connect(function(position, down, melee, powered)
	local camera = workspace.CurrentCamera
	if not camera or (camera.CFrame.Position - position).Magnitude > 325 then
		return
	end
	cursor = cursor % 8 + 1
	local item = pool[cursor]
	if not item then
		local part = Instance.new("Part")
		part.Name = "Wave impact"
		part.Anchored = true
		part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
		part.Material = Enum.Material.Neon
		part.Shape = Enum.PartType.Ball
		item = { part = part }
		pool[cursor] = item
	end
	local part = item.part
	local growth = if powered then Vector3.new(18, 0.8, 18) elseif melee then Vector3.new(8, 0.5, 8) else Vector3.one * 5
	part.Size = growth * 0.2
	part.CFrame = CFrame.new(position)
	part.Color = if powered then Color3.fromRGB(255, 125, 58) elseif down then mint elseif melee then blue else amber
	part.Transparency = 0.42
	part.Parent = workspace
	local effect = tween:Create(part, fade, { Size = growth, Transparency = 1 })
	item.current = effect
	effect.Completed:Once(function()
		if item.current == effect then
			item.current = nil
			part.Parent = nil
		end
	end)
	effect:Play()
end)
script.Destroying:Once(function()
	connection:Disconnect()
	for _, item in pool do
		item.current = nil
		item.part:Destroy()
	end
	table.clear(pool)
end)
