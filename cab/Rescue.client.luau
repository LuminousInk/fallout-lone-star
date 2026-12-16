--!nonstrict
local player = game:GetService("Players").LocalPlayer
local input = game:GetService("UserInputService")
local heartbeat = game:GetService("RunService").Heartbeat
local remote = game:GetService("ReplicatedStorage"):WaitForChild("CrewRescue", 90)
if not remote then
	return
end

local gui = Instance.new("ScreenGui")
gui.Name = "CrewRescue"
gui.ResetOnSpawn = false
gui.Enabled = false
gui.DisplayOrder = 50
gui.Parent = player:WaitForChild("PlayerGui")

local card = Instance.new("Frame")
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.62)
card.Size = UDim2.new(0.92, 0, 0, 90)
card.BackgroundColor3 = Color3.fromRGB(37, 34, 29)
card.BorderSizePixel = 0
card.Parent = gui
local cap = Instance.new("UISizeConstraint")
cap.MaxSize = Vector2.new(340, 90)
cap.Parent = card

local timer = Instance.new("TextLabel")
timer.Size = UDim2.new(1, 0, 0, 38)
timer.BackgroundTransparency = 1
timer.TextColor3 = Color3.fromRGB(255, 232, 182)
timer.Font = Enum.Font.GothamMedium
timer.TextSize = 16
timer.Parent = card

local button = Instance.new("TextButton")
button.Position = UDim2.fromOffset(8, 38)
button.Size = UDim2.new(1, -16, 0, 44)
button.BorderSizePixel = 0
button.BackgroundColor3 = Color3.fromRGB(215, 166, 90)
button.TextColor3 = card.BackgroundColor3
button.Font = Enum.Font.GothamBold
button.TextSize = 15
button.TextWrapped = true
button.Text = "Return to Strawn now  [R / Y]"
button.Parent = card

-- Keep the last token after a respawn so a delayed offer cannot reopen it.
local latest = -math.huge
local active = {}
local function hide()
	gui.Enabled = false
	for _, connection in active do
		connection:Disconnect()
	end
	table.clear(active)
end

local function offer(token, deadline)
	if token < latest or (token == latest and deadline ~= 0) then
		return
	end
	latest = token
	hide()
	if deadline <= workspace:GetServerTimeNow() then
		return
	end
	local last
	local function countdown()
		if token ~= latest or not gui.Enabled then
			return
		end
		local seconds = math.ceil(deadline - workspace:GetServerTimeNow())
		if seconds <= 0 then
			hide()
		elseif seconds ~= last then
			timer.Text = "Waiting for rescue / " .. seconds .. "s"
			last = seconds
		end
	end
	local function returnNow()
		if token ~= latest or not gui.Enabled then
			return
		end
		hide()
		if workspace:GetServerTimeNow() < deadline then
			remote:FireServer(token)
		end
	end
	gui.Enabled = true
	active[1] = heartbeat:Connect(countdown)
	active[2] = button.Activated:Connect(returnNow)
	active[3] = input.InputBegan:Connect(function(key, consumed)
		if
			not consumed
			and (key.KeyCode == Enum.KeyCode.R or key.KeyCode == Enum.KeyCode.ButtonY)
			and not input:GetFocusedTextBox()
		then
			returnNow()
		end
	end)
	countdown()
end

local offers = remote.OnClientEvent:Connect(offer)
local spawned = player.CharacterAdded:Connect(hide)
gui.Destroying:Connect(function()
	offers:Disconnect()
	spawned:Disconnect()
	hide()
end)
