-- Local readout only. The server owns the count and damage, even when the
-- Boneyard has streamed out. Bearings use visible attackers, never inferred kills.
local player = game:GetService("Players").LocalPlayer
local gui = player:WaitForChild("PlayerGui")
local storage = game:GetService("ReplicatedStorage")
local camp = workspace:WaitForChild("Strawn")
local depot = gui:WaitForChild("Depot", 90)
if not depot then
	warn("Strawn startup timed out waiting for Depot")
	return
end
local banner = Instance.new("TextLabel")
banner.Name = "SiegeAlert"
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.new(0.5, 0, 0.02, 80)
banner.Size = UDim2.new(0.86, 0, 0, 31)
banner.BackgroundTransparency = 0.08
banner.BorderSizePixel = 0
banner.Font = Enum.Font.Code
banner.TextScaled = true
banner.Visible = false
banner.Parent = depot
local limit = Instance.new("UITextSizeConstraint")
limit.MaxTextSize = 17
limit.MinTextSize = 9
limit.Parent = banner
local width = Instance.new("UISizeConstraint")
width.MaxSize = Vector2.new(458, 31)
width.Parent = banner

local paper = Color3.fromRGB(255, 232, 183)
local alarm = Color3.fromRGB(130, 49, 29)
local clear = Color3.fromRGB(23, 86, 70)
local ink = Color3.fromRGB(34, 39, 34)
local amber = Color3.fromRGB(255, 190, 86)
local actors = {}
local links = {}
local function added(model)
	if model.Name == "Mutant" and model:IsA("Model") then
		actors[model] = true
	end
end
table.insert(links, camp.ChildAdded:Connect(added))
table.insert(
	links,
	camp.ChildRemoved:Connect(function(model)
		actors[model] = nil
	end)
)
for _, model in camp:GetChildren() do
	added(model)
end

-- One marker per active approach. Follow the front rank as the crew repels it.
local markers = {}
local sides = { "West", "South", "East" }
local function showFront(side, part, model, priority)
	local marker = markers[side]
	if not marker then
		marker = Instance.new("BillboardGui")
		marker.Name = "Front_" .. side
		marker.Size = UDim2.fromOffset(182, 22)
		marker.StudsOffsetWorldSpace = Vector3.new(0, 7, 0)
		marker.MaxDistance = 510
		marker.ResetOnSpawn = false
		marker.AlwaysOnTop = true
		local label = Instance.new("TextLabel")
		label.Name = "Readout"
		label.BackgroundColor3 = alarm
		label.BackgroundTransparency = 0.14
		label.TextColor3 = paper
		label.Font = Enum.Font.Code
		label.TextSize = 14
		label.Size = UDim2.fromScale(1, 1)
		label.BorderSizePixel = 0
		label.Parent = marker
		marker.Parent = gui
		markers[side] = marker
	end
	marker.Adornee = part
	local role = model:GetAttribute("Role") or "Scrapper"
	local hp = model:GetAttribute("Vitality") or 2
	marker.Readout.Text = (if priority then "WATCH " else "") .. string.upper(side .. "/" .. role) .. " " .. hp
	marker.Readout.TextColor3 = if priority then amber else paper
	marker.Readout.BackgroundColor3 = if role == "Bullhorn" or role == "Colossus" or role == "Scrapjaw"
		then Color3.fromRGB(87, 42, 89)
		else alarm
	marker.Enabled = true
end

local function approaches(watchLane)
	local fronts = {}
	for model in actors do
		local side = model:GetAttribute("Approach")
		local part = model:FindFirstChildWhichIsA("BasePart")
		if not side or not part then
			continue
		end
		local p = model:GetPivot().Position
		local distance = math.abs(if side == "South" then p.Z else p.X)
		if not fronts[side] or distance < fronts[side].distance then
			fronts[side] = { part = part, distance = distance, model = model }
		end
	end

	-- Keep the bearings in map order, including lanes outside streaming range.
	local lanes = {}
	local urgent = false
	for index, side in sides do
		local count = camp:GetAttribute(side) or 0
		if count > 0 then
			local priority = index == watchLane
			local front = fronts[side]
			if front then
				showFront(side, front.part, front.model, priority)
			end
			local eta = math.ceil(camp:GetAttribute(side .. "ETA") or 0)
			local pending = camp:GetAttribute(side .. "Active") == 0
			local warning = eta <= 8
			urgent = urgent or warning
			table.insert(
				lanes,
				string.format(
					"%s x%d %s%ds",
					(if priority then "WATCH " else "") .. string.upper(side),
					count,
					if pending then "due " elseif warning then "!" else "",
					eta
				)
			)
		end
	end
	return if #lanes > 0 then table.concat(lanes, " / ") else "BONEYARD   /   UNDER ATTACK", urgent
end

local lost = camp:GetAttribute("WaveDamage") or 0
local previous = 0
local wave = camp:GetAttribute("wave")
local horn = ""
local expires = 0
local active = false
local breachText
local function flash(message, color, duration)
	breachText = nil
	banner.BackgroundColor3 = color
	banner.TextColor3 = paper
	banner.Text = message
	expires = os.clock() + duration
end
local function refresh()
	local remaining = camp:GetAttribute("remaining")
	local hull = camp:GetAttribute("hull")
	local current = camp:GetAttribute("wave")
	if not remaining or not hull or not current then
		return false
	end
	local total = camp:GetAttribute("WaveDamage") or 0
	local damage = total - lost
	local ledger = remaining > 0 and storage:FindFirstChild("CampLedger")
	local seconds = ledger and ledger:GetAttribute("patchSeconds") or 0
	local gain = ledger and ledger:GetAttribute("patchReady") or 0
	local patch = if seconds > 0 and gain > 0 then string.format(" / Patch +%d in %ds", gain, seconds) else ""
	local call = camp:GetAttribute("Horn") or ""
	if previous > 0 and remaining == 0 then
		if current == 0 then
			flash("GAME OVER   /   The yard fell on wave " .. (camp:GetAttribute("GameOverWave") or wave) .. ". No retry.", alarm, 4)
		elseif hull < 25 then
			flash(string.format("CAMP %d%%   /   Workshop patch to 25%%", hull), alarm, 4)
		elseif total > 0 then
			flash(string.format("WAVE %d ENDED   /   -%d hull   /   Camp %d%%", current, total, hull), alarm, 3)
		else
			flash(string.format("WAVE %d CLEARED   /   Camp %d%%", current, hull), clear, 3)
		end
	elseif remaining > 0 and (previous == 0 or wave ~= current) then
		local character = player.Character
		local position = character and character:GetPivot().Position
		if position and position.X ^ 2 + position.Z ^ 2 > 550 ^ 2 then
			flash(string.format("WAVE %d   /   Open map to defend Boneyard", current), alarm, 3)
		else
			flash(string.format("WAVE %d   /   IRONHIDES   /   Echo Pulse or Flux Glove", current), alarm, 2)
		end
	elseif remaining > 0 and call ~= horn and call ~= "" then
		flash("BULLHORN   /   " .. string.upper(call) .. " INBOUND", alarm, 2)
	elseif remaining > 0 and damage > 0 then
		-- Several hits may land in one poll. Only the latest lane is known.
		local side = camp:GetAttribute("LastBreach")
		local single = damage == camp:GetAttribute("LastBreachDamage")
		local prefix = if single and table.find(sides, side) then string.upper(side) .. " " else ""
		local reserve = if single then camp:GetAttribute("LastReserveSave") or 0 else 0
		local result = if reserve > 0 then string.format("No. 6 saved %d", reserve) else string.format("Camp %d%%", hull)
		flash(string.format("%sBREACH / -%d hull / %s", prefix, damage, result), alarm, 1.6)
		breachText = banner.Text
	end
	previous, lost, wave, horn = remaining, total, current, call
	local now = os.clock()
	local showing = remaining > 0 or now < expires
	local map = gui:FindFirstChild("CountyMap")
	local panel = map and map:FindFirstChildOfClass("Frame")
	local checkpoint = gui:FindFirstChild("Checkpoints")
	banner.Visible = showing and not (panel and panel.Visible) and not (checkpoint and checkpoint.Enabled)
	for _, marker in markers do
		marker.Enabled = false
	end
	if banner.Visible and remaining > 0 then
		local message, urgent = approaches(ledger and ledger:GetAttribute("watchLane"))
		if now < expires then
			if breachText then
				banner.Text = breachText .. patch
			end
			return showing
		end
		banner.BackgroundColor3 = if urgent then alarm else ink
		banner.TextColor3 = if urgent then paper else amber
		-- Lane warnings keep priority on narrow screens.
		banner.Text = if #message + #patch <= 60 then message .. patch else message
	end
	return showing
end

-- Sample replicated state together so one update can carry both damage and a
-- wave clear. No render-step work and no idle polling.
local function wake()
	if active then
		return
	end
	active = true
	task.defer(function()
		while banner.Parent and refresh() do
			task.wait(0.25)
		end
		active = false
	end)
end
-- The three initial values can arrive in any order for a joining player.
for _, key in { "remaining", "hull", "wave" } do
	table.insert(links, camp:GetAttributeChangedSignal(key):Connect(wake))
end
depot.Destroying:Once(function()
	for _, connection in links do
		connection:Disconnect()
	end
	for _, marker in markers do
		marker:Destroy()
	end
	table.clear(actors)
end)
wake()
