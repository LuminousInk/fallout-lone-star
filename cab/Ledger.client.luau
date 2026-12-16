-- Read-only projection of the server ledger. Only action names and indices leave this client.
local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local input = game:GetService("UserInputService")
local selection = game:GetService("GuiService")
local event = game:GetService("ReplicatedStorage"):WaitForChild("CampLedger", 90)
if not event then
	warn("CampLedger unavailable")
	return
end

local iron = Color3.fromRGB(31, 35, 33)
local steel = Color3.fromRGB(45, 50, 46)
local brass = Color3.fromRGB(101, 78, 43)
local gold = Color3.fromRGB(239, 194, 115)
local cream = Color3.fromRGB(251, 236, 201)
local muted = Color3.fromRGB(201, 200, 178)
local gui = Instance.new("ScreenGui")
gui.Name = "CampLedger"
gui.DisplayOrder = 5
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui
local connections = {}
local function listen(signal, handler)
	table.insert(connections, signal:Connect(handler))
end
gui.Destroying:Once(function()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end)

local function box(parent, kind, name, pos, size, color)
	local obj = Instance.new(kind)
	obj.Name = name
	obj.BackgroundColor3 = color
	obj.Position = pos
	obj.Size = size
	obj.BorderSizePixel = 0
	obj.Parent = parent
	return obj
end
local function text(parent, name, title, pos, size, color, click)
	local obj = box(parent, click and "TextButton" or "TextLabel", name, pos, size, brass)
	obj.Text = title
	obj.TextSize = 15
	obj.TextWrapped = true
	obj.Font = click and Enum.Font.GothamBold or Enum.Font.GothamMedium
	obj.TextColor3 = color
	if click then
		obj.Activated:Connect(click)
	else
		obj.TextXAlignment = Enum.TextXAlignment.Left
		obj.BackgroundTransparency = 1
	end
	return obj
end

local panel = box(gui, "Frame", "Panel", UDim2.fromScale(0.5, 0.5), UDim2.new(1, -12, 1, -12), iron) :: Frame
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Active = true
panel.Visible = false
panel.SelectionGroup = true
for _, edge in { "Up", "Down", "Left", "Right" } do
	panel["SelectionBehavior" .. edge] = Enum.SelectionBehavior.Stop
end
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(562, 612)
limit.Parent = panel
box(panel, "Frame", "Rule", UDim2.new(), UDim2.new(1, 0, 0, 3), gold)
local heading = text(panel, "Stock", "", UDim2.fromOffset(12, 4), UDim2.new(1, -90, 0, 44), cream)
local footer = text(panel, "Desk", "", UDim2.new(0, 12, 1, -44), UDim2.new(1, -24, 0, 44), gold)
footer.TextSize = 14
local toast = text(gui, "Notice", "", UDim2.fromScale(0.5, 0.56), UDim2.new(0.92, 0, 0, 58), cream)
toast.AnchorPoint = Vector2.new(0.5, 0.5)
toast.BackgroundColor3 = iron
toast.BackgroundTransparency = 0
toast.TextXAlignment = Enum.TextXAlignment.Center
toast.Visible = false
local toastLimit = limit:Clone()
toastLimit.Parent = toast

local function get(key)
	return event:GetAttribute(key) or 0
end
local function flag(key, index)
	return bit32.band(get(key), bit32.lshift(1, index - 1)) ~= 0
end
local tabs, pages, refreshers = {}, {}, {}
local current = 1
local notice
local function refresh()
	toast.Visible = notice ~= nil and not panel.Visible
	toast.Text = notice or ""
	if not panel.Visible then
		return
	end
	heading.Text = string.format(
		"Day %d    /    %d scrap    /    %d caps    /    %d goods",
		get("day"),
		get("scrap"),
		get("caps"),
		get("goods")
	)
	local status = if get("active") > 0 then "   ·   " .. get("active") .. " hostiles" else ""
	if get("away") > 0 then
		status ..= "   ·   " .. get("away") .. " away"
	end
	footer.Text = notice or ("Desk within 16 studs   /   E -41   N -74" .. status)
	for _, update in refreshers[current] do
		update()
	end
end
local function showPage(index)
	current = index
	for i, tab in tabs do
		tab.BackgroundColor3 = if i == current then gold else steel
		tab.TextColor3 = if i == current then iron else cream
		pages[i].Visible = i == current
	end
	refresh()
end
local function setOpen(open)
	panel.Visible = open
	if open then
		showPage(current)
		if input:GetLastInputType().Name:match("^Gamepad") then
			selection.SelectedObject = tabs[current]
		end
	elseif selection.SelectedObject and selection.SelectedObject:IsDescendantOf(panel) then
		selection.SelectedObject = nil
	end
	refresh()
end
local close = text(panel, "Close", "Close", UDim2.new(1, -76, 0, 6), UDim2.fromOffset(70, 38), cream, function()
	setOpen(false)
end)
close.Modal = true
local toggle = text(gui, "Open", "DESK  [T]", UDim2.new(0.93, 0, 0.02, 116), UDim2.fromOffset(106, 38), gold, function()
	setOpen(true)
end)
toggle.AnchorPoint = Vector2.new(1, 0)
toggle.BackgroundColor3 = iron
toggle.Selectable = false
local function hint()
	toggle.Text = if input:GetLastInputType().Name:match("^Gamepad")
		then "DESK  [↑]"
		elseif input.TouchEnabled then "DESK"
		else "DESK  [T]"
end
hint()
listen(input.LastInputTypeChanged, hint)

for i, name in { "Work", "Trade", "Allies" } do
	tabs[i] = text(panel, name, name, UDim2.new((i - 1) / 3, 4, 0, 48), UDim2.new(1 / 3, -8, 0, 40), cream, function()
		showPage(i)
	end)
	local page = box(panel, "ScrollingFrame", name .. "Page", UDim2.fromOffset(4, 94), UDim2.new(1, -8, 1, -138), iron)
	page.CanvasSize = UDim2.new()
	page.ScrollBarThickness = 5
	page.ScrollBarImageColor3 = gold
	page.ScrollingDirection = Enum.ScrollingDirection.Y
	page.Selectable = false
	pages[i] = page
	refreshers[i] = {}
end

-- Rows are built once. Attribute changes never replace a button or reset scroll.
local cargo = 1
local function row(pageIndex, title, detail, buttons)
	local page = pages[pageIndex]
	local height = (detail and 74 or 40) + (buttons and 48 or 0)
	local y = page.CanvasSize.Y.Offset
	local frame = box(page, "Frame", "Entry", UDim2.fromOffset(0, y), UDim2.new(1, -8, 0, height), steel)
	page.CanvasSize = UDim2.fromOffset(0, y + height + 5)
	local label = text(frame, "Title", "", UDim2.fromOffset(10, 2), UDim2.new(1, -20, 0, 36), gold)
	local sub
	if detail then
		sub = text(frame, "Detail", "", UDim2.fromOffset(10, 36), UDim2.new(1, -20, 0, 36), muted)
		sub.TextSize = 14
	end
	local function resolve(value)
		return if type(value) == "function" then value() else value
	end
	table.insert(refreshers[pageIndex], function()
		label.Text = resolve(title)
		if sub then
			sub.Text = resolve(detail)
		end
	end)
	if buttons then
		for i, spec in buttons do
			local button = text(
				frame,
				if type(spec[1]) == "string" then spec[1] else "Pact",
				"",
				UDim2.new((i - 1) / #buttons, 5, 1, -45),
				UDim2.new(1 / #buttons, -10, 0, 40),
				cream,
				function()
					local action, index = resolve(spec[1]), resolve(spec[2])
					if action == "selectCargo" then
						cargo = index
						refresh()
					elseif action then
						event:FireServer(action, index)
					end
				end
			)
			table.insert(refreshers[pageIndex], function()
				button.Text = resolve(spec[3])
				local enabled = resolve(spec[1]) ~= nil
				button.AutoButtonColor = enabled
				button.BackgroundColor3 = if enabled then brass else iron
				button.TextColor3 = if enabled then cream else muted
			end)
		end
	end
	return frame
end

row(1, function()
	return string.format("%d residents   /   %d beds   /   %d water", get("population"), get("housing"), get("water"))
end, function()
	local free = get("population") - get("injured") - get("workers") - get("militia") - get("drivers")
	return string.format("%d unassigned   /   Costs in scrap", math.max(free, 0))
end, {
	{ "housing", nil, "+3 beds · 4" },
	{ "water", nil, "+3 water · 3" },
	{ "recruit", nil, "Recruit · 2" },
})
row(1, function()
	return string.format("%d injured   /   %d kits   /   %d robots", get("injured"), get("medkits"), get("robots"))
end, function()
	return if get("recovery") > 0
		then "Back in " .. get("recovery") .. "s  /  Reassign after recovery"
		else "Medkits return one resident to the roster immediately"
end, { { "recover", nil, "Treat injury · 1 kit" } })
for _, role in { "Workers", "Militia", "Drivers" } do
	local key = role:lower()
	row(1, function()
		local away = if key == "drivers" and get("eta") > 0 then "   /   On the road" else ""
		return string.format("%s    %d / 4%s", role, get(key), away)
	end, nil, { { key, -1, "Release  −" }, { key, 1, "Assign  +" } })
end
row(1, function()
	return string.format("Workshop   /   %d ammo   /   %d goods", get("ammo"), get("goods"))
end, function()
	return "2 scrap per hand   /   " .. get("shiftTime") .. " seconds"
end, {
	{
		"refine",
		nil,
		function()
			return if get("shift") > 0 then "Working · " .. get("shift") .. "s" else "Refine"
		end,
	},
})

local function watchAssigned()
	return get("militia") + get("turret") + get("escort") + get("onWatch") > 0
end
local function overdrive()
	if get("overdrive") ~= true then
		return nil, "Gate overdrive · Hellfighters + Ordo"
	elseif get("active") == 0 then
		return nil, "Gate overdrive · available during siege"
	elseif get("fueled") == true then
		return nil, "Gate overdrive · " .. get("charges") .. " pulses left"
	elseif not watchAssigned() then
		return nil, "Gate overdrive · assign a watch"
	elseif get("goods") == 0 then
		return nil, "Gate overdrive · refine 1 good"
	end
	return "overdrive", "Spend 1 good · 3 gate pulses"
end
row(1, function()
	local title = if get("active") > 0 then "Watch" else "Last defense"
	return string.format("%s  /  %d stopped  /  %d hull saved", title, get("stops"), get("savedHull"))
end, function()
	if get("active") > 0 then
		if get("onWatch") > 0 then
			return "Contract watch on duty"
		end
		if not watchAssigned() then
			return "No watch assigned"
		end
		if get("charges") > 0 then
			return "Gate pulses stagger nearby enemies in the same lane"
		end
		if get("ammo") == 0 then
			return "Out of ammo  /  Refine scrap at the workshop"
		end
		return string.format("%d militia  /  %d sentry  /  %d escort", get("militia"), get("turret"), get("escort"))
	end
	return string.format("+%d hull repaired  /  +%d residents", get("repair"), get("arrivals"))
end, {
	{
		overdrive,
		nil,
		function()
			local _, caption = overdrive()
			return caption
		end,
	},
})

local products = { "Goods", "Water", "Ore" }
local loads = { "load", "waterLoad", "oreLoad" }
local trips = { "dispatch", "waterRun", "oreRun" }
local hubs = { "Last Exit Market", "Wattz Outlet", "Sinkhole", "Dead Letter Exchange" }
row(
	2,
	function()
		local hub = hubs[get("freight")]
		if not hub then
			return "Freight   /   " .. products[cargo]
		end
		return string.format(
			"%s · %d caps · %s",
			hub,
			get("payout"),
			(products[get("cargo")] or "") .. " · " .. (if get("truck") > 0 then "Pickup" else get("eta") .. "s")
		)
	end,
	"Load within 44 studs of E -237 N 40. Park 0.2s at buyer to sell.",
	{
		{ "sell", nil, "Sell from pickup" },
		{ "cancel", nil, "Unload at Strawn" },
	}
)
row(2, function()
	return string.format(
		"Shipping %s  ·  %d goods  /  %d spare water  /  %d ore",
		products[cargo],
		get("goods"),
		get("water") - get("population"),
		get("ore")
	)
end, function()
	if cargo == 2 and get("buyout") == true then
		return "Water buyout · +50% in quotes · 1 scrap per drum"
	end
	return "Water needs a 1-scrap drum. Mine ore at Rust-Maw or Copper Breaks."
end, {
	{ "selectCargo", 1, "Goods" },
	{ "selectCargo", 2, "Water" },
	{ "selectCargo", 3, "Ore" },
})
for i, name in hubs do
	row(2, function()
		local quote = if flag("market", i)
			then string.format(
				"Caravan %d caps / %ds  ·  Pickup %d caps",
				get("auto" .. cargo .. "_" .. i),
				get("duration" .. i),
				get("manual" .. cargo .. "_" .. i)
			)
			else "Locked"
		return name .. "   ·   " .. quote
	end, function()
		local place = event:GetAttribute("place" .. i) or ""
		if not flag("market", i) then
			return place
		end
		local bonus = if get("jackpot" .. i) == true then " · Jackpot +50%" else ""
		return string.format("%s  ·  Safety %d/4%s", place, get("safety" .. i), bonus)
	end, {
		{
			function()
				return trips[cargo]
			end,
			i,
			"Send caravan",
		},
		{
			function()
				return loads[cargo]
			end,
			i,
			"Load pickup",
		},
	})
end
local function upgrade(key, title, cost)
	return {
		key,
		nil,
		function()
			return title .. (if get(key) > 0 then " · Owned" else " · " .. cost)
		end,
	}
end
row(2, "Upgrades   /   caps", nil, { upgrade("pulse", "Pulse", 24), upgrade("turret", "Turret", 36) })
row(2, "Power   /   caps", nil, { upgrade("reactor", "Reactor", 48), upgrade("engine", "Engine", 24) })
row(2, "Supplies   /   caps", "Support lasts one siege.", {
	{ "medkits", nil, "Medkit · 6" },
	{
		"support",
		nil,
		function()
			return if get("onWatch") > 0
				then "On duty"
				elseif get("support") > 0 then "Support ready"
				else "Support · 15"
		end,
	},
})

local factions = {
	{ "S   312th Hellfighters", "Webb · +10% output, +40% defense", 4 },
	{ "P   Texas Republic Rangers", "Phantom · +10% speed, +1 escort, +15% defense", 6 },
	{ "E   Order of the Lead Rosary", "San Saba · +20% output, +1 medic, +12% defense", 5 },
	{ "C   Wattz Region 6", "Wattz · +1 robot, +10% sales, +10% defense", 1 },
	{ "I   Ordo Machina", "Perdido · +30% output, +18% defense", 3 },
	{ "A   Asphalt Comanches", "I-20 · +25% speed, +20% defense", 2 },
	{ "L   Devil's Sinkhole Syndicate", "Sinkhole · +2 arrivals, +25% sales, +8% defense" },
}
local function allied(i)
	return i and string.find(tostring(get("allies")), tostring(i), 1, true) ~= nil
end
row(3, function()
	return string.format("Day %d   /   Training %d of 10", get("day"), math.min(10, 3 + get("xp")))
end, "Day 3 · 7 XP · clear the district. Sign up to four allies. Vote from anywhere.")
row(3, function()
	return string.format(
		"Output +%d%%   /   Sales +%d%%   /   Speed +%d%%",
		get("outputBonus"),
		get("saleBonus"),
		get("speedBonus")
	)
end, function()
	return string.format("Defense +%d%%   /   %d robot workers", get("armorBonus"), get("robots"))
end)
for i, faction in factions do
	local function state()
		if allied(i) then
			return nil, if i == 7 and allied(4) then "Allied · Water buyout" else "Allied"
		elseif get("ballot") == i then
			return "vote", string.format("Vote yes   ·   %d / %d", get("votes"), get("needed"))
		elseif allied(faction[3]) or (i == 4 and allied(7)) then
			return nil, "Locked by rival"
		elseif get("allies") >= 1000 then
			return nil, "Four allies signed"
		elseif get("ballot") ~= 0 then
			return nil, "Vote in progress"
		elseif not flag("cleared", i) then
			return nil, "Clear district"
		elseif get("day") < 3 or get("xp") < 7 then
			return nil, "Requires day 3 and 7 XP"
		end
		return "propose", if i == 7 and allied(4) then "Propose · Water buyout" else "Propose pact"
	end
	row(3, faction[1], function()
		if i == 2 and allied(2) and allied(7) then
			return "Rangers + Sinkhole · daily jackpot at safety 3/4 or higher"
		elseif i == 7 and allied(4) and allied(7) then
			return "Wattz buyout · +50% on all water exports"
		elseif i == 1 and allied(1) and allied(5) then
			return "Hellfighters + Ordo · fuel the watch once per siege"
		end
		return faction[2]
	end, {
		{
			function()
				return (state())
			end,
			i,
			function()
				local _, caption = state()
				return caption
			end,
		},
	})
end

local function syncVisibility()
	local county = playerGui:FindFirstChild("CountyMap")
	local map = county and county:FindFirstChild("SurveyPanel")
	local checkpoint = playerGui:FindFirstChild("Checkpoints")
	local busy = (map and map:IsA("GuiObject") and map.Visible)
		or (checkpoint and checkpoint:IsA("ScreenGui") and checkpoint.Enabled)
	if busy and panel.Visible then
		setOpen(false)
	end
	toggle.Visible = not panel.Visible and not busy
	return busy
end
panel:GetPropertyChangedSignal("Visible"):Connect(function()
	toggle.Visible = not panel.Visible
end)
listen(input.InputBegan, function(key, used)
	if input:GetFocusedTextBox() then
		return
	end
	local code = key.KeyCode
	if panel.Visible and code == Enum.KeyCode.ButtonB then
		setOpen(false)
	elseif
		not used
		and (code == Enum.KeyCode.T or (not panel.Visible and code == Enum.KeyCode.DPadUp))
		and not syncVisibility()
	then
		setOpen(not panel.Visible)
	end
end)
local revision = 0
listen(event.OnClientEvent, function(message, open)
	revision += 1
	local token = revision
	notice = if message and message ~= "" then message else nil
	if open and not panel.Visible and not syncVisibility() then
		setOpen(true)
	end
	refresh()
	task.delay(4, function()
		if gui.Parent and revision == token then
			notice = nil
			refresh()
		end
	end)
end)
local pending = false
listen(event.AttributeChanged, function()
	if panel.Visible and not pending then
		pending = true
		task.defer(function()
			pending = false
			if gui.Parent then
				refresh()
			end
		end)
	end
end)
while gui.Parent do
	syncVisibility()
	task.wait(0.2)
end
