--!nonstrict
-- First Watch checklist, the live "next upgrade" line, +scrap feedback and
-- the crate restock countdown. All state comes from attributes the server
-- already replicates on workspace.Strawn, so a late joiner sees the camp's
-- current beat and a crew past wave 1 never sees the strip at all.
local players = game:GetService("Players")
local tweens = game:GetService("TweenService")
local tags = game:GetService("CollectionService")
local UI = require(script.Parent.AmberUI)
local Restock = require(script.Parent.Restock)
local player = players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camp = workspace:WaitForChild("Strawn", 90)
if not camp then
	warn("Strawn startup timed out waiting for camp state")
	return
end
local gui = Instance.new("ScreenGui")
gui.Name = "FirstWatch"
gui.ResetOnSpawn = false
gui.DisplayOrder = 1 -- Keep the map and ledger above the checklist.
gui.Parent = playerGui

-- Under the main amber bar, above the siege alert. 420 x 52 at most.
local strip = UI.card(gui, "Strip", 420, 52)
strip.AnchorPoint = Vector2.new(0.5, 0)
strip.Position = UDim2.new(0.5, 0, 0.02, 44)
strip.Size = UDim2.new(0.86, 0, 0, 52)
strip.Visible = false
local beat = UI.label(strip, "", 14, UI.amber, true)
beat.Position = UDim2.fromOffset(8, 2)
beat.Size = UDim2.new(1, -16, 0, 24)
beat.TextTruncate = Enum.TextTruncate.AtEnd
local advice = UI.label(strip, "", 14, UI.cream)
advice.Position = UDim2.fromOffset(8, 26)
advice.Size = UDim2.new(1, -16, 0, 24)
advice.TextTruncate = Enum.TextTruncate.AtEnd
for _, row in { beat, advice } do
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 15
	limit.MinTextSize = 9
	limit.Parent = row
	row.TextScaled = true
end

local nearbyPump
local collapsed = false
local BEAT_ONE = "1/5 · Sign on at the Charter Board (pick billet & doctrine)"
local function refresh()
	local serverBeat = camp:GetAttribute("Beat")
	if serverBeat == nil then
		strip.Visible = false
		return
	end
	local hasTrade = player:GetAttribute("Trade") ~= nil
	if hasTrade and serverBeat == 0 then
		-- Permanent: once the crew is past the five beats it never returns.
		collapsed = true
	end
	local fighting = (camp:GetAttribute("remaining") or 0) > 0
	local line
	if not collapsed then
		if not hasTrade and (camp:GetAttribute("wave") or 0) < 2 then
			line = BEAT_ONE
		elseif serverBeat > 0 then
			line = string.format("%d/5 · %s", serverBeat, camp:GetAttribute("BeatText") or "")
		end
	end
	local upcoming = camp:GetAttribute("NextUpgrade")
	beat.Visible = line ~= nil
	beat.Text = line or ""
	advice.Text = if type(upcoming) == "string" and upcoming ~= "" then "NEXT · " .. upcoming else ""
	if (nearbyPump or serverBeat == 4) and camp:GetAttribute("wave") == 0 and not fighting then
		advice.Text = "A lost watch ends the run. No retry."
	end
	advice.Visible = advice.Text ~= ""
	-- One row sits at the top; two rows fill the strip.
	advice.Position = UDim2.fromOffset(8, if beat.Visible then 26 else 2)
	strip.Size = UDim2.new(0.86, 0, 0, if beat.Visible and advice.Visible then 52 else 28)
	strip.Visible = not fighting and (beat.Visible or advice.Visible)
end
for _, name in { "Beat", "BeatText", "NextUpgrade", "remaining", "wave" } do
	camp:GetAttributeChangedSignal(name):Connect(refresh)
end
local prompts = game:GetService("ProximityPromptService")
prompts.PromptShown:Connect(function(prompt)
	if prompt:GetAttribute("FirstWatchPump") then
		nearbyPump = prompt
		refresh()
	end
end)
prompts.PromptHidden:Connect(function(prompt)
	if prompt == nearbyPump then
		nearbyPump = nil
		refresh()
	end
end)
player:GetAttributeChangedSignal("Trade"):Connect(refresh)
refresh()

-- Follow the same live prompt as the yard billboard, even behind the camera.
local origin = Instance.new("Attachment")
origin.Position = Vector3.new(0, -1.8, 0)
local goal = Instance.new("Attachment")
goal.Parent = workspace.Terrain
local path = Instance.new("Beam")
path.Attachment0, path.Attachment1 = origin, goal
path.Width0, path.Width1 = 0.12, 0.35
path.FaceCamera = true
path.Color = ColorSequence.new(UI.amber)
path.LightEmission = 0.75
path.Transparency = NumberSequence.new(0.18)
path.Enabled = false
path.Parent = goal
local function guide()
	local target = camp:GetAttribute("WatchTarget")
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	path.Enabled = root ~= nil and target ~= nil and beat.Visible and strip.Visible
		and player:GetAttribute("Trade") ~= nil and not camp:GetAttribute("GameOver")
	if path.Enabled then
		origin.Parent = root
		goal.WorldPosition = target + Vector3.new(0, 1, 0)
	end
end
player.CharacterRemoving:Connect(function() origin.Parent = nil path.Enabled = false end)
player.CharacterAdded:Connect(function(char)
	char:WaitForChild("HumanoidRootPart", 10)
	guide()
end)
for _, key in { "WatchTarget", "Beat", "remaining", "GameOver" } do
	camp:GetAttributeChangedSignal(key):Connect(guide)
end
player:GetAttributeChangedSignal("Trade"):Connect(guide)
guide()

-- Floating "+N SCRAP" when the camp's scrap rises.
local last = camp:GetAttribute("scrap") or 0
local pop = UI.label(gui, "", 18, UI.teal, true)
pop.AnchorPoint = Vector2.new(0.5, 0)
pop.Position = UDim2.new(0.5, 0, 0.02, 100)
pop.Size = UDim2.fromOffset(200, 26)
pop.TextXAlignment = Enum.TextXAlignment.Center
pop.TextTransparency = 1
camp:GetAttributeChangedSignal("scrap"):Connect(function()
	local now = camp:GetAttribute("scrap") or 0
	local gained = now - last
	last = now
	if gained > 0 then
		pop.Text = string.format("+%d SCRAP", gained)
		pop.TextTransparency = 0
		pop.Position = UDim2.new(0.5, 0, 0.02, 100)
		tweens:Create(pop, TweenInfo.new(1.4), { TextTransparency = 1, Position = UDim2.new(0.5, 0, 0.02, 80) }):Play()
	end
end)

-- Crate restock countdown on the receipt tags the server already places.
local function watch(tag)
	local function run()
		local seconds = tag:GetAttribute("Restock")
		local label = tag:FindFirstChildOfClass("TextLabel")
		if type(seconds) ~= "number" or not label then
			return
		end
		local started = os.clock()
		task.spawn(function()
			while tag:GetAttribute("Restock") == seconds and tag.Parent do
				local text, done = Restock.text(seconds, os.clock() - started)
				if done then
					return
				end
				if text then
					label.Text = text
				end
				task.wait(1)
			end
		end)
	end
	tag:GetAttributeChangedSignal("Restock"):Connect(run)
	run()
end
tags:GetInstanceAddedSignal("SalvageReceipt"):Connect(watch)
for _, tag in tags:GetTagged("SalvageReceipt") do
	watch(tag)
end
