--!nonstrict
-- Terminal defeat card. The server latches GameOver on workspace.Strawn when
-- a wave overruns the yard. There is nothing to press: no retry, no restore,
-- no rebuild. Players who join afterwards read the same attributes and see
-- the same card. It dims the screen and blocks menu clicks, never movement.
local players = game:GetService("Players")
local UI = require(script.Parent.AmberUI)
local player = players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camp = workspace:WaitForChild("Strawn", 90)
if not camp then
	warn("Strawn startup timed out waiting for camp state")
	return
end
local gui = Instance.new("ScreenGui")
gui.Name = "GameOver"
gui.ResetOnSpawn = false
gui.DisplayOrder = 40
gui.Enabled = false
gui.Parent = playerGui

local shade = Instance.new("Frame")
shade.Name = "Shade"
shade.Size = UDim2.fromScale(1, 1)
shade.BackgroundColor3 = Color3.fromRGB(20, 8, 6)
shade.BackgroundTransparency = 0.38
shade.BorderSizePixel = 0
shade.Active = true
shade.Parent = gui

local card = UI.card(shade, "Defeat", 470, 250)
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.45)
card.Size = UDim2.new(0.92, 0, 0, 250)
local title = UI.label(card, "GAME OVER", 30, UI.rust, true)
title.Position = UDim2.fromOffset(14, 12)
title.Size = UDim2.new(1, -28, 0, 36)
local wave = UI.label(card, "", 18, UI.amber, true)
wave.Position = UDim2.fromOffset(14, 54)
wave.Size = UDim2.new(1, -28, 0, 26)
local story = UI.label(card, "", 16, UI.cream)
story.Position = UDim2.fromOffset(14, 90)
story.Size = UDim2.new(1, -28, 0, 56)
story.TextYAlignment = Enum.TextYAlignment.Top
local notice = UI.label(card, "", 14, UI.teal)
notice.Position = UDim2.fromOffset(14, 154)
notice.Size = UDim2.new(1, -28, 0, 80)
notice.TextYAlignment = Enum.TextYAlignment.Top
-- Brighten the title bar so the card reads as final, not a dismissable toast.
local bar = Instance.new("Frame")
bar.BorderSizePixel = 0
bar.BackgroundColor3 = UI.rust
bar.Size = UDim2.new(1, 0, 0, 4)
bar.Parent = card

-- Once the yard falls every other panel closes and stays closed: the map, the
-- ledger, the checkpoint box, the intake and every HUD card. Only this card and
-- the depot bar remain. Nothing is destroyed, so a new session starts clean.
local keep = { GameOver = true, Depot = true }
local locked = {}
local fallen = false
local function lock(other)
	if not other:IsA("ScreenGui") or keep[other.Name] or locked[other] then
		return
	end
	locked[other] = true
	other.Enabled = false
	other:GetPropertyChangedSignal("Enabled"):Connect(function()
		if fallen and other.Enabled then
			other.Enabled = false
		end
	end)
end
playerGui.ChildAdded:Connect(function(other)
	if fallen then
		lock(other)
	end
end)

local function refresh()
	local over = camp:GetAttribute("GameOver") == true
	fallen = over
	gui.Enabled = over
	if not over then
		return
	end
	for _, other in playerGui:GetChildren() do
		lock(other)
	end
	local lost = camp:GetAttribute("GameOverWave") or 0
	wave.Text = string.format("THE YARD FELL ON WAVE %d", lost)
	story.Text = tostring(camp:GetAttribute("GameOverText") or "")
	notice.Text = tostring(camp:GetAttribute("GameOverNotice") or "")
end
for _, name in { "GameOver", "GameOverWave", "GameOverText", "GameOverNotice" } do
	camp:GetAttributeChangedSignal(name):Connect(refresh)
end
refresh()
