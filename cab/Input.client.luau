--!nonstrict
local run = game:GetService("RunService")
local input = game:GetService("UserInputService")
local player = game:GetService("Players").LocalPlayer
local steer = game:GetService("ReplicatedStorage"):WaitForChild("CabInput")
-- The standard prompt drives this local survey marker for all input types.
-- Anchor at the workshop so a distant stockade never needs to be streamed.
local prompts = game:GetService("ProximityPromptService")
local active, marker, changed
local function clear()
	if changed then
		changed:Disconnect()
		marker:Destroy()
		active, marker, changed = nil, nil, nil
	end
end
prompts.PromptShown:Connect(function(key)
	if key.Name ~= "WorkshopFence" or not key.Parent then
		return
	end
	clear()
	active = key
	marker = Instance.new("BillboardGui")
	marker.Name = "Next barricade"
	marker.Size = UDim2.fromOffset(218, 26)
	marker.AlwaysOnTop = true
	marker.Enabled = false
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundColor3 = Color3.fromRGB(34, 31, 24)
	text.BackgroundTransparency = 0.14
	text.Font = Enum.Font.GothamMedium
	text.TextColor3 = Color3.fromRGB(255, 226, 166)
	text.TextSize = 14
	text.Text = "Next fence  \u{25BC}"
	text.Parent = marker
	marker.Parent = key.Parent
	local function refresh()
		if active ~= key then
			return
		end
		local point = key:GetAttribute("FenceSite")
		if point and key.Parent then
			text.Text = "Fence  /  All -3  /  " .. (key:GetAttribute("FenceBonus") or "") .. "  \u{25BC}"
			marker.StudsOffsetWorldSpace = point + Vector3.new(0, 4, 0) - key.Parent.Position
			marker.Enabled = true
		elseif marker.Enabled or not key.Parent then
			clear()
		end
	end
	changed = key:GetAttributeChangedSignal("FenceSite"):Connect(refresh)
	refresh()
end)
prompts.PromptHidden:Connect(function(key)
	if key == active then
		clear()
	end
end)
-- The default VehicleSeat keeps reporting axes while a player uses the map
-- or a desk. Send neutral input until they return to the road.
local function reading()
	local gui = player:FindFirstChild("PlayerGui")
	if not gui then
		return false
	end
	local county = gui:FindFirstChild("CountyMap")
	local map = county and county:FindFirstChild("SurveyPanel")
	local ledger = gui:FindFirstChild("CampLedger")
	local desk = ledger and ledger:FindFirstChild("Panel")
	local checkpoint = gui:FindFirstChild("Checkpoints")
	return (map and map.Visible) or (desk and desk.Visible) or (checkpoint and checkpoint.Enabled)
end
local elapsed = 0
run.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 0.075 then
		return
	end
	elapsed = 0
	local char = player.Character
	local h = char and char:FindFirstChildOfClass("Humanoid")
	local seat = h and h.SeatPart
	if not seat or not seat:IsA("VehicleSeat") or seat.Name ~= "Cab" then
		return
	end
	if input:GetFocusedTextBox() or reading() then
		steer:FireServer(0, 0)
	else
		steer:FireServer(seat.ThrottleFloat, seat.SteerFloat)
	end
end)
