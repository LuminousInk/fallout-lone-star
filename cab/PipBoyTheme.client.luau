-- Applies the Pip-Boy phosphor look to every ScreenGui the game puts in
-- PlayerGui, including panels that keep their own palette (Ledger, Charter,
-- FieldGuide, County, Siege and the rest). Layout, sizes, text and controls are
-- untouched. Set the NoPhosphor attribute on a ScreenGui to opt out.
local players = game:GetService("Players")
local UI = require(script.Parent.AmberUI)
local playerGui = players.LocalPlayer:WaitForChild("PlayerGui")
local stops = {}

local function adopt(gui)
	if gui:IsA("ScreenGui") and not stops[gui] then
		stops[gui] = UI.watch(gui)
	end
end

local added = playerGui.ChildAdded:Connect(adopt)
playerGui.ChildRemoved:Connect(function(gui)
	local stop = stops[gui]
	if stop then
		stops[gui] = nil
		stop()
	end
end)
for _, gui in playerGui:GetChildren() do
	adopt(gui)
end
script.Destroying:Once(function()
	added:Disconnect()
	for _, stop in stops do
		stop()
	end
	table.clear(stops)
end)
