--!nonstrict
-- Yard Breached: the host picks Retry (last watch slate, with an emergency
-- floor) or Rebuild (wave zero). Everyone else sees the wait. A field crew
-- far from camp may Regroup for 15 seconds after a Retry. The card never
-- captures movement or camera input.
local players = game:GetService("Players")
local input = game:GetService("UserInputService")
local selection = game:GetService("GuiService")
local storage = game:GetService("ReplicatedStorage")
local UI = require(script.Parent.AmberUI)
local player = players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camp = workspace:WaitForChild("Strawn", 90)
local remote = storage:WaitForChild("DepotRecovery", 90)
if not camp or not remote then
	warn("Strawn startup timed out waiting for recovery")
	return
end
local gui = Instance.new("ScreenGui")
gui.Name = "Recovery"
gui.ResetOnSpawn = false
gui.DisplayOrder = 30
gui.Enabled = false
gui.Parent = playerGui

local card = UI.card(gui, "YardBreached", 450, 226)
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.42)
card.Size = UDim2.new(0.94, 0, 0, 226)
local title = UI.label(card, "", 20, UI.amber, true)
title.Position = UDim2.fromOffset(12, 8)
title.Size = UDim2.new(1, -24, 0, 26)
local copy = UI.label(
	card,
	"Perimeter buckled and the yard took fire. Roll back to the last watch slate, or clear the ash and start fresh.",
	14,
	UI.cream
)
copy.Position = UDim2.fromOffset(12, 40)
copy.Size = UDim2.new(1, -24, 0, 64)
copy.TextYAlignment = Enum.TextYAlignment.Top
local retry = UI.button(card, "[1]  Retry from Checkpoint", 200)
retry.AnchorPoint = Vector2.new(0, 1)
retry.Position = UDim2.new(0, 10, 1, -10)
retry.Size = UDim2.new(0.5, -15, 0, 64)
local rebuild = UI.button(card, "[2]  Rebuild from Wave 1", 200)
rebuild.AnchorPoint = Vector2.new(1, 1)
rebuild.Position = UDim2.new(1, -10, 1, -10)
rebuild.Size = UDim2.new(0.5, -15, 0, 64)
local waiting = UI.label(card, "Waiting on the host to choose.", 14, UI.teal)
waiting.Position = UDim2.new(0, 12, 1, -74)
waiting.Size = UDim2.new(1, -24, 0, 24)

-- Regroup is a separate, non-blocking offer. It lives outside the card so a
-- player in the field can take it with the card closed.
local offer = Instance.new("TextButton")
offer.Name = "Regroup"
offer.AnchorPoint = Vector2.new(0.5, 1)
offer.Position = UDim2.new(0.5, 0, 1, -150)
offer.Size = UDim2.fromOffset(240, UI.minimum)
offer.BackgroundColor3 = UI.header
offer.BackgroundTransparency = 0.16
offer.BorderSizePixel = 0
offer.Font = Enum.Font.GothamMedium
offer.TextSize = 15
offer.TextColor3 = UI.cream
offer.Text = "Regroup at Boneyard  [H]"
offer.Visible = false
offer.Parent = gui
local stroke = Instance.new("UIStroke")
stroke.Color = UI.stroke
stroke.Transparency = 0.38
stroke.Parent = offer

local function isHost()
	return camp:GetAttribute("HostUserId") == player.UserId
end
local function pending()
	return camp:GetAttribute("RecoveryPending") == true
end
local function refresh()
	local open = pending()
	title.Text = string.format("YARD BREACHED  /  WAVE %d", camp:GetAttribute("RecoveryWave") or 0)
	card.Visible = open
	retry.Visible = open and isHost()
	rebuild.Visible = open and isHost()
	waiting.Visible = open and not isHost()
	gui.Enabled = open or offer.Visible
	if open then
		UI.focus(selection, input, if isHost() then retry else nil)
	else
		UI.release(selection, gui)
	end
end
local function choose(action)
	if pending() and isHost() then
		remote:FireServer(action)
	end
end
retry.Activated:Connect(function()
	choose("Retry")
end)
rebuild.Activated:Connect(function()
	choose("Rebuild")
end)
local function regroupAvailable()
	local window = camp:GetAttribute("RegroupUntil") or 0
	if window < workspace:GetServerTimeNow() or pending() then
		return false
	end
	local char = player.Character
	local h = char and char:FindFirstChildOfClass("Humanoid")
	if not h or h.Health <= 0 or h.Sit or h.SeatPart then
		return false
	end
	local pos = char:GetPivot().Position
	return Vector3.new(pos.X, 0, pos.Z).Magnitude > 220
end
local function updateOffer()
	offer.Visible = regroupAvailable()
	gui.Enabled = pending() or offer.Visible
end
local function regroup()
	if offer.Visible then
		remote:FireServer("Regroup")
		offer.Visible = false
		updateOffer()
	end
end
offer.Activated:Connect(regroup)
input.InputBegan:Connect(function(key, processed)
	if processed or input:GetFocusedTextBox() then
		return
	end
	local code = key.KeyCode
	-- ButtonA already activates the focused button, so it is not bound here.
	if code == Enum.KeyCode.One then
		choose("Retry")
	elseif code == Enum.KeyCode.Two or code == Enum.KeyCode.ButtonX then
		choose("Rebuild")
	elseif code == Enum.KeyCode.H or code == Enum.KeyCode.ButtonY then
		regroup()
	end
end)
for _, name in { "RecoveryPending", "RecoveryWave", "HostUserId" } do
	camp:GetAttributeChangedSignal(name):Connect(refresh)
end
camp:GetAttributeChangedSignal("RegroupUntil"):Connect(updateOffer)
remote.OnClientEvent:Connect(function()
	refresh()
	updateOffer()
end)
-- Distance and the 15 second window change without an attribute event, so
-- check twice a second only while a window is open.
task.spawn(function()
	while true do
		task.wait(0.5)
		if (camp:GetAttribute("RegroupUntil") or 0) >= workspace:GetServerTimeNow() or offer.Visible then
			updateOffer()
		end
	end
end)
refresh()
