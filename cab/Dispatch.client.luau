--!nonstrict
-- After-action dispatch and the wave 50 resolution card. The server builds
-- every number; this script only draws them and never blocks movement.
local players = game:GetService("Players")
local input = game:GetService("UserInputService")
local selection = game:GetService("GuiService")
local storage = game:GetService("ReplicatedStorage")
local UI = require(script.Parent.AmberUI)
local WaveReport = { fade = 8.5 }
local player = players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local reports = storage:WaitForChild("DepotWaveReport", 90)
local resolution = storage:WaitForChild("DepotResolution", 90)
if not reports or not resolution then
	warn("Strawn startup timed out waiting for dispatch remotes")
	return
end
local gui = Instance.new("ScreenGui")
gui.Name = "Dispatch"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.Parent = playerGui

-- A card that is already open, or a modal waiting on the player, wins.
local function modalOpen()
	local desk = playerGui:FindFirstChild("CrewDesk")
	local intake = desk and desk:FindFirstChild("Intake")
	local checkpoints = playerGui:FindFirstChild("Checkpoints")
	local over = playerGui:FindFirstChild("GameOver")
	return (intake and intake.Visible)
		or (checkpoints and checkpoints.Enabled)
		or (over and over.Enabled)
		or false
end

local card = UI.card(gui, "AfterAction", 436, 196)
card.AnchorPoint = Vector2.new(0.5, 0)
card.Position = UDim2.new(0.5, 0, 0.02, 126)
card.Size = UDim2.new(0.9, 0, 0, 196)
card.Visible = false
local body = UI.label(card, "", 14, UI.cream)
body.Position = UDim2.fromOffset(10, 6)
body.Size = UDim2.new(1, -64, 1, -12)
body.TextYAlignment = Enum.TextYAlignment.Top
local text = Instance.new("UITextSizeConstraint")
text.MaxTextSize = 15
text.MinTextSize = 10
text.Parent = body
local close = UI.button(card, "X", UI.minimum)
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -4, 0, 4)
close.Name = "Dismiss"
local current = 0
local function hideCard()
	current += 1
	card.Visible = false
	UI.release(selection, gui)
end
close.Activated:Connect(hideCard)
UI.closeOnB(input, function()
	return card.Visible
end, hideCard)
input.InputBegan:Connect(function(key, processed)
	if card.Visible and not processed and key.KeyCode == Enum.KeyCode.Tab and not input:GetFocusedTextBox() then
		hideCard()
	end
end)

local pending
local function show(report)
	local ok, lines = pcall(function()
		if report.firstWatch then
			return report.firstWatch
		end
		local title = if report.cleared
			then string.format("WAVE %d HELD", report.wave)
			else string.format("YARD BREACHED / WAVE %d", report.wave)
		local out = {
			title,
			string.format("Hull %d%% → %d%%  /  Gates %d/4", report.hullBefore, report.hullAfter, report.gatesStanding),
		}
		local take = string.format("+%d scrap", report.scrapEarned)
		if report.capsEarned > 0 then
			take ..= string.format(" · +%d Caps", report.capsEarned)
		end
		if report.workforceYieldText ~= "" then
			take ..= " · " .. report.workforceYieldText
		end
		table.insert(out, take)
		for _, extra in {
			report.standoutText,
			report.doctrineText,
			report.nextThreatText,
			report.voiceText,
			report.nextUpgradeText,
		} do
			if extra and extra ~= "" then
				table.insert(out, extra)
			end
		end
		return out
	end)
	if not ok then
		return
	end
	local first = report.firstWatch ~= nil
	card.Position = if first then UDim2.fromScale(0.5, 0.5) else UDim2.new(0.5, 0, 0.02, 126)
	card.AnchorPoint = Vector2.new(0.5, if first then 0.5 else 0)
	card.Size = UDim2.new(0.9, 0, 0, if first then 112 else 196)
	body.TextScaled = first
	body.Text = table.concat(lines, "\n")
	current += 1
	local mine = current
	card.Visible = true
	task.delay(WaveReport.fade, function()
		if current == mine then
			card.Visible = false
		end
	end)
end
reports.OnClientEvent:Connect(function(report)
	if type(report) ~= "table" then
		return
	end
	-- Dock behind a modal instead of covering it, then drop a stale report.
	pending = report
	local mine = report
	task.spawn(function()
		for _ = 1, 40 do
			if pending ~= mine then
				return
			end
			if not modalOpen() then
				pending = nil
				show(mine)
				return
			end
			task.wait(0.5)
		end
		if pending == mine then
			pending = nil
		end
	end)
end)

-- Wave 50 resolution. Two clear actions; neither locks controls.
local modal = UI.card(gui, "Resolution", 470, 330)
modal.AnchorPoint = Vector2.new(0.5, 0.5)
modal.Position = UDim2.fromScale(0.5, 0.5)
modal.Size = UDim2.new(0.94, 0, 0, 330)
modal.Visible = false
local title = UI.label(modal, "", 20, UI.amber, true)
title.Position = UDim2.fromOffset(12, 8)
title.Size = UDim2.new(1, -24, 0, 26)
local detail = UI.label(modal, "", 14, UI.cream)
detail.Position = UDim2.fromOffset(12, 40)
detail.Size = UDim2.new(1, -24, 0, 170)
detail.TextYAlignment = Enum.TextYAlignment.Top
local endless = UI.button(modal, "Hold the Line — Enter Endless Watch (Wave 51+)", 200)
endless.AnchorPoint = Vector2.new(0, 1)
endless.Position = UDim2.new(0, 10, 1, -10)
endless.Size = UDim2.new(0.5, -15, 0, 60)
local archive = UI.button(modal, "Copy Victory STR1 Code", 200)
archive.AnchorPoint = Vector2.new(1, 1)
archive.Position = UDim2.new(1, -10, 1, -10)
archive.Size = UDim2.new(0.5, -15, 0, 60)
local function closeModal()
	modal.Visible = false
	UI.release(selection, gui)
end
endless.Activated:Connect(closeModal)
archive.Activated:Connect(function()
	resolution:FireServer("Code")
	closeModal()
end)
UI.closeOnB(input, function()
	return modal.Visible
end, closeModal)
resolution.OnClientEvent:Connect(function(payload)
	if type(payload) ~= "table" then
		return
	end
	hideCard()
	title.Text = tostring(payload.title or "STRAWN HELD")
	local lines = { tostring(payload.summary or "") }
	for _, line in payload.lines or {} do
		table.insert(lines, tostring(line))
	end
	if type(payload.standout) == "string" and payload.standout ~= "" then
		table.insert(lines, payload.standout)
	end
	table.insert(lines, tostring(payload.buff or ""))
	table.insert(lines, tostring(payload.prompt or ""))
	detail.Text = table.concat(lines, "\n\n")
	modal.Visible = true
	UI.focus(selection, input, endless)
end)
