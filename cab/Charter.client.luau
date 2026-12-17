-- Station intake and local workshop plan. All selections are validated by the server.
local player = game:GetService("Players").LocalPlayer
local gui = player:WaitForChild("PlayerGui")
local service = game:GetService("GuiService")
local input = game:GetService("UserInputService")
local prompts = game:GetService("ProximityPromptService")
local camp = workspace:WaitForChild("Strawn")
local event = game:GetService("ReplicatedStorage"):WaitForChild("CrewCharter")
local ink = Color3.fromRGB(24, 31, 32)
local slate = Color3.fromRGB(48, 60, 59)
local paper = Color3.fromRGB(242, 228, 194)
local gold = Color3.fromRGB(244, 172, 81)
local mint = Color3.fromRGB(151, 209, 185)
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
	v.Font = if size >= 19 then Enum.Font.GothamBold else Enum.Font.GothamMedium
	v.TextWrapped = true
	if click then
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
shade.BackgroundTransparency = 0.23
shade.Active = true
shade.Name = "Intake"
local sheet = ui("Frame", shade, 0, 0, 580, 390, ink)
sheet.AnchorPoint = Vector2.new(0.5, 0.5)
sheet.Position = UDim2.fromScale(0.5, 0.5)
local fit = Instance.new("UIScale")
fit.Parent = sheet
ui("Frame", sheet, 0, 0, 580, 5, gold)
label(
	sheet,
	24,
	15,
	532,
	22,
	"LONE STAR     /     STRAWN STATION                                    CREW REGISTER",
	13,
	gold
)
label(sheet, 24, 42, 532, 38, "Choose your trade", 30, paper)
local trades = { "Scout", "Guard", "Mechanic" }
local perks = { "+3 walk speed", "+25 max health", "+1 scrap per yard or refinery crate" }
local groups = { "Settlers", "Raiders", "Pilgrims", "Traders", "Soldiers" }
local boosts = { "2 scrap", "+2 speed", "+15 health", "+1 speed and 1 scrap", "+8 health and 1 scrap" }
local trade, group = 3, 1
local tradeKeys, groupKeys = {}, {}
local header = label(sheet, 24, 172, 532, 24, "", 16, mint)
local details = label(sheet, 24, 249, 532, 28, "", 15, paper)
local note = label(sheet, 24, 278, 532, 34, "", 14, mint)
local enter
local function refresh()
	local charter = camp:GetAttribute("Charter")
	local fresh = (camp:GetAttribute("wave") or 0) == 0
		and (camp:GetAttribute("scrap") or 0) == 0
		and (camp:GetAttribute("barricades") or 0) == 0
	group = table.find(groups, charter) or group
	for i, b in tradeKeys do
		selectButton(b, i == trade)
	end
	for i, b in groupKeys do
		selectButton(b, i == group)
		b.Selectable = not charter
		b.AutoButtonColor = not charter
	end
	header.Text = if charter
		then "Crew founded by the " .. charter
		else "First to confirm chooses the group for everyone"
	details.Text = groups[group] .. "   /   " .. boosts[group] .. "   ·   Scrap only at an empty start"
	note.Text = if fresh
		then "Salvage rail parts at the yellow marker. Spend 3 scrap on a fence."
		else "Join the existing camp. Your trade lasts for this server."
	enter.Text = if charter
		then "JOIN AS " .. string.upper(trades[trade])
		else "FOUND CAMP   /   " .. string.upper(trades[trade])
end
for i, name in trades do
	tradeKeys[i] = label(
		sheet,
		24 + (i - 1) * 180,
		89,
		172,
		72,
		string.upper(name) .. "\n" .. perks[i],
		15,
		paper,
		function()
			trade = i
			refresh()
		end
	)
end
for i, name in groups do
	groupKeys[i] = label(sheet, 24 + (i - 1) * 108, 203, 100, 40, name, 15, paper, function()
		group = i
		refresh()
	end)
end
enter = label(sheet, 24, 321, 532, 48, "", 19, ink, function()
	event:FireServer("Join", trades[trade], groups[group])
end)
enter.BackgroundColor3 = gold
enter.Modal = true
local plan = ui("Frame", screen, 0, 0, 284, 302, ink)
plan.Name = "Blueprint"
plan.AnchorPoint = Vector2.new(0, 0.5)
plan.Position = UDim2.fromScale(0.018, 0.5)
plan.Visible = false
local scale = Instance.new("UIScale")
scale.Parent = plan
local function resize()
	local size = shade.AbsoluteSize
	fit.Scale = math.clamp(math.min((size.X - 16) / 580, (size.Y - 12) / 390), 0.1, 1.15)
	scale.Scale = math.clamp(math.min(size.X / 690, (size.Y - 16) / 302), 0.1, 1)
end
shade:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
resize()
ui("Frame", plan, 0, 0, 284, 4, gold)
label(plan, 15, 11, 254, 27, "Fence plans", 21, paper)
local stock = label(plan, 15, 39, 254, 23, "", 14, mint)
local names = { "Southwest", "East", "West", "Southeast" }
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
label(plan, 14, 272, 260, 25, "Each fence also blocks 3 on other lanes.", 12, mint)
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
for _, key in { "Charter", "scrap", "barricades", "wave", "BuiltSites", "PlanRevision" } do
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
visibility()
