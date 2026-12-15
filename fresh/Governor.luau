-- All party members can use the relay. No key item can leave with a player.
local Governor = {}
local teal = Color3.fromRGB(110, 243, 220)
local amber = Color3.fromRGB(255, 186, 87)

local function marker(model, title)
	local sign = Instance.new("BillboardGui")
	sign.Name = "Governor"
	sign.Size = UDim2.fromOffset(248, 35)
	sign.StudsOffsetWorldSpace = Vector3.new(0, 6, 0)
	sign.MaxDistance = 120
	sign.Parent = model:FindFirstChildWhichIsA("BasePart")
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(33, 34, 30)
	label.BackgroundTransparency = 0.16
	label.TextColor3 = amber
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 15
	label.Text = title
	label.Parent = sign
	return label
end

-- Mount light sources outside both the fallback collision proxy and client mesh.
local function restorePower(yard)
	local spine = yard.Locomotive_No_6.Spine
	for _, offset in { Vector3.new(0, 8, 54), Vector3.new(-10, 7, 1), Vector3.new(10, 7, 1) } do
		local outlet = Instance.new("Attachment")
		outlet.Name = "Governor feed"
		outlet.CFrame = CFrame.new(offset)
		outlet.Parent = spine
		local light = Instance.new("PointLight")
		light.Color = teal
		light.Brightness = 3.3
		light.Range = 28
		light.Parent = outlet
	end
	for _, p in yard.Roundhouse:GetDescendants() do
		if p.Name == "Glass" or p.Name == "Rooflight" then
			p.Material = Enum.Material.Neon
			p.Color = amber
		end
	end
	for _, p in yard.Turntable:GetChildren() do
		if p.Name == "Bridge curb" then
			p.Material = Enum.Material.Neon
			p.Color = teal
		end
	end
end

function Governor.install(root, g, slots, prompt, grant)
	local yard = workspace.Boneyard
	local oil = slots[5]
	local crate = g.put(root, "Crate", oil.x + 56, oil.z - 21, -7, 1, "solid")
	local panel, basis = g.put(root, "Pump", 25, -56, 114, 2.65, "upright")
	-- The turntable apron stands above the terrain-only ground ray.
	local rim = yard.Turntable.Coping
	local top = rim.CFrame.Position.Y + rim.Size.Y * 0.5
	panel:PivotTo(basis + Vector3.new(0, math.max(0, top - basis.Position.Y), 0))
	local cargo = marker(crate, "Perdido • Governor crate")
	local status = marker(panel, "No. 6 • Governor missing")
	root:SetAttribute("GovernorStage", "recover")
	local deliver
	local pickup = prompt(crate, "Governor crate", "Recover governor", function(_, key)
		if root:GetAttribute("GovernorStage") ~= "recover" then
			return
		end
		key.Enabled = false
		cargo.Text = "Governor sent to Strawn"
		status.Text = "No. 6 • Fit governor here"
		deliver.Enabled = true
		root:SetAttribute("GovernorStage", "deliver")
	end)
	deliver = prompt(panel, "No. 6 control", "Fit governor for 8 scrap", function(_, key)
		if root:GetAttribute("GovernorStage") ~= "deliver" then
			return
		end
		key.Enabled = false
		root:SetAttribute("GovernorStage", "online")
		restorePower(yard)
		grant(8)
		status.Text = "No. 6 • Reactor online"
		status.TextColor3 = teal
		cargo.Text = "Strawn power restored"
		cargo.TextColor3 = teal
	end)
	pickup.HoldDuration = 0.8
	deliver.HoldDuration = 1.25
	deliver.Enabled = false
end
return Governor
