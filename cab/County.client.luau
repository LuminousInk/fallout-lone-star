-- North is -Z. The server supplies the same road segments used to paint the terrain.
local route = require(script.Parent.Route)
local manifestText = require(script.Parent.FreightManifest)
local players = game:GetService("Players")
local input = game:GetService("UserInputService")
local player = players.LocalPlayer
local storage = game:GetService("ReplicatedStorage")
local survey = storage:WaitForChild("CountySurvey", 90)
if not survey then
	warn("Strawn startup timed out waiting for CountySurvey")
	return
end
local data = game:GetService("HttpService"):JSONDecode(survey.Value)
local ink = Color3.fromRGB(32, 37, 34)
local paper = Color3.fromRGB(231, 211, 163)
local amber = Color3.fromRGB(255, 183, 73)
local blue = Color3.fromRGB(127, 221, 212)
local quiet = Color3.fromRGB(153, 156, 133)
local gui = Instance.new("ScreenGui")
gui.Name = "CountyMap"
gui.ResetOnSpawn = false
gui.DisplayOrder = 3
gui.Parent = player:WaitForChild("PlayerGui")
local function rect(parent, x, y, w, h, c, layer)
	local f = Instance.new("Frame")
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.BorderSizePixel = 0
	f.BackgroundColor3 = c
	f.ZIndex = layer
	f.Parent = parent
	return f
end
local function label(parent, x, y, w, h, text, c, button)
	local l = Instance.new(if button then "TextButton" else "TextLabel")
	l.Text = text
	l.TextColor3 = c
	l.Font = Enum.Font.Code
	l.TextSize = 16
	l.BackgroundColor3 = ink
	l.BorderSizePixel = 0
	l.Position = UDim2.fromOffset(x, y)
	l.Size = UDim2.fromOffset(w, h)
	l.ZIndex = 6
	l.Parent = parent
	return l
end
local toggle = label(gui, 0, 0, 106, 34, "MAP  [M]", amber, true)
toggle.AnchorPoint = Vector2.new(1, 0)
toggle.Position = UDim2.new(0.93, 0, 0.02, 42)
local panelHeight = 628
local panel = rect(gui, 0, 0, 600, panelHeight, ink, 2)
panel.Name = "SurveyPanel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.52)
panel.Visible = false
local scale = Instance.new("UIScale")
scale.Parent = panel
local heading = "LONE STAR   /   COUNTY SURVEY"
-- On phones the full county survey can shrink below half size. Keep
-- bearings on the chart and offer the same routes at native tap size.
local selection = game:GetService("GuiService")
local directory = { actions = {}, stops = {}, pad = false }
local function releaseFocus()
	if directory.pad and directory.frame then
		local selected = selection.SelectedObject
		if selected and selected:IsDescendantOf(directory.frame) then
			selection.SelectedObject = nil
		end
	end
end
function directory.link(button, callback, site)
	button.Activated:Connect(callback)
	local entry = { source = button, activate = callback, site = site }
	table.insert(if site then directory.stops else directory.actions, entry)
end
function directory.create()
	local frame = rect(gui, 0, 0, 0, 0, ink, 12)
	frame.Name = "RouteList"
	frame.Active = true
	directory.frame = frame
	frame.SelectionGroup = true
	for _, edge in { "Up", "Down", "Left", "Right" } do
		frame["SelectionBehavior" .. edge] = Enum.SelectionBehavior.Stop
	end
	local exit = label(frame, 0, 0, 74, 46, "CLOSE", paper, true)
	exit.ZIndex = 14
	exit.AnchorPoint = Vector2.new(1, 0)
	exit.Position = UDim2.fromScale(1, 0)
	exit.Activated:Connect(function()
		directory.close()
	end)
	local layer = label(frame, 0, 0, 0, 46, "ROUTES", amber, true)
	layer.Size = UDim2.new(1, -76, 0, 46)
	layer.ZIndex = 14
	layer.Activated:Connect(function()
		if directory.switch then
			directory.switch()
		end
	end)
	directory.layer, directory.exit = layer, exit
	layer.NextSelectionRight, exit.NextSelectionLeft = exit, layer
	local list = Instance.new("ScrollingFrame")
	list.Name = "Stops"
	list.Selectable = false
	list.Position = UDim2.fromOffset(0, 48)
	list.Size = UDim2.new(1, 0, 1, -48)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = amber
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ZIndex = 13
	list.Parent = frame
	directory.list = list
end
function directory.update()
	local frame = directory.frame
	if not frame then
		return
	end
	frame.Visible = directory.compact and panel.Visible
	if not frame.Visible then
		releaseFocus()
		return
	end
	if directory.switch then
		directory.layer.Text = directory.layerSource.Text
	end
	local prior = directory.layer
	local y = 0
	for _, group in { directory.actions, directory.stops } do
		for _, entry in group do
			local source = entry.source
			local active = source.Visible ~= false and source.Text ~= "" and source.Text ~= heading
			local row = entry.row
			if active then
				if not row then
					row = label(directory.list, 0, 0, 0, 0, "", paper, true)
					row.Size = UDim2.new(1, -10, 0, 52)
					row.TextWrapped = true
					row.TextSize = 15
					row.ZIndex = 14
					row.Activated:Connect(function()
						if frame.Visible and panel.Visible and row.Visible and source.Visible ~= false and row.Text == source.Text then
							entry.activate()
						end
					end)
					entry.row = row
				end
				row.Text = source.Text
				row.TextColor3 = source.TextColor3
				row.BackgroundColor3 = if entry.site and directory.current == entry.site
					then Color3.fromRGB(24, 81, 74) else Color3.fromRGB(49, 55, 50)
				row.Position = UDim2.fromOffset(2, y)
				if directory.pad then
					row.NextSelectionUp = prior
					prior.NextSelectionDown = row
					prior = row
				end
				y += 56
			end
			if row then
				row.Visible = active
			end
		end
	end
	directory.list.CanvasSize = UDim2.fromOffset(0, y)
	if directory.pad then
		prior.NextSelectionDown = directory.exit
		directory.exit.NextSelectionUp = prior
		directory.exit.NextSelectionDown = directory.layer
		directory.layer.NextSelectionUp = directory.exit
		local selected = selection.SelectedObject
		if not selected or (selected:IsDescendantOf(frame) and not selected.Visible) then
			selection.SelectedObject = directory.layer
		end
	end
end
panel:GetPropertyChangedSignal("Visible"):Connect(directory.update)
local pickupRoute, pickupLimit
local function fit()
	local size = gui.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		return
	end
	local height = panelHeight
	local width, budget = size.X * 0.96, size.Y * 0.86
	directory.compact = math.min(width / 600, budget / 628) < 0.88 or input.TouchEnabled == true or directory.pad
	if directory.compact then
		if not directory.frame then
			directory.create()
		end
		local frame = directory.frame
		if size.X >= 480 and size.X > size.Y then
			local sidebar = math.clamp(math.floor(size.X * 0.46), 242, 350)
			width = size.X - sidebar - 16
			frame.Size = UDim2.new(0, sidebar, 1, -12)
			frame.Position = UDim2.fromOffset(width + 10, 6)
			panel.Position = UDim2.new(0, width / 2 + 6, 0.5, 0)
		else
			budget = math.min(math.floor(size.Y * 0.55), size.Y - 166)
			budget = math.max(60, budget)
			panel.Position = UDim2.new(0.5, 0, 0, budget / 2 + 4)
			frame.Size = UDim2.new(1, -12, 1, -budget - 14)
			frame.Position = UDim2.fromOffset(6, budget + 8)
		end
	else
		panel.Position = UDim2.fromScale(0.5, 0.52)
	end
	directory.update()
	local factor = math.min(1.25, width / 600, budget / height)
	if pickupRoute and pickupRoute.Visible then
		-- Reserve 44 physical pixels for the last row before scaling the map.
		local base = height - 44
		factor = math.min(factor, math.max(1, budget - 44) / base)
		local rowHeight = math.ceil(44 / factor)
		height = base + rowHeight
		pickupRoute.Size = UDim2.fromOffset(580, rowHeight)
		pickupLimit.MaxTextSize = math.ceil(16 / factor)
	end
	panel.Size = UDim2.fromOffset(600, height)
	scale.Scale = factor
end
fit()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
local priority = label(panel, 12, 9, 272, 34, heading, paper, true)
priority.AutoButtonColor = false
priority.Name = "CrewReturn"
local close = label(panel, 542, 5, 50, 44, "[X]", amber, true)
-- Signed pacts and rivals now closed, read from the server's ledger. The
-- strip stays empty until a pact exists and never blocks the map.
local badges = label(panel, 290, 9, 248, 34, "", amber)
badges.TextSize = 11
badges.TextWrapped = true
badges.TextXAlignment = Enum.TextXAlignment.Right
pcall(function()
	task.spawn(function()
	local ledger = storage:WaitForChild("CampLedger", 60)
	if not ledger then
		return
	end
	local function draw()
		local signed, shut = ledger:GetAttribute("pactBadges") or "", ledger:GetAttribute("pactLocked") or ""
		badges.Text = if signed == "" then "" else "ALLIED  " .. signed .. (if shut ~= "" then "\nCLOSED  " .. shut else "")
	end
	ledger:GetAttributeChangedSignal("pactBadges"):Connect(draw)
	ledger:GetAttributeChangedSignal("pactLocked"):Connect(draw)
	draw()
	end)
end)
local function xy(x, z)
	return Vector2.new(300 + x / 32, 305 + z / 32)
end
local coral = Color3.fromRGB(255, 134, 105)
local caravan = rect(panel, 0, 0, 10, 10, coral, 7)
caravan.Name = "Caravan"
caravan.AnchorPoint = Vector2.new(0.5, 0.5)
caravan.Visible = false
local caravanTag = label(caravan, -35, -23, 80, 20, "CARAVAN", coral, false)
caravanTag.ZIndex = 7
local destinations = {}
local lastPin, lastPos, lastJob
local buyers = { "Last Exit", "Wattz", "Sinkhole", "Dead Letter" }
local freight = label(panel, 331, 600, 259, 25, "", coral, true)
freight.Visible = false
freight.Name = "FreightRoute"
-- The ledger asks this client only. A remote purchase is never sent.
local navigate = Instance.new("BindableEvent")
navigate.Name = "CounterRoute"
navigate.Parent = gui
local function counterPoint(hub)
	local ledger = storage:FindFirstChild("CampLedger")
	if not ledger or not buyers[hub] or not bit32.btest(ledger:GetAttribute("market") or 0, 2 ^ (hub - 1)) then
		return nil
	end
	return ledger:GetAttribute("counter" .. hub) or ledger:GetAttribute("buyer" .. hub)
end
local function quote(hub)
	local ledger = storage:FindFirstChild("CampLedger")
	if not ledger then
		return nil
	end
	local item = ledger:GetAttribute("goodsLabel" .. hub)
	local price = ledger:GetAttribute("goodsPrice" .. hub)
	local left = ledger:GetAttribute("goodsLeft" .. hub)
	if not item or not price or not left then
		return nil
	end
	if left == 0 then
		return item .. " / SOLD OUT", coral
	end
	local saving = ledger:GetAttribute("goodsDiscount" .. hub) or 0
	local deal = if saving > 0 then " (-" .. saving .. ")" else ""
	return string.format("%s / %d Caps%s / %d left", item, price, deal, left), amber
end
local function refreshCounter()
	local pin = destinations.selected
	if pin and pin.counter then
		local pos = counterPoint(pin.hub)
		if pos then
			if pin.x ~= pos.X or pin.z ~= pos.Z then
				lastPin = nil
				pin.x, pin.z = pos.X, pos.Z
			end
			pin.quote, pin.tint = quote(pin.hub)
		else
			destinations.selected = nil
		end
	end
end
navigate.Event:Connect(function(hub)
	local pos = counterPoint(hub)
	if not pos then
		return
	end
	destinations.selected = { hub = hub, counter = true, x = pos.X, z = pos.Z, kind = "wilderness", name = buyers[hub]
		.. " shop" }
	panel.Visible = false
	toggle.Visible = true
end)
local delivery
local function refreshFreight()
	local ledger = storage:FindFirstChild("CampLedger")
	local hub = ledger and ledger:GetAttribute("freight")
	local truck = ledger and ledger:GetAttribute("truck")
	-- A loaded truck owns this shortcut. Otherwise offer a detour
	-- without changing anyone's route until they choose the marker.
	local storm = false
	if ledger and (not truck or truck == 0) then
		hub = ledger:GetAttribute("dustHub")
		storm = buyers[hub] ~= nil and (ledger:GetAttribute("delay" .. hub) or 0) > 0
		if not storm then
			hub = nil
		end
	end
	local buyer = buyers[hub] and ledger:GetAttribute("buyer" .. hub)
	if storm then
		local marker = ledger:GetAttribute("stormMarker")
		if marker and marker.Y == hub then
			buyer = marker
		end
	end
	local day = storm and ledger:GetAttribute("day")
	if delivery and (hub ~= delivery.hub or truck ~= delivery.truck or not buyer or delivery.day ~= day) then
		if destinations.selected == delivery then
			destinations.selected = nil
		end
		delivery = nil
	end
	if buyer and delivery and storm and (delivery.x ~= buyer.X or delivery.z ~= buyer.Z) then
		-- Move the same pin for everyone following the shared repair.
		-- Invalidate the drawn road even if the local player stood still.
		lastPin = nil
		delivery.x, delivery.z = buyer.X, buyer.Z
	end
	if buyer and (storm or (truck and truck > 0)) and not delivery then
		delivery = {
			x = buyer.X,
			z = buyer.Z,
			kind = "wilderness",
			name = buyers[hub],
			truck = truck,
			hub = hub,
			storm = storm,
			day = day,
			radius = if storm then 12 else ledger:GetAttribute("radius" .. hub) or 15,
		}
	end
	freight.Visible = delivery ~= nil
	if delivery and not storm then
		-- Cargo, buyer and the locked payout for a hand-delivered load.
		local line = manifestText.line(function(name)
			return ledger:GetAttribute(name)
		end)
		delivery.quote, delivery.tint = line, if line then amber else nil
	end
	if delivery then
		local prefix = "FREIGHT  /  "
		if storm then
			local signal = ledger:GetAttribute("stormStep") == 2
			prefix = if signal then "SIGNAL  /  " else "BYPASS  /  "
			delivery.quote = if signal then "Repair the signal on foot / Save 20s today" else "Mark the bypass at the relay panel on foot"
			delivery.tint = amber
		end
		freight.Text = prefix .. string.upper(delivery.name)
	end
end
local legend = label(panel, 10, 564, 400, 30, "GOLD  Select stop    CYAN  Your route", paper, false)
-- Reserve a separate row for the contract already on the road. Today's
-- dust surcharge applies only to new orders, even on the same highway.
local manifest = label(panel, 10, 630, 580, 25, "", coral, false)
manifest.Name = "CaravanManifest"
manifest.TextScaled = true
local manifestLimit = Instance.new("UITextSizeConstraint")
manifestLimit.MaxTextSize = 16
manifestLimit.Parent = manifest
manifest.Visible = false
-- Keep all four names off the price line so they don't shrink the trip details.
local driverNames = label(panel, 10, 658, 580, 24, "", paper, false)
driverNames.Name = "CaravanCrew"
driverNames.Visible = false
local escort = rect(panel, 0, 0, 11, 11, amber, 8)
escort.Name = "EscortPoint"
escort.AnchorPoint = Vector2.new(0.5, 0.5)
escort.Rotation = 45
escort.Visible = false
local escortRoute = label(panel, 10, 658, 580, 32, "", amber, true)
escortRoute.Name = "EscortRoute"
escortRoute.Visible = false
escortRoute.TextScaled = true
local escortLimit = Instance.new("UITextSizeConstraint")
escortLimit.MaxTextSize = 16
escortLimit.Parent = escortRoute
local escortPin
local function refreshEscort(ledger)
	local point = ledger and ledger:GetAttribute("escortPoint")
	local seconds = ledger and ledger:GetAttribute("escortSeconds")
	local active = typeof(point) == "Vector3" and type(seconds) == "number" and seconds > 0
		and typeof(ledger:GetAttribute("caravan")) == "Vector3"
	local revision = ledger and ledger:GetAttribute("manifestRevision")
	local leg = ledger and ledger:GetAttribute("escortLeg")
	local follow = false
	if escortPin and (not active or revision ~= escortPin.revision or point.X ~= escortPin.x or point.Z ~= escortPin.z) then
		-- Only advance a selected two-stop route on this exact shipment.
		follow = active and destinations.selected == escortPin and revision ~= nil
			and revision == escortPin.revision and escortPin.leg == 1 and leg == 2
		if destinations.selected == escortPin then
			destinations.selected = nil
			lastPin = nil
		end
		escortPin = nil
	end
	escort.Visible, escortRoute.Visible = active, active
	if active then
		if not escortPin then
			escortPin = { name = "Escort", kind = "wilderness", x = point.X, z = point.Z, tint = amber }
			escortPin.revision, escortPin.leg = revision, leg
			if follow then
				destinations.selected = escortPin
			end
			local pos = xy(point.X, point.Z)
			escort.Position = UDim2.fromOffset(pos.X, pos.Y)
		end
		local reward = ledger:GetAttribute("escortReward")
		local bonus = if reward == 0 then "Caps full" elseif reward == 1 then "+1 Cap" else "+2 Caps"
		escortPin.quote = string.format("Within 100 studs in %ds / %s", seconds, bonus)
		local routeName = if leg == 1 then "Escort both stops" elseif leg == 2 then "Final escort" else "Escort GPS"
		escortRoute.Text = "Gold diamond / " .. routeName .. " / " .. escortPin.quote
	end
end
local pickup = rect(panel, 0, 0, 13, 10, coral, 8)
pickup.Name = "LoadedPickup"
pickup.AnchorPoint = Vector2.new(0.5, 0.5)
pickup.Visible = false
local pickupTag = label(pickup, -30, -22, 73, 20, "PICKUP", coral, false)
pickupTag.ZIndex = 8
pickupRoute = label(panel, 10, 628, 580, 44, "", coral, true)
pickupRoute.Name = "PickupRoute"
pickupRoute.Visible = false
pickupRoute.TextScaled = true
pickupLimit = Instance.new("UITextSizeConstraint")
pickupLimit.MaxTextSize = 16
pickupLimit.Parent = pickupRoute
local pickupPin
local function refreshPickup(ledger)
	local hub = ledger and ledger:GetAttribute("freight")
	local truck = ledger and ledger:GetAttribute("truck")
	local revision = ledger and ledger:GetAttribute("manifestRevision")
	local point = ledger and ledger:GetAttribute("loadedPoint")
	local active = buyers[hub] ~= nil and (truck or 0) > 0 and typeof(point) == "Vector3" and type(revision) == "number"
	if pickupPin and (not active or pickupPin.truck ~= truck or pickupPin.buyerHub ~= hub or pickupPin.revision ~= revision) then
		if destinations.selected == pickupPin then
			destinations.selected = nil
		end
		pickupPin = nil
	end
	pickup.Visible, pickupRoute.Visible = active, active
	if not active then
		return
	end
	if not pickupPin then
		pickupPin = {
			name = "Pickup " .. truck, kind = "wilderness", tint = coral,
			buyerHub = hub, truck = truck, revision = revision,
		}
	end
	local driver = ledger:GetAttribute("loadedDriver")
	local seconds = ledger:GetAttribute("recallSeconds")
	local recall = ledger:GetAttribute("recallState")
	-- A crew member following the pin can block the return indefinitely.
	-- Match Recall.poll's sphere. Another player or an obstacle can still
	-- hold the truck after we leave, so never promise a successful reset.
	local bay = if truck == 2 then "Perdido" else "Strawn"
	local status = if driver and driver ~= "" then "Driver / " .. driver
		elseif seconds == nil and recall == "home" then "Parked at " .. bay .. " / Cargo aboard"
		elseif seconds == nil and recall == "occupied" then "Passenger aboard / Empty seats to recall"
		elseif seconds == nil then "No driver / Recall inactive"
		elseif seconds > 0 then "Recall to " .. bay .. " in " .. seconds .. "s if clear"
		elseif player.Character and (player.Character:GetPivot().Position - point).Magnitude < 65
			then "For recall, move 65 studs from pickup"
		elseif recall == "near" then "Crew must move 65 studs from pickup"
		elseif recall == "blocked" then "Clear " .. bay .. " bay / Retrying every 5s"
		else "Clear " .. bay .. " bay / Crew 65+ studs from pickup"
	if pickupPin.x == point.X and pickupPin.z == point.Z and pickupPin.quote == status then
		return
	end
	if pickupPin.x ~= point.X or pickupPin.z ~= point.Z then
		if lastPin == pickupPin then
			lastPin = nil
		end
		local pos = xy(point.X, point.Z)
		pickup.Position = UDim2.fromOffset(pos.X, pos.Y)
		pickupTag.Position = UDim2.fromOffset(-30, if pos.Y < 76 then 12 else -22)
	end
	pickupPin.x, pickupPin.z, pickupPin.quote = point.X, point.Z, status
	pickupRoute.Text = string.format("Pickup %d GPS / E %d N %d\n%s", truck, math.round(point.X), math.round(-point.Z), status)
end
local function refreshManifest(ledger)
	local hub = ledger and ledger:GetAttribute("freight")
	local eta = ledger and ledger:GetAttribute("eta")
	local trip = ledger and ledger:GetAttribute("trip")
	local payout = ledger and ledger:GetAttribute("payout")
	local active = caravan.Visible and buyers[hub] and eta and eta > 0 and trip and trip >= eta and payout and payout > 0
	manifest.Visible = not not active
	refreshEscort(ledger)
	refreshPickup(ledger)
	local height = if escortPin then 694 elseif active then 658 else 628
	local drivers = active and ledger:GetAttribute("crewDrivers")
	driverNames.Visible = type(drivers) == "string" and drivers ~= ""
	if driverNames.Visible then
		driverNames.Text = "Crew / " .. drivers
		driverNames.Position = UDim2.fromOffset(10, height)
		height += 28
	end
	if pickupPin then
		pickupRoute.Position = UDim2.fromOffset(10, height)
		height += 48
	end
	if panelHeight ~= height then
		panelHeight = height
		fit()
	end
	if active then
		local leg = if 2 * eta > trip then "Outbound" else "Returning"
		manifest.Text = string.format("CARAVAN / %s / %s / Home %d:%02d / +%d Caps",
			buyers[hub], leg, math.floor(eta / 60), eta % 60, payout)
	end
end
local wild = false
local function refreshCaravan()
	refreshCounter()
	refreshFreight()
	-- Commerce can start after the survey. Sample on open and on each visible map tick.
	local ledger = storage:FindFirstChild("CampLedger")
	local point = ledger and ledger:GetAttribute("caravan")
	local hub = ledger and ledger:GetAttribute("dustHub")
	if not wild and buyers[hub] then
		local delay = ledger:GetAttribute("delay" .. hub) or 0
		local taskText = if ledger:GetAttribute("stormStep") == 2 then "Fix signal" else "Mark bypass"
		legend.Text = "DUST / "
			.. buyers[hub]
			.. (if delay > 0 then " / New caravan +" .. delay .. "s / " .. taskText else " / Escorted")
	else
		legend.Text = if wild then "GOLD  Select    Final leg off road" else "GOLD  Select stop    CYAN  Your route"
	end
	caravan.Visible = typeof(point) == "Vector3"
	refreshManifest(ledger)
	if caravan.Visible then
		-- Odd-length trips unload halfway between two equal ledger pins.
		-- Show the buyer on the first return tick without moving the real truck.
		local eta, trip = ledger:GetAttribute("eta"), ledger:GetAttribute("trip")
		if eta and trip and 2 * eta + 1 == trip then
			local destination = ledger:GetAttribute("buyer" .. tostring(ledger:GetAttribute("freight")))
			if typeof(destination) == "Vector3" and (destination - point).Magnitude <= 60 then
				point = destination
			end
		end
		local pos = xy(point.X, point.Z)
		caravan.Position = UDim2.fromOffset(pos.X, pos.Y)
	end
end
local function flip()
	panel.Visible = not panel.Visible
	toggle.Visible = not panel.Visible
	if panel.Visible then
		refreshCaravan()
		directory.current = destinations.selected
	end
	directory.update()
end
directory.link(pickupRoute, function()
	local shown = pickupPin
	refreshCaravan()
	if shown and shown == pickupPin and panel.Visible then
		destinations.selected = shown
		flip()
	end
end)
directory.link(escortRoute, function()
	local shown = escortPin
	refreshCaravan()
	if shown and shown == escortPin and panel.Visible then
		destinations.selected = shown
		flip()
	end
end)
directory.link(freight, function()
	local shown = delivery
	refreshFreight()
	if delivery and shown == delivery and panel.Visible then
		destinations.selected = delivery
		flip()
	end
end)
directory.close = flip
toggle.Activated:Connect(flip)
close.Activated:Connect(flip)
local function padMode(active)
	if directory.pad ~= active then
		releaseFocus()
		directory.pad = active
		toggle.Text = if active then "MAP  [↓]" else "MAP  [M]"
		fit()
	end
end
local lockerKeys = {}
local function otherMenu()
	local parent = player:FindFirstChild("PlayerGui")
	local ledger = parent and parent:FindFirstChild("CampLedger")
	local desk = ledger and ledger:FindFirstChild("Panel")
	local save = parent and parent:FindFirstChild("Checkpoints")
	return (desk and desk.Visible) or (save and save.Enabled)
end
local shortcut = input.InputBegan:Connect(function(key, used)
	if selection.MenuIsOpen or input:GetFocusedTextBox() or otherMenu() then
		return
	end
	local code = key.KeyCode
	if (panel.Visible and code == Enum.KeyCode.ButtonB) or (not used and (code == Enum.KeyCode.M or code == Enum.KeyCode.H)) then
		flip()
	elseif not used and code == Enum.KeyCode.DPadDown and not panel.Visible and not selection.SelectedObject then
		-- The materials locker owns D-pad down while its withdraw prompt is shown.
		if next(lockerKeys) then
			return
		end
		padMode(true)
		flip()
	end
end)
local function line(a, b, width, color, layer, reuse)
	local mid = (a + b) / 2
	local d = b - a
	local f = reuse or rect(panel, 0, 0, 0, 0, color, layer)
	f.Position = UDim2.fromOffset(mid.X, mid.Y)
	f.Size = UDim2.fromOffset(d.Magnitude + 1, width)
	f.Visible = true
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Rotation = math.deg(math.atan2(d.Y, d.X))
	return f
end
for i = 0, 8 do
	local t = 64 * i
	rect(panel, 44 + t, 49, 1, 513, Color3.fromRGB(55, 62, 53), 3)
	rect(panel, 44, 49 + t, 513, 1, Color3.fromRGB(55, 62, 53), 3)
end
for _, r in data.roads do
	line(xy(r.ax, r.az), xy(r.bx, r.bz), 2, quiet, 4)
end
for i = 2, #data.rails do
	local a, b = data.rails[i - 1], data.rails[i]
	line(xy(a[1], a[2]), xy(b[1], b[2]), 2, amber, 4)
end
for _, branch in data.spurs or {} do
	local p = branch.points
	for i = 1, #p - 1, 8 do
		local a, b = p[i], p[math.min(i + 8, #p)]
		line(xy(a[1], a[2]), xy(b[1], b[2]), 2, amber, 4)
	end
end
local names = { "Boneyard", "San Saba", "Wattz", "Webb", "Perdido", "Phantom", "Sinkhole", "I-20", "Rust-Maw" }
local offsets = {
	{ 8, -38 },
	{ -104, -19 },
	{ 8, -36 },
	{ -96, 4 },
	{ 9, 0 },
	{ 8, -14 },
	{ 8, -14 },
	{ -95, 6 },
	{ -93, -31 },
	{
		0,
		-46,
	},
	{ 8, 4 },
	{ 8, 3 },
	{ 8, -12 },
	{ 8, -14 },
	{ -104, 3 }, -- West Relay
	{ -104, -15 }, -- Bitter Well
}
-- Reuse the highlighted path while the crew moves. Only redraw on a new
-- selection or after moving about one map pixel.
local path = {}
local jobDot = rect(panel, 0, 0, 8, 8, blue, 8)
jobDot.Visible = false
local function trace(pos, pin, field)
	if field == lastJob and pin == lastPin and lastPos and (pos - lastPos).Magnitude < 24 then
		return
	end
	lastPin, lastPos, lastJob = pin, pos, field
	local used = 0
	jobDot.Visible = field ~= nil
	if field then
		local finish = xy(field.X, field.Z)
		jobDot.Position = UDim2.fromOffset(finish.X - 4, finish.Y - 4)
		local start = xy(pos.X, pos.Z)
		if (finish - start).Magnitude > 1 then
			used = 1
			path[1] = line(start, finish, 3, blue, 5, path[1])
		end
	elseif pin then
		local point = pos
		local start = xy(pos.X, pos.Z)
		for _ = 1, 90 do
			local nextPoint = route.next(data, point, pin)
			if not nextPoint then
				break
			end
			local finish = xy(nextPoint.x, nextPoint.z)
			if (finish - start).Magnitude < 0.01 then
				break
			end
			used += 1
			path[used] = line(start, finish, 3, blue, 5, path[used])
			point = Vector3.new(nextPoint.x, 0, nextPoint.z)
			start = finish
		end
	end
	for i = used + 1, #path do
		path[i].Visible = false
	end
end
local groups = { county = {}, wilderness = {} }
-- Fan out the two west-road sites and closely spaced mill/adit labels.
-- The small dots stay at their survey positions even when the text moves.
local fieldLabels = {
	palo_pinto_ranch = { 92, 228 },
	deadweight = { 40, 279 },
	copper_adit = { 30, 314 },
	brazos_diner = { 53, 353 },
	mill_road = { 272, 323 },
	last_pull = { 344, 284 },
}
local caches = {}
local function refreshCaches()
	for site, update in caches do
		if (wild and panel.Visible) or destinations.selected == site then
			update()
		end
	end
end
local function pin(site, i, live, fieldPin)
	local pos = xy(site.x, site.z)
	local c = if live then amber else quiet
	local half = if fieldPin then 3 else 4
	local marker = rect(panel, pos.X - half, pos.Y - half, half * 2, half * 2, c, 5)
	local offset = if fieldPin then { 8, -15 } else offsets[i]
	local fixed = fieldPin and fieldLabels[site.id]
	if fixed then
		offset = { fixed[1] - pos.X, fixed[2] - pos.Y }
	end
	local title = if fieldPin then site.name else names[i] or site.name
	local tag =
		label(panel, pos.X + offset[1], pos.Y + offset[2], if fieldPin or i == 10 then 210 else 94, 30, title, c, live)
	local group = if fieldPin then groups.wilderness else groups.county
	local lead, edge
	if fixed then
		edge =
			Vector2.new(math.clamp(pos.X, fixed[1], fixed[1] + 210), math.clamp(pos.Y, fixed[2], fixed[2] + 30))
		lead = line(pos, edge, 1, c, 4)
		lead.Visible = false
		table.insert(group, lead)
	end
	if fieldPin and site.id then
		local x, z = site.x, site.z
		local loot, spent = "Loot_" .. site.id, "Spent_" .. site.id
		caches[site] = function()
			local point = survey:GetAttribute(loot)
			local px, pz = if point then point.X else x, if point then point.Z else z
			if site.x ~= px or site.z ~= pz then
				site.x, site.z = px, pz
				if lastPin == site then
					lastPin = nil
				end
				local dot = xy(px, pz)
				marker.Position = UDim2.fromOffset(dot.X - half, dot.Y - half)
				if lead then
					line(dot, edge, 1, c, 4, lead)
					lead.Visible = wild
				end
			end
			local depleted = survey:GetAttribute(spent)
			local state = if point then (if depleted then "Empty" else "Ready") else nil
			-- Share the counter quote row on both the map and the travel guide.
			if destinations.selected == site and site.find then
				local ledger = storage:FindFirstChild("CampLedger")
				local detail = (ledger and ledger:GetAttribute("find_" .. site.id)) or site.find
				if depleted then
					local deadline = survey:GetAttribute("Restock_" .. site.id)
					local left = if deadline then math.ceil(deadline - workspace:GetServerTimeNow()) else 0
					-- Only the server can confirm the cache is ready again.
					detail ..= if left > 0 then string.format(" / Restock %d:%02d", math.floor(left / 60), left % 60) else " / Empty"
				end
				site.quote, site.tint = detail, if depleted then paper else amber
			end
			if state ~= site.stock then
				site.stock = state
				tag.Text = if state then title .. " / " .. state else title
				tag.TextSize = if state then 13 else 16
				tag.TextColor3 = if state == "Empty" then paper else c
				marker.BackgroundColor3 = if state == "Empty" then quiet else c
			end
		end
	end
	for _, widget in { marker, tag } do
		widget.Visible = not fieldPin
		table.insert(group, widget)
	end
	if live then
		directory.link(tag, function()
			destinations.selected = if destinations.selected == site then nil else site
			if destinations.selected then
				flip()
			else
				directory.current = nil
				directory.update()
			end
		end, site)
	end
end
for i, site in data.districts do
	pin(site, i, true)
end
pin(data.exchange, 10, true)
pin(data.dryJack, 11, true)
pin(data.ranch, 12, true)
pin(data.highway, 13, true)
pin(data.starlite, 14, true)
for i, site in data.pullouts or {} do
	pin(site, 14 + i, true)
end
if data.wilderness and #data.wilderness > 0 then
	for i, site in data.wilderness do
		pin(site, i, true, true)
	end
	local layer = label(panel, 414, 564, 176, 34, "SHOW WILDERNESS", amber, true)
	directory.layerSource = layer
	directory.switch = function()
		wild = not wild
		refreshCaches()
		layer.Text = if wild then "SHOW COUNTY" else "SHOW WILDERNESS"
		refreshCaravan()
		for _, widget in groups.county do
			widget.Visible = not wild
		end
		for _, widget in groups.wilderness do
			widget.Visible = wild
		end
		if directory.list then
			directory.list.CanvasPosition = Vector2.zero
		end
		directory.update()
	end
	layer.Activated:Connect(directory.switch)
end
-- Reuse the live pin so streaming and shared cooldowns keep updating GPS.
local findRoute = Instance.new("BindableEvent")
findRoute.Name = "FindRoute"
findRoute.Event:Connect(function(id)
	for site in caches do
		if site.find and site.id == id then
			destinations.selected = site
			panel.Visible = false
			toggle.Visible = true
			refreshCaches()
			return
		end
	end
end)
findRoute.Parent = gui

-- Use the existing title space, even on the wilderness layer. Keep the
-- governor button independent and remember the crew's last interrupted job.
local camp = workspace:WaitForChild("Strawn")
-- A deliberate desk request works even after the opening suggestions expire.
local firstMarketRoute = Instance.new("BindableEvent")
firstMarketRoute.Name = "FirstMarketRoute"
firstMarketRoute.Event:Connect(function()
	local ledger = storage:FindFirstChild("CampLedger")
	if not ledger or ledger:GetAttribute("market") ~= 0 or ledger:GetAttribute("freight") ~= 0
		or camp:GetAttribute("remaining") ~= 0 or (ledger:GetAttribute("active") or 0) > 0
	then
		return
	end
	destinations.selected = data.districts[8]
	panel.Visible = false
	toggle.Visible = true
end)
firstMarketRoute.Parent = gui
local offered, interrupted
-- Keep a distinct selection so normal camp directions still end at the workshop.
local tradeDesk = table.clone(data.districts[1])
local function firstTrade(ledger)
	local day = ledger and ledger:GetAttribute("day")
	if not day or day < 1 or day > 3 or ledger:GetAttribute("caps") ~= 0
		or ledger:GetAttribute("freight") ~= 0 or ledger:GetAttribute("sold") ~= 0
	then
		return nil
	end
	local market = ledger:GetAttribute("market")
	if market == 0 then
		return data.districts[8], "OPEN LAST EXIT  /  TAXI"
	elseif market and bit32.btest(market, 15) then
		return tradeDesk, "TRADE  /  STRAWN DESK"
	end
	return nil
end
local function refreshTradeDesk(ledger)
	if destinations.selected == tradeDesk and firstTrade(ledger) ~= tradeDesk then
		destinations.selected = nil
	end
end
local function offerRoute(position)
	local ledger = storage:FindFirstChild("CampLedger")
	refreshTradeDesk(ledger)
	local selected = destinations.selected
	if
		selected
		and selected.key
		and (
			survey:GetAttribute("InProgress_" .. selected.key)
			or (ledger and ledger:GetAttribute("Resume_" .. selected.key))
		)
	then
		interrupted = selected
	end
	local remaining = camp:GetAttribute("remaining") or 0
	local target, caption = route.priority(data.districts, survey, remaining, position, interrupted, ledger)
	if not target then
		target, caption = firstTrade(ledger)
	end
	offered = target
	priority.Text = caption or heading
	priority.AutoButtonColor = target ~= nil
	priority.TextColor3 = if remaining > 0 then amber elseif target then blue else paper
end
directory.link(priority, function()
	local character = player.Character
	if not character or not panel.Visible or not offered then
		return
	end
	-- A teammate can finish a job or end a wave between display and input.
	local shown, caption = offered, priority.Text
	offerRoute(character:GetPivot().Position)
	if shown == offered and caption == priority.Text then
		destinations.selected = shown
		flip()
	end
end)
local coords = label(panel, 10, 595, 315, 24, "", blue, false)
local mapQuote = label(panel, 10, 610, 315, 17, "", amber, false)
mapQuote.TextSize = 14
mapQuote.Visible = false
local dot = rect(panel, 0, 0, 10, 10, blue, 8)
dot.AnchorPoint = Vector2.new(0.5, 0.5)
dot.Rotation = 45
local guide = label(gui, 0, 0, 268, 32, "", paper, true)
guide.Position = UDim2.new(0.07, 0, 0.02, 42)
guide.Visible = false
guide.TextScaled = true
local roadQuote = label(guide, 0, 34, 0, 22, "", amber, false)
roadQuote.Size = UDim2.new(1, 0, 0, 22)
roadQuote.TextScaled = true
roadQuote.Visible = false
local quoteLimit = Instance.new("UITextSizeConstraint")
quoteLimit.MaxTextSize = 14
quoteLimit.Parent = roadQuote
local limit = Instance.new("UITextSizeConstraint")
limit.MaxTextSize = 16
limit.Parent = guide
local function sizeGuide()
	local narrow = gui.AbsoluteSize.X < 460
	local height = if narrow then 52 elseif input.TouchEnabled then 44 else 34
	guide.Size = UDim2.new(0.86, -114, 0, height)
	guide.TextWrapped = true
	roadQuote.Position = UDim2.fromOffset(0, height)
	roadQuote.Size = UDim2.new(1, 0, 0, if narrow then 36 else 22)
	roadQuote.TextWrapped = true
	local cap = guide:FindFirstChildOfClass("UISizeConstraint") or Instance.new("UISizeConstraint")
	cap.MaxSize = Vector2.new(270, height)
	cap.Parent = guide
end
sizeGuide()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(sizeGuide)
guide.Activated:Connect(function()
	destinations.selected = nil
end)
-- Party progress is replicated separately from streamed map geometry.
local job = label(panel, 290, 9, 247, 34, "", blue, true)
job.Name = "CrewObjective"
local goal
local function mission()
	local stage = survey:GetAttribute("GovernorStage")
	local follow = goal and destinations.selected == goal
	if stage == "recover" then
		goal = { key = "governor", x = data.districts[5].x + 56, z = data.districts[5].z - 21 }
		job.Text = "TRACK  /  Get governor"
	elseif stage == "deliver" then
		goal = { key = "return", x = 25, z = -56 }
		job.Text = "TRACK  /  Return to No. 6"
	else
		goal = nil
		job.Text = if stage == "online" then "NO. 6   /   ONLINE" else ""
	end
	if follow then
		destinations.selected = goal
	end
end
survey:GetAttributeChangedSignal("GovernorStage"):Connect(mission)
mission()
directory.link(job, function()
	if goal then
		destinations.selected = goal
		flip()
	end
end)
local status = label(gui, 0, 0, 296, 30, "", paper, false)
status.TextScaled = true
local statusLimit = Instance.new("UITextSizeConstraint")
statusLimit.MaxTextSize = 16
statusLimit.Parent = status
status.AnchorPoint = Vector2.new(0.5, 1)
status.Position = UDim2.fromScale(0.5, 0.91)
status.Visible = false
local prompts = game:GetService("ProximityPromptService")
local shown = prompts.PromptShown:Connect(function(prompt)
	if prompt.GamepadKeyCode == Enum.KeyCode.DPadDown then
		lockerKeys[prompt] = true
	end
end)
local dismissed = prompts.PromptHidden:Connect(function(prompt)
	lockerKeys[prompt] = nil
end)
local hidden = false
local function boarding(seated)
	if seated and not hidden and prompts.Enabled then
		prompts.Enabled = false
		hidden = true
	elseif not seated and hidden then
		prompts.Enabled = true
		hidden = false
	end
end
gui.Destroying:Once(function()
	releaseFocus()
	shortcut:Disconnect()
	shown:Disconnect()
	dismissed:Disconnect()
	boarding(false)
end)
local directions = { "N", "NE", "E", "SE", "S", "SW", "W", "NW" }
while gui.Parent do
	local char = player.Character
	local h = char and char:FindFirstChildOfClass("Humanoid")
	local riding = h and h.SeatPart
	local vehicle = riding and riding.Parent
	local passenger = vehicle and riding.Name == "Passenger"
	local inCar = vehicle and (passenger or riding.Name == "Cab")
	-- All four riders should call the same turn even when the rear seat
	-- is still behind a junction. Keep each player's destination independent.
	local cab = if passenger then vehicle:FindFirstChild("Cab") else nil
	local seat = if cab and cab:IsA("VehicleSeat") then cab elseif inCar then riding else nil
	padMode(input.PreferredInput == Enum.PreferredInput.Gamepad)
	boarding(inCar or panel.Visible or otherMenu())
	status.Visible = not panel.Visible and inCar == true
	if status.Visible then
		local reason = vehicle:GetAttribute("Obstacle")
		local run = vehicle:GetAttribute("RunText")
		local message
		status.TextColor3 = if reason then amber else paper
		if reason == "No ground" then
			message = "No ground   /   Stop or reverse"
		elseif reason then
			message = if reason == "Slope"
					or reason == "Axle clearance"
					or reason == "Wheel clearance"
					or reason == "Cross slope"
				then "Rough ground   /   Back up"
				else "Blocked   /   Back up"
		elseif run then
			local start = vehicle:GetAttribute("RunStart")
			message = if start
				then string.format("%.1fs  /  %s", workspace:GetServerTimeNow() - start, run)
				else run
		elseif passenger then
			message = if destinations.selected then "GPS active" else "Map for route"
		else
			local kit = vehicle:GetAttribute("FleetUpgrade")
			local tune = if kit == true
				then "TUNED"
				elseif kit == "Hauler" then "HAULER"
				elseif kit == "Suspension" then "SUSPENSION"
				else "STOCK"
			local title = string.format("%s MAX %.3g", tune, riding.MaxSpeed)
			message = title .. " / " .. (if destinations.selected then "Jump to exit" else "Map for route")
		end
		status.Text = if passenger then "PASSENGER / " .. message else message
	end
	if not panel.Visible then
		refreshCounter()
		if escortPin and destinations.selected == escortPin then
			refreshEscort(storage:FindFirstChild("CampLedger"))
		end
		if pickupPin and destinations.selected == pickupPin then
			refreshPickup(storage:FindFirstChild("CampLedger"))
		end
	else
		refreshCaravan()
	end
	if delivery and destinations.selected == delivery and not panel.Visible then
		refreshFreight()
	end
	refreshCaches()
	if destinations.selected == tradeDesk then
		refreshTradeDesk(storage:FindFirstChild("CampLedger"))
	end
	local target = destinations.selected
	guide.Visible = target ~= nil and not panel.Visible and char ~= nil
	local priceLine = target and target.quote
	roadQuote.Visible = priceLine ~= nil
	mapQuote.Visible = priceLine ~= nil
	coords.Size = UDim2.fromOffset(315, if priceLine then 15 else 24)
	coords.TextSize = if priceLine then 13 else 16
	if priceLine then
		roadQuote.Text, mapQuote.Text = priceLine, priceLine
		roadQuote.TextColor3, mapQuote.TextColor3 = target.tint, target.tint
	end
	if char and (target or panel.Visible) then
		-- Escort payment checks the individual rider, even in the rear seat.
		-- Keep shared cab bearings for ordinary junctions and deliveries.
		local p = if seat and not (escortPin and target == escortPin) then seat.CFrame.Position else char:GetPivot().Position
		local field, reliefRole
		if not (inCar and target and target.key == "loop") then
			local ledger = if not inCar then storage:FindFirstChild("CampLedger") else nil
			field, reliefRole = route.job(survey, p, target, ledger)
		end
		local arrival = if target and target.key == "roundhouse" and not field then route.arrival(p, inCar, target == tradeDesk)
			else route.marketArrival(p, target, inCar)
		if panel.Visible then
			offerRoute(p)
			directory.current = target
			directory.update()
			trace(p, target, if arrival then Vector3.new(arrival.x, 0, arrival.z) else field)
		end
		local pos = xy(p.X, p.Z)
		dot.Position = UDim2.fromOffset(pos.X, pos.Y)
		coords.Text = string.format("E %d   /   N %d     •     North ↑", math.round(p.X), math.round(-p.Z))
		if target then
			local dx, dz = target.x - p.X, target.z - p.Z
			local trackingJob = field ~= nil
			if arrival then
				dx, dz = arrival.x - p.X, arrival.z - p.Z
			elseif trackingJob then
				dx, dz = field.X - p.X, field.Z - p.Z
			elseif target.key == "loop" then
				dx += 52
				dz += 56
			end
			local distance = math.round(math.sqrt(dx * dx + dz * dz))
			local turn = if seat and not trackingJob and not arrival then route.next(data, p, target) else nil
			if turn then
				dx, dz = turn.x - p.X, turn.z - p.Z
				if turn.lane then
					distance = math.round(math.sqrt(dx * dx + dz * dz))
				end
			end
			local dir = directions[math.round(math.atan2(dx, -dz) * 4 / math.pi) % 8 + 1]
			if seat then
				local delta = seat.CFrame:VectorToObjectSpace(Vector3.new(dx, 0, dz))
				local angle = math.deg(math.atan2(delta.X, -delta.Z))
				local tolerance = if turn and turn.lane then 5 else 12
				dir = if target == delivery and distance <= delivery.radius
					then if delivery.storm then "EXIT" else "PARK · DESK"
					elseif arrival and arrival.park and distance <= 9 then "EXIT"
					elseif not arrival and not (turn and turn.lane) and distance < 16 then "ARRIVED"
					elseif math.abs(angle) > 145 then "TURN BACK"
					elseif angle > tolerance then "RIGHT"
					elseif angle < -tolerance then "LEFT"
					else "AHEAD"
			end
			local title = if turn and turn.lane then turn.lane
				elseif arrival
				then arrival.name
				elseif target == delivery then (if delivery.storm then "Bypass / " else "Freight · ") .. delivery.name
				elseif reliefRole then "Relief / " .. reliefRole
				elseif trackingJob then survey:GetAttribute("JobHint_" .. target.key)
					or survey:GetAttribute("InProgress_" .. target.key)
					or "Field job"
				elseif target.key == "roundhouse" then "Boneyard"
				elseif
					target.key
					and data.districtNames
					and data.districtNames[target.key]
				then data.districtNames[target.key]
				elseif target.key == "perdido" then "Perdido"
				elseif target.key == "loop" then "I-20 Market"
				elseif target.key == "rustmaw" then "Rust-Maw gate"
				elseif target.key == "governor" then "Governor"
				elseif target.key == "return" then "No. 6"
				elseif target == data.exchange then "Exchange"
				elseif target.stock then target.name .. " / " .. target.stock
				else target.name or "Waypoint"
			if target == escortPin and (target.x - p.X) ^ 2 + (target.z - p.Z) ^ 2 <= 100 ^ 2 then
				dir = if seat and escortPin.leg == 1 then "FACE HOME" else "WAIT HERE"
			end
			guide.Text = string.format(if gui.AbsoluteSize.X < 460 then "%s\n%s   %d studs   ×" else "%s   %s   %d studs   ×", title, dir, distance)
		end
	end
	task.wait(0.2)
end
