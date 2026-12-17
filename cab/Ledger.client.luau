-- Read-only projection of the server ledger. Only action names and indices leave this client.
local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local input = game:GetService("UserInputService")
local metrics = game:GetService("TextService")
local selection = game:GetService("GuiService")
local storage = game:GetService("ReplicatedStorage")
local event = storage:WaitForChild("CampLedger", 90)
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
local preview = Instance.new("BindableEvent")
preview.Name = "PreviewSite"
preview.Parent = gui
gui.Parent = playerGui
local site, moving
local function clearSite()
	if site then
		site, moving = nil, nil
		preview:Fire(nil)
	end
end
local connections = {}
local function listen(signal, handler)
	table.insert(connections, signal:Connect(handler))
end
gui.Destroying:Once(function()
	clearSite()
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
local tabs, pages, refreshers, layouts = {}, {}, {}, {}
local pactRows, reliefRows, pactControls = {}, {}, {}
local reliefControls = {}
local shownBallot, shownRelief, shownHull
local fieldCrew
local current = 1
local notice
local crewActions = { workers = true, militia = true, drivers = true, recover = true, recoverTo = true, buyCare = true, coverShift = true }
local shownRevision, shownWatchRevision
local shownShiftCost, shownQueue
local shownFreight, shownManifest
local freightActions = { dispatch = true, load = true, oreRun = true, waterRun = true, oreLoad = true, waterLoad = true }
local carePrice = 6
local function crewLabel(role)
	local list = event:GetAttribute("crew" .. role)
	return if list and list ~= "" then list else nil
end
local function nextHand(role)
	local list = crewLabel(role)
	return list and list:match("[^, ]+$")
end
local function refresh()
	toast.Visible = notice ~= nil and not panel.Visible
	toast.Text = notice or ""
	if not panel.Visible then
		return
	end
	heading.Text = string.format(
		if panel.AbsoluteSize.X < 460
			then "Day %d · %d scrap\n%d caps · %d goods"
			else "Day %d    /    %d scrap    /    %d caps    /    %d goods",
		get("day"),
		get("scrap"),
		get("caps"),
		get("goods")
	)
	local status = if get("active") > 0 then "   ·   " .. get("active") .. " hostiles" else ""
	if get("away") > 0 then
		status ..= "   ·   " .. get("away") .. " away"
	end
	footer.Text = notice or (if fieldCrew then "Local relief only / Other services at Strawn"
		else "Desk within 16 studs   /   E -41   N -74" .. status)
	if current == 1 then
		shownShiftCost, shownQueue = get("shiftCost"), get("shiftQueued")
		shownRevision = event:GetAttribute("crewRevision")
		shownWatchRevision = event:GetAttribute("watchRevision")
	elseif current == 3 then
		shownRelief, shownHull = event:GetAttribute("freightRevision"), get("hull")
		local ballot = get("ballot")
		-- Never leave the cursor on a vote that just became a proposal.
		if shownBallot ~= ballot and selection.SelectedObject and
			(selection.SelectedObject == pactControls[shownBallot] or selection.SelectedObject == pactControls[ballot]) then
			selection.SelectedObject = tabs[3]
		end
		shownBallot = ballot
	end
	shownManifest = if current == 2 then event:GetAttribute("manifestRevision") else nil
	shownFreight = if current == 2 then event:GetAttribute("freightRevision") else nil
	for _, update in refreshers[current] do
		update()
	end
	local y = 0
	for _, layout in layouts[current] do
		local height = layout(y, math.max(64, panel.AbsoluteSize.X - 16))
		if height > 0 then
			y += height + 5
		end
	end
	pages[current].CanvasSize = UDim2.fromOffset(0, y)
	if current == 3 then
		-- One deliberate Down press reaches the pending pact, except during a field visit.
		local vote = pactControls[shownBallot]
		local target = if not fieldCrew and vote and vote.AutoButtonColor then vote else nil
		if fieldCrew then
			for _, option in reliefControls[fieldCrew] do
				if option.AutoButtonColor then
					target = option
					break
				end
			end
		end
		if tabs[3].NextSelectionDown ~= target then
			tabs[3].NextSelectionDown = target
		end
	end
end
-- On short screens a long pact or roster can fill the entire viewport.
-- Reveal the controls on entry, but leave subsequent scrolling to the player.
local function focusRow(page, frame)
	local viewport = math.max(0, panel.AbsoluteSize.Y + page.Size.Y.Offset)
	local overflow = math.max(0, frame.Size.Y.Offset - viewport)
	page.CanvasPosition = Vector2.new(0, frame.Position.Y.Offset + overflow)
end
local function showPage(index)
	if index ~= 1 then
		clearSite()
	end
	current = index
	for i, tab in tabs do
		tab.BackgroundColor3 = if i == current then gold else steel
		tab.TextColor3 = if i == current then iron else cream
		pages[i].Visible = i == current
	end
	refresh()
	-- Jump on entry only. Countdown refreshes must not fight a player
	-- scrolling back to read the district decisions or compare rivals.
	local focus = index == 3 and (reliefRows[fieldCrew] or pactRows[get("ballot")])
	if focus then
		focusRow(pages[3], focus)
	end
end
local function clearField()
	if fieldCrew then
		fieldCrew, notice = nil, nil
	end
end
local function setOpen(open)
	if not open then
		clearField()
		clearSite()
	end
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
		if current == i then
			pages[i].CanvasPosition = Vector2.new(0, 0)
		end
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
	layouts[i] = {}
end

-- Rows are built once. Attribute changes never replace a button or reset scroll.
local cargo = 1
local function row(pageIndex, title, detail, buttons, visible)
	local page = pages[pageIndex]
	local frame = box(page, "Frame", "Entry", UDim2.new(), UDim2.new(), steel)
	local controls = {}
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
		if visible then
			local show = visible()
			local selected = selection.SelectedObject
			if not show and selected and selected.Parent == frame then
				selection.SelectedObject = tabs[pageIndex]
			end
			frame.Visible = show
			if not frame.Visible then
				return
			end
		end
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
					if type(action) == "function" then
						action(index)
						refresh()
					elseif action == "selectCargo" then
						cargo = index
						refresh()
					elseif action == "counterGps" then
						local map = playerGui:FindFirstChild("CountyMap")
						local nav = map and map:FindFirstChild("CounterRoute")
						if nav then
							nav:Fire(index)
							setOpen(false)
						end
					elseif action == "sell" or action == "cancel" then
						if not panel.Visible or type(shownManifest) ~= "number" or shownManifest ~= event:GetAttribute("manifestRevision") then
							refresh()
							return
						end
						event:FireServer(action, index, shownManifest)
					elseif action == "sendAid" or action == "callAid" then
						if not panel.Visible or current ~= 3 or not shownRelief
							or shownRelief ~= event:GetAttribute("freightRevision")
							or (action == "callAid" and shownHull ~= get("hull")) then
							refresh()
							return
						end
						event:FireServer(action, index, shownRelief, shownHull)
					elseif freightActions[action] then
						if not panel.Visible or type(shownFreight) ~= "number" or shownFreight ~= event:GetAttribute("freightRevision") then
							refresh()
							return
						end
						event:FireServer(action, index, shownFreight)
					elseif action == "refine" or action == "queue2" or action == "queue3" or action == "stopQueue" then
						-- A completed batch can turn Cancel repeats into a paid order
						-- before the deferred redraw. Never spend on that stale click.
						if not panel.Visible or current ~= 1 or shownShiftCost ~= get("shiftCost") or shownQueue ~= get("shiftQueued") then
							refresh()
							return
						end
						-- Bound even a single batch if another player adds a hand in transit.
						event:FireServer(action, if action == "stopQueue" then nil else math.ceil(shownShiftCost / 2))
					elseif action == "vote" or action == "propose" then
						if not panel.Visible or current ~= 3 or shownBallot ~= get("ballot") then
							refresh()
							return
						end
						event:FireServer(action, index)
					elseif action == "watchLane" then
						if shownWatchRevision == nil or shownWatchRevision ~= event:GetAttribute("watchRevision") then
							refresh()
							return
						end
						event:FireServer(action, index, shownWatchRevision)
					elseif crewActions[action] then
						-- Attributes can arrive before the deferred row refresh.
						if shownRevision ~= event:GetAttribute("crewRevision") then
							refresh()
							return
						end
						if action == "buyCare" then
							event:FireServer(action, index, shownRevision, carePrice)
						else
							event:FireServer(action, index, shownRevision)
						end
					elseif action then
						event:FireServer(action, index)
						if action == "moveSite" or action == "water" or action == "housing" or action == "locker" then
							clearSite()
							refresh()
						end
					end
				end
			)
			table.insert(controls, button)
			table.insert(refreshers[pageIndex], function()
				if visible and not frame.Visible then
					return
				end
				button.Text = resolve(spec[3])
				local action = resolve(spec[1])
				local enabled = action ~= nil and (not freightActions[action] or type(shownFreight) == "number")
				if action == "sell" or action == "cancel" then
					enabled = type(shownManifest) == "number"
				end
				if (pageIndex == 1 or (pageIndex == 3 and fieldCrew)) and not enabled and button.AutoButtonColor and selection.SelectedObject == button then
					-- Another player can take the last free hand during selection.
					selection.SelectedObject = tabs[pageIndex]
				end
				button.AutoButtonColor = enabled
				button.BackgroundColor3 = if enabled then brass else iron
				button.TextColor3 = if enabled then cream else muted
			end)
		end
	end
	-- Measure the actual wrapped captions. A long lockout or changing
	-- price may need another line on a phone, but never shrink the font.
	local measured = {}
	local function heightOf(item, width)
		local previous = measured[item]
		if previous and previous.width == width and previous.text == item.Text then
			return previous.height
		end
		local bounds = Vector2.new(math.floor(width) - 4, 2048)
		local height = metrics:GetTextSize(item.Text, item.TextSize, item.Font, bounds).Y + 4
		measured[item] = { width = width, text = item.Text, height = height }
		return height
	end
	table.insert(layouts[pageIndex], function(y, width)
		if visible and not frame.Visible then
			return 0
		end
		local titleHeight = math.max(36, heightOf(label, width - 20))
		label.Size = UDim2.new(1, -20, 0, titleHeight)
		local height = titleHeight + 4
		if sub then
			local detailHeight = math.max(36, heightOf(sub, width - 20))
			sub.Position = UDim2.fromOffset(10, height)
			sub.Size = UDim2.new(1, -20, 0, detailHeight)
			height += detailHeight + 2
		end
		if #controls > 0 then
			local buttonHeight = if input.TouchEnabled then 48 else 40
			for _, button in controls do
				buttonHeight = math.max(buttonHeight, heightOf(button, width / #controls - 10))
			end
			for i, button in controls do
				button.Position = UDim2.new((i - 1) / #controls, 5, 0, height + 3)
				button.Size = UDim2.new(1 / #controls, -10, 0, buttonHeight)
			end
			height += buttonHeight + 8
		end
		frame.Position = UDim2.fromOffset(0, y)
		frame.Size = UDim2.new(1, -8, 0, height)
		return height
	end)
	return frame, controls
end

local function selectSite(index)
	site = index
	preview:Fire(index, moving ~= nil)
end
local function browse(first)
	moving = nil
	selectSite(first)
end
local function stepSite(delta)
	local first = if site <= 5 then 1 elseif site <= 10 then 6 else 11
	local count = if first == 11 then 3 else 5
	selectSite(first + (site - first + delta) % count)
end
local function sourceSite()
	moving = site
	stepSite(1)
end
local function taken(index)
	return event:GetAttribute("occupied" .. index) or (index >= 11 and get("locker") == index)
end
local function siteAction()
	if not site then
		return nil, "Select a site"
	end
	if get("active") > 0 then
		return nil, "Finish siege"
	end
	if not event:GetAttribute("plot" .. site) or not event:GetAttribute("size" .. site) then
		return nil, "Unsupported"
	end
	if moving then
		if not taken(moving) then
			return nil, "Source changed"
		end
		if taken(site) then
			return nil, "Occupied"
		end
		return "moveSite", "Move here · Free"
	end
	if taken(site) then
		return sourceSite, "Move from here"
	end
	local action = if site <= 5 then "housing" elseif site <= 10 then "water" else "locker"
	if action == "locker" and get("locker") > 0 then
		return nil, "One locker only"
	elseif get(action) >= 12 then
		return nil, "Capacity full"
	end
	local cost = if site <= 5 then 4 else 3
	if get("scrap") < cost then
		return nil, "Need " .. (cost - get("scrap")) .. " more scrap"
	end
	return action, "Build · " .. cost .. " scrap"
end
local function rescueStatus()
	local waiting = get("webbWaiting")
	if waiting == 0 then
		return "W19 · Both survivors joined Strawn"
	end
	local people = get("population")
	local beds = math.max(0, people + waiting - get("housing"))
	local water = math.max(0, people + waiting - get("water"))
	local needs = {}
	if beds > 0 then
		table.insert(needs, beds .. (if beds == 1 then " bed" else " beds"))
	end
	if water > 0 then
		table.insert(needs, water .. " water")
	end
	local status = string.format("W19 · %d waiting · +%d scrap per win", waiting, waiting)
	if people == 12 then
		return status .. " · Camp full"
	end
	if #needs > 0 then
		status ..= " · Need " .. table.concat(needs, " and ")
	end
	return status .. (if people + waiting > 12 then " · Camp limit 12" else " · Automatic arrival")
end
local function unassigned()
	return math.max(0, get("population") - get("injured") - get("workers") - get("militia") - get("drivers"))
end
local hubs = { "Last Exit Market", "Wattz Outlet", "Sinkhole", "Dead Letter Exchange" }
local destinations = {}
local function focusCover(controls)
	-- A breach often leaves the first source (unassigned residents) empty.
	for _, button in controls do
		if button.AutoButtonColor then
			selection.SelectedObject = button
			return
		end
	end
	selection.SelectedObject = tabs[1]
end
local function guidedRow(key, ...)
	local frame, controls = row(...)
	destinations[key] = { frame = frame, controls = controls }
end

-- The shortcut navigates to the live controls. It never spends stock,
-- assigns a resident, or accepts a price on behalf of the crew.
local function firstShipmentAvailable()
	return get("day") >= 1
		and get("day") <= 3
		and get("active") == 0
		and event:GetAttribute("caps") == 0
		and event:GetAttribute("sold") == 0
		and event:GetAttribute("freight") == 0
		and event:GetAttribute("market") ~= nil
		and get("population") > 0
end
do
	local function recoveryTip()
		if get("injured") == 0 or get("recovery") == 0 then
			return ""
		end
		return string.format("%s returns free in %ds. ", crewLabel("Patient") or "One resident", get("recovery"))
	end
	local function canTreat()
		return get("injured") > 0 and get("medkits") > 0 and unassigned() == 0
	end
	local function treatmentStep(role)
		return "treat_" .. role, recoveryTip() .. "Use 1 kit to assign them to " .. role .. " now.", "Review treatment"
	end
	local function job(role)
		if unassigned() > 0 then
			return role, "Assign a free resident to " .. role .. ".", "Show " .. role
		end
		if canTreat() then
			return treatmentStep(role)
		end
		-- A finished batch can leave its press operator free to drive.
		-- Preserve the watch without interrupting another paid shift.
		if role == "drivers" and get("militia") > 0 and get("workers") > 0 and get("shift") == 0 then
			return "workers", recoveryTip() .. "Release a worker to drive. Keep the guard on duty.", "Review workers"
		end
		if get("militia") > 0 then
			return "militia", recoveryTip() .. "Release a guard for " .. role .. ". This reduces defense.", "Review militia"
		end
		local other = if role == "workers" then "drivers" else "workers"
		if get(other) > 0 then
			return other, recoveryTip() .. "Release a resident from " .. other .. " for " .. role .. ".", "Review " .. other
		end
		return "medical", recoveryTip() .. "Assign them after recovery.", "Show recovery"
	end
	local function nextStep()
		if get("goods") == 0 then
			if get("shiftShort") > 0 then
				if canTreat() and get("workers") < 4 then
					return treatmentStep("workers")
				end
				return "cover", recoveryTip() .. "Assign a replacement to finish the paid batch.", "Cover shift"
			elseif get("shift") == 0 then
				if get("workers") + get("robots") == 0 then
					return job("workers")
				elseif get("shiftCost") == 0 then
					return "press",
						(event:GetAttribute("shiftBlock") or "Check supplies") .. " · Try the west yard crates.",
						"Check workshop"
				end
				return "press", "Refine scrap into goods. Keep one good for a shipment.", "Show workshop"
			end
		end
		if get("market") == 0 then
			return "taxi", "Help the stranded taxi and restore the sign to open Last Exit.", "Last Exit GPS"
		elseif get("goods") == 0 then
			return "press", "Help at the active station to finish sooner.", "Show shift"
		elseif get("drivers") == 0 then
			return job("drivers")
		end
		local fastest, seconds = nil, math.huge
		for i in hubs do
			local duration = get("duration" .. i)
			if flag("market", i) and duration > 0 and duration < seconds and get("auto1_" .. i) > 0 then
				fastest, seconds = i, duration
			end
		end
		if fastest then
			return fastest,
				string.format(
					"%s · Send 1 good for %d Caps on return in %ds.",
					hubs[fastest],
					get("auto1_" .. fastest),
					seconds
				),
				"Review caravan"
		end
		return nil, "Waiting for freight quotes.", "Checking prices"
	end
	local shown
	local function jump()
		if not firstShipmentAvailable() then
			return
		end
		local key = nextStep()
		if key ~= shown then
			return
		end
		if key == "taxi" then
			local map = playerGui:FindFirstChild("CountyMap")
			local nav = map and map:FindFirstChild("FirstMarketRoute")
			if nav then
				setOpen(false)
				nav:Fire()
			end
			return
		end
		local target = destinations[key]
		if not target then
			return
		end
		local page = if type(key) == "number" then 2 else 1
		if page == 2 then
			cargo = 1
		end
		showPage(page)
		focusRow(pages[page], target.frame)
		if input:GetLastInputType().Name:match("^Gamepad") then
			if key == "cover" then
				focusCover(target.controls)
				return
			end
			local assign = (key == "workers" or key == "drivers") and unassigned() > 0
			selection.SelectedObject = target.controls[if assign then 2 else 1]
		end
	end
	local caption
	row(
		1,
		"First shipment",
		function()
			local detail
			shown, detail, caption = nextStep()
			return detail
		end,
		{ {
			function()
				return if shown then jump else nil
			end,
			nil,
			function()
				return caption
			end,
		} },
		firstShipmentAvailable
	)
end
-- Same wording as FreightManifest.dispatch; the server supplies the percent.
local function dispatchText(drivers, percent, spare)
	-- A lone driver at the cap is plain caravan staffing. Say nothing.
	if (drivers or 0) < 1 or ((percent or 0) == 0 and (spare or 0) == 0) then
		return nil
	end
	local text = string.format("Dispatch crew / %d driver%s / +%d%% freight", drivers, if drivers == 1 then "" else "s", percent or 0)
	if (percent or 0) < 30 and (spare or 0) > 0 then
		text ..= " / Next driver +10%"
	end
	return text
end
row(1, function()
	local beds, water = get("housing"), get("water")
	return string.format(
		"Residents %d/%d  ·  %d beds  ·  %d water",
		get("population"),
		math.min(beds, water),
		beds,
		water
	)
end, function()
	local detail = string.format("%d unassigned  ·  %d injured  ·  Costs in scrap", unassigned(), get("injured"))
	local free = crewLabel("Free")
	if free and unassigned() > 0 then
		detail ..= "\nNext assignment / " .. free
	end
	local crew = dispatchText(get("drivers"), event:GetAttribute("dispatchBonus"), unassigned())
	if crew then
		detail ..= "\n" .. crew
	end
	-- Current to next marginal benefit of posting one more hand at the workshop.
	local more = event:GetAttribute("hireYield")
	if more and unassigned() > 0 and get("shift") == 0 and get("workers") < 4 then
		local gain = more - get("shiftYield")
		detail ..= string.format(
			"\nNext hand / Workforce %d → %d (%s)",
			get("workers") + get("robots"),
			get("workers") + get("robots") + 1,
			if gain > 0 then string.format("+%d goods per shift", gain) else "same batch"
		)
	end
	if get("webbPlan") == 1 and get("webbWaiting") > 0 then
		detail ..= "\n" .. rescueStatus()
	end
	local cistern = get("sinkholePlan") == 2
	local incoming = get("alliedArrivals") + (if cistern then 1 else 0)
	local people, beds, water = get("population"), get("housing"), get("water")
	if get("alliedArrivals") > 0 then
		local admitted = math.clamp(math.min(beds, water) - people, 0, incoming)
		detail ..= string.format("\nNext win / %d of %d can settle", admitted, incoming)
		if people + admitted >= 12 then
			detail ..= " / Camp full"
		elseif admitted < incoming then
			local target = math.min(12, people + incoming)
			if beds < target then
				detail ..= " / Need " .. (target - beds) .. " beds"
			end
			if water < target then
				detail ..= " / Need " .. (target - water) .. " water"
			end
		end
		if water > people and water == people + admitted then
			detail ..= " / No spare water for exports after arrival"
		end
	elseif cistern then
		local room = math.max(0, math.min(beds, water) - people)
		detail ..= string.format(
			"\nOpen cistern · +1 per win alongside allies · Room for %d with beds and water",
			room
		)
	end
	return detail
end, {
	{
		function()
			return browse
		end,
		1,
		"Cabin sites · 4",
	},
	{
		function()
			return browse
		end,
		6,
		"Tank sites · 3",
	},
	{
		function()
			return if get("population") < math.min(get("housing"), get("water")) then "recruit" else nil
		end,
		nil,
		function()
			local beds, water, people = get("housing"), get("water"), get("population")
			if people >= beds and people >= water then
				return if people >= 12 then "Camp full" else "Need beds + water"
			elseif people >= beds then
				return "Need beds"
			elseif people >= water then
				return "Need water"
			end
			return "Recruit · 2"
		end,
	},
})
local function transfer(key, label)
	local function amount()
		if get("locker") == 0 then
			return 0
		end
		if key == "deposit" then
			return math.min(5, get("scrap"), 30 - get("reserve"))
		end
		return math.min(5, get("reserve"), 999999 - get("scrap"))
	end
	return {
		function()
			return if amount() > 0 then key else nil
		end,
		nil,
		function()
			local count = amount()
			return if count > 0 then label .. " " .. count else label
		end,
	}
end
row(
	1,
	function()
		local index = get("locker")
		return if index == 0
			then "Optional locker · Holds 30 scrap"
			else string.format("Shared locker · Site %d · %d/30 scrap", index, get("reserve"))
	end,
	"Use the desk or locker. Only loose scrap goes to building and workshop orders.",
	{
		{
			function()
				return browse
			end,
			function()
				return if get("locker") > 0 then get("locker") else 11
			end,
			function()
				return if get("locker") > 0 then "Locker site" else "Locker sites · 3"
			end,
		},
		transfer("deposit", "Deposit"),
		transfer("withdraw", "Withdraw"),
	}
)
row(1, function()
	local kind = if site <= 5 then "Cabin" elseif site <= 10 then "Tank" else "Locker"
	local from = if moving
		then " · Moving from " .. moving
		elseif site <= 5 then " · +3 beds"
		elseif site <= 10 then " · +3 water"
		else " · Holds 30 scrap"
	return kind .. " site " .. site .. from
end, function()
	local plot, size = event:GetAttribute("plot" .. site), event:GetAttribute("size" .. site)
	if not plot or not size then
		return "No grounded footprint. Try another site."
	end
	return string.format(
		"E %d N %d · %.1f × %.1f studs · Keep access clear",
		math.round(plot.Position.X),
		math.round(-plot.Position.Z),
		size.X,
		size.Z
	)
end, {
	{
		function()
			return stepSite
		end,
		-1,
		"Previous",
	},
	{
		function()
			return stepSite
		end,
		1,
		"Next site",
	},
	{
		function()
			return (siteAction())
		end,
		function()
			return if moving then moving * 16 + site else site
		end,
		function()
			local _, caption = siteAction()
			return caption
		end,
	},
	{
		function()
			return clearSite
		end,
		nil,
		"Cancel site",
	},
}, function()
	return site ~= nil
end)
local dressingEffects = {
	"Strawn camp · Recovery takes 45s instead of 75s",
	"San Saba ward · One injured resident returns after each win",
}
local treatmentRow, treatmentButtons = row(1, function()
	return string.format("%d medkits   /   %d robots", get("medkits"), get("robots"))
end, function()
	local summary = if get("recovery") > 0
		then "Back in " .. get("recovery") .. "s  /  Reassign after recovery"
		else "Medkits return one resident to the roster immediately"
	local effect = dressingEffects[get("dressingPlan")]
	return if effect then summary .. "\n" .. effect else summary
end, { { "recover", nil, function()
	return "Treat " .. (crewLabel("Patient") or "injury") .. " · 1 kit"
end } })
destinations.medical = { frame = treatmentRow, controls = treatmentButtons }
local function watchAssigned(released)
	return get("militia") + get("turret") + get("escort") + get("onWatch") > (released or 0)
end
local function outputOf(batch)
	return math.min(batch, 999 - get("goods")), math.min(3 * batch, 999 - get("ammo"))
end
local function releaseText(key)
	if get(key) == 0 then
		return "No crew"
	elseif key == "workers" then
		if get("shift") > 0 then
			return if get("workers") + get("robots") == get("shiftHands")
				then "Release · Pause line"
				else "Release · −1 hand"
		end
		local reduced = event:GetAttribute("releaseYield")
		if get("workers") + get("robots") == 1 then
			return "Release · Stop workshop"
		elseif reduced and get("shiftCost") > 0 then
			local goods, ammo = outputOf(get("shiftYield"))
			local afterGoods, afterAmmo = outputOf(reduced)
			if goods == afterGoods then
				return "Release · Same batch"
			end
			local lost = goods - afterGoods
			local output = if lost == 1 then "−1 good" else "−" .. lost .. " goods"
			return "Release · "
				.. output
				.. (if ammo > afterAmmo then ", −" .. (ammo - afterAmmo) .. " ammo" else "")
		end
		return "Release · −1 hand"
	elseif key == "militia" then
		return if watchAssigned(1) then "Release · −1 guard" else "Release · Stop watch"
	end
	return if get(key) == 1 then "Release · Stop caravans" else "Release · −1 driver"
end
local scoutRow, watchRow, watchButtons
local roles = { "Workers", "Militia", "Drivers" }
local function roleLock(key)
	if get("active") > 0 then
		return "Defending"
	elseif key == "drivers" and get("eta") > 0 then
		return "On the road"
	end
	return nil
end
local treatment = {}
for index, role in roles do
	local key = role:lower()
	local function blocked()
		if get("injured") == 0 then
			return "Recovered"
		elseif get("medkits") == 0 then
			return "No kit"
		end
		return roleLock(key) or (if get(key) >= 4 then "Full" else nil)
	end
	treatment[index] = {
		function()
			return if blocked() then nil else "recoverTo"
		end,
		index,
		function()
			local reason = blocked()
			return if reason then role .. " · " .. reason else role .. " · 1 kit"
		end,
	}
end
local assignRow, assignButtons = row(1, function()
	local patient = crewLabel("Patient")
	return "Treat and assign" .. (if patient then "   /   " .. patient else "")
end, "Use one medkit to send an injured resident straight to a job.", treatment, function()
	return get("injured") > 0
end)
-- Jump to the specific 1-kit job. The player must still approve treatment.
destinations.treat_workers = { frame = assignRow, controls = { assignButtons[1] } }
destinations.treat_drivers = { frame = assignRow, controls = { assignButtons[3] } }
-- Paid treatment has its own controls. A click on a kit can never
-- become a Caps purchase when another player uses the last kit.
local function needsSupply()
	return get("injured") > 0 and event:GetAttribute("medkits") == 0
end
local function careButton(label, index)
	return {
		function()
			if not needsSupply() or get("medStock") < 1 or get("caps") < carePrice then
				return nil
			end
			if index then
				local key = roles[index]:lower()
				if roleLock(key) or get(key) >= 4 then
					return nil
				end
			end
			return "buyCare"
		end,
		index,
		label .. " · " .. carePrice .. " Caps",
	}
end
local careRow, careControls = row(1, "Buy treatment", function()
	local patient = crewLabel("Patient") or "Next resident"
	local waitText = "Free recovery in " .. get("recovery") .. "s."
	if get("medStock") == 0 then
		return patient .. " · " .. waitText .. " Deliver freight or win a siege to restock."
	end
	local balance = get("caps") - carePrice
	if balance < 0 then
		return patient
			.. " · "
			.. waitText
			.. string.format(" Short %d Caps on the bill. Run a freight load down the spur or work a field contract.", -balance)
	end
	local note = if get("active") > 0 then "Assign after the siege."
		elseif get("eta") > 0 then "Drivers are away."
		else "Choose a job or leave them unassigned."
	return string.format("%s · %s Buy and use one kit now. %d Caps left. %s", patient, waitText, balance, note)
end, {
	careButton("Treat only"),
	careButton("Workers", 1),
	careButton("Militia", 2),
	careButton("Drivers", 3),
}, needsSupply)
local function winRepair()
	local each = get("guardRepair")
	return if each > 0 then string.format("\nAfter each win every guard mends +%d hull.", each) else ""
end
local function driversNote()
	local bonus = get("dispatchBonus")
	return string.format("Drivers past the first add +10%% freight pay, up to +30%%. Now +%d%%.", bonus)
end
local function militiaPatch()
	local ready, seconds, gain = get("patchReady"), get("patchSeconds"), get("patchHull")
	if get("active") > 0 and gain > 0 then
		return string.format("Fence crew restored %d hull. Repair used for this siege.", gain) .. winRepair()
	elseif get("active") > 0 and seconds > 0 and ready > 0 then
		return string.format("Repairing fences / +%d hull in %ds", ready, seconds) .. winRepair()
	elseif ready == 0 then
		return "Assign one guard per fence for +2 hull each, up to four fences." .. winRepair()
	end
	return string.format("Once per siege / +%d hull in 5s after a breach leaves 50 hull or less. +2 per staffed fence.", ready)
		.. winRepair()
end
for _, role in roles do
	local key = role:lower()
	local function locked()
		return roleLock(key)
	end
	guidedRow(
		key,
		1,
		function()
			local away = if key == "drivers" and get("eta") > 0 then "   /   On the road" else ""
			local list = crewLabel(role)
			return string.format("%s    %d / 4%s", role, get(key), away) .. (if list then "   /   " .. list else "")
		end,
		if key == "militia" then militiaPatch elseif key == "drivers" then driversNote else nil,
		{
			{
				function()
					return if get(key) > 0 and not locked() then key else nil
				end,
				-1,
				function()
					local hand = nextHand(role)
					local caption = locked() or releaseText(key)
					return if hand then (caption:gsub("^Release", "Release " .. hand)) else caption
				end,
			},
			{
				function()
					return if get(key) < 4 and unassigned() > 0 and not locked() then key else nil
				end,
				1,
				function()
					return locked()
						or (
							if get(key) >= 4
								then "Full"
								elseif unassigned() == 0 then "Release or recruit"
								elseif crewLabel("Free") then "Assign " .. crewLabel("Free")
								else "Assign  +"
						)
				end,
			},
		}
	)
	if key == "militia" then
		local lanes = { "Nearest", "West", "South", "East" }
		local choices = {}
		for i, lane in lanes do
			choices[i] = {
				function()
					return if shownWatchRevision and get("watchLane") ~= i - 1 then "watchLane" else nil
				end,
				i - 1,
				lane,
			}
		end
		scoutRow = row(1, function()
			return string.format("Wave %d  /  %d incoming", get("nextWave"), get("nextAttackers"))
		end, function()
			local guide = if get("militia") == 0 and get("phantomPlan") ~= 2
				then "Assign militia to see enemy roles and arrival times."
				else "Times estimate the first unopposed breach and cover shows extra hull saved per breach."
			return get("siegeBrief") .. "\n" .. guide
		end, nil, function()
			local brief = get("siegeBrief")
			return get("active") == 0 and type(brief) == "string" and brief ~= ""
		end)
		watchRow, watchButtons = row(1, function()
			local when = if get("active") > 0 then "This siege" else "Next siege"
			return "Watch priority   /   " .. when .. "   /   " .. (lanes[get("watchLane") + 1] or lanes[1])
		end, function()
			local detail = "Nearest takes priority within 90 studs or when the chosen lane is out of range. Resets after the siege."
			local report = {}
			for i = 2, #lanes do
				local side = lanes[i]
				local loss, stops = get(side .. "Damage"), get(side .. "Stops")
				if loss > 0 or stops > 0 then
					table.insert(report, string.format("%s   %d stopped   /   %d hull lost", side, stops, loss))
				end
			end
			if #report > 0 then
				local reportTitle = if get("active") > 0 then "Current defense" else "Last defense"
				detail ..= "\n" .. reportTitle .. "\n" .. table.concat(report, "\n")
			end
			return detail
		end, choices, function()
			return shownWatchRevision ~= nil
		end)
	end
end
local function conversion()
	local amount = get("ammoPerGood")
	if amount == 0 then
		return nil, "Checking stock…"
	elseif get("ammo") + amount > 999 then
		return nil, "No room for pack"
	elseif get("goods") < 1 then
		return nil, "Need 1 good for " .. amount .. " ammo"
	end
	return "munitions", "1 good  →  " .. amount .. " ammo"
end
local function quotedHands()
	-- A normal quote costs 2 per hand. Perdido deducts 1 from the whole shift.
	return math.ceil(get("shiftCost") / 2)
end
guidedRow("press", 1, function()
	return string.format("Workshop   /   %d ammo   /   %d goods", get("ammo"), get("goods"))
end, function()
	local running = get("shift") > 0
	local cost = get("shiftCost")
	if not running and cost == 0 then
		return event:GetAttribute("shiftBlock") or "Checking supplies…"
	end
	local batch = if running then get("batch") else get("shiftYield")
	local output = string.format("+%d goods  /  +%d ammo", outputOf(batch))
	if running then
		local stage = event:GetAttribute("shiftStage") or "Working"
		local paused = event:GetAttribute("shiftPause")
		if paused then
			return stage .. " paused · " .. paused
		end
		local hands = get("shiftHands")
		local detail = stage .. " · " .. hands .. (if hands == 1 then " hand  →  " else " hands  →  ") .. output
		local point = event:GetAttribute("shiftAssistPoint")
		if event:GetAttribute("shiftAssist") == stage and point then
			detail ..= string.format(
				"\nHelp at E %d N %d to speed up this stage.",
				math.round(point.X),
				math.round(-point.Z)
			)
		end
		return detail
	end
	local quote = string.format("%d scrap  →  %s  ·  %ds", cost, output, get("shiftTime"))
	return if get("perdidoPlan") == 1 then quote .. " · Includes Perdido discount" else quote
end, {
	{
		function()
			return if get("shiftCost") > 0 and get("shift") == 0 then "refine" else nil
		end,
		nil,
		function()
			if get("shift") > 0 then
				return (if event:GetAttribute("shiftPause") then "Paused · " else "Working · ") .. get("shift") .. "s"
			end
			return string.format("Refine  ·  %d/%d hands", quotedHands(), get("workers") + get("robots"))
		end,
	},
	{
		function()
			return (conversion())
		end,
		nil,
		function()
			local _, caption = conversion()
			return caption
		end,
	},
})

local function shortStaffed()
	return get("shift") > 0 and get("shiftShort") > 0
end
local cover = {}
for index, key in { "free", "militia", "drivers" } do
	local function blocked()
		if not shortStaffed() or get("workers") >= 4 then
			return "Full"
		end
		local available = if index == 1 then unassigned() else get(key)
		return roleLock(key) or (if available < 1 then "None" else nil)
	end
	cover[index] = {
		function()
			return if blocked() then nil else "coverShift"
		end,
		index,
		function()
			local source = if index == 1 then "Free hand" else roles[index]
			local reason = blocked()
			if reason then
				return source .. " · " .. reason
			end
			if index == 1 then
				local free = crewLabel("Free")
				return if free then "Free hand · " .. free else "Assign free hand"
			end
			local hand = nextHand(source)
			if hand then
				source ..= " · " .. hand
			end
			return (releaseText(key):gsub("^Release", source))
		end,
	}
end
guidedRow("cover", 1, function()
	local missing = get("shiftShort")
	return "Workshop short by " .. missing .. (if missing == 1 then " hand" else " hands")
end, "Move one resident to the workshop. They stay assigned after the paid batch.", cover, shortStaffed)

local function orderButton(count)
	local function order()
		if get("shift") > 0 then
			if count == 2 and get("shiftQueued") > 0 then
				return "stopQueue", "Cancel repeats"
			end
			return nil, if count == 2 then "No repeats" else "Batch paid"
		end
		local cost = get("shiftCost")
		if cost <= 0 then
			return nil, "Unavailable"
		end
		return "queue" .. count, string.format("%d batches · ≤%d scrap", count, cost * count)
	end
	return {
		function()
			return (order())
		end,
		nil,
		function()
			local _, caption = order()
			return caption
		end,
	}
end
row(1, function()
	local queued = get("shiftQueued")
	if queued > 0 then
		return string.format("%d queued · up to %d scrap each on start", queued, get("shiftLimit"))
	end
	return if get("shift") > 0 then "Final batch · No more charges" else "Repeat orders · Pay as each batch starts"
end, nil, { orderButton(2), orderButton(3) })

local function overdrive()
	if get("overdrive") ~= true then
		return nil, "Gate overdrive · Apron Hands + Tarcoat"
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

-- Optional destinations sit below all camp controls. Previewing a find
-- never changes a running route or claims a shared crate.
local finds = {
	{ "copper_adit", "Copper Breaks Adit" },
	{ "palo_pinto_ranch", "Palo Pinto Ranch" },
	{ "brazos_diner", "Starlight Diner" },
	{ "phantom_diversion", "Phantom Wash Bypass" },
	{ "caliche_salvage", "Caliche Wrecker Yard" },
}
local choice = 1
local function findRoute()
	local map = playerGui:FindFirstChild("CountyMap")
	return map and map:FindFirstChild("FindRoute")
end
local function findDetail()
	local id = finds[choice][1]
	local survey = storage:FindFirstChild("CountySurvey")
	if survey and survey:GetAttribute("Spent_" .. id) then
		local deadline = survey:GetAttribute("Restock_" .. id)
		local left = if deadline then math.ceil(deadline - workspace:GetServerTimeNow()) else 0
		return if left > 0 then string.format("Empty   /   Restock %d:%02d", math.floor(left / 60), left % 60) else "Empty"
	end
	return event:GetAttribute("find_" .. id) or "Checking salvage…"
end
local function nextFind()
	choice = choice % #finds + 1
end
local function markFind()
	local route = findRoute()
	if route then
		route:Fire(finds[choice][1])
		setOpen(false)
	end
end
local shownFind, routeReady
row(1, function()
	return string.format("Salvage %d/%d   /   %s", choice, #finds, finds[choice][2])
end, function()
	shownFind = findDetail()
	routeReady = findRoute() ~= nil
	return shownFind
end, {
	{ function()
		return nextFind
	end, nil, "Next stop" },
	{ function()
		return if findRoute() then markFind else nil
	end, nil, function()
		return if routeReady then "Salvage GPS" else "GPS loading"
	end },
})

local loopEffects = {
	"Freight lane · Automated caravans drive 20% faster. Dust delays stay the same.",
	"Race circuit · +10% top speed for player drivers with any kit or stock vehicle.",
}
local kits = { [0] = "Stock", [1] = "Engine", [2] = "Hauler", [3] = "Suspension" }
local function kitCost()
	return event:GetAttribute("kitCost") or (if get("engine") == 0 then 24 else 6)
end
local function kitButton(index)
	local function quote()
		local active = get("engine")
		local price = kitCost()
		local name = kits[index]
		if active == index then
			return nil, name .. " · Fitted"
		end
		local caption = name .. " · " .. price .. " caps"
		if get("caps") < price then
			return nil, caption .. "\nNeed " .. (price - get("caps")) .. " more"
		elseif get("freight") > 0 or get("active") > 0 then
			return nil, caption .. "\nLocked"
		end
		return if active == 0 and index == 1 then "engine" else "fitKit", caption
	end
	-- Keep the terms shown on this button until the next visible refresh.
	local shownKit, shownCost, shownAction
	local function buy()
		event:FireServer(shownAction, if shownAction == "engine" then nil else index, shownKit, shownCost)
	end
	return {
		function()
			return if shownAction and shownAction == quote() then buy else nil
		end,
		nil,
		function()
			local action, caption = quote()
			shownAction, shownKit, shownCost = action, get("engine"), kitCost()
			return caption
		end,
	}
end
row(2, function()
	local lock = if get("active") > 0
		then " · Finish the siege"
		elseif get("freight") > 0 then " · Finish delivery"
		else ""
	local discount = if get("webbPlan") == 2 then " · Webb parts" else ""
	return "Fleet · " .. kits[get("engine")] .. " fitted" .. discount .. lock
end, function()
	local goods = get("goods")
	local tip
	if get("freight") > 0 then
		tip = "Current payout is locked. Change kits after delivery."
	elseif get("active") > 0 then
		tip = "Garage reopens after the siege."
	elseif goods >= 2 then
		tip = if get("engine") == 2 then "Hauler fitted" else "Hauler for " .. kitCost() .. " caps"
		tip ..= " · Load 2 goods per pickup. Water and ore stay single loads."
	elseif get("engine") == 2 then
		tip = if goods == 1 then "Refine 1 more good" else "Refine 2 goods"
		tip ..= " for the pickup or carry water or ore."
	else
		tip = "Hauler needs 2 goods. Use Engine for faster caravans."
	end
	local base = tip
		.. "\nBase speeds · Engine 51 (+12% caravan speed), Hauler 40, Suspension 45 (less roll, tighter turns on slopes)."
	local effect = loopEffects[get("loopPlan")]
	return if effect then base .. "\n" .. effect else base
end, {
	kitButton(1),
	kitButton(2),
	kitButton(3),
})

local products = { "Goods", "Water", "Ore" }
local loads = { "load", "waterLoad", "oreLoad" }
local trips = { "dispatch", "waterRun", "oreRun" }

local function pickupLoaded()
	return get("freight") > 0 and get("truck") > 0
end
local function manifest()
	return string.format(
		"%s / %s / %d caps locked",
		hubs[get("freight")] or "Freight",
		products[get("cargo")] or "Cargo",
		get("payout")
	)
end
row(2, function()
	return if get("freight") == 0 then "Freight   /   " .. products[cargo] else manifest()
end, function()
	if get("freight") == 0 then
		return "Send a driver from the desk or a parked pickup at E -237 N 40. Load here for manual delivery."
	end
	local eta, trip = get("eta"), get("trip")
	local leg = if eta * 2 > trip
		then string.format("Outbound / Buyer in %ds / Paid at Strawn in %ds", eta - math.floor(trip / 2), eta)
		else string.format("Returning / Paid at Strawn in %ds", eta)
	local point, seconds = event:GetAttribute("escortPoint"), get("escortSeconds")
	if point and seconds > 0 and seconds <= eta then
		local reward = event:GetAttribute("escortReward")
		local bonus = if reward == 0 then "Spend Caps to earn bonuses" elseif reward == 1 then "+1 Cap shared" else "+2 Caps shared"
		return leg .. string.format(
			"\nEscort [M] / E %d N %d in %ds / %s / Meet within 100 studs on foot or riding.",
			math.round(point.X), math.round(-point.Z), seconds, bonus
		)
	end
	return leg
end, nil, function()
	return not pickupLoaded()
end)
row(2, manifest, function()
	local point = event:GetAttribute("loadedPoint")
	local driver = event:GetAttribute("loadedDriver")
	local seconds = event:GetAttribute("recallSeconds")
	local status = if driver then "Driver / " .. driver else "Driver needed"
	if not driver and seconds then
		status ..= if seconds > 0 then " / Recall in " .. seconds .. "s if clear" else " / Waiting for clearance"
	end
	if point then
		status ..= string.format("\nPickup GPS [M] / E %d N %d", math.round(point.X), math.round(-point.Z))
	end
	return status .. "\nPark the loaded pickup for 0.2s at the buyer to sell, or return it to Strawn to unload."
end, {
	{ function() return if pickupLoaded() then "sell" else nil end, nil, "Sell from pickup" },
	{ function() return if pickupLoaded() then "cancel" else nil end, nil, "Unload at Strawn" },
}, pickupLoaded)
local cargoRow, cargoButtons = row(2, function()
	return string.format(
		"Shipping %s  ·  %d goods  /  %d spare water  /  %d ore",
		products[cargo],
		get("goods"),
		get("water") - get("population"),
		get("ore")
	)
end, function()
	if cargo == 1 and get("engine") == 2 then
		return "Hauler pickup needs 2 goods · Quotes include both. Caravan needs 1."
	elseif cargo == 2 and get("sinkholePlan") == 1 then
		local buyout = if get("buyout") == true then "Wattz +50%, then " else ""
		return "New water quotes include " .. buyout .. "+4 caps per shipment · 1 scrap per drum"
	elseif cargo == 2 and get("buyout") == true then
		return "Water buyout · +50% in quotes · 1 scrap per drum"
	end
	return "Water needs a 1-scrap drum. Mine ore at Rust-Maw or Copper Breaks."
end, {
	{ "selectCargo", 1, "Goods" },
	{ "selectCargo", 2, "Water" },
	{ "selectCargo", 3, "Ore" },
})
row(2, function()
	local sponsor = event:GetAttribute("crewName" .. get("visitor"))
	local product, buyer = products[get("orderCargo")], hubs[get("orderHub")]
	if not sponsor or not buyer or not product then
		return "No visiting buyer"
	end
	return string.format("%s / %s to %s / +%d caps", sponsor, product, buyer, get("orderPremium"))
end, function()
	if get("visitor") == 0 then
		return "Reach 2 trust in Allies and clear a trading route. Rival crews suspend orders."
	end
	local nextCrew = event:GetAttribute("crewName" .. get("nextVisitor"))
	local item, market = products[get("nextOrderCargo")], hubs[get("nextOrderHub")]
	local terms = "Matching quotes include the bonus. Departed loads keep their price."
	if nextCrew and item and market then
		if get("nextVisitor") == get("visitor") then
			return terms .. "\nSame order expected tomorrow if trust and routes hold."
		end
		return terms .. string.format("\nExpected tomorrow / %s / %s to %s / +%d caps", nextCrew, item, market, get("nextOrderPremium"))
	end
	return terms .. " Trust 2 pays +3 caps, trust 3 pays +5."
end)
row(2, function()
	local i = get("jackpotHub")
	if not hubs[i] then
		return "Jackpot   /   No buyer today"
	end
	return "Jackpot   /   " .. hubs[i] .. (if get("jackpot" .. i) == true then " +50%" else " pending")
end, function()
	local i = get("jackpotHub")
	local buyer = hubs[get("nextJackpotHub")]
	local detail = if buyer then "Tomorrow if the same markets stay open · " .. buyer else "No buyer projected tomorrow."
	if hubs[i] and get("jackpot" .. i) ~= true then
		return "Reach safety 3 for +50% today. Assign drivers in Work.\n" .. detail
	end
	return detail
end, nil, function()
	return hubs[get("jackpotHub")] ~= nil or hubs[get("nextJackpotHub")] ~= nil
end)
local function afterPurchase(price)
	local left = get("caps") - price
	if left < 0 then
		return "Need " .. -left .. " more caps"
	end
	local fleet = kitCost()
	local function gap(goal, name)
		return if left >= goal then name .. " covered" else (goal - left) .. " short of " .. name
	end
	local result = left .. " caps left · " .. gap(fleet, if get("engine") == 0 then "fleet kit" else "fleet swap")
	if get("reactor") == 0 then
		result ..= " · " .. gap(48, "reactor")
	end
	return result
end

local function counter(i)
	local label = event:GetAttribute("goodsLabel" .. i)
	local price = event:GetAttribute("goodsPrice" .. i)
	local left = event:GetAttribute("goodsLeft" .. i)
	if not label or not price or not left then
		return ""
	end
	local stock = if left == 0 then "Sold out" else left .. "/2 · " .. afterPurchase(price)
	local discount = get("goodsDiscount" .. i)
	local instructions = "Hold at local counter to buy. Deliver here to restock."
	if discount > 0 then
		local sponsor = event:GetAttribute("goodsSponsor" .. i)
		local reason = if sponsor and sponsor ~= "" then sponsor .. " trust" else "Trust"
		local saving = discount .. (if discount == 1 then " cap" else " caps")
		instructions = reason .. " discount included · " .. saving .. " off. Hold to buy. Deliver here to restock."
	end
	return string.format("\n%s · %d caps · %s\n%s", label, price, stock, instructions)
end

local function priorityStatus()
	local left = get("wattzOrders")
	if left == 0 then
		return "Priority freight complete · 0/3 left"
	end
	return string.format(
		"Priority freight · %d/3 left · +8 caps per new goods shipment to Wattz, even with a Hauler",
		left
	)
end
for i, name in hubs do
	guidedRow(i, 2, function()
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
		if get("orderHub") == i and get("orderCargo") == cargo then
			bonus ..= " / Includes +" .. get("orderPremium") .. " caps"
		end
		if get("phantomPlan") == 1 then
			bonus ..= " · Includes Phantom relay"
		end
		if get("dustHub") == i then
			bonus ..= if get("delay" .. i) > 0
				then " · Dust +" .. get("delay" .. i) .. "s by caravan. Drive or reach safety 2."
				else " · Dust · Escort clears delay"
		end
		if i == 2 and get("wattzPlan") == 2 then
			bonus ..= "\n" .. priorityStatus()
			if get("wattzOrders") > 0 then
				bonus ..= if cargo == 1 then ". Included in quotes." else ". Select Goods to qualify."
			end
		end
		return string.format("%s  ·  Safety %d/4%s", place, get("safety" .. i), bonus) .. counter(i)
	end, {
		{
			function()
				return if get("freight") == 0 then trips[cargo] else nil
			end,
			i,
			"Send caravan",
		},
		{
			function()
				return if flag("market", i) then "counterGps" else nil
			end,
			i,
			"Shop GPS",
		},
		{
			function()
				if get("freight") > 0 then
					return nil
				end
				return if cargo == 1 and get("engine") == 2 and get("goods") < 2 then nil else loads[cargo]
			end,
			i,
			function()
				if cargo == 1 and get("engine") == 2 then
					return if get("goods") < 2 then "Need 2 goods" else "Load 2 goods"
				end
				return "Load pickup"
			end,
		},
	})
end
-- A purchase only sends the item key. The server rechecks the shared
-- balance and stock after any concurrent purchase by another player.
local function purchase(key, title, price)
	local function quote()
		if key == "support" then
			if get("active") > 0 and get("onWatch") > 0 then
				return nil, "Support on duty"
			elseif get(key) > 0 then
				return nil, "Support ready"
			elseif event:GetAttribute("watchStock") == 0 then
				return nil, "Support · Sold out"
			end
		elseif key == "medkits" then
			if get(key) >= 9 then
				return nil, "Medkits · Full 9/9"
			elseif event:GetAttribute("medStock") == 0 then
				return nil, "Medkit · Sold out"
			end
		elseif get(key) > 0 then
			return nil, title .. " · Owned"
		end
		local cost = title .. " · " .. price .. " caps"
		local short = price - get("caps")
		if short > 0 then
			return nil, cost .. "\nNeed " .. short .. " more"
		end
		return key, cost
	end
	return {
		function()
			return (quote())
		end,
		nil,
		function()
			local _, caption = quote()
			return caption
		end,
	}
end
row(2, "Defense", nil, { purchase("pulse", "Pulse", 24), purchase("turret", "Turret", 36) })
local function reserveStatus()
	return if get("reactor") == 1
		then "No. 6 reserve · +2 breach protection with reactor · Minimum 1 damage"
		else "No. 6 reserve · +1 breach protection · +2 total with reactor · Minimum 1 damage"
end
row(2, function()
	return if get("perdidoPlan") == 2 then reserveStatus() else "Power"
end, nil, { purchase("reactor", "Reactor", 48) })
row(2, function()
	return string.format("Supplies   /   %d of 9 medkits", get("medkits"))
end, function()
	local detail = if get("active") > 0 then "Support joins this siege immediately." else "Support lasts one siege."
	local meds, watch = event:GetAttribute("medStock"), event:GetAttribute("watchStock")
	if meds and watch then
		detail ..= string.format(
			"\nFor sale · %d/2 medkits · %d/1 support. Win a siege to restock both. Any delivery adds one medkit.",
			meds,
			watch
		)
		if meds > 0 and get("medkits") < 9 then
			detail ..= "\nMedkit · " .. afterPurchase(6)
		end
		if watch > 0 and get("support") == 0 and get("onWatch") == 0 then
			detail ..= "\nSupport · " .. afterPurchase(15)
		end
	end
	return detail
end, { purchase("medkits", "Medkit", 6), purchase("support", "Support", 15) })

local factions = {
	{ "S   312th Hellfighters", "Webb · +10% output, +40% defense" },
	{ "P   Texas Republic Rangers", "Phantom · +10% speed, +1 escort, +15% defense" },
	{ "E   Order of the Lead Rosary", "San Saba · +20% output, +1 medic, +12% defense" },
	{ "C   Wattz Region 6", "Wattz · +1 robot, +10% sales, +10% defense" },
	{ "I   Ordo Machina", "Perdido · +30% output, +18% defense" },
	{ "A   Asphalt Comanches", "I-20 · +25% speed, +20% defense" },
	{ "L   Devil's Sinkhole Syndicate", "Sinkhole · +2 arrivals, +25% sales, +8% defense" },
}
local function allied(i)
	return i and string.find(tostring(get("allies")), tostring(i), 1, true) ~= nil
end
row(3, function()
	return string.format("Day %d   /   Training %d of 10", get("day"), math.min(10, 3 + get("xp")))
end, "Day 3 · 7 XP · clear the district. Sign up to four allies.")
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
local function decision(spec)
	local function open()
		return flag("cleared", spec.index) and get(spec.key .. "Plan") == 0
	end
	local function voteAction()
		return if open() then spec.action else nil
	end
	row(
		3,
		function()
			local vote = get(spec.key .. "Vote")
			local count, needed = get(spec.key .. "Votes"), math.max(1, get("needed"))
			if vote == 0 and count > 0 then
				return string.format("%s · Tied %d–%d · %d needed", spec.title, count, count, needed)
			end
			return string.format(
				"%s · %s · %d/%d votes",
				spec.title,
				spec.options[vote] or "Undecided",
				count,
				needed
			)
		end,
		"Vote at the Strawn desk within 60s. A majority locks the choice.\n" .. table.concat(spec.effects, "\n"),
		{
			{ voteAction, 1, spec.buttons[1] },
			{ voteAction, 2, spec.buttons[2] },
		},
		open
	)
	row(
		3,
		spec.title .. " · " .. spec.committed,
		function()
			local plan = get(spec.key .. "Plan")
			return if spec.status and spec.status[plan] then spec.status[plan]() else spec.effects[plan]
		end,
		nil,
		function()
			return flag("cleared", spec.index) and spec.effects[get(spec.key .. "Plan")] ~= nil
		end
	)
end
decision({
	index = 1,
	key = "webb",
	action = "webbPlan",
	title = "Ground Crew",
	committed = "Webb decision locked",
	options = { "W19", "Parts" },
	buttons = { "Investigate W19", "Fleet parts" },
	effects = {
		"Investigate W19 · Rescue 2 people. Each earns 1 scrap per win while waiting at Webb and joins automatically with a spare bed and water. Camp limit 12.",
		"Salvage parts · Fleet kits cost 14 instead of 24 caps. Swaps cost 3 instead of 6.",
	},
	status = { [1] = rescueStatus },
})
decision({
	index = 2,
	key = "phantom",
	action = "phantomPlan",
	title = "Phantom relay",
	committed = "Channel locked",
	options = { "Caravan", "Warning" },
	buttons = { "Caravan channel", "Siege warning" },
	effects = {
		"Caravan channel · +1 route safety, up to 4/4",
		"Siege warning · 8 extra seconds of forecast before the first attackers deploy",
	},
})
decision({
	index = 3,
	key = "dressing",
	action = "dressings",
	title = "Mercy Run",
	committed = "Dressings committed",
	options = { "Camp", "Ward" },
	buttons = { "Camp · 45s", "Ward · 1/win" },
	effects = dressingEffects,
})
decision({
	index = 4,
	key = "wattz",
	action = "wattzPlan",
	title = "Back Order",
	committed = "Wattz decision locked",
	options = { "Line", "Freight" },
	buttons = { "Repair line · −2s", "Priority freight · +8" },
	effects = {
		"Repair line · New workshop shifts take 2s less, minimum 3s",
		"Priority freight · +8 caps each on the next 3 new goods shipments to Wattz. Hauler counts once. Existing loads excluded.",
	},
	status = { [2] = priorityStatus },
})
decision({
	index = 5,
	key = "perdido",
	action = "perdidoPlan",
	title = "Perdido Governor",
	committed = "Allocation locked",
	options = { "Works", "No. 6" },
	buttons = { "Feed works", "No. 6 reserve" },
	effects = {
		"Feed works · Save 1 scrap per workshop shift, minimum cost 1 scrap",
		"No. 6 reserve · +1 breach protection, +2 total with the 48-cap reactor. Minimum 1 damage.",
	},
	status = { [2] = reserveStatus },
})
decision({
	index = 6,
	key = "loop",
	action = "loopPlan",
	title = "Last Exit Market",
	committed = "Route locked",
	options = { "Freight", "Circuit" },
	buttons = { "Freight lane", "Race circuit" },
	effects = loopEffects,
})
decision({
	index = 7,
	key = "sinkhole",
	action = "sinkholePlan",
	title = "Last Fare",
	committed = "Sinkhole decision locked",
	options = { "Contract", "Cistern" },
	buttons = { "Water contract", "Open cistern" },
	effects = {
		"Water contract · +4 caps per new water shipment after all multipliers, including any Wattz buyout.",
		"Open cistern · One extra resident per win alongside allied arrivals, if beds and water permit.",
	},
})
for i, faction in factions do
	local function state()
		if allied(i) then
			return nil, if i == 7 and allied(4) then "Allied · Water buyout" else "Allied"
		elseif get("ballot") == i then
			local left = get("ballotSeconds")
			local label = string.format("Vote yes   ·   %d / %d", get("votes"), get("needed"))
			-- The heading may be above the fold when terms wrap.
			if panel.AbsoluteSize.Y < 360 then
				label = faction[1]:sub(5) .. "\n" .. label
			end
			return "vote", if left > 0 then label .. " · " .. left .. "s" else label
		elseif event:GetAttribute("pactBlock" .. i) then
			return nil, get("pactBlock" .. i)
		elseif get("ballot") ~= 0 then
			return nil, "Vote in progress"
		elseif not flag("cleared", i) then
			return nil, "Clear district"
		elseif get("day") < 3 or get("xp") < 7 then
			return nil, "Requires day 3 and 7 XP"
		end
		return "propose", if i == 7 and allied(4) then "Propose · Water buyout" else "Propose pact"
	end
	local frame, controls = row(3, function()
		local crew = event:GetAttribute("crewName" .. i)
		-- Keep the charter searchable when the local crew uses a different name.
		return if crew then crew .. " / " .. faction[1]:sub(5) else faction[1]
	end, function()
		local signed = allied(i)
		if not signed and event:GetAttribute("pactBlock" .. i) then
			return faction[2]
		end
		local lines = { faction[2] }
		local bonus = event:GetAttribute("pactPairs" .. i) or ""
		if bonus ~= "" then
			table.insert(lines, bonus)
		end
		if not signed then
			local note = event:GetAttribute("pactNote" .. i) or ""
			if i == 7 and bonus:find("+50% water sales", 1, true) then
				-- A fourth signature can carry both a slot warning and a buyout.
				note = note:gsub("Water buyout · %+50%% water sales$", ""):gsub(" · $", "")
			end
			if note ~= "" then
				table.insert(lines, note)
			end
			local impact = event:GetAttribute("pactImpact" .. i)
			if impact and impact ~= "" then
				table.insert(lines, impact)
			end
			-- GAIN / COMBO / COST for the next signature, from the server.
			local card = event:GetAttribute("pactCard" .. i)
			if type(card) == "string" and card ~= "" then
				table.insert(lines, card)
			end
		end
		return table.concat(lines, "\n")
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
	pactRows[i], pactControls[i] = frame, controls[1]
end

row(3, "District relief", "First job earns 1 trust. At 3, crews repair 1 hull after each win. Rival pacts suspend aid.")
for i, faction in factions do
	local function blocked()
		if fieldCrew and fieldCrew ~= i then
			return "Other district"
		end
		if not flag("cleared", i) then
			return "Clear district"
		end
		if event:GetAttribute("feud" .. i) then
			return "Rival pact"
		end
		if get("active") > 0 then
			return "Under siege"
		end
		return nil
	end
	local function offer()
		return blocked()
			or (if get("trust" .. i) >= 3 then "Full trust" elseif get("goods") < 1 then "Need 1 good" else nil)
	end
	local function call()
		return blocked()
			or (if get("trust" .. i) < 2 then "Need 2 trust" elseif get("hull") >= 100 then "Hull full" else nil)
	end
	reliefRows[i], reliefControls[i] = row(
		3,
		function()
			return (event:GetAttribute("crewName" .. i) or faction[1]) .. " / Trust " .. get("trust" .. i) .. "/3"
		end,
		function()
			local impact = event:GetAttribute("reliefImpact" .. i)
			local detail = if impact and impact ~= "" then impact .. "\n" else ""
			local hub = get("trustMarket" .. i)
			local name = hubs[hub]
			if not name or event:GetAttribute("feud" .. i) then
				return ""
			end
			if get("soleSponsor" .. hub) == i then
				return detail .. name .. " / Calling for repairs ends the 1-cap discount."
			elseif get("goodsDiscount" .. hub) > 0 then
				return detail .. name .. " / Another crew can keep the discount after repairs."
			end
			return detail .. name .. " / Save 1 cap per purchase at trust 3 on a friendly, open route."
		end,
		{
			{
				function()
					return if offer() then nil else "sendAid"
				end,
				i,
				function()
					return offer() or "1 good for +1 trust"
				end,
			},
			{
				function()
					return if call() then nil else "callAid"
				end,
				i,
				function()
					return call() or "2 trust for +" .. math.min(12, 100 - get("hull")) .. " hull"
				end,
			},
		}
	)
end

listen(panel:GetPropertyChangedSignal("AbsoluteSize"), refresh)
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
	if not panel.Visible then
		clearField()
		clearSite()
	end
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
listen(event.OnClientEvent, function(message, open, page, sponsor)
	revision += 1
	local token = revision
	notice = if message and message ~= "" then message else nil
	if open and (not panel.Visible or page == 2 or page == 1 or page == 3) and not syncVisibility() then
		fieldCrew = if page == 3 and reliefRows[sponsor] then sponsor else nil
		-- A buyer can suggest a cargo type. Only the player can book a trip.
		local suggested = page == 2 and sponsor and sponsor == get("visitor") and get("orderCargo")
		if suggested and products[suggested] then
			cargo = suggested
		end
		if page == nil and not fieldCrew and firstShipmentAvailable() then
			current = 1
			pages[1].CanvasPosition = Vector2.new(0, 0)
		elseif fieldCrew then
			current = 3
		elseif page == 1 then
			current = 1
		elseif page == 2 then
			current = 2
			pages[2].CanvasPosition = Vector2.new(0, 0)
		end
		setOpen(true)
		if suggested and products[suggested] then
			pages[2].CanvasPosition = Vector2.new(0, cargoRow.Position.Y.Offset)
			if input:GetLastInputType().Name:match("^Gamepad") then
				selection.SelectedObject = cargoButtons[cargo]
			end
		elseif page == 1 and sponsor == "cover" then
			local target = if shortStaffed() then destinations.cover else destinations.press
			focusRow(pages[1], target.frame)
			if input:GetLastInputType().Name:match("^Gamepad") then
				focusCover(if shortStaffed() then target.controls else {})
			end
		elseif page == 1 and sponsor == "watch" then
			local focus = if scoutRow.Visible then scoutRow else watchRow
			pages[1].CanvasPosition = Vector2.new(0, focus.Position.Y.Offset)
			if input:GetLastInputType().Name:match("^Gamepad") then
				selection.SelectedObject = watchButtons[get("watchLane") + 1] or tabs[1]
			end
		elseif page == 1 then
			local focus = if needsSupply() then careRow else treatmentRow
			focusRow(pages[1], focus)
			if input:GetLastInputType().Name:match("^Gamepad") then
				selection.SelectedObject = if needsSupply() then careControls[1] else treatmentButtons[1]
			end
		end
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
	if panel.Visible and current == 1 and (shownFind ~= findDetail() or routeReady ~= (findRoute() ~= nil)) then
		refresh()
	end
	task.wait(0.2)
end
