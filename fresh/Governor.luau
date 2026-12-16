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
		light.Color = Color3.fromRGB(255, 216, 164)
		light.Brightness = 1.45
		light.Range = 28
		light.Parent = outlet
	end
	for _, p in yard.Roundhouse:GetDescendants() do
		if p.Name == "Glass" or p.Name == "Rooflight" then
			p.Material = Enum.Material.Neon
			p.Color = amber
		end
	end
end

function Governor.install(root, g, slots, prompt, grant, commerce)
	if root:GetAttribute("GovernorStage") ~= nil then
		return
	end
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
	local pickup, deliver
	local stage = 1
	local plan
	local choices = {
		[0] = "Choose output at Strawn ledger / Allies",
		[1] = "Feed works / 1 less scrap per shift",
		[2] = "Reserve / +1 breach protection\n+2 with reactor upgrade",
	}
	local function onlinePanel()
		local title = "No. 6 • Reactor online"
		if plan ~= nil then
			status.Parent.Size = UDim2.fromOffset(320, if plan == 2 then 65 else 48)
			title ..= "\n" .. choices[plan]
		end
		status.Text = title
		status.TextColor3 = teal
	end
	local function advance(target, live)
		if target <= stage or (target ~= 2 and target ~= 3) then
			return
		end
		-- Claim the transition before commerce can echo the saved stage.
		stage = target
		pickup.Enabled = false
		deliver.Enabled = target == 2
		if target == 2 then
			cargo.Text = "Governor sent to Strawn"
			status.Text = "No. 6 • Fit governor here"
			if live and commerce and commerce.beginJob then
				commerce.beginJob("perdido")
			end
			if stage == 2 then
				root:SetAttribute("GovernorStage", "deliver")
			end
			return
		end
		restorePower(yard)
		onlinePanel()
		cargo.Text = "Strawn power restored"
		cargo.TextColor3 = teal
		if live then
			grant(8)
		end
		root:SetAttribute("GovernorStage", "online")
	end
	pickup = prompt(crate, "Governor crate", "Recover governor", function(_, key)
		if key.Enabled and key.Parent and root:GetAttribute("GovernorStage") == "recover" then
			advance(2, true)
		end
	end)
	deliver = prompt(panel, "No. 6 control", "Fit governor for 8 scrap", function(_, key)
		if key.Enabled and key.Parent and root:GetAttribute("GovernorStage") == "deliver" then
			advance(3, true)
		end
	end)
	pickup.HoldDuration = 0.8
	deliver.HoldDuration = 1.25
	deliver.Enabled = false
	root:SetAttribute("GovernorStage", "recover")
	if commerce then
		commerce.bindJob("perdido", function(saved)
			advance(saved, false)
		end)
		if commerce.bindPerdido then
			commerce.bindPerdido(function(value)
				if not choices[value] or plan == value then
					return
				end
				-- A changed allocation never replays the physical handoff.
				plan = value
				root:SetAttribute("PerdidoPlan", plan)
				if stage == 3 then
					onlinePanel()
				end
			end)
		end
	end
end
return Governor
