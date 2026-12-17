--!nonstrict
-- Owner-only admin flight HUD. Only the owner's client builds it. The server
-- still validates every request, so this check is cosmetic, not security.
-- Desktop: V toggles, [ and ] change speed, Space climbs, Shift descends.
-- Touch: on-screen FLY, speed and climb buttons. Movement uses the Humanoid's
-- MoveDirection, which covers WASD, thumbstick and touch input alike.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local Rules = require(RS:WaitForChild("Shared"):WaitForChild("AdminFlightRules"))

local lp = Players.LocalPlayer
if lp.UserId ~= Rules.OWNER_USER_ID then
	return
end

local remote = RS:WaitForChild("AdminFlight")
local st = { active = false, landing = false, speed = Rules.DEFAULT_SPEED }
local keyUp, keyDown = false, false
local touchUp, touchDown = false, false

local gui = Instance.new("ScreenGui")
gui.Name = "AdminFlightHUD"
gui.ResetOnSpawn = false
gui.DisplayOrder = 2 -- Keep the map, ledger and intake above owner controls on phones.
gui.Parent = lp:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0, 1)
panel.Position = UDim2.new(0, 12, 1, -96)
panel.Size = UDim2.new(0, 260, 0, 118)
panel.BackgroundColor3 = Color3.fromRGB(28, 24, 18)
panel.BackgroundTransparency = 0.15
panel.BorderSizePixel = 0
panel.Parent = gui

local status = Instance.new("TextLabel")
status.Name = "Status"
status.BackgroundTransparency = 1
status.Position = UDim2.new(0, 8, 0, 4)
status.Size = UDim2.new(1, -16, 0, 22)
status.Font = Enum.Font.Code
status.TextSize = 16
status.TextXAlignment = Enum.TextXAlignment.Left
status.TextColor3 = Color3.fromRGB(240, 226, 190)
status.Parent = panel

local hint = Instance.new("TextLabel")
hint.Name = "Hint"
hint.BackgroundTransparency = 1
hint.Position = UDim2.new(0, 8, 0, 26)
hint.Size = UDim2.new(1, -16, 0, 16)
hint.Font = Enum.Font.Code
hint.TextSize = 12
hint.TextXAlignment = Enum.TextXAlignment.Left
hint.TextColor3 = Color3.fromRGB(190, 170, 130)
hint.TextScaled = true
hint.Text = if UIS.PreferredInput == Enum.PreferredInput.Gamepad
    then "Select fly   L3 day   LB/RB speed   A/B lift"
    else "V fly  N day  [ ] speed  Space/Shift"
hint.Parent = panel

local function makeButton(name, text, x, y, w, h)
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = text
	b.Position = UDim2.new(0, x, 0, y)
	b.Size = UDim2.new(0, w, 0, h)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 14
	b.TextColor3 = Color3.fromRGB(245, 235, 210)
	b.BackgroundColor3 = Color3.fromRGB(96, 62, 30)
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	b.Parent = panel
	return b
end

local flyButton = makeButton("Fly", "FLY", 8, 48, 74, 28)
local slowButton = makeButton("Slower", "-", 88, 48, 36, 28)
local fastButton = makeButton("Faster", "+", 128, 48, 36, 28)
local upButton = makeButton("Up", "UP", 172, 48, 36, 28)
local downButton = makeButton("Down", "DN", 216, 48, 36, 28)

local dayButton = makeButton("Day", "DAY", 8, 82, 74, 28)

local function refresh()
	local mode = st.landing and "SETTLING" or (st.active and "FLYING" or "GROUNDED")
	status.Text = ("ADMIN %s  speed %d%s"):format(mode, st.speed, st.day and "  DAY" or "")
	flyButton.Text = st.active and "LAND" or "FLY"
	dayButton.Text = st.day and "NIGHT" or "DAY"
end

local function toggle()
	remote:FireServer("Toggle", {})
end

local function changeSpeed(direction)
	local target = Rules.nextSpeed(st.speed, direction)
	st.speed = target
	refresh()
	remote:FireServer("Speed", { speed = target })
end

flyButton.Activated:Connect(toggle)
dayButton.Activated:Connect(function()
	remote:FireServer("Day", {})
end)
slowButton.Activated:Connect(function()
	changeSpeed(-1)
end)
fastButton.Activated:Connect(function()
	changeSpeed(1)
end)
upButton.MouseButton1Down:Connect(function()
	touchUp = true
end)
upButton.MouseButton1Up:Connect(function()
	touchUp = false
end)
downButton.MouseButton1Down:Connect(function()
	touchDown = true
end)
downButton.MouseButton1Up:Connect(function()
	touchDown = false
end)

UIS.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	local key = input.KeyCode
	-- Gamepad: Select toggles flight and L3 toggles day. While flying, the
	-- bumpers change speed and A / B climb and descend.
	local flying = st.active
	if key == Enum.KeyCode.V or key == Enum.KeyCode.ButtonSelect then
		toggle()
	elseif key == Enum.KeyCode.ButtonL3 or key == Enum.KeyCode.N then
		remote:FireServer("Day", {})
	elseif key == Enum.KeyCode.RightBracket or (flying and key == Enum.KeyCode.ButtonR1) then
		changeSpeed(1)
	elseif key == Enum.KeyCode.LeftBracket or (flying and key == Enum.KeyCode.ButtonL1) then
		changeSpeed(-1)
	elseif key == Enum.KeyCode.Space or (flying and key == Enum.KeyCode.ButtonA) then
		keyUp = true
	elseif key == Enum.KeyCode.LeftShift or (flying and key == Enum.KeyCode.ButtonB) then
		keyDown = true
	end
end)
UIS.InputEnded:Connect(function(input)
	local key = input.KeyCode
	if key == Enum.KeyCode.Space or key == Enum.KeyCode.ButtonA then
		keyUp = false
	elseif key == Enum.KeyCode.LeftShift or key == Enum.KeyCode.ButtonB then
		keyDown = false
	end
end)

remote.OnClientEvent:Connect(function(kind, data)
	if kind ~= "Status" or type(data) ~= "table" then
		return
	end
	st.active = data.active == true
	st.landing = data.landing == true
	st.day = data.day == true
	if type(data.speed) == "number" then
		st.speed = data.speed
	end
	refresh()
end)

-- Send intent at about 20 Hz while flying. The server clamps everything.
local acc = 0
Run.Heartbeat:Connect(function(dt)
	if not st.active then
		return
	end
	acc += dt
	if acc < 0.05 then
		return
	end
	acc = 0
	local char = lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local md = hum and hum.MoveDirection or Vector3.zero
	local lift = 0
	if keyUp or touchUp then
		lift += 1
	end
	if keyDown or touchDown then
		lift -= 1
	end
	remote:FireServer("Move", { x = md.X, z = md.Z, lift = lift })
end)

refresh()
