--!nonstrict
-- One active ability per trade: Q, gamepad L1 or the compact touch button.
-- The server checks the cooldown, seat and role; this only asks and shows
-- the cooldown from the replicated AbilityReadyAt timestamp.
local players = game:GetService("Players")
local input = game:GetService("UserInputService")
local actions = game:GetService("ContextActionService")
local prompts = game:GetService("ProximityPromptService")
local tweens = game:GetService("TweenService")
local storage = game:GetService("ReplicatedStorage")
local UI = require(script.Parent.AmberUI)
local RoleInput = require(script.Parent.RoleInput)
local player = players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remote = storage:WaitForChild("RoleAbility", 90)
if not remote then
	-- Camps without a charter have no abilities.
	return
end
local names = { Scout = "Line Flare", Guard = "Iron Brace", Mechanic = "Hot Patch" }
-- Matches Abilities.flare.seconds on the server; the server clears the point.
local Abilities = { flareSeconds = 6 }

local gui = Instance.new("ScreenGui")
gui.Name = "RoleKit"
gui.ResetOnSpawn = false
gui.DisplayOrder = 12
gui.Parent = playerGui

-- 48 x 48 above the ammo and status HUD on touch; always at least 44.
local button = UI.button(gui, "", 48)
button.Name = "Ability"
button.Size = UDim2.fromOffset(48, 48)
button.AnchorPoint = Vector2.new(1, 1)
button.Position = UDim2.new(1, -16, 1, -188)
button.BackgroundTransparency = 0.16
button.Font = Enum.Font.Code
button.TextSize = 14
local fill = Instance.new("Frame")
fill.Name = "Cooldown"
fill.AnchorPoint = Vector2.new(0, 1)
fill.Position = UDim2.fromScale(0, 1)
fill.Size = UDim2.fromScale(1, 0)
fill.BackgroundColor3 = UI.rust
fill.BackgroundTransparency = 0.35
fill.BorderSizePixel = 0
fill.ZIndex = 2
fill.Parent = button
local toast = UI.label(gui, "", 15, UI.cream)
toast.AnchorPoint = Vector2.new(1, 1)
toast.Position = UDim2.new(1, -72, 1, -196)
toast.Size = UDim2.fromOffset(190, 36)
toast.TextXAlignment = Enum.TextXAlignment.Right

local function role()
	return player:GetAttribute("Trade")
end
-- The camp's terminal latch: no power, no button, no press once the yard falls.
local function fallen()
	local camp = workspace:FindFirstChild("Strawn")
	return camp ~= nil and camp:GetAttribute("GameOver") == true
end
local function onFoot()
	local char = player.Character
	local h = char and char:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.Health > 0 and not h.Sit and h.SeatPart == nil
end
-- Touch users get the button; keyboard and gamepad users keep a clear screen.
local function sync()
	local key = role()
	button.Visible = RoleInput.showButton(
		key,
		onFoot(),
		input.TouchEnabled,
		input.PreferredInput == Enum.PreferredInput.Gamepad,
		fallen()
	)
	button.Text = if names[key] then string.sub(names[key], 1, 4):upper() else ""
end

local function cooldown()
	local ready = player:GetAttribute("AbilityReadyAt")
	local left = if ready then ready - workspace:GetServerTimeNow() else 0
	if left > 0.1 then
		-- Zero polling: one tween drains the fill for the whole cooldown.
		fill.Size = UDim2.fromScale(1, 1)
		tweens:Create(fill, TweenInfo.new(left, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1, 0) }):Play()
	else
		fill.Size = UDim2.fromScale(1, 0)
	end
end
player:GetAttributeChangedSignal("AbilityReadyAt"):Connect(cooldown)

-- Line Flare: a short-lived beacon on the point the server picked. The marker
-- is a local, invisible anchor with a billboard, never a map prop.
local beacon
player:GetAttributeChangedSignal("FlarePoint"):Connect(function()
	local point = player:GetAttribute("FlarePoint")
	if beacon then
		beacon:Destroy()
		beacon = nil
	end
	if typeof(point) ~= "Vector3" then
		return
	end
	local anchor = Instance.new("Part")
	anchor.Name = "FlareBeacon"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = point + Vector3.new(0, 6, 0)
	local mark = Instance.new("BillboardGui")
	mark.Size = UDim2.fromOffset(120, 28)
	mark.AlwaysOnTop = true
	mark.MaxDistance = 600
	mark.Adornee = anchor
	local text = UI.label(mark, "FLARE", 16, UI.amber, true)
	text.Size = UDim2.fromScale(1, 1)
	text.TextXAlignment = Enum.TextXAlignment.Center
	text.BackgroundTransparency = 0.3
	text.BackgroundColor3 = UI.fill
	mark.Parent = anchor
	anchor.Parent = workspace
	beacon = anchor
	local mine = anchor
	task.delay(Abilities.flareSeconds, function()
		if beacon == mine then
			beacon = nil
		end
		mine:Destroy()
	end)
end)
player:GetAttributeChangedSignal("Trade"):Connect(sync)

-- The "Gate watch" prompt uses L1 at the pump. Let it win while it shows.
local watching = false
prompts.PromptShown:Connect(function(prompt)
	if prompt.GamepadKeyCode == Enum.KeyCode.ButtonL1 then
		watching = true
	end
end)
prompts.PromptHidden:Connect(function(prompt)
	if prompt.GamepadKeyCode == Enum.KeyCode.ButtonL1 then
		watching = false
	end
end)

local function press(key)
	local decision = RoleInput.decide({
		role = role(),
		onFoot = onFoot(),
		typing = input:GetFocusedTextBox() ~= nil,
		key = key,
		watching = watching,
		over = fallen(),
	})
	if decision == "use" then
		remote:FireServer("Use")
	end
	return decision
end
-- The touch button has no key; it is always a deliberate press.
button.Activated:Connect(function()
	press("Q")
end)
actions:BindAction("RoleAbility", function(_, state, object)
	if state ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end
	local decision = press(if object.KeyCode == Enum.KeyCode.ButtonL1 then "ButtonL1" else "Q")
	-- Only swallow a press the ability used. Everything else stays with the game.
	return if decision == "use" then Enum.ContextActionResult.Sink else Enum.ContextActionResult.Pass
end, false, Enum.KeyCode.Q, Enum.KeyCode.ButtonL1)

remote.OnClientEvent:Connect(function(message)
	toast.Text = tostring(message)
	local current = toast.Text
	task.delay(2, function()
		if toast.Text == current then
			toast.Text = ""
		end
	end)
end)
input:GetPropertyChangedSignal("PreferredInput"):Connect(sync)
-- The character may already exist when this script starts, so hook it too.
local function hook(char)
	sync()
	local h = char:WaitForChild("Humanoid", 10)
	if h then
		h:GetPropertyChangedSignal("SeatPart"):Connect(sync)
	end
end
player.CharacterAdded:Connect(hook)
if player.Character then
	task.spawn(hook, player.Character)
end
sync()
cooldown()
