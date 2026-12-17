-- Station intake and local workshop plan. All selections are validated by the server.
local player = game:GetService("Players").LocalPlayer
local gui = player:WaitForChild("PlayerGui")
local service = game:GetService("GuiService")
local input = game:GetService("UserInputService")
local prompts = game:GetService("ProximityPromptService")
local camp = workspace:WaitForChild("Strawn")
local event = game:GetService("ReplicatedStorage"):WaitForChild("CrewCharter")
local Copy = require(script.Parent.CharterCopy)
local ink = Color3.fromRGB(21, 23, 14)
local slate = Color3.fromRGB(52, 52, 29)
local paper = Color3.fromRGB(255, 231, 154)
local gold = Color3.fromRGB(246, 193, 65)
local mint = Color3.fromRGB(225, 192, 108)
local function ui(kind, parent, x, y, w, h, bg)
	local v = Instance.new(kind)
	v.BorderSizePixel = 0
	v.Position = UDim2.fromOffset(x, y)
	v.Size = UDim2.fromOffset(w, h)
	v.BackgroundTransparency = if bg then 0 else 1
	if bg then
		v.BackgroundColor3 = bg
	end
	v.Parent = parent
	return v
end
local function label(parent, x, y, w, h, text, size, color, click)
	local v = ui(if click then "TextButton" else "TextLabel", parent, x, y, w, h, if click then slate else nil)
	v.Text = text
	v.TextSize = size
	v.TextColor3 = color
	v.Font = Enum.Font.Code
	v.TextWrapped = true
	if click then
		v.BorderSizePixel = 1
		v.BorderColor3 = Color3.fromRGB(155, 128, 53)
		v.Activated:Connect(click)
	else
		v.TextXAlignment = Enum.TextXAlignment.Left
	end
	return v
end
local function selectButton(b, on)
	b.BackgroundColor3 = if on then gold else slate
	b.TextColor3 = if on then ink else paper
end
local screen = Instance.new("ScreenGui")
screen.Name = "CrewDesk"
screen.ResetOnSpawn = false
screen.DisplayOrder = 35
screen.Parent = gui
local shade = ui("Frame", screen, 0, 0, 0, 0, ink)
shade.Size = UDim2.fromScale(1, 1)
shade.BackgroundTransparency = 0.52
shade.Active = true
shade.Name = "Intake"
local sheet = ui("Frame", shade, 0, 0, 1040, 550, ink)
sheet.AnchorPoint = Vector2.new(0.5, 0.5)
sheet.Position = UDim2.fromScale(0.5, 0.5)
local fit = Instance.new("UIScale")
fit.Parent = sheet
sheet.BackgroundTransparency = 0.13
sheet.BorderSizePixel = 1
sheet.BorderColor3 = gold
label(sheet, 24, 12, 475, 43, "LONE STAR  /  CREW REGISTER", 28, gold)
local station = label(sheet, 530, 16, 480, 34, "STRAWN STATION      //      PERSONNEL FILE", 18, mint)
local rule = ui("Frame", sheet, 24, 60, 992, 1, gold)
label(sheet, 24, 75, 480, 30, "01   SELECT TRADE", 21, gold)
local showModel = require(script.Parent.RegisterView)(sheet, ui, label, ink, gold, paper)
local pane = sheet.VisualIndex
local paneScale = Instance.new("UIScale")
paneScale.Parent = pane
label(sheet, 24, 512, 480, 26, "BONEYARD   /   SESSION RECORD", 15, mint)
local trades, perks, groups = Copy.trades, Copy.perks, Copy.groups
local trade, group = Copy.defaultTrade, Copy.defaultGroup
local tradeKeys, groupKeys = {}, {}
local header = label(sheet, 24, 265, 480, 28, "", 17, mint)
local details = label(sheet, 24, 346, 480, 32, "", 16, paper)
local note = label(sheet, 24, 381, 480, 52, "", 18, mint)
local enter
local function refresh()
	showModel(trades[trade])
	local charter = camp:GetAttribute("Charter")
	local founded = camp:GetAttribute("CampFounded") == true or charter ~= nil
	group = table.find(groups, charter) or group
	for i, b in tradeKeys do
		selectButton(b, i == trade)
	end
	-- Once a charter is on file the group row collapses into the header strip.
	for i, b in groupKeys do
		selectButton(b, i == group)
		b.Visible = not founded
		b.Selectable = not founded
		b.AutoButtonColor = not founded
	end
	header.Text = Copy.header(founded, charter)
	details.Position = UDim2.fromOffset(24, if founded then 298 else 346)
	note.Position = UDim2.fromOffset(24, if founded then 346 else 393)
	details.Size = UDim2.fromOffset(480, 44)
	details.TextScaled = true
	details.Text = Copy.details(if founded then charter else groups[group], founded)
	note.Text = Copy.note(founded, charter)
	enter.Text = Copy.enter(founded, trades[trade])
end
for i, name in trades do
	tradeKeys[i] = label(
		sheet,
		24,
		111 + (i - 1) * 48,
		480,
		42,
		string.format("  %-10s %s", string.upper(name), perks[i]),
		17,
		paper,
		function()
			trade = i
			refresh()
		end
	)
	tradeKeys[i].TextXAlignment = Enum.TextXAlignment.Left
end
for i, name in groups do
	groupKeys[i] = label(sheet, 24 + (i - 1) * 98, 298, 88, 41, name, 16, paper, function()
		group = i
		refresh()
	end)
end
label(sheet, 392, 446, 112, 52, "SKIP", 20, paper, function()
	event:FireServer("Join", trades[Copy.defaultTrade], camp:GetAttribute("Charter") or groups[Copy.defaultGroup])
end)
enter = label(sheet, 24, 446, 356, 52, "", 20, ink, function()
	event:FireServer("Join", trades[trade], groups[group])
end)
enter.BackgroundColor3 = gold
enter.Modal = true
local plan = ui("Frame", screen, 0, 0, 284, 366, ink)
plan.Name = "Blueprint"
plan.BackgroundTransparency = 0.12
plan.BorderSizePixel = 1
plan.BorderColor3 = gold
plan.AnchorPoint = Vector2.new(0, 0.5)
plan.Position = UDim2.fromScale(0.018, 0.5)
plan.Visible = false
local scale = Instance.new("UIScale")
scale.Parent = plan
local function resize()
	local size = shade.AbsoluteSize
	local portrait = size.Y > size.X * 1.12
	local offline = pane:GetAttribute("Offline")
	local width = if portrait or offline then 528 else 1040
	local height = if portrait and not offline then 896 else 550
	sheet.Size = UDim2.fromOffset(width, height)
	pane.Visible = not offline
	paneScale.Scale = if portrait then 0.78 else 1
	pane.Position = if portrait then UDim2.fromOffset(74, 546) else UDim2.fromOffset(528, 80)
	station.Visible = not portrait and not offline
	rule.Size = UDim2.fromOffset(width - 48, 1)
	fit.Scale = math.clamp(math.min((size.X - 16) / width, (size.Y - 12) / height), 0.1, 1.55)
	scale.Scale = math.clamp(math.min(size.X / 690, (size.Y - 16) / 366), 0.1, 1)
end
shade:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
resize()
ui("Frame", plan, 0, 0, 284, 4, gold)
label(plan, 15, 11, 254, 27, "Junk gates & fence", 21, paper)
local stock = label(plan, 15, 39, 254, 23, "", 14, mint)
local names = { "South gate", "East gate", "West gate", "SE fence" }
local buttons = {}
local chosen, stamp, active
local confirm
local function draw()
	local mask = camp:GetAttribute("BuiltSites") or 0
	local scrap = camp:GetAttribute("scrap") or 0
	local rev = camp:GetAttribute("PlanRevision")
	if rev ~= stamp then
		chosen = nil
		stamp = rev
	end
	stock.Text = string.format("%d scrap   /   %d of 4 built", scrap, camp:GetAttribute("barricades") or 0)
	for i, b in buttons do
		local done = bit32.btest(mask, 2 ^ (i - 1))
		b.Text = names[i]
			.. "    "
			.. (if done then "BUILT" elseif i == 1 or i == 4 then "-4 south damage" else "-5 lane damage")
		b.Selectable = not done
		selectButton(b, chosen == i)
		if done then
			b.TextColor3 = mint
		end
	end
	tip.Text = camp:GetAttribute("WorkshopVoice") or "Each build also blocks 3 on other lanes."
	confirm.Text = if not chosen
		then "Select a site"
		elseif scrap < 3 then (3 - scrap) .. " scrap short"
		else "Build " .. names[chosen] .. "  /  3 scrap"
	selectButton(confirm, chosen ~= nil and scrap >= 3)
end
for i = 1, 4 do
	buttons[i] = label(plan, 14, 67 + (i - 1) * 39, 256, 34, "", 14, paper, function()
		if not bit32.btest(camp:GetAttribute("BuiltSites") or 0, 2 ^ (i - 1)) then
			chosen = i
			draw()
		end
	end)
end
confirm = label(plan, 14, 230, 256, 40, "", 16, paper, function()
	if chosen and (camp:GetAttribute("scrap") or 0) >= 3 then
		event:FireServer("Build", chosen, stamp)
	end
end)
confirm.Modal = true
local tip = label(plan, 14, 270, 260, 28, "Each build also blocks 3 on other lanes.", 11, mint)
-- Trades swap freely between waves at the workshop. The server decides.
label(plan, 14, 298, 260, 20, "Trade  /  swap between waves", 13, mint)
local swap = {}
for i, name in trades do
	swap[i] = label(plan, 14 + (i - 1) * 86, 318, 82, 44, name, 13, paper, function()
		if player:GetAttribute("Trade") ~= name then
			event:FireServer("Role", name)
		end
	end)
end
local function drawTrade()
	for i, b in swap do
		selectButton(b, player:GetAttribute("Trade") == trades[i])
	end
end
local function visibility()
	shade.Visible = not player:GetAttribute("Trade")
	plan.Visible = active ~= nil and not shade.Visible
	if service.SelectedObject and service.SelectedObject:IsDescendantOf(screen) then
		service.SelectedObject = nil
	end
	if input.GamepadEnabled then
		if shade.Visible then
			service.SelectedObject = tradeKeys[trade]
		elseif plan.Visible then
			for _, b in buttons do
				if b.Selectable then
					service.SelectedObject = b
					break
				end
			end
		end
	end
end
prompts.PromptShown:Connect(function(key)
	if key.Name == "WorkshopFence" then
		active = key
		chosen = nil
		draw()
		visibility()
	end
end)
prompts.PromptHidden:Connect(function(key)
	if key == active then
		active = nil
		visibility()
	end
end)
event.OnClientEvent:Connect(function(message)
	stock.Text = message
	task.delay(2, draw)
end)
player:GetAttributeChangedSignal("Trade"):Connect(visibility)
player:GetAttributeChangedSignal("Trade"):Connect(drawTrade)
for _, key in { "Charter", "CampFounded", "scrap", "barricades", "wave", "BuiltSites", "PlanRevision", "WorkshopVoice" } do
	camp:GetAttributeChangedSignal(key):Connect(function()
		if shade.Visible then
			refresh()
		end
		if plan.Visible then
			draw()
		end
	end)
end
refresh()
draw()
drawTrade()
visibility()
